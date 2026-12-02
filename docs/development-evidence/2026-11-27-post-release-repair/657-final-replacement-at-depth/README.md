# Phase 657 — Final replacement in native Chromium

| Records | Result | Whole hold | Boundary key | Reservation transaction | Replacement transaction | Final census finished |
| ---: | --- | ---: | ---: | ---: | ---: | --- |
| 36,864 | installed | 1036.2 | 531.0 | 245.9 | 488.4 | yes |
| 36,864 | aborted | 456.7 | 236.7 | 202.3 | — | no |
| 44,900 | installed | 959.8 | 487.0 | 241.1 | 506.5 | yes |
| 44,900 | aborted | 601.8 | 336.1 | 243.0 | — | no |

Milliseconds in generated local Chromium profiles. Each row comes from a separate run. The aborted arm submits a real edit during the replacement census. The installed arm submits it after the last cancellation check. The hold begins before the page journal drain and includes Window release; key wait is dispatch deadline through accepted writing. [Raw traces](runs.json.gz).

The earlier phase 651 runs reported holds as long as 2,031 ms. The two repeat baselines for this investigation came in lower, at 1,303–1,462 ms. The comparisons below use those repeat baselines.

## Successful replacement, by operation

| Records | Reservation, total | Seal | Replacement census | Exact compare | Prove complete set and enqueue writes | After erasure callback to settlement | Replacement, total | Full physical readback, authenticated reload and replay | Owner cleanup |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 36,864 | 245.9 | 0.7 | 196.8 | 35.1 | 6.9 | 241.6 | 488.4 | 224.5 | 16.5 |
| 44,900 | 241.1 | 0.6 | 167.8 | 37.7 | 8.5 | 255.8 | 506.5 | 137.6 | 19.9 |

All times are milliseconds. Census, compare, write and settlement columns lie inside the replacement total. The settlement interval includes IndexedDB and scheduling until the Worker resumes. For the cancelled runs the transaction rejects, so it has no successful exchange-end metric. The Window measures release and key acceptance on both paths.

## What remains open

Every measured hold and boundary key exceeded 100 ms. The two successful holds were 1036.2 and 959.8 ms, compared with 1302.7 and 1452.8 ms in the original matched control. At equal depths the cancelled holds were 456.7 and 601.8 ms. In both, the Worker aborted outstanding reads before completing the replacement census. Confirmed rollback and discarding the prepared evidence still took time before the old era reopened for input. These single observations per condition describe this desktop Chromium run. They do not establish a latency distribution or a phone bound.

On the cancelled path, the interval from the Window key handler to the start of Worker cleanup was 122.5 ms at 36,864 rows and 206.7 ms at 44,900. Erasing adapter and owner evidence accounted for another 92.9 and 46.0 ms. After Worker cleanup ended, key acceptance took 20.1 and 83.1 ms respectively. The first interval includes cross-context delivery and settling the aborted transaction; the trace does not isolate native I/O within it.

The exact reservation and replacement transactions each independently exceed the entire budget in the installed runs. Another comparison-helper change would leave those costs. The next design decision is whether to authorize a small authenticated logical switch followed by physical deletion in bounded turns. The [existing proposal](../../../account-local-retention-switch-design.md) needs its four recorded review gaps resolved, including how to distinguish completed deletion from repairable loss and when semantic readback permits a new key. The current patch keeps the entire existing deletion and publication contract.

Repeat the phase 652 browser command once with `REDUCTION_COLLISION=replacement-census` and once with `REDUCTION_COLLISION=exchange`, using `REDUCTION_TARGET_SAVE=1` at each depth. The fixture checks the real journalled key, expected installation or deferral and its measured boundary. The independent ten-second planner study is [phase 656](../656-planner-cut-attribution/README.md).

## Focused regression results

All 123 tests across the nine selected storage, scheduler, input-cut, comparison and shared-proof files passed on the final tree. In the additional command-coordination file, 57 of 59 passed. Two source-text assertions in `historyCommandSteps.test.ts` (phases 575 and 578) still expect earlier spellings of the owner wiring. Rerunning those exact two on the phase 651 source produced the same failures at lines 1110 and 2195. The fixture and its two inspected product files are byte-identical across this series. The app typecheck and targeted lint also passed. All nine replacement removal controls failed their intended assertions when the corresponding condition was removed. The native fixtures used generated desktop accounts only.
