# Phase 820 · Observe a background audit from scheduling to release

The [generated fixture](../../../test/automatic-history-lab/steady-writing.spec.mjs) records the usual [phase 818 measures](../2026-12-12-history-proof-repair/README.md) at the point all submitted cards have arrived. With the new opt-in diagnostic it then observes an extra 45 seconds. Both profiles remain online without further test input. This interval includes ordinary sync, History, delivery and maintenance. A quiet user need not have an idle storage queue.

## Attribution

The [diagnostic Worker transform](../../../test/automatic-history-lab/audit-probe.mjs) hooks only the generated build. No new storage call, typed marker, request, wait, queue job or guard override. Like the preceding studies, it adds observation overhead. No production module is edited.

- One background turn starts when the scheduler invokes the lane. The interval to the queue-head predicate includes any wait for another maintenance job and the storage queue. Time from that predicate to the storage operation's finally block is labelled hold. It excludes later settlement. It does not imply a keystroke waited.
- Record pressure at start, foreground work pending at grant, and the first subsequent foreground arrival during the active operation. Its overlap ends at release. A separate marker records the first local append during the operation. Neither is an input latency sample. A queued status read is still foreground work for this scheduler.
- Bind the exact maintenance task. Track cursor start and committed progress. For completed physical passes, count both background rows and the remainder advanced during other loads. Rows count only once the cursor advances. A new warm view can supersede an incomplete pass. No credit is assumed for an interrupted transaction. The attempt counter on a completed pass starts at its first observed slice in that view.
- Record an interruption directly at the existing guard, with simultaneous causes allowed. The activity flag can include page and route changes. Suspension and other errors are distinct. A caught error without a guard observation is unknown.
- For an ordinary semantic attempt time the authority check, reference read, disk return, equal-row comparison, validation, defensive copies, full verifier, final comparison and release. A stage is elapsed time until the next marker, including waits and unwinding if interrupted. Count a semantic success only when the independent full result passes the existing equality check. The earlier inner timer ends before this check. On crossing the cutoff, a progress marker leaves an unfinished reference visible without inventing a verdict. Individual physical turns still running at the cutoff are excluded.
- The [summary](../../../test/automatic-history-lab/audit-summary.mjs) uses grant time to distinguish writing, draining and quiet. Times stored in the packet are relative to the test. The timer series are nested. Do not add a full verifier's time to its own enclosing job.

## Reproduce

Use the phase 686 generated near-due pair on fresh copies. Follow the [phase 813 harness](../2026-12-12-submission-readback/813-method.md) with the standard runtime, no optional candidates and the following environment on build and run. Use the same handle for each build and fresh outputs for each trial.

```sh
export LAB_AUDIT_PROBE=1 LAB_READBACK_PROBE=1 LAB_STATUS_PROBE=1 LAB_PREPARATION=1 LAB_PREPARATION_DETAIL=1 LAB_RECEIVE_ACTIVITY=1 LAB_PICKUP=1 LAB_ARRIVAL=1 LAB_ONE_WAY_MS=40
export LAB_STEADY_SECONDS=120 LAB_AUDIT_QUIET_MS=45000
VITE_ACCOUNT_LEDGER_PROFILE=1 VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000 VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=1 VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1 ./node_modules/.bin/vite build --config test/automatic-history-lab/arrival.config.mjs --outDir "$LAB_BUILD"
./node_modules/.bin/playwright test --config test/automatic-history-lab/steady.config.mjs
node test/automatic-history-lab/audit-controls.mjs
```

As in the earlier runs, supply `LAB_BUILD`, `LAB_SNAPSHOT` and `LAB_OUT` outside the generated input. The adjacent host summaries record whole-machine CPU use and elapsed time around each Playwright process. The [synthetic controls](../../../test/automatic-history-lab/audit-controls.mjs) check the hook anchors and timing arithmetic, including a partial turn, inconsistent rows, multiple causes and reversed clocks.

A 30-second harness check with an eight-second tail delivered 150 cards. Both devices had completed a physical pass, without a recorded semantic result. That build lacked the final in-flight marker. It is excluded from all results below. The measured Account Worker SHA-256 is `994929b4c53e53408aef1be0f1b4f0009813a91ce8cfc7e4ca4488af9c3a0ae9`.
