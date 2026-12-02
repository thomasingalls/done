// Phase 584: wrong variants of the scheduler, each run against test/automaticServiceHistory.test.ts
// only. Each needle must occur exactly once. The file is restored after every variant.
// Run from the worktree root: node docs/development-evidence/2026-11-27-post-release-repair/584-history-upload-trigger/variants.mjs
import { readFileSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';

const FILE = 'src/account/automaticHistoryMaintenance.ts';
const TESTS = ['test/automaticServiceHistory.test.ts'];
const VARIANTS = {
  V1: [
    'the threshold is more than 1,024, not at least',
    [
      [
        'uploads.since >= SERVICE_HISTORY_MIN_UPLOADS &&',
        'uploads.since > SERVICE_HISTORY_MIN_UPLOADS &&',
      ],
    ],
  ],
  V2: [
    'local record growth makes a Create due again, beside the uploads',
    [
      ['  let decided: {', '  let grown = 0;\n  let decided: {'],
      [
        'const value = options.observe();',
        'const value = options.observe();\n    grown = Math.max(grown, (value as any).hint?.records ?? 0);',
      ],
      [
        'uploads?.sequence === history.sequence &&\n    uploads.since >= SERVICE_HISTORY_MIN_UPLOADS &&',
        '((uploads?.sequence === history.sequence && uploads.since >= SERVICE_HISTORY_MIN_UPLOADS) || grown >= SERVICE_HISTORY_MIN_UPLOADS) &&',
      ],
      ['if (uploads!.at >= decided.at)', 'if ((uploads?.at ?? Infinity) >= decided.at)'],
    ],
  ],
  V3: [
    'an hour between Creates in one session again',
    [
      ['  let decided: {', '  let madeAt = -Infinity;\n  let decided: {'],
      [
        "if (command === 'create') uploads = decided = undefined;",
        "if (command === 'create') { uploads = decided = undefined; madeAt = Date.now(); }",
      ],
      [
        "!parks('create', history);",
        "!parks('create', history) && Date.now() >= madeAt + 3600000;",
      ],
    ],
  ],
  V4: [
    'no delay before a Create',
    [['return Number.isFinite(r) && r > 0 ?', 'return 0 && r > 0 ?']],
  ],
  V5: [
    'the delay never reaches 30 s (scaled by 30,000, not 30,001)',
    [['Math.floor(r * (most + 1))', 'Math.floor(r * most)']],
  ],
  V6: [
    'a decision survives a changed catalog (an admitted snapshot)',
    [
      [
        'if (decided && (decided.sequence !== answer.sequence || !threshold())) decided = undefined;',
        'if (decided && !threshold()) decided = undefined;',
      ],
    ],
  ],
  V7: [
    'the delay is drawn again at every look',
    [
      [
        'decided ??= { sequence: answer.sequence, at: answeredAt + delay() };',
        'decided = { sequence: answer.sequence, at: answeredAt + delay() };',
      ],
    ],
  ],
  V8: [
    'an inspection prompted by a notification goes on to Create before the delay ends',
    [
      [
        "if (uploads!.at >= decided.at) next = 'create';",
        "if (uploads!.at >= decided.at || event !== 0) next = 'create';",
      ],
    ],
  ],
  V9: [
    'the delay is counted inside the one-minute bound, so typing absorbs it',
    [
      [
        'Math.max(dueSince ?? Date.now(), notBefore, delayed) + SERVICE_HISTORY_BUSY_WAIT_MS;',
        'Math.max(dueSince ?? Date.now(), notBefore) + SERVICE_HISTORY_BUSY_WAIT_MS;',
      ],
    ],
  ],
  V10: [
    'input pushes the look after the delay out (it waits for quiet)',
    [
      [
        'const delayed = turn === undefined && !needsInspect && decided ? decided.at : 0;',
        'const delayed = turn === undefined && !needsInspect && decided ? Math.max(decided.at, quietUntil) : 0;',
      ],
    ],
  ],
  V11: [
    'a Create does not use up the count it was decided on',
    [
      [
        "if (command === 'create') uploads = decided = undefined;",
        "if (command === 'create') decided = undefined;",
      ],
    ],
  ],
  V12: [
    'a malformed upload count is accepted instead of halting',
    [
      [
        '(positions !== undefined &&\n        (!positions || !count(positions.since) || !count(positions.allowed)))',
        'false',
      ],
    ],
  ],
};

const original = readFileSync(FILE, 'utf8');
const results = {};
try {
  for (const [name, [what, edits]] of Object.entries(VARIANTS)) {
    let code = original;
    for (const [needle, replacement] of edits) {
      const n = code.split(needle).length - 1;
      if (n !== 1) throw Error(`${name}: needle occurs ${n} times: ${needle}`);
      code = code.replace(needle, replacement);
    }
    writeFileSync(FILE, code);
    const run = spawnSync('pnpm', ['exec', 'vitest', 'run', ...TESTS], { encoding: 'utf8' });
    const out = run.stdout + run.stderr;
    const failed = [...out.matchAll(/^\s+× (.+?)(?: \d+ms)?$/gm)].map((m) => m[1]);
    results[name] = { what, caught: run.status !== 0, failed };
    console.log(name, run.status !== 0 ? 'CAUGHT' : 'MISSED', what);
    for (const f of failed) console.log('   ×', f.slice(0, 150));
  }
} finally {
  writeFileSync(FILE, original);
}
writeFileSync(process.argv[2] ?? '/dev/stdout', JSON.stringify(results, null, 2) + '\n');
