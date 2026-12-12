# Phase 760. Where a card waits on its way to the other device

## Finding

In the [six-minute run](long.json) all 1,796 cards reached the other device. The long tail is mainly before the peer has a page to verify. Submission transport, receipt storage and display account for less than a second together on average among the slowest cards. An upload also waits seconds on the originating device before submission.

| Direction | Cards / distinct uploads carrying them | Peer p95 first → last 30 s | Worst 30 s p95 (window start) | Missing at stop → after 4.46 s drain |
| --- | ---: | ---: | ---: | ---: |
| A → B | 898 / 247 | 2,747 → 6,252 ms | 17,578 ms (270 s) | 12 → 0 |
| B → A | 898 / 310 | 2,915 → 10,952 ms | 12,904 ms (180 s) | 12 → 0 |

All durations below are ms. Each mean uses the 45 slowest cards in that direction.

| Direction / statistic | Enter → submit | Submit → committed | Committed → peer has page | Page → durable | Durable → DOM | Total |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| A → B p95 | 3,456 | 28 | 4,790 | 164 | 294 | 8,206 |
| B → A p95 | 3,253 | 32 | 6,639 | 160 | 307 | 9,754 |
| A → B slow mean | 3,212 | 18 | 9,877 | 95 | 235 | 13,436 |
| B → A slow mean | 3,309 | 152 | 7,268 | 135 | 272 | 11,135 |

On the slow cohort, B spent 6,300 of those 9,877 ms in its own send turns, and 3,558 ms in receive turns. A spent 4,553 of 7,268 ms in its own sends, 2,697 in receives. A's median productive send grew from 580 to 1,503 ms and B's from 365 to 1,285 ms between the first and last 30 seconds. Latency fluctuates considerably within the run. The [30-second pilot](pilot.json) matched all 150 markers before this run.

For the longest commit-to-page interval (15,322 ms), the peer was inside a send when the service accepted the position. It completed an earlier receive pass, alternated more sends with processing three preceding positions, then yielded an idle read to another due send before picking up the delayed position with three successors. An idle check yields when a send is due and the current sweep has another publisher to check (createReceiveSweep). A productive pass already ends the turn. No change to fairness, batching, backoff or reading past the authenticated observed tip was made for this measurement.

The next comparison should isolate costs inside productive sends. A faster display alone could not remove those waits. This workload does not establish how much latency one active writer and a silent peer experience.

## Method

The starting application tree is 077e97b5fcd444ed65c8883b1000efadb84d3185, after the eleven automatic history follow-ups. This is a local diagnostic build. The [phase 755 published-build result](../2026-12-03-history-followups/755-steady-writing.md) is a separate observation.

Two independent headless Chromium profiles use disposable copies of the saved phase 686 account on one Mac. Each submits a generated card every 400 ms, with a different marker per card. A starts with 1,000 accepted positions and B with 101. The first snapshot is admitted and the second is 12 positions from becoming due. Both devices are foreground writers. Operation on one machine includes contention between both clients and their local service. There is no artificial network delay, artificial CPU slowdown or phone in these runs.

* Enter is the trusted keydown in the compose field. Submit is the first handoff of the prepared wire by the sending Worker, just before transport. The time before it includes the publication window, storage and waiting behind other sync work.
* The disposable service reports the original or joined role, position and millisecond clock immediately after the SQLite commit of a new acceptance. Retransmitted receipts do not count as new commits. The hook is installed only in the lab child. No service request logging.
* The receiving Worker marks when its serialized receive pass has a page in hand. This can include retrieving a previously read tail. It is not necessarily a network boundary. A second timestamp immediately follows resolution of appendInbound, before status reread and promotion. The test extracts only the synthetic markers from the verified updates at this point. It associates each with the authenticated position, including grouped receipts and multiple cards per position.
* Display is the first observed non-pending card surface in the peer's active day. It measures DOM availability, not first paint. Node and browsers share the host clock. Allow 2 ms for clock rounding. The aggregate rejects missing or duplicate matches and out-of-order boundaries. The disposable fixture has exactly one publisher of each kind.
* Scheduler overlaps measure how much of each interval was spent inside a send or receive turn, including that turn's awaits. They do not measure CPU time or prove that removing the entire overlap is possible. Time before the first observed start is unassigned. Idle timers are outside both. Percentiles use nearest rank. Individual p95 values do not add. Slow means use the same slowest 5% of cards by total delay in each direction and window.

## Reproduction

Use the phase 686 saved fixture and the [steady writing test](../../../test/automatic-history-lab/steady-writing.spec.mjs). No hand-entered credentials. Build outside the repository. Never deploy a diagnostic build.

```sh
export VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000
export VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=1
export VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1
export LAB_SNAPSHOT="$PWD/.dev/lab-fixtures/phase686-near-due"
export LAB_ARRIVAL=1 LAB_STEADY_SECONDS=360
dir=$(mktemp -d)
export LAB_BUILD="$dir/client" LAB_OUT="$dir/result.json"
node_modules/.bin/vite build --config test/automatic-history-lab/arrival.config.mjs --outDir "$LAB_BUILD"
node_modules/.bin/playwright test --config test/automatic-history-lab/steady.config.mjs
node docs/development-evidence/2026-12-11-peer-arrival/check-arrival.mjs
```

[Arithmetic controls](check-arrival.mjs) cover a shared envelope, concurrent turns, a missing acceptance, missing submit, missing or repeated card, and receipt after display. The first timing builds collected in scratch and aggregated after the run. The retained harness aggregates in memory, drops an unused edit timestamp and saves only summaries. Set VITE_ACCOUNT_LEDGER_PROFILE=1 before building to include existing Worker timers. Those timers nest, include storage queue waits and may capture other activity on the Worker. Only turns returning progress contribute to the turn cost summary.
