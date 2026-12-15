// Lab only. Run the unchanged receive classifier with synthetic owner operations.
// A real send cannot run in this gap through the current composed scheduler.
import assert from 'node:assert/strict';
import { build } from 'vite';
import { fileURLToPath } from 'node:url';

const source = new URL('../../../src/crdt/accountReceiveDriver.ts', import.meta.url);
const bundle = await build({
  configFile: false,
  logLevel: 'error',
  build: {
    write: false,
    minify: false,
    target: 'esnext',
    lib: { entry: fileURLToPath(source), formats: ['es'] },
    rolldownOptions: { output: { codeSplitting: false } },
  },
});
const output = (Array.isArray(bundle) ? bundle[0] : bundle).output;
assert.equal(output.length, 1);
assert.deepEqual(output[0].imports, []);
const { driveReceiveStep } = await import(
  'data:text/javascript;base64,' + Buffer.from(output[0].code).toString('base64')
);

async function observe(placement, kind, condition = 'normal') {
  const started = Promise.withResolvers();
  const reply = Promise.withResolvers();
  let self = 4;
  let peer = 6;
  let observations = 0;
  if (placement === 'before') self++;
  const outcome = driveReceiveStep(
    {
      receiveStatus: async () => ({
        state: ++observations === 2 && condition === 'fork' ? 'conflict' : 'ready',
        receivedThrough: self + peer,
      }),
      receiveNext: async () => {
        started.resolve();
        return reply.promise;
      },
    },
    '',
    () => 'ready',
  );
  await started.promise;
  if (placement === 'during') self++;
  if (kind === 'received') peer++;
  if (condition === 'rollback') peer--;
  reply.resolve({ kind, ...(kind === 'rejected' ? { reason: 'inbound-size' } : {}) });
  const result = await outcome;
  if (placement === 'after') self++;
  assert.equal(observations, 2);
  return [result.kind, result.receivedThrough, result.reason ?? null];
}

for (const [kind, expected] of Object.entries({
  empty: 'idle',
  unknown: 'unknown',
  expired: 'expired',
  received: 'progress',
  rejected: 'blocked',
})) {
  const runs = [];
  for (const order of ['before', 'during', 'after']) {
    const result = await observe(order, kind);
    runs.push(result[0]);
    assert.deepEqual(result, [
      order === 'during' && kind !== 'rejected' ? 'progress' : expected,
      10 + Number(order !== 'after') + Number(kind === 'received'),
      kind === 'rejected' ? 'inbound-size' : null,
    ]);
  }
  console.log(kind, ...runs);
}
assert.deepEqual(await observe('during', 'unknown', 'fork'), ['blocked', 11, 'conflict']);
await assert.rejects(observe('after', 'unknown', 'rollback'), /Durable receive prefix regressed/);
console.log('Retained fork and aggregate regression controls passed');
