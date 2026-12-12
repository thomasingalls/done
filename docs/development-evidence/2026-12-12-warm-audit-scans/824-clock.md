# Phase 824 · Share the completed yield inside one audit turn

[Phase 823](../2026-12-12-warm-audit-retries/README.md) reproduced three nested eight-millisecond timers repeatedly pausing because sibling timers had just paused. Each cooperative checkpoint still checks its own owner or interruption guard. Only the time of the last pause is common.

- [Capture](../../../src/crdt/accountCapture.ts) allocates the clock after the storage queue grants this background job. Pass the same object to the outer budget, the inner interruptible budget and the maintenance wrapper. No state persists across turns, owners or storage. Foreground operations and other maintenance get their own clocks.
- [Budget](../../../src/crdt/cpuBudget.ts) keeps the existing checks before testing the deadline and after yielding. [Maintenance](../../../src/crdt/contentMaintenance.ts) keeps both checks around its own wait and the existing cleanup rules. No elapsed-time measurement authorizes an effect.
- No change to scan policy, coverage, proof comparison, replay, authority, input admission, persisted data, or protocol. The generated Worker transform now only observes the timers. Use patch 0223 for the old experimental switch.

## Checks

The new [untransformed test](../../../test/cpuBudget.test.ts) failed on 0224 with 300 waits instead of one. With this change, 100 empty checkpoints at a four-millisecond wake delay pause once. Separate turns and independent work retain their own due waits. The first turn yields again after another eight milliseconds, and a just-completed yield cannot suppress queue priority.

The [deterministic wrapper control](../../../test/automatic-history-lab/audit-clock-controls.mjs) compares the actual wrappers with and without a shared clock. It exercises three-, four- and five-millisecond wakes, further work, input, suspension, queue priority and owner closure. All passed.

```sh
./node_modules/.bin/tsc -b --noEmit
./node_modules/.bin/vitest run --maxWorkers=2 test/{cpuBudget,contentMaintenance,warmAuditScheduler,warmAuditStart,warmAuditPressure,warmContent,localBaselineWarm,oracleReplayWindow,historyFoldOracle}.test.ts
node test/automatic-history-lab/audit-clock-controls.mjs
node test/automatic-history-lab/audit-controls.mjs
```

Typechecking passed. All 108 tests in nine files passed, including damaged rows and counters, ownership changes during oracle replay, interrupted baselines and checkpoint folds. The diagnostic anchors, prior status, readback, pickup and preparation controls passed. Browser evidence follows separately.
