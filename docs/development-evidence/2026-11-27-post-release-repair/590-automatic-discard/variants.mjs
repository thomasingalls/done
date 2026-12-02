// Phase 590: wrong variants of the scheduler, each run against the unit file that covers it, and the
// control (the base scheduler, phase 584) against the unit file and, with --node, the node cases.
// Run from the worktree root: node <this file> [--node]. The product file is restored afterwards.
import { readFileSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';

const FILE = 'src/account/automaticHistoryMaintenance.ts';
const BASE_SHA = '4c7c917407c05f692e553f23b4533a7f4db1a675497b5ac8d9b8027282b38b3b';
const final = readFileSync(FILE, 'utf8');
const base = readFileSync(process.env.BASE_FILE, 'utf8');
if (createHash('sha256').update(base).digest('hex') !== BASE_SHA) throw Error('base changed');

const variants = {
  V1: [
    'discards a snapshot that only waits',
    [
      [
        "(saved === 'waiting' && (pending === 'stale' || tooLarge?.snapshot === 'pending'))",
        "saved === 'waiting'",
      ],
    ],
  ],
  V2: [
    'discards another device’s stale proposal',
    [
      [
        "tooLarge?.snapshot === 'saved' ||",
        "tooLarge?.snapshot === 'saved' || (pending === 'stale' && canDiscard) ||",
      ],
    ],
  ],
  V3: [
    'never sends a kept cancellation (skips it)',
    [
      [
        "own: saved === 'waiting',",
        "own: saved === 'waiting', cancelling: saved === 'cancelling',",
      ],
      [
        'const { answer, own, since, unsendable } = capture(',
        'const { answer, own, since, unsendable, cancelling } = capture(',
      ],
      [
        "else if (pending === 'resume' || pending === 'verify') {",
        "else if (cancelling && pending === 'resume') reason = undefined;\n        else if (pending === 'resume' || pending === 'verify') {",
      ],
    ],
  ],
  V4: [
    'discards again and again (no confirmation)',
    [
      [
        "if (command === 'discard' && unsendable) throw Error('History discard was not confirmed');",
        '',
      ],
    ],
  ],
  V5: [
    'discards a kept cancellation again',
    [
      [
        "const UNSENDABLE = ['blocked', 'superseded', 'stale'];",
        "const UNSENDABLE = ['blocked', 'superseded', 'stale', 'cancelling'];",
      ],
    ],
  ],
  V6: [
    'parks a too-large saved snapshot as before',
    [
      [
        "if (command !== 'inspect' && !unsendable && (answer.tooLarge || answer.replay))",
        "if (command !== 'inspect' && (answer.tooLarge || answer.replay))",
      ],
    ],
  ],
  V7: [
    'retries a failed discard without an event',
    [
      [
        'waitForEvent = event === began;',
        "waitForEvent = event === began && command !== 'discard';",
      ],
    ],
  ],
  V8: [
    'keeps a saved snapshot too large to send',
    [["tooLarge?.snapshot === 'saved' ||", 'false ||']],
  ],
  V9: [
    'keeps its own pending snapshot made stale',
    [["(pending === 'stale' || tooLarge", '(false || tooLarge']],
  ],
  V10: [
    'keeps its own pending snapshot too large to install',
    [["(pending === 'stale' || tooLarge?.snapshot === 'pending')", "pending === 'stale'"]],
  ],
  V11: [
    'keeps a blocked snapshot',
    [
      [
        "const UNSENDABLE = ['blocked', 'superseded', 'stale'];",
        "const UNSENDABLE = ['superseded', 'stale'];",
      ],
    ],
  ],
  V12: [
    'decides the discard after waiting and stale',
    [
      [
        "if (unsendable) next = 'discard';\n        else if (pending === 'waiting' || pending === 'stale')\n          reason = pending === 'waiting' ? 'peer' : 'stale';",
        "if (pending === 'waiting' || pending === 'stale')\n          reason = pending === 'waiting' ? 'peer' : 'stale';\n        else if (unsendable) next = 'discard';",
      ],
    ],
  ],
  V13: [
    'discards whatever canDiscard allows',
    [['unsendable:\n', 'unsendable:\n        canDiscard ||\n']],
  ],
  V14: [
    'a discard uses up the upload count',
    [
      [
        "if (command === 'create') uploads = decided = undefined;",
        "if (command === 'create' || command === 'discard') uploads = decided = undefined;",
      ],
    ],
  ],
  V15: [
    'a hint does not end a paused discard',
    [
      [
        'if (!running) turn = undefined;',
        "if (!running && turn?.command !== 'discard') turn = undefined;",
      ],
    ],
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
    ...out.matchAll(/^not ok \d+ - (.+)$/gm),
    ...out.matchAll(/^\s*✖ (.+?)(?: \([\d.]+m?s\))?$/gm),
  ].map((m) => m[1].trim().slice(0, 100));
  return { status: r.status, signal: r.signal, failed: [...new Set(failed)] };
}
const unit = ['pnpm', 'exec', 'vitest', 'run', 'test/automaticServiceHistory.test.ts'];
const results = {};
// --dry: check that every variant's anchors occur exactly once; nothing is written or run.
if (process.argv.includes('--dry')) {
  for (const [id, [, pairs]] of Object.entries(variants))
    apply(final, pairs) && console.log(id, 'applies');
  process.exit(0);
}
try {
  writeFileSync(FILE, base);
  results.C0 = { name: 'the base scheduler (phase 584)', ...run(unit, 120000) };
  if (process.argv.includes('--node')) {
    results.C0node = {
      name: 'the base scheduler against the phase 590 node cases',
      ...run(
        [
          'node',
          '--test',
          '--test-name-pattern=phase 590',
          'test/account-history/automation.test.mjs',
        ],
        600000,
      ),
    };
  }
  for (const [id, [name, pairs]] of Object.entries(variants)) {
    writeFileSync(FILE, apply(final, pairs));
    results[id] = { name, ...run(unit, 120000) };
  }
} finally {
  writeFileSync(FILE, final);
}
for (const [id, r] of Object.entries(results))
  console.log(
    `${id} ${r.status === 0 ? 'NOT CAUGHT' : 'caught'} (${r.name})${r.failed.length ? '\n    ' + r.failed.join('\n    ') : ''}`,
  );
console.log(JSON.stringify(results));
