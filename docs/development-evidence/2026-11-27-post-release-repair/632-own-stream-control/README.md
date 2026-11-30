# Phase 632 — Own-stream typing with warm comparison disabled

Disabling the warm identity comparison left the number of completed positions at 60 seconds unchanged at both depths. The serial fixture received its own signed upload before recording its delivery decision. All 600 keys were accepted in every run and both frontiers advanced by 21 positions. The isolated control still authenticated cold replay and delivery.

| Saved records | Warm comparison | Median added check for 32 originals | Longest key wait | Positions complete at 60 s | Time to complete all 21 |
|---:|---|---:|---:|---:|---:|
| 36,864 | Enabled | 6.8 ms | 28.3 ms | 10 | 121.23 s |
| 36,864 | Disabled | Skipped | 8.6 ms | 10 | 120.34 s |
| 44,900 | Enabled | 6.8 ms | 77.1 ms | 7 | 151.13 s |
| 44,900 | Disabled | Skipped | 43.2 ms | 7 | 151.83 s |

Enabled rows are the retained phase 628 runs. The controls ran sequentially in Chromium with a dedicated Worker and fake IndexedDB. The probe asserted that every measured warm append skipped the comparison (140 and 144 observations), both frontiers agreed, and 600 admissions completed. One run per condition, measured on different occasions, cannot attribute a change in worst-key latency to the comparison. The backlog persists in both disabled runs.

Run `ORDINARY_ROWS=36864 ORDINARY_KEYS=600 ORDINARY_WARM_CONTROL=1 ORDINARY_RESULT=/tmp/control.json node --test test/ordinary-replay/worker-depth.mjs`, then repeat at 44900. [Disabled observations](disabled.jsonl) and [enabled observations](../628-ordinary-worker-measurements/own.jsonl).
