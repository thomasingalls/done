# Phase 773. Repeating the envelope comparison

**The earlier direction of the B → A p95 difference did not repeat.** The candidate was slower in three pairs in phase 771 (+78, +175, +258, −399 ms) and faster in three here (−216, +65, −15, −314 ms). Mean run p95 moved from 3,118 to 2,998 ms here, compared with a 28 ms increase previously. In both sets the sign changed within a run order. A → B p95 varied by −438 to +436 ms in this repeat. There is no dependable direction for the tail from these small sets. Host busy ranged from 78.56% to 86.57% during the repeats, including the test itself.

Envelope preparation was faster for both senders in every repeat pair. The whole local send step improved for A in every pair and for B in two. All 4,800 cards in the eight completed runs arrived. Keep the candidate separate and measure the receiving scheduler on the control. The long waits are present with either build.

## Candidate minus control

Each pair uses a fresh copy of the same starting state in each arm. Values in ms. The letter identifies the sender. A positive value means the candidate was slower. Mean differences weight each run equally. Each p95 comes from a single direction in a single run.

| Measure | Sender | Pair 1 | Pair 2 | Pair 3 | Pair 4 | Mean difference |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Envelope | A | -31 | -28 | -53 | -33 | -36.2 |
| Envelope | B | -6 | -6 | -20 | -11 | -10.8 |
| Local send | A | -34 | -21 | -74 | -20 | -37.2 |
| Local send | B | +3 | +11 | -24 | -9 | -4.8 |
| Arrival median | A | +15 | -6 | -126 | -12 | -32.2 |
| Arrival median | B | -153 | +19 | -391 | -134 | -164.8 |
| Arrival p95 | A | -26 | +98 | -438 | +436 | +17.5 |
| Arrival p95 | B | -216 | +65 | -15 | -314 | -120.0 |
| Pickup p95 | A | +21 | +80 | -441 | +124 | -54.0 |
| Pickup p95 | B | -209 | +85 | -177 | -269 | -142.5 |

## Build identity

The original diagnostic directories were reused directly. SHA-256 of the account owner entry script in each directory, for identification only.

* Control `accountOwner.worker-ctHl36qb.js` — `4481f1c609ffce6d76971057effe17d345cc7bce6f2f25c134193d8baf4051be`
* Candidate `accountOwner.worker-Chsvh_1y.js` — `db57d230901b5b0847878f725f622d5e1cd9d02fa2501cd4ae969c6e83f1e19a`

## Runs in order

**One additional attempt failed.** After pair 3 the first control attempt for pair 4 stopped in the post-run join with `Missing or out-of-order arrival observation` at arrival-summary.mjs:88. That check follows the durable-marker lookup. It checks submit, commit, page, durable and visibility ordering. The original reporter kept no offending timestamps or result file. The reason is unresolved. The wrapper stopped before running its candidate. I added relative milliseconds to the assertion message after the workload, left the predicate and 2 ms tolerance intact, then repeated the entire pair. No failed run contributes a timing or card count to these eight results.

Two minutes with one card per device every 400 ms. A starts with 1,000 uploaded positions and B with 101. Two independent desktop Chromium profiles share this host with the loopback service. Automatic history is on. No network delay or CPU slowdown was added. The same saved phase 686 fixture, built clients, service and run order as [phase 771](../2026-12-12-envelope-preparation/771-writing.md). The wrapper recorded total host activity around each successful run. Keep the two sets separate.

Env and local are means per successful send turn. Local subtracts rounded send network time from rounded send step time. Arrival runs from trusted Enter to first observed saved card in the peer DOM. Pickup runs from service acceptance to the Worker having the page. Durations in ms.

| Run | Host busy | A cards | A env | A local | A → B median | A → B p95 | A → B pickup p95 | B cards | B env | B local | B → A median | B → A p95 | B → A pickup p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [Control 1](repa1.json) | [84.9%](repa1-host.json) | 300 | 252 | 565 | 1195 | 2212 | 890 | 300 | 171 | 376 | 2000 | 3229 | 2446 |
| [Candidate 1](repb1.json) | [86.6%](repb1-host.json) | 300 | 221 | 531 | 1210 | 2186 | 911 | 300 | 165 | 379 | 1847 | 3013 | 2237 |
| [Candidate 2](repb2.json) | [83.5%](repb2-host.json) | 300 | 211 | 515 | 1118 | 2014 | 896 | 300 | 163 | 376 | 1822 | 3042 | 2197 |
| [Control 2](repa2.json) | [78.6%](repa2-host.json) | 300 | 239 | 536 | 1124 | 1916 | 816 | 300 | 169 | 365 | 1803 | 2977 | 2112 |
| [Candidate 3](repb3.json) | [79.6%](repb3-host.json) | 300 | 198 | 492 | 1077 | 2038 | 796 | 300 | 154 | 359 | 1484 | 3178 | 2102 |
| [Control 3](repa3.json) | [84.7%](repa3-host.json) | 300 | 251 | 566 | 1203 | 2476 | 1237 | 300 | 174 | 383 | 1875 | 3193 | 2279 |
| [Control 4](repa4.json) | [79.3%](repa4-host.json) | 300 | 235 | 522 | 1143 | 2057 | 813 | 300 | 165 | 363 | 1778 | 3073 | 2216 |
| [Candidate 4](repb4.json) | [81.6%](repb4-host.json) | 300 | 202 | 502 | 1131 | 2493 | 937 | 300 | 154 | 354 | 1644 | 2759 | 1947 |

## Slow B → A arrivals

Means for each run's slowest 5% by total arrival. The last three columns partition pickup. Remainder subtracts rounded measurements and can be off by a millisecond.

| Run | Cards | Arrival | To submit | To commit | Pickup | To durable | To DOM | A sending | A receiving | Remainder |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | 15 | 3445 | 796 | 11 | 2463 | 68 | 108 | 1880 | 580 | 3 |
| Candidate 1 | 15 | 3368 | 730 | 17 | 2460 | 56 | 105 | 1905 | 551 | 4 |
| Candidate 2 | 15 | 3344 | 676 | 19 | 2493 | 58 | 98 | 1903 | 587 | 3 |
| Control 2 | 15 | 3315 | 793 | 13 | 2358 | 49 | 102 | 1864 | 490 | 4 |
| Candidate 3 | 15 | 3703 | 714 | 19 | 2771 | 66 | 134 | 1892 | 876 | 3 |
| Control 3 | 15 | 3884 | 943 | 80 | 2679 | 72 | 111 | 2123 | 554 | 2 |
| Control 4 | 15 | 3385 | 597 | 10 | 2454 | 62 | 261 | 1566 | 886 | 2 |
| Candidate 4 | 15 | 3126 | 698 | 13 | 2228 | 79 | 109 | 1769 | 457 | 2 |

Host busy is one minus idle time divided by total time across all logical processors from Node's os.cpus(), measured around the whole test process. It includes setup, both writers, the service and unrelated processes. The linked observations include the one-minute OS load average before and after each trial. There was no corresponding measurement in phase 771, so these runs cannot establish the effect of external load.

Run `node check-repeat.mjs` here to check per-direction card totals, drain, paired differences and timings against the aggregate files. The [runner](run-trials.mjs) accepts a series of result-name/build-directory pairs relative to the parent of the repo. Use the same release settings and separate candidate checkout as phase 771, with LAB_SNAPSHOT pointing at the saved generated fixture. The repeated order was `repa1/proposal-live repb1/env-live repb2/env-live repa2/proposal-live repb3/env-live repa3/proposal-live repa4/proposal-live repb4/env-live`.
