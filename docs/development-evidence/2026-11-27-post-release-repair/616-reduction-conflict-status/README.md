# Phase 616 — Name a proved identity conflict in reduction status

When the planner throws its specific coverage-conflict class, automatic local reduction halts with reason `coverage-identity-conflict`. Retry remains disabled. An ordinary Error carrying the same message and code produces the generic halt. Both outcomes use the existing status field. The conflict class lives beside the other data-free errors so reading scheduler status does not import the planner or Yjs.

Before the status change the proved-conflict case failed with `owner-error`. The revised scheduler passed the real-class and impostor controls, including a wake after three retry intervals. The three focused files passed 38 tests. The human-facing conflict sentence and the data-preserving repair procedure remain separate operator decisions.

Run `node_modules/.bin/vitest run --config test/compaction-guard/vitest.config.ts test/localRetentionStatus.test.ts test/localRetentionProgress.test.ts test/coverageIdentityOwner.test.ts`.
