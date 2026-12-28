# Phase 939 · Where is the remaining work?

Investigation 10e · [measurement](cost.ts) · patch 0340

Generated one-document fixtures, 12 x characters per field, 64 round-robin additions of ! after a first replacement. Each outline node except the first also has one move. A four-field case warmed each arm. Alternate execution order on each update. Both sides include in-memory position and duplicate checks. The complete reference takes an owned copy of its commands and replays them. The incremental reader updates its admitted graph and indexes. Compare visible state after every addition. Build and read a new disposable Yjs view each time using real done day and card helpers or nested notes and separate parent links.

Local elapsed ms, median / p95 over 64 appends. Reopen is one cache reconstruction from the in-memory checked bundle. Graph rendering and disposable application materialization are separate from admission.

| Consumer | Commands before | Reopen | Full reference | Incremental | Render graph | Build and read Yjs |
|---|---:|---:|---:|---:|---:|---:|
| 16 cards | 208 | 0.78 | 0.775 / 1.589 | 0.021 / 0.038 | 0.100 / 0.117 | 0.104 / 0.178 |
| 16 outline nodes | 223 | 0.82 | 0.793 / 0.961 | 0.022 / 0.041 | 0.104 / 0.131 | 0.067 / 0.125 |
| 64 cards | 832 | 3.04 | 2.790 / 4.332 | 0.050 / 0.090 | 0.447 / 0.590 | 0.281 / 0.630 |
| 64 outline nodes | 895 | 3.24 | 2.880 / 4.621 | 0.046 / 0.072 | 0.481 / 0.557 | 0.179 / 0.245 |

Each clean addition checked one command. Withdrawing the first node after typing checked 17, 19, 14 and 16 names respectively, and matched full replay. These are counts of graph decisions. Receipt lookup still scans the live tail and potentially growing buckets. Rendering traverses the full state. High fanout withdrawal can invalidate most of a document.

One local run of small synthetic fields. No typing, user interaction, cursor positioning, app integration, encrypted network, physical storage, role checks or durability costs in the timings. The ratio is to this full replay oracle with copying. It is not a speedup over the deployed application. These trials give no end-to-end latency or bounded-history guarantee.
