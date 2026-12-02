# Phase 656 — Ten-second planner cuts

Giving the planner the exact deadline did not restore progress at 44,900 rows. Changing one scheduling parameter in a test-only arm did allow the same stalled store to save another 774 verification receipts. The next attempt imported and authenticated that head. This experiment stopped on renewed progress. It does not establish that the full plan completes at 44,900 rows.

The real planner used phase 651's two-turn progress saver, generated histories and fake IndexedDB on this machine. The final history replacement never runs in this fixture. Each cut is on a ten-second wall clock, so an attempt that follows a successful save can start with less than ten seconds left. In-flight write turns settle. The fixture recognizes a durable gain after a verified success reply or on the next authenticated import. A receipt is one verification unit and is distinct from a physical database row.

| Rows | Policy | Elapsed | Cuts | Cumulative rows reopened | Highest authenticated saved count | Outcome |
| ---: | --- | ---: | ---: | ---: | ---: | --- |
| 36,864 | Current scheduling | 59.86 s | 5 | 294,912 | 46,528 | complete |
| 44,900 | Current scheduling | 80.22 s | 8 | 363,968 | 48,343 | three cuts without new durable progress |
| 44,900 | Supply the actual deadline | 80.17 s | 8 | 414,656 | 48,739 | three cuts without new durable progress |
| 44,900 | Shorten the next interrupted slice on the stalled store | 120.19 s | 12 | 593,360 | 52,987 | advanced after shorter retry |

## Where the time goes before the first fresh check

The first two rows below both resume from 32,767 saved receipts. The last row is the first shortened attempt at the stall in the paired run. Times in seconds. The residual includes context setup, replay of previously covered work, ordinary verification-path processing and callbacks. The trace does not split those costs further.

| Stored rows | Restored receipts | Raw inventory | Read and authenticate checkpoint | Import authenticated receipts | Opening-stage span | Remaining setup | Total to first fresh work |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 36,864 | 32,767 | 0.117 | 0.642 | 0.020 | 0.930 | 2.500 | 4.208 |
| 44,900 | 32,767 | 0.138 | 0.634 | 0.019 | 1.239 | 3.047 | 5.077 |
| 44,900 | 52,213 | 0.192 | 1.795 | 0.058 | 1.205 | 4.440 | 7.689 |

At matched saved depth the time before fresh work rose from 4.21 to 5.08 seconds. At greater saved depth the ordinary 44,900-row run spent 6.83–7.29 seconds before fresh work on its last four attempts. Copying already authenticated receipts into the verification journal accounted for 45–90 ms of those attempts. Authenticating and reopening the prefix and traversing it again accounted for much more. Two sizes and one run per condition cannot establish a growth law.

## Smallest change demonstrated

The paired arm used ordinary scheduling up to three consecutive cuts without an observed gain at 52,213 receipts. On the same owner and persisted head it changed only the fresh-work target on an interrupted retry, from 2,000 ms to 500 ms. The first shortened attempt reached fresh work after 7.689 seconds, computed 774 fresh receipts and published. Its post-publication readback was cut. The next attempt independently authenticated 52,987 receipts. This distinguishes a durable advance from merely repeating verification or reporting a larger in-memory counter. An earlier ordinary attempt on this head did fresh verification without producing that gain.

A candidate policy would shorten the retry slice after repeated cuts without authenticated progress. A smaller slice makes checkpoints more frequent and leaves the cost of reopening intact. A subsequent planner experiment should run through completion at this depth and measure the extra saves. There is no scheduling change in the product in this phase.

[All attempts and save turns](attempts.json.gz). Use the phase 651 planner command with `PLANNER_VERSION=split-save`, `PLANNER_ROWS=36864` or `44900`, `PLANNER_RESULTS=<file>` and `PLANNER_CUT_PROFILE=observed`, `deadline`, or `short-retry`. The older frozen harness used the diagnostic field `parked`; the current harness reports the separate save-budget cooldown. The cut data above uses independently verified saved counts in either harness.
