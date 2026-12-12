# Phase 810 — Measure the original receive status calls

## Timing boundaries

[The driver](../../../src/crdt/accountReceiveDriver.ts) reads status before choosing whether to proceed, runs receiveNext, then reads status again. This second read observes the durable prefix. The [scheduler](../../../src/crdt/accountSyncDriver.ts) can run another step inside the same sweep. The [pickup timeline](../../../test/automatic-history-lab/pickup-summary.mjs) attributes only the interval from entering the sweep to the first fetch to `sweep`. Later status calls may fall inside a prior page's processing. Dividing a per-card sweep mean by a call count would mix two denominators.

The opt-in [transform](../../../test/automatic-history-lab/status-probe.mjs) connects one synchronous status invocation to its own enqueue and then to its exact wrapped SessionTask in a WeakMap. The synchronous slot clears before the driver awaits the original promise. The task association clears in the callback's finally. The status projection in [the owner](../../../src/crdt/accountReceive.ts) already returns a small description. No second read, authority decision, timer, yield or request is introduced. There is one extra diagnostic channel message per successful status read. The instrumentation adds execution overhead and may affect timing.

| Interval | Observed work |
| --- | --- |
| enter | Sweep start to driver request |
| request | Driver request to the capture owner's queue boundary |
| behind-* | Time from enqueue to grant spent behind previously queued work, classified by its original site. A job spans grant through activity settlement. An already-running job contributes only its remaining time. |
| queueOther | The remainder of the queue wait, including scheduling gaps |
| grant | Grant to the status callback |
| authority | The original fresh authority check before selecting the view |
| select, load | Dispatch to the content owner and warm-load entry |
| shape | IndexedDB counter and store-shape read |
| counter | Counter authentication and equality checks |
| audit | Rolling audit through the start of validation, including baseline work if any |
| validate | Validation of the loaded ledger through the start of selection |
| full | A full physical read and replay when taken, separate from the warm path |
| project | Project the status, return it and complete the storage operation |
| settle | Settle the activity and return to the driver |
| leave | Driver completion to the existing first fetch marker |

All times include waits and descheduling. Earlier capture work has a broad label. The observer retains only categorical job kinds and clock readings in the disposable run. No request bodies, service request logs, user data or persistent raw event streams.

The [reducer](../../../test/automatic-history-lab/status-summary.mjs) matches every complete first sweep to one status interval using the Worker clock. It counts first, later pre-fetch and post-fetch reads separately. It clips component intervals to each card's service-commit through page-arrival window, sums them across sweeps, and checks each sum against the original pickup timeline within 0.002 ms. It reports the mean and worst breakdown for the slowest five percent by **total** arrival separately from the means and maxima per call. Several cards can encounter the same delay.

[Controls](../../../test/automatic-history-lab/status-controls.mjs) cover separately delivered events, clipped blockers, schedule gaps, multiple pages, an unfinished sweep, missing and duplicate status events, inconsistent accounting, negative intervals and a queue grant preceding blocker completion. The first build found a nonunique shape-check anchor. The probe now selects the warm load's audit call specifically. The 30-second harness check covered 150 cards and 138 first calls. Its longest first call was 38.6 ms, with 16.7 ms behind a flush. Exclude it from the comparison.

## Reproduction

Use the [phase 805 method](../2026-12-12-send-loads/README.md) with the generated phase 686 pair. Set `LAB_STATUS_PROBE=1` for both build and runner, along with pickup, preparation, preparation detail and receive activity. For the alternate arm in a disposable copy, include only the runtime and matching preparation-probe changes from the phase 807 experiment. Its full original patch including inventories is checked against 0209. The diagnostic builds here applied it to 0209 plus the new probe before regenerating the lab inventory. Store results outside the fixture. The runner starts each trial with fresh copies of the saved profiles and service.

```sh
export LAB_STATUS_PROBE=1 LAB_PICKUP=1 LAB_PREPARATION=1 LAB_PREPARATION_DETAIL=1 LAB_RECEIVE_ACTIVITY=1 LAB_ARRIVAL=1
export LAB_ONE_WAY_MS=40 LAB_STEADY_SECONDS=120
# Set LAB_BUILD, LAB_OUT and LAB_SNAPSHOT before running.
# Only in the alternate checkout before building
# git apply --include='src/crdt/*' --include='test/automatic-history-lab/preparation-probe.mjs' "$HANDOFF/experiments/phase-807/shared-walk.patch"
VITE_ACCOUNT_LEDGER_PROFILE=1 VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000 VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=1 VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1 ./node_modules/.bin/vite build --config test/automatic-history-lab/arrival.config.mjs --outDir "$LAB_BUILD"
./node_modules/.bin/playwright test --config test/automatic-history-lab/steady.config.mjs
```

| Diagnostic Account Worker | SHA-256 |
| --- | --- |
| Standard and excluded pilot | `d8f02efafe402467c0fcf1e867eb3980e23ac7e456fc061efe78f777a740b8b2` |
| Shared walk | `8bfba87af28a6a1d883f3f9601a1bac55fa55ddcdce3e8d1fd69f015fdc5f3e3` |
