# Phase 613 — Whole local reduction planner at depth

A completion is the real owner returning its single-use removal plan. The clock starts immediately before the first planner call and includes every intermediate authenticated preparation save and retry. Fixture construction, owner initialization and committing the finished removal are outside the clock. Phase 610's parent supplies the old planner; the new arm uses the phase 610 code. Both run with resumable preparation enabled, a separate verifier identity and fresh progress storage per timeline. Each generated account lives in fake IndexedDB. The first store contains 4,096 accepted own positions and 4,096 single-position peer pages. The second contains 5,000 accepted own positions and 1,100 eight-position peer pages.

| Planner | Saved records | Cut interval | Result | Elapsed s | Cuts | All opened rows | Extra opens vs uninterrupted | Fresh verification units at abandoned cuts |
| --- | ---: | ---: | --- | ---: | ---: | ---: | ---: | ---: |
| before | 36,864 | none | completed | 21.78 | 0 | 73,728 | +0 | 0 |
| before | 36,864 | 5 s | unfinished at horizon | 30.05 | 5 | 221,184 | +147,456 | 32,651 |
| before | 36,864 | 10 s | completed | 69.61 | 5 | 291,360 | +217,632 | 15,448 |
| before | 36,864 | 20 s | completed | 90.33 | 4 | 331,776 | +258,048 | 28,198 |
| before | 44,900 | none | completed | 25.60 | 0 | 89,800 | +0 | 0 |
| before | 44,900 | 5 s | unfinished at horizon | 15.05 | 3 | 134,700 | +44,900 | 81,418 |
| before | 44,900 | 10 s | unfinished at horizon | 110.07 | 9 | 528,492 | +438,692 | 29,754 |
| before | 44,900 | 20 s | completed | 113.31 | 5 | 493,900 | +404,100 | 28,246 |
| after | 36,864 | none | completed | 23.35 | 0 | 73,728 | +0 | 0 |
| after | 36,864 | 5 s | unfinished at horizon | 30.06 | 5 | 221,184 | +147,456 | 37,124 |
| after | 36,864 | 10 s | unfinished at horizon | 90.05 | 8 | 386,688 | +312,960 | 32,177 |
| after | 36,864 | 20 s | completed | 91.80 | 4 | 331,776 | +258,048 | 34,476 |
| after | 44,900 | none | completed | 29.16 | 0 | 89,800 | +0 | 0 |
| after | 44,900 | 5 s | unfinished at horizon | 15.05 | 3 | 134,700 | +44,900 | 80,486 |
| after | 44,900 | 10 s | unfinished at horizon | 110.07 | 9 | 515,244 | +425,444 | 43,419 |
| after | 44,900 | 20 s | completed | 116.34 | 5 | 493,900 | +404,100 | 31,564 |

The interruption is delivered at the first production lifetime checkpoint after a deadline. A save already holding its fence completes. Interruption discards the current attempt and the next call reopens the same encrypted data using only acknowledged preparation progress. The observation horizon is three consecutive cuts without another durable gain. “Unfinished” describes that schedule through the horizon. It does not prove the same device could never finish. The uninterrupted planner itself needs two passes on these stores.

Opening progress is published every 32 rows and at the end of the opening stage. An interrupted partial opening can therefore be undercounted by up to 31 rows. Extra opens compare work performed through the horizon; an unfinished timeline can stop before doing as much work as a completed one. Fresh units at abandoned cuts count the last reported fresh verification work in attempts that never saved it. The [per-attempt results](attempts.jsonl) include elapsed time, last stage, opened rows, reused and fresh progress, and cumulative saved receipts. No CPU samples, service requests, production accounts or device latency were collected. One run per condition; the operating system and browser-fixture harness checks could perturb wall-clock timing.

Run each pair with `PLANNER_VERSION=before|after PLANNER_ROWS=36864|44900 PLANNER_RESULTS=/absolute/path/results.jsonl node_modules/.bin/vitest run --config test/account-maintenance-depth/planner.config.ts test/account-maintenance-depth/planner.test.mjs`, substituting one value per variable.
