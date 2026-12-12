# Phase 787 — What are the additional receive groups doing?

The starting tree is 0187, `7c35266b66aefd1a40b18e844f4e3c667bc6c986`. Compare its runtime with 0183, immediately before the narrower send selections and verified predecessor. Both contain the same wider peer read. The separate phase 770 envelope candidate stays out. This is diagnostic work only.

## Retained observations

These are means from the four pairs in [phase 785](../2026-12-12-send-selection/785-writing.md). Name the **receiver**, so the B → A row supplies A's figures. Groups count primary transport starts. Cached adds quiet probes and range tails consumed without starting another group. Marker pages are distinct fetched pages carrying the measured synthetic cards. The final column is fresh plus cached minus marker pages. It cannot certify an empty response.

| Receiver | Runtime | Groups | Self | Fresh peer | Cached | Incoming uploads | Marker pages | Other peer selections |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A | 0183 | 279.50 | 60.50 | 219.00 | 15.25 | 217.75 | 175.00 | 59.25 |
| A | 0187 | 352.25 | 86.50 | 265.75 | 18.25 | 217.75 | 195.50 | 88.50 |
| B | 0183 | 411.50 | 134.50 | 277.00 | 31.25 | 175.00 | 171.75 | 136.50 |
| B | 0187 | 434.75 | 143.25 | 291.50 | 36.75 | 185.25 | 183.00 | 145.25 |

A made 72.75 more starts with the same incoming upload count. Self adds 26 and fresh peer adds 46.75. More pages carried work, and the counts left over closely track self selections. B also made more starts, with extra uploads from A. None of these counts identifies lost-reply recovery or actual fetch calls.

## Hypothesis and measurement boundary

The [selector](../../../src/crdt/receiveSelection.ts) can skip a recent verified self check after progress or with a known peer backlog. An empty peer result clears the productive flag and rotates the cursor to the next publisher. After a peer runs dry, the [sweep](../../../src/crdt/accountSyncDriver.ts) counts idle steps against the number of eligible publishers, yielding when a sender is due. With two writers, expect an empty peer read and an empty self check to be closely paired. A self read may also carry a speculative peer probe.

Test whether faster sends let the owner reach the end of the stream more often. Count outcomes at the existing completion checks, separate cache sources, and distinguish unresolved submissions from first, expired and fresh nonpending self selections using the selector's actual clock sample. Match self turns to the preceding peer result, allowing a send to intervene. Count individual and batch fetch attempts at the client dispatch boundary and probe slots planned, returned and later used separately. A batched extra publisher is neither a separate HTTP call nor verified progress at collection. Don't infer service charges from client observations.

Use the same generated phase 686 profiles, local service, 400 ms cadence per writer and two-minute writing window as 785. First run a short instrumentation pilot, then compare both directions in both orders. Keep the existing observation and ordering assertions. Exclude any incomplete run and record why. No real accounts, service logging, CPU slowdown or added link delay. A successful workload without a lost reply cannot justify removing reconciliation. Any later change must preserve pending submissions, signed evidence, authority changes, fairness, idle repair and failure backoff.
