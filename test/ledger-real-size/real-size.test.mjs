/** Phase 567: the long-running real-size ledger case (`ledger.real-size.ts`), kept out of
 * `pnpm test`. One command: `node --test test/ledger-real-size/real-size.test.mjs` (about a
 * minute and 2 GB on an M-series Mac). It runs the case under the application's own Vite
 * configuration (`vite/ledgerRealSize.config.ts`) and the unit suite's setup. */
import test from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../..', import.meta.url));
test(
  'a signed ledger past every old index bound stays on the incremental path (phase 567)',
  {
    timeout: 900000,
  },
  () => {
    const run = spawnSync(
      process.execPath,
      ['node_modules/vitest/vitest.mjs', 'run', '--config', 'vite/ledgerRealSize.config.ts'],
      { cwd: root, encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 },
    );
    process.stdout.write(run.stdout);
    process.stderr.write(run.stderr);
    const lines = run.stderr.split('\n').filter((line) => line.startsWith('LEDGER-REAL-SIZE '));
    assert.equal(run.status, 0, 'the real-size case failed');
    // The case ran to its end: history, open, both sends, both receives, replay and refusals.
    for (const label of ['history', 'open', 'send', 'receive', 'replay', 'refusals', 'total'])
      assert.ok(
        lines.some((line) => line.startsWith(`LEDGER-REAL-SIZE ${label} `)),
        'missing ' + label,
      );
    assert.equal(lines.filter((line) => line.startsWith('LEDGER-REAL-SIZE send ')).length, 2);
  },
);
