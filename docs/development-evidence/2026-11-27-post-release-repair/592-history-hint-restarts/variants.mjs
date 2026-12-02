// Phase 592: wrong variants of the scheduler, each run against the unit file that covers it, and the
// control (the base scheduler, phase 590) against the unit file and, with --node, the node cases.
// Run from the worktree root: BASE_FILE=<base copy> node <this file> [--node | --dry]. The product
// file is restored afterwards.
import { readFileSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';

const FILE = 'src/account/automaticHistoryMaintenance.ts';
const BASE_SHA = '0525f9f6ee5c4af0c8ef6f473f45333f5c7e789e3a9041464e866c73d3d94cb5';
const final = readFileSync(FILE, 'utf8');
const base = readFileSync(process.env.BASE_FILE, 'utf8');
if (createHash('sha256').update(base).digest('hex') !== BASE_SHA) throw Error('base changed');

const variants = {
  W1: [
    'a hint ends a paused sequence, as before',
    [['if (!running && turn) recheckFirst(turn);', 'if (!running) turn = undefined;']],
  ],
  W2: [
    'a recheck never ends the sequence',
    [['if (recheck && basis === recheck.basis) {', 'if (recheck) {']],
  ],
  W3: ['the basis leaves out the saved snapshot', [['        saved ?? null,\n', '']]],
  W4: [
    'the basis leaves out the pending state',
    [
      [
        'basis: JSON.stringify([\n        sequence,\n        pending,\n',
        'basis: JSON.stringify([\n        sequence,\n',
      ],
    ],
  ],
  W5: [
    'the basis leaves out the sequence',
    [
      [
        'basis: JSON.stringify([\n        sequence,\n        pending,\n',
        'basis: JSON.stringify([\n        pending,\n',
      ],
    ],
  ],
  W6: [
    'the basis counts uploads since',
    [['        saved ?? null,\n', '        saved ?? null,\n        positions?.since ?? null,\n']],
  ],
  W7: [
    'a recheck counts as one of the three actions',
    [
      [
        '          current.command = command = recheck.command;\n',
        '          current.command = command = recheck.command;\n          current.steps++;\n',
      ],
    ],
  ],
  W8: [
    'the paused command waits a whole bound again after the recheck',
    [
      [
        '          current.command = command = recheck.command;\n',
        '          current.command = command = recheck.command;\n          dueSince = Date.now();\n',
      ],
    ],
  ],
  W9: [
    'a hint during a recheck asks for another before the paused command',
    [
      [
        '          if (goesOn !== undefined && goesOn <= Date.now()) continue;',
        '          if (needsInspect) {\n            recheckFirst(current);\n            command = current.command;\n            continue;\n          }\n          if (goesOn !== undefined && goesOn <= Date.now()) continue;',
      ],
    ],
  ],
  W10: [
    'a hint while a command runs ends the sequence, as before',
    [
      [
        '        if (needsInspect) {\n          recheckFirst(current);\n          command = current.command;\n        }',
        '        if (needsInspect) {\n          turn = undefined;\n          break;\n        }',
      ],
    ],
  ],
  W11: [
    'a paused sequence forgets the wait it had done',
    [['if (!turn) dueSince = Date.now();', 'dueSince = Date.now();']],
  ],
  W12: [
    'a failure re-arms itself without a new event',
    // At review the anchor became `!unanswered` (the fix); the variant is the same.
    [['waitForEvent = !unanswered;', 'waitForEvent = false;']],
  ],
};

function apply(text, pairs) {
  for (const [needle, replacement] of pairs) {
    const parts = text.split(needle);
    if (parts.length !== 2) throw Error(`anchor not found once: ${needle}`);
    text = parts.join(replacement);
  }
  return text;
}
function run(args, timeout) {
  const r = spawnSync(args[0], args.slice(1), { encoding: 'utf8', timeout });
  const out = (r.stdout ?? '') + (r.stderr ?? '');
  const failed = [
    ...out.matchAll(/FAIL\s+\S+\s+>\s+(.+)$/gm),
    ...out.matchAll(/^\s*✖ (.+?)(?: \([\d.]+m?s\))?$/gm),
  ].map((m) => m[1].trim().slice(0, 100));
  return { status: r.status, signal: r.signal, failed: [...new Set(failed)] };
}
const unit = ['pnpm', 'exec', 'vitest', 'run', 'test/automaticServiceHistory.test.ts'];
if (process.argv.includes('--dry')) {
  for (const [id, [, pairs]] of Object.entries(variants))
    apply(final, pairs) && console.log(id, 'applies');
  process.exit(0);
}
const results = {};
try {
  writeFileSync(FILE, base);
  results.C0 = { name: 'the base scheduler (phase 590)', ...run(unit, 120000) };
  if (process.argv.includes('--node'))
    results.C0node = {
      name: 'the base scheduler against the phase 592 node cases',
      ...run(
        [
          'node',
          '--test',
          '--test-name-pattern=phase 592',
          'test/account-history/automation.test.mjs',
        ],
        600000,
      ),
    };
  for (const [id, [name, pairs]] of Object.entries(variants)) {
    writeFileSync(FILE, apply(final, pairs));
    results[id] = { name, ...run(unit, 120000) };
  }
} finally {
  writeFileSync(FILE, final);
}
for (const [id, r] of Object.entries(results))
  console.log(`${id} ${r.status === 0 ? 'NOT CAUGHT' : 'caught'} (${r.name})`);
console.log(JSON.stringify(results));
