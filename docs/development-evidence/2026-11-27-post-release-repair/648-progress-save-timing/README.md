# Phase 648 — Where the pre-split progress save holds input

Three generated saves on the phase 647 code, measured in local Chromium with native IndexedDB. Milliseconds include the drain at the actual admission head. No service login or CPU throttle. The first 36,864-row typing run ended without a save after preparation was interrupted. The 36,864-row control requested a History retry in a quiet workspace. The 44,900-row run used the phase 647 typing schedule. Each measured save received an extra boundary key. This is attribution on this machine, without a device-class or worst-case timing claim.

| Starting rows | Delta bytes / chunks | Drain | Enter | Capture and match / new prefix | Authenticate delta | Reserve | Seal | Open auxiliary / transaction | Full readback | Release | Whole hold / key |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 36,864 | 6,444,379 / 25 | 15.6 | 5.7 | 322.3 / 257.6 | 675.6 | 80.1 | 9.0 | 1.7 / 9.0 | 1,131.4 | 65.0 | 2,573.0 / 2,564.3 |
| 44,900 | 4,321,494 / 17 | 19.1 | 23.8 | 538.8 / 192.4 | 461.7 | 117.4 | 12.8 | 41.8 / 6.5 | 1,151.2 | 30.1 | 2,595.6 / 2,577.6 |
| 44,900 | 28,802,783 / 110 | 48.5 | 28.0 | 546.8 / 191.7 | 961.1 | 5.0 | 51.3 | 1.0 / 37.1 | 2,211.5 | 58.8 | 4,140.8 / 4,093.6 |

“Enter” spans Window fence delivery through native readiness to the start of source capture. “Release” includes native cleanup and the mirror acknowledgement. Each is a wall-clock interval. Reservation includes fresh authority, authenticated allocator comparison and strict transaction completion. The fresh-prefix capture and post-commit authenticated readback are the clear candidates to move. Even the smaller durable writes require a direct measurement on the split path.

The [raw traces](runs.json.gz) contain the three runs keyed by name. [Derived numbers](timing.json) come from `test/account-maintenance-depth/summarize-saves.py`. Run the browser fixture with `REDUCTION_DEPTH`, `REDUCTION_OUTPUT`, and `REDUCTION_COLLISION=1`. For the quiet control also set `REDUCTION_TARGET_SAVE=1` and `REDUCTION_FOLLOW_MS=90000`. All instrumentation is added only to the generated test build.
