# Phase 665 — Planner completion across fixed wall-clock cuts

At 44,900 saved records the real Account owner returned its single-use removal plan in **148.61 seconds** with a cut every ten seconds. It absorbed 14 interruptions. The shortest completing interval observed on the one-second grid from 1 through 10 seconds was **9 seconds**. Each interval was tried once in the final grid. These are desktop observations under a specified horizon. A different history, machine or alignment of a save with a clock tick can move the boundary.

## Whole planner

| Planner | Saved records | Cut interval | Result | Elapsed s | Cuts | All opened rows | Extra opens vs uninterrupted | Fresh verification units at abandoned cuts |
| --- | ---: | ---: | --- | ---: | ---: | ---: | ---: | ---: |
| repaired | 36,864 | none | complete | 18.37 | 0 | 73,728 | +0 | 0 |
| repaired | 36,864 | 5 s | unfinished at horizon | 45.03 | 9 | 331,776 | +258,048 | 18,440 |
| repaired | 36,864 | 10 s | complete | 136.85 | 13 | 956,928 | +883,200 | 6,191 |
| repaired | 36,864 | 20 s | complete | 36.48 | 1 | 147,456 | +73,728 | 3,959 |
| repaired | 44,900 | none | complete | 22.17 | 0 | 89,800 | +0 | 0 |
| repaired | 44,900 | 5 s | unfinished at horizon | 40.34 | 8 | 359,200 | +269,400 | 21,099 |
| repaired | 44,900 | 10 s | complete | 148.61 | 14 | 1,077,020 | +987,220 | 5,475 |
| repaired | 44,900 | 20 s | complete | 38.14 | 1 | 179,600 | +89,800 | 5,268 |

The [phase 613 historical table](../613-whole-planner-interruptions/README.md) records the planners before and immediately after phase 610. [Phase 622](../622-resumable-identity-coverage/README.md) restored ten-second completion at 36,864. On the [last measured scheduling baseline](../656-planner-cut-attribution/README.md), 44,900 rows stopped after eight cuts at 80.22 seconds and 48,343 authenticated receipts. Phase 663 groups evidence, so the absolute receipt counts differ between designs.

At 36,864 rows, ten-second cuts took 136.85 s in this run and 59.86 s in phase 656. Short retry slices leave room for persistence but can require more saves and full opens. The schedules and fixtures follow the earlier protocol; these were different sessions with uncontrolled machine load, so the timings do not isolate the cost of the budget change. Fixed deadline alignment also matters because a successful save can leave too little time for the next task on the same tick.

At 44,900 rows the final nine-second run completed in 125.94 s. The preliminary nine-second run stopped at the horizon after 90.14 s. The final eight-second run stopped after 216.43 s. A successful nine-second run does not establish reliable completion on every nine-second schedule.

The packaged verifier identity includes the changed implementation. After upgrading, unfinished preparation from the old verifier is rechecked under the new identity. The recorded thresholds apply to cuts within one build.

## Shortest tested interval at 44,900 rows

| Interval, s | Result | Elapsed s | Cuts | Highest durable receipt count observed |
| ---: | --- | ---: | ---: | ---: |
| 1 | unfinished at horizon | 3.03 | 3 | 0 |
| 2 | unfinished at horizon | 6.04 | 3 | 0 |
| 3 | unfinished at horizon | 9.05 | 3 | 0 |
| 4 | unfinished at horizon | 12.07 | 3 | 0 |
| 5 | unfinished at horizon | 40.34 | 8 | 3,951 |
| 6 | unfinished at horizon | 120.46 | 20 | 19,197 |
| 7 | unfinished at horizon | 140.06 | 20 | 22,305 |
| 8 | unfinished at horizon | 216.43 | 27 | 23,207 |
| 9 | complete | 125.94 | 13 | 23,464 |
| 10 | complete | 148.61 | 14 | 23,639 |

## Procedure and interpretation

Use the phase 613 generated Account owners with fake IndexedDB and real verification. At 36,864 rows the fixture has 4,096 accepted own positions and 4,096 single-position peer pages. At 44,900 it has 5,000 own positions and 1,100 eight-position peer pages. Each timeline starts with a fresh owner and an empty auxiliary progress database. During a timeline each new task reopens its inventory, authenticates saved progress and checks current authority. The owner remains unlocked across cuts. An actual process restart on every tick, phone latency and the final irreversible exchange are outside this measurement. Automatic service history was off.

Elapsed time includes every planner call and intermediate save and readback. Clock ticks are relative to the start of the entire schedule. Each attempt can therefore start partway through a period. The current write turn settles. A complete run returns a plan which the fixture disposes. Three consecutive cuts without further independently confirmed progress end a run as unfinished. A reservation alone earns no progress. If a publication loses its reply, a later authenticated import can establish that the delta was saved.

Opened rows are the sum of last-reported opening counts across attempts. An interrupted group can perform unreported work between samples. Extra opens use the completed uninterrupted run at the same depth. The last column sums the fresh verification units reported in interrupted attempts. A lost publication reply can make some of those units durable. The final column therefore gives an upper bound on reported fresh work discarded with those attempts.

The [archive of attempts and individual save turns](attempts.jsonl.gz) includes the preliminary deep run (139.52 s at ten seconds). The preliminary process lacked the last tightening of input capture, a lifetime recheck on an exact match and a progress-reporting adjustment. Its timing overlapped short focused checks. The final depth runs were run sequentially. Ordinary machine load was uncontrolled.

Reproduce with `PLANNER_VERSION=cut-repair`, `PLANNER_ROWS=44900` or `36864`, `PLANNER_INTERVALS=0,5,10,20` and `PLANNER_RESULTS=/absolute/path/results.jsonl`, using `node_modules/.bin/vitest run --config test/account-maintenance-depth/planner.config.ts test/account-maintenance-depth/planner.test.mjs`. Set `PLANNER_INTERVALS` to an individual interval to run it in a fresh process. The ten-second assertion requires a returned plan at either depth.
