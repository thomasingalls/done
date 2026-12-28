import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { changes } from './removal.config.mjs';

const config = fileURLToPath(new URL('./removal.config.mjs', import.meta.url));
const vitest = fileURLToPath(
  new URL('../../../../node_modules/vitest/vitest.mjs', import.meta.url),
);
for (const [mode, [, , name]] of Object.entries(changes)) {
  const run = spawnSync(
    process.execPath,
    [
      vitest,
      'run',
      '--config',
      config,
      '--no-cache',
      '--reporter=json',
      '--mode',
      mode,
      '-t',
      '^' + name,
    ],
    { encoding: 'utf8', timeout: 30000 },
  );
  if (run.error) throw run.error;
  const report = JSON.parse(run.stdout);
  const failed = report.testResults
    .flatMap((s) => s.assertionResults)
    .filter((a) => a.status === 'failed');
  assert.equal(run.status, 1, mode + ' failed to distinguish the reader');
  assert.equal(failed.length, 1, mode + ' expected one assertion failure. ' + run.stderr);
  const [failure] = failed;
  assert.ok(failure.title.startsWith(name), failure.title);
  assert.match(failure.failureMessages[0], /AssertionError:/);
  console.log(mode + ' detected by ' + failure.title);
}
