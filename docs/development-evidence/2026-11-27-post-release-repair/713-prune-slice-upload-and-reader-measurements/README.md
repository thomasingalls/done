# Phase 713. Uploads and returning readers during committed prune slices

At 35,000 positions the first warm upload after an owned slice took 6 ms. The same case took 16.91 s in phase 709. The saved census counts directly show which work disappeared.

| Scenario | Phase 709 upload | Phase 712 upload | Old rows examined per attempt, phase 709 | Rows examined per attempt, phase 712 | Guard retries, before / after |
| --- | ---: | ---: | --- | --- | --- |
| no-prune | 5 ms | 4 ms | [1] | [1] | 0 / 0 |
| one-slice | 16914 ms | 6 ms | [35002] | [0] | 0 / 0 |
| continuing-slices | 77226 ms | 7 ms | [35002, 35002, 35002] | [0] | 2 / 0 |

Each arm used a fresh native service owner, a generated SQLite ledger, real signed submits and the existing phase 709 instrumentation. Cold uploads took 16.72–16.96 s. The following warm uploads took 6–7 ms. In the continuing-slices arm the repaired upload finished before the next request, which started after the scheduled one-second pause. Phase 712 separately forced a real upload across a commit. Its guard rejected the old capture and its fresh verification succeeded. Neither comparison times a human keystroke. No browser, simulated network delay or production writing was involved. Each depth condition ran once. Some short functional checks shared the host with the benchmark.

The two-publisher control creates two independently admitted snapshots, then appends to both the original and joined-device streams between preparing the prune and starting its transaction. The first prune attempt committed; a further upload on each stream was accepted. Both ledgers retained exactly three signed retirement receipts and five accepted envelopes, including both crossing uploads.

### Returning devices at depth

The same generated 35,000-position SQLite store was cloned for each arm. The returning reader used the previous service core on a separate connection and the prior signed-page verifier. At every committed prefix it checked the latest admitted snapshot hash, unavailability of the retired position and availability of the next retained decision. In the traffic arms, a real signed card submit was scheduled 50 ms after the preceding one finished. The driver allowed the current upload to finish and reserved the returning reader a stable turn. Uploads and prune work could overlap during each prune call. Reader time and total time include these diagnostic intervals. Card times measure service submission from the scheduled arrival, excluding those reserved intervals.

| Route | Generated traffic | Confirmed prefixes read | Longest successful prune request | Time through final reader | Cards accepted | Longest card wait |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Atomic | No | 1 | 18.20 s | 25.01 s | 0 | — |
| Committed slices | No | 18 | 6.84 s | 152.74 s | 0 | — |
| Atomic | Yes | 1 | 22.77 s | 53.25 s | 1 | 46.51 s |
| Committed slices | Yes | 18 | 7.47 s | 184.60 s | 323 | 20.95 s |

The first competing upload on the sliced service was cold and took 20.95 s. Of the 322 later cards, 17 waited at least one second; the longest took 1.62 s. The warm handoff removes repeated full upload verification after a commit. These measurements still leave contention while a slice is executing. They measure service response latency. They do not measure held editor input. The largest sliced request with traffic stayed inside the client's 10-second wait. Every signed request in the four deep arms completed on its first try.

On the small concurrent test, a single service core serving the ordinary reader required zero read retries across four slice prefixes. A separate older core needed three retries on another 149-position run. Those checks distinguish compatibility of the persistent state from a competing service owner's ability to finish an unchanged read. The deep run measures the former. It cannot promise a quiet read turn in a two-service deployment.

With the pending-only automatic scheduler, a 149-position account retired all 148 eligible positions. The final slice committed at 13.41 s. With that reply deliberately dropped, the device signed a fresh request and confirmed completion at 73.53 s. The fixture counted five signed prune requests, zero overlap, zero service hints, no outstanding saved attempt and no further command during its 2.5 s observation. It explicitly constructs the enabled scheduler; it does not identify a production image.

Use the phase 712 overlay. For the deep upload run set `PRUNE_LAB_ROWS=35000` and `PRUNE_LAB_OUTPUT`, then run `node --test test/account-history/measure-upload.mjs`. For the matrix also set `PRUNE_LAB_REFERENCE` and `PRUNE_LAB_STABLE_READER_TURN=1`, then run `node --test test/account-history/prune-step-lab.mjs`. Use `PRUNE_LAB_SHARED_READER=1 PRUNE_LAB_RETRY_BUSY_READER=1` with the small faults recipe to exercise one service owner. The reconstructed overlay passed all 19 handoff and publisher-tip tests and reproduced the 25 pinned comparisons. For the automatic scheduler repeat the phase 707 command. The source of all these results is a disposable local service.

[Upload measurements](uploads-35000.json) · [Deep returning-reader matrix](returning-35000.json) · [Shared-service reader](shared-reader-149.json) · [Automatic confirmation](automatic-scheduler-149.json).
