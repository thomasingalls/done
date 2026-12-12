# Phase 774. Where the receiver spends the pickup interval

**Question.** How much of the delay between a service commit and the receiving Worker having the page could a scheduling change address? Separate work in flight from choices made after that commit. Use the runtime through patch 0170. Keep the envelope candidate separate.

## Measurements

For each card, join the original accepted position to the durable receipt and to its exact Worker page timestamp as in the [original arrival experiment](../2026-12-11-peer-arrival/README.md). Clip each measured interval to that card's commit-to-page interval. The service clock resolves to milliseconds, the Worker uses performance.timeOrigin plus performance.now(). Keep the existing 2 ms ordering tolerance and count negative pickup intervals clamped to zero. A page is in hand before it has been verified, persisted and displayed.

* The sender in this decomposition is the **receiving device** doing its own outgoing work. Its step includes status, spool, allocation and preparation, submission, recording the response and another status check. Subdivide using existing operation boundaries and the existing network timer. Intervals include waits, including queueing, until the next boundary.
* The scheduler chooses among eligible due lanes. If both are due it prefers the one that did not just run. Measure the remainder of an already running send separately from whole sends selected after the commit while receiving was due too. Measure how much of the latter followed a previous receive progress turn during the wait, and how much followed the next content signal. Those two subsets overlap. The scheduler has no advance knowledge of a service commit.
* Measure the time in authority refresh and the history check at the start of each receive turn. Discovery is the part of refresh beyond its early returns. The history check can return immediately. Keep earlier self reads, earlier peer fetches and the work after those peer pages arrived separate. The latter splits at durable append if a marked receipt was observed.
* For the matching page, measure preparation through publisher and width selection, the rest until transport, transport including waits, and the return to the caller. A retained page can skip transport. A prior peer request counted as too narrow must have started transport after the commit and its starting position plus the entire primary width must still fall short. This demonstrates that it could not return the position as primary data. It does not say the client knew the service tip when choosing that width.
* Between turns distinguish time before the armed receive deadline, time due and awaiting a turn, an ineligible receiver, no receive deadline, and gaps before observing an alarm. The due interval uses the remaining duration at timer setup. A hint can re-arm the timer. Measure the next content signal **only if seen between the commit and page**, with its denominator. Hints cover the workspace, can coalesce and carry no position. This is not a measurement of delivery time for an individual notification.

After a 30-second pilot, I added a narrower breakdown to the offline summary. For each send selected while both lanes were due, look at the immediately preceding turn. Count it in `bothDueAfterNarrowMs` only if that turn made receive progress and its last page came from a request dispatched after this commit whose planned range fell short of this position. The summary also checks the position against the previously observed tip and the first four positions after that request's cursor. A position within four is a geometric observation. Rotation credit, size bounds and authority can still constrain it. These extra counters do not exist in the pilot. The complete runs reuse the pilot Worker bundle byte for byte.

The exclusive stages in `stageMean` account for the full interval. The other means and counts are separate views of the same time. Fail on missing target pages, out-of-range matches or a mismatch with the original lane overlap timers. Keep counts of cards, distinct uploaded positions and distinct pages per group. Many cards can share one scheduling choice. Show all cards, the slowest 5% by pickup and the slowest 5% by total arrival separately. Percentiles use nearest rank. Do not add them.

## Reproduction

Run from the root of the patched checkout. Restore the same disposable [phase 686 seed](../2026-12-11-peer-arrival/README.md) with LAB_SNAPSHOT. Two writing profiles, local service, fresh copies per run. No fixed probe, solo writer or envelope experiment. Use an unused output name each time. The wrapper resolves build directories and output names relative to the checkout's parent.

```sh
export VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000
export VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=1
export VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1
export VITE_ACCOUNT_LEDGER_PROFILE=1
LAB_PICKUP=1 ./node_modules/.bin/vite build --config test/automatic-history-lab/arrival.config.mjs --outDir ../pickup-live
node test/automatic-history-lab/pickup-controls.mjs
node docs/development-evidence/2026-12-12-receive-scheduling/run-trials.mjs pilotpickup/pickup-live/30/pickup
node docs/development-evidence/2026-12-12-receive-scheduling/run-trials.mjs pickup1/pickup-live/120/pickup pickup2/pickup-live/120/pickup
```

The Vite transform is confined to the lab Worker build and fails on changed anchors. Diagnostic messages stay in disposable profiles. Only aggregate counts, durations and host totals are saved. No production changes, request logs, real accounts, phone or artificial network delay. The additional observations themselves can perturb timing. Do not use a diagnostic bundle for deployment.
