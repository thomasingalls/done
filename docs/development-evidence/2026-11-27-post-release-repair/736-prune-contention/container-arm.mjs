// Adapter for one disposable generated fixture. The real image runs the same service-arm module.
import assert from 'node:assert/strict';
import { spawn, execFileSync } from 'node:child_process';
import { once } from 'node:events';
import { randomUUID } from 'node:crypto';
import { dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createInterface } from 'node:readline';
import { DatabaseSync } from 'node:sqlite';

const [config] = await once(process, 'message');
assert.match(config.image, /^sha256:[a-f0-9]{64}$/);
const name = 'done-prune-measure-' + randomUUID();
const dest = '/app/docs/development-evidence/probe/arm/service-arm.mjs';
const child = spawn(
  'docker',
  [
    'run',
    '--pull=never',
    '-i',
    '--name',
    name,
    '--network',
    'none',
    '--memory',
    '1g',
    '--memory-swap',
    '1g',
    '--user',
    process.getuid() + ':' + process.getgid(),
    '--mount',
    'type=bind,src=' + dirname(config.path) + ',dst=/case',
    '--mount',
    'type=bind,src=' +
      fileURLToPath(new URL('./service-arm.mjs', import.meta.url)) +
      ',dst=' +
      dest +
      ',readonly',
    '--entrypoint',
    'node',
    config.image,
    dest,
  ],
  { stdio: ['pipe', 'pipe', 'pipe'] },
);
const closed = once(child, 'close');
let result,
  heapExhausted = false;
child.stderr.on('data', (chunk) => {
  if (/heap out of memory/i.test(chunk.toString())) heapExhausted = true;
  process.stderr.write(chunk);
});
const lines = createInterface({ input: child.stdout });
lines.on('line', (line) => {
  const m = JSON.parse(line);
  if (m.want) process.send(m);
  else result = m;
});
const write = (value) => child.stdin.write(JSON.stringify(value) + '\n');
process.on('message', write);
write({
  ...config,
  path: '/case/account.sqlite',
  authorityPath: '/case/authority.sqlite',
  key: [...config.key],
});
try {
  const [exitCode] = await closed;
  const oomKilled =
    execFileSync('docker', ['inspect', '--format', '{{.State.OOMKilled}}', name], {
      encoding: 'utf8',
    }).trim() === 'true';
  if (oomKilled || heapExhausted) {
    const db = new DatabaseSync(config.path);
    try {
      const remainingRecords = db.prepare('select count(*) n from delivery_decisions').get().n;
      const retired = db
        .prepare("select count(*) n from delivery_decisions where substr(submission,1,1)=X'7B'")
        .get().n;
      assert.equal(remainingRecords, config.count);
      result = { retired, remainingRecords };
    } finally {
      db.close();
    }
  } else {
    assert.equal(exitCode, 0);
    assert.ok(result?.prune);
  }
  process.send({
    ...result,
    image: config.image,
    limitMiB: 1024,
    exitCode,
    oomKilled,
    heapExhausted,
  });
} finally {
  process.off('message', write);
  lines.close();
  execFileSync('docker', ['rm', '-f', name], { stdio: 'ignore' });
  process.disconnect();
}
