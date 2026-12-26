import assert from 'node:assert/strict';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { setup, publish } from './setup.mjs';

export const check = (env) => gap(env, false);

// The service only moves forward. No fault injection, retry or clock changes.
export async function gap(env, reduced) {
  const { t, page, Y, source, send, connectTransport } = env;
  const d = device(env),
    master = source.getText('master'),
    initial = master.toString();
  const peer = new Y.Doc({ gc: false });
  t.after(() => peer.destroy());
  Y.applyUpdate(peer, Y.encodeStateAsUpdate(source));
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  await r.save('before', reduced);
  await d.restore('before', 92);
  const kept = 'B!' + initial;
  await r.arm();
  const start = performance.now();
  const empty = await r.step();
  const zero = await r.cut();
  position(zero, 0);
  await r.check(kept);
  assert.deepEqual(await r.stats(), { calls: ['catalog'], sweeps: 1, checks: [] });
  console.log('Initial empty turn', empty.kind, 'positions 0/0');
  source.clientID = 73;
  const sv = Y.encodeStateVector(source);
  await send('existing', 1, () => master.insert(0, 'A'));
  Y.applyUpdate(peer, Y.encodeStateAsUpdate(source, sv));
  const cp = await publish(env, peer, null);
  assert.equal(cp.manifest.sequence, 1);
  await send('new', 1, () => master.delete(0, 1));
  const next = await r.step();
  const elapsed = Math.round(performance.now() - start);
  console.log(
    'With snapshot 1 and later deletion',
    next.kind,
    'within',
    elapsed,
    'ms from first turn',
    await r.stats(),
  );
  assert(
    elapsed < 5000,
    'test requires the two selected turns inside the ordinary catalog interval',
  );
  assert.equal(next.kind, 'progress');
  assert.deepEqual(await r.stats(), { calls: ['catalog'], sweeps: 2, checks: [] });
  const after = await r.cut();
  position(after, 0, 1);
  await online(page, false);
  await r.cold('!' + initial, after);
  await r.arm();
  assert.equal((await r.step()).kind, 'trial-hold');
  assert.deepEqual((await r.stats()).checks, ['coverage-identity-conflict']);
  assert.deepEqual(await r.cut(), after);
  await r.check('!' + initial);
  await d.close();
  // Same saved input, same service, fresh owner sees the new catalog first.
  await d.restore('before', 92);
  const before = await r.hold(kept);
  assert.deepEqual(before, zero);
  await r.cold(kept, before);
  console.log(
    reduced ? 'reduced' : 'ordinary',
    'cached catalog lost B at 0/1. Fresh catalog held B! at 0/0.',
  );
  await d.close();
}
