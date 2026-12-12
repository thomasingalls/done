# Phase 800 — Split verified preparation within a send

The [probe](../../../test/automatic-history-lab/preparation-probe.mjs) is a test-only source transform. The diagnostic Vite config requires each instrumented anchor exactly once. It does not ship with the application. The two relay harness files come from the phase 797 experiment, including the independent local observation after drain. No self-read or envelope candidate is enabled in the main series.

## Coverage of the timers

* From the driver's timed operation to resolution, the probe records successive boundaries. Only the generated Worker's one send lane opens a trace. A weak set recognizes the task at entry to the storage owner and the borrowed rows during validation. No keys, identifiers, retained records or URLs leave the owner. It adds no asynchronous boundary. The existing lab's synthetic timing markers and accepted-position IPC still reconcile Enter, committed upload and peer visibility. No requests are logged.
* [Envelope preparation](../../../src/crdt/accountEnvelopePreparation.ts) waits for journal durability and the serialized turn, reads the verified spool and checks publication. It chooses sources, validates their size before allocation and, for new work, persists a position, the single-use attempt and an envelope. The first and last of these get an explicit readback. The grant's commit must complete before sealing.
* [Submission](../../../src/crdt/accountDelivery.ts) starts another storage turn. It loads the persisted envelope, checks authority, checks eligibility, checks authority again before signing, persists, and reads back the result. Its commit callback includes a fresh authority check, the independent proposal check and a final witness read. The driver erases each detached result before entering the next operation. Submit itself is outside both timers.
* [The shared append](../../../src/crdt/contentStore.ts) contributes three envelope writes and one submission write. Each uses an authenticated witness, a counter read and durable reservation, local sealing, a publication or proposal guard, a fresh counter, and a durable commit. Times for the same step across multiple writes are summed per operation. The commit-write interval includes advancing the private view and returning. The independent next task can observe a different authority or ledger.
* Wall time includes scheduler waits. The top-level steps partition each operation. Nested timers are included in these steps. Each warm load includes shape, a bounded audit, validation and a synchronous detached selection. Within validation, the check of unchanged records and the prefix check for an extension are distinct. An extension can include an intervening newly saved local edit. Installing a verified view includes erasing unretained backing buffers. Nothing in the probe bypasses the verifier or invokes it an extra time.

The [reducer](../../../test/automatic-history-lab/preparation-summary.mjs) reports counts, means and nearest-rank p95s over complete operations from the beginning of writing through drain. Absent steps in a given operation contribute zero. Other preparations are separate, including checks without work. A marker-bearing position can carry more than one Enter. Not every accepted position carries a marker. Each of the slowest 5% of cards is timed separately. Clip the originating Worker's intervals to Enter through first submit and the peer's intervals to commit through first page. Several cards may share time in one send. These overlaps do not predict the savings from eliminating any one step.

## Reproduction

Use the test harness on the series after 0201. The [controls](../../../test/automatic-history-lab/preparation-controls.mjs) check clipping across both endpoints, repeated writes, missing steps, nonproductive work, overlapping operations and backwards time. Run the existing pickup controls too. The phase 686 fixture is the saved, directly provisioned generated account pair. Each trial copies its profiles and service. The relay adds latency only on the gateway-to-service link including notifications. The browser assets remain local.

```sh
node test/automatic-history-lab/preparation-controls.mjs
node test/automatic-history-lab/pickup-controls.mjs
export LAB_PREPARATION=1 LAB_PICKUP=1 LAB_RECEIVE_ACTIVITY=1 LAB_ARRIVAL=1
export LAB_ONE_WAY_MS=40 LAB_STEADY_SECONDS=120
# Set LAB_SNAPSHOT to the saved phase 686 fixture. Choose a new LAB_OUT per run.
export LAB_BUILD="$PWD/../prepstd-live"
VITE_ACCOUNT_LEDGER_PROFILE=1 VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000 VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=1 VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1 ./node_modules/.bin/vite build --config test/automatic-history-lab/arrival.config.mjs --outDir "$LAB_BUILD"
./node_modules/.bin/playwright test --config test/automatic-history-lab/steady.config.mjs
```

Standard uses the main series. To measure Early in a disposable copy, use the phase 797 patch in the handoff folder and apply only its Worker and corresponding activity transform and reducer. The relay files are already shared. Build to a second directory and run with that matching harness. Restore the standard harness for the last trial. Use no other experimental patch.

```sh
git apply --include='src/crdt/*' --include='test/automatic-history-lab/arrival.config.mjs' --include='test/automatic-history-lab/pickup-probe.mjs' --include='test/automatic-history-lab/receive-activity*.mjs' "$HANDOFF/experiments/phase-797/before-signing.patch"
```

| Diagnostic account Worker | SHA-256 |
| --- | --- |
| Standard | `95f292effee4a74cef3a2fda724c37f1bcf6ef2f2e2a449d2294f7b1cb8cfdfb` |
| Early | `73850d9b1ae9ffa7a0e119a49a9645a868762b8c24abbce2da23dd6a07b7c297` |

Host observations are the wall time of each Playwright invocation, CPU busy fraction from the delta of all cores' OS counters and one-minute load averages at entry and exit. They provide context only.
