// Phase 584 control (C0): the scheduler as it was before this phase (phase 580's file, given as the
// first argument), with this phase's two constants exported so the tests load, against this phase's
// new cases only: the unit cases titled "phase 584" and the two node cases. Each must fail.
// Run from the worktree root under the shared lock: node <this file> <base scheduler> <out.json>
import { readFileSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';

const FILE = 'src/account/automaticHistoryMaintenance.ts';
const original = readFileSync(FILE, 'utf8');
const base =
  readFileSync(process.argv[2], 'utf8') +
  '\nexport const SERVICE_HISTORY_MIN_UPLOADS = 1024;\nexport const SERVICE_HISTORY_CREATE_DELAY_MS = 30000;\n';
const results = {};
try {
  writeFileSync(FILE, base);
  const unit = spawnSync(
    'pnpm',
    ['exec', 'vitest', 'run', 'test/automaticServiceHistory.test.ts', '-t', 'phase 584|no hour'],
    { encoding: 'utf8' },
  );
  const out = unit.stdout + unit.stderr;
  results.unit = {
    status: unit.status,
    failed: [...out.matchAll(/^\s+× (.+?)(?: \d+ms)?$/gm)].map((m) => m[1]),
    summary: out.match(/Tests\s+.+/)?.[0],
  };
  const node = spawnSync(
    'node',
    [
      '--test',
      '--test-timeout=300000',
      '--test-name-pattern=phase 584',
      'test/account-history/automation.test.mjs',
    ],
    { encoding: 'utf8' },
  );
  const lines = (node.stdout + node.stderr).split('\n');
  results.node = {
    status: node.status,
    lines: lines.filter((l) => /^(✔|✖|ℹ (pass|fail))/.test(l.trim())),
    // Why each failed: the assertion's own lines.
    reasons: lines.filter((l) => /^\s+(\+ |- |\+$|-$|AssertionError|\[|'|actual|expected)/.test(l)),
  };
} finally {
  writeFileSync(FILE, original);
}
writeFileSync(process.argv[3] ?? '/dev/stdout', JSON.stringify(results, null, 2) + '\n');
