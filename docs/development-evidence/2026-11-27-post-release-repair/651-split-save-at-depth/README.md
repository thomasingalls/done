# Phase 651 — Window holds and progress under ten-second cuts

**All 16 observed progress-save admission holds and their injected keys stayed below 100 ms.** With ten-second cuts the 36,864-row planner finished. The 44,900-row planner reached the established no-progress horizon. The separate final history replacement still holds input for seconds.

| Starting records | Previous whole-save holds | Longest reservation / publication | Key at reserve / publish entry / successful transaction / readback | Regular typing, longest key | Final replacement holds |
| ---: | --- | --- | --- | --- | --- |
| 36,864 | 2,573 ms | 83.7 / 19.3 ms | 85.5 / 8.8 / 10.3 / 1.7 ms | 11.4 ms (1,200 keys) | 1,397.9 ms |
| 44,900 | 2,596–4,141 ms | 85.2 / 58.4 ms | 85.1 / 10.3 / 4.1 / 1.8 ms | 8.5 ms (1,200 keys) | 1,480.2 and 2,031.1 ms |

Each depth had one early publication interruption with a key present. The encrypted publication was subsequently retried. Both quiet reserve/publish/readback controls reached complete reduction. With ordinary typing, the 36,864-row attempt yielded during opening and took no save fence within the observation window. The 44,900-row regular run reached two verified saves and complete reduction. No regular typing key landed in its final exchange. The 36,864-row successful-publication control stopped after the key was accepted and the fence released. Its 25 chunks held 6,444,379 delta bytes, matching the measured old 36,864-row save.

The initial split experiment at both depths released the key quickly but failed to verify a save within its observation window. Allowing a quiet interval alone did not ensure the queued key had flushed. The implemented owner also waits outside admission for ordinary durability with a bounded wait. The proof of progress above is independent of key latency. These are observations on this desktop, with one generated store per run. Native storage latency on a phone has not been measured here.

## Methods

All browser runs use a fresh generated Account in regular-speed Chromium, native IndexedDB, the composed Window/Worker editor and opt-in automatic reduction. The timer starts when the save reaches the admission head, before journal drain, and ends on the Window's release acknowledgement. Key latency runs from scheduled input to accepted edit. Neither metric measures paint. These local profiles had no remote traffic. They pin generated verifier identities. In an actual upgrade the normal build derives its identity from the source closure and existing build-specific progress can restart; the underlying writing and storage format are unchanged.

The regular arm types one key every 100 ms for 60 seconds, waits 15 seconds, then repeats. The quiet controls use the actual History retry and the ordinary scheduler on a generated device. One injects keys at reserve, publish entry and background readback. Another control sends a key when the Worker's strict head transaction has queued its put and checks the input handler ran inside a successful publication. The controls inject no sleep into the transaction. A key during readback can interrupt the reader after publication. The next attempt must independently authenticate the head before it can reuse receipts.

[Every recorded fence and key wait](windows.json) and [raw Window/Worker traces](runs.json.gz) are supplied. The source for derived hold and key times is [summarize-split-saves.py](../../../../test/account-maintenance-depth/summarize-split-saves.py). To repeat, pass `REDUCTION_DEPTH=36864` or `44900`, `REDUCTION_OUTPUT=<file>`, and `REDUCTION_COLLISION=commit-key` to `node --test test/account-maintenance-depth/browser-holds.node.mjs`. Set `REDUCTION_TARGET_SAVE=1` for a quiet control. Use `REDUCTION_COLLISION=turns` for the reserve/publish/readback collision. For interpreting runs, verify the effect actually occurred and the boundary key landed within it.

## Planner interruption

The cut fixture runs the real storage owner's planner on generated histories in fake IndexedDB. It checks wall-clock deadlines every ten seconds and interrupts preparation, sealing and readback. A write turn already in progress settles. Completion means the owner returned a single-use removal plan. In the Chromium runs the separate final exchange can also complete.

In the first cut run a 44,900-row attempt imported 49,603 independently authenticated receipts after its caller had reported only 46,111 saved. A committed save whose readback is interrupted can produce exactly that difference. Counting only success replies incorrectly called the run stalled. The corrected fixture counts progress on either a successful readback or the next attempt's authenticated import. The horizon remains three consecutive cuts without observed durable gain. [First accounting](split-planner.json). [Corrected accounting](confirmed-planner.json).

To repeat the cut check, set `PLANNER_ROWS`, `PLANNER_VERSION=split-save` and `PLANNER_RESULTS=<file>`, then run `vitest run --config test/account-maintenance-depth/planner.config.ts test/account-maintenance-depth/planner.test.mjs`.


| Records | Ten-second cut result | Planner elapsed | Cuts | Sum of rows opened across attempts | Highest verified saved count observed |
| ---: | --- | ---: | ---: | ---: | ---: |
| 36,864 | Complete | 48.98 s | 4 | 251,712 | 47,404 |
| 44,900 | Unfinished at horizon | 90.17 s | 9 | 466,052 | 49,468 |

At 44,900 the three final cuts interrupted inspection outside the fence after another 3,374, 3,420 and 3,222 fresh verification units in those attempts. No new reservation was made in those last three attempts. The next bounded investigation is how much time remains to authenticate and publish the next slice after reopening and importing 49,468 receipts. Phase 622 also reached the no-progress horizon at this depth and interval. Ordinary completion at the same depth and the independent final replacement do not establish completion under repeated cuts.
