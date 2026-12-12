# Phase 785 — Simultaneous writing with both send changes

**Retain both changes and the existing fair turns.** The combined client delivered all cards with a lower arrival median and p95 in every pair, in both directions. The mean of the four trial p95s fell by 160 ms A → B and 161 ms B → A. There were 4,784 observations in total, 299 cards in each direction per run. These are paired desktop results on one host. The simultaneous test compares the combination. Only the [fixed measurements](784-predecessor.md) separate the two costs.

The deeper profile A started with 1,000 uploads and B with 101. Each entered one card about every 400 ms for two minutes against a disposable loopback service. Automatic history was on. The control is the same wider peer read as before. Both use the same pickup probe, without additional delivery detail. The order was control/combined, combined/control, combined/control, control/combined. The service and saved profiles were reset for every run. The separate envelope experiment is absent.

* **A sending to B.** The third control had a particularly slow tail before submission. Its slowest 5% by arrival averaged 2,396 ms before submit compared with 1,208 ms on the candidate. Keep it in the main result. Even excluding that pair, arrival p95 improved by 64 ms on average, with a median paired gain across all four of 79 ms. Pickup p95 alone was mixed, including a 75 ms increase in pair 1.
* **B sending to A.** The deeper device's pickup p95 improved by 70–186 ms in all pairs. Mean wait behind an already-running local send fell from 180 to 133 ms per incoming card. Mean time in the reply portion of that wait fell from 67 to 37 ms. Most remaining overlap involved a send that had already won a fair tie. Moving receive ahead of it could simply move the delay to publishing. The additional page-to-durable wait of 10–17 ms at p95 in every pair warrants attention.
* **Cost.** Primary transport group starts on A increased from 280 to 352 per trial and on B from 412 to 435. These include the receiver's own publisher. A selected its own stream 60.5 times per trial before and 86.5 after. B's average upload count stayed the same. A uploaded about ten more positions over two minutes. More turns can mean less batching. Count actual useful, empty and reconciliation reads with a generated fixture before changing scheduling or drawing a conclusion about request budgets. No service request logs were collected.
* **Limits.** Host busy ranged from 48.7% to 51.4%. It was slightly lower in all four candidate arms. Faster completion itself can lower CPU usage and unrelated work was uncontrolled. The fixed work counter change is stronger evidence of the mechanism than a wall-clock difference. No claim about phone latency or a real link.

### Excluded attempt

After pair 3 the first control for pair 4 failed the existing ordering assertion during postprocessing. Its A marker had relative times of 545.4 ms submit, 604.7 ms service acceptance, 582.2 ms fetched, 612.6 ms durable and 660.1 ms visible. The 22.5 ms inversion exceeds the 2 ms tolerance. The probe samples Date.now immediately after SQLite commit and the browser samples performance.timeOrigin plus performance.now after fetchPage. The data cannot distinguish a clock or observation issue from incorrect event attribution. A receipt and display were observed for this card. No aggregate was emitted, and the paired candidate had not started. The entire pair was repeated with the same clients, checks and tolerance. No numbers from that failed trial were pooled. [Phase 773](../2026-12-12-receive-scheduling/773-repeat.md) had an earlier ordering failure without the relative times.

[Fixed workloads and checks](README.md) · [Aggregate checker](check-send.mjs)

## Matched comparisons

The direction is named by the source. Arrival starts at trusted Enter and stops at the first saved card observed in the other profile's DOM. Pickup, durable and display times start at service acceptance and stop at page availability, durable receipt and the same DOM observation respectively. Submit measures Enter to first submit. Each p95 comes from **individual cards** in one direction in one run. The two build columns are the means of four run-level measurements. The pair columns subtract control from combined, in milliseconds except where named. A negative timing means faster with the combined build.

| Measure | Source | Control | Combined | Pair 1 | Pair 2 | Pair 3 | Pair 4 | Mean difference |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Submit p95 | A | 1072.2 | 901.5 | -90 | -110 | -456 | -27 | -170.8 |
|  | B | 774.2 | 745.8 | +12 | -68 | -21 | -37 | -28.5 |
| Pickup p95 | A | 491.5 | 486.5 | +75 | -35 | -41 | -19 | -5.0 |
|  | B | 787.2 | 669.2 | -140 | -76 | -70 | -186 | -118.0 |
| Commit to durable p95 | A | 531.8 | 524.8 | +83 | -44 | -40 | -27 | -7.0 |
|  | B | 825.0 | 711.5 | -133 | -74 | -65 | -182 | -113.5 |
| Commit to display p95 | A | 615.5 | 598.5 | +59 | -47 | -42 | -38 | -17.0 |
|  | B | 903.2 | 789.8 | -111 | -122 | -62 | -159 | -113.5 |
| Arrival median | A | 874.5 | 802.5 | -69 | -60 | -75 | -84 | -72.0 |
|  | B | 943.0 | 832.2 | -132 | -104 | -88 | -119 | -110.8 |
| Arrival p95 | A | 1562.5 | 1402.2 | -33 | -80 | -450 | -78 | -160.2 |
|  | B | 1582.8 | 1421.8 | -191 | -225 | -40 | -188 | -161.0 |

### Scheduling and other outcomes

A card counted behind a send must have waited for a prior primary peer request that started transport after acceptance, had insufficient width to return it, and made receive progress. The very next grant had to go to a send while receiving was also due. The duration is the overlap of these sends with the pickup interval, averaged across **all** cards. See the [exact timing boundaries](../2026-12-12-receive-scheduling/774-probe.md). Counts are per run. Page to durable and durable to display start at later boundaries and measure the remaining work separately.

| Measure | Source | Control | Combined | Pair 1 | Pair 2 | Pair 3 | Pair 4 | Mean difference |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Cards behind send after short read | A | 0.0 | 0.0 | +0 | +0 | +0 | +0 | +0.0 |
|  | B | 4.8 | 0.5 | -6 | -3 | -4 | -4 | -4.2 |
| Time behind those sends | A | 0.0 | 0.0 | +0 | +0 | +0 | +0 | +0.0 |
|  | B | 7.1 | 0.7 | -9.3 | -4.9 | -5 | -6.1 | -6.3 |
| Transport starts | A | 411.5 | 434.8 | +31 | +4 | +31 | +27 | +23.2 |
|  | B | 279.5 | 352.2 | +95 | +82 | +63 | +51 | +72.8 |
| Page to durable p95 | A | 49.5 | 50.0 | +1 | -3 | +1 | +3 | +0.5 |
|  | B | 52.2 | 66.2 | +12 | +17 | +10 | +17 | +14.0 |
| Durable to display p95 | A | 85.2 | 88.0 | +2 | +0 | +10 | -1 | +2.8 |
|  | B | 108.0 | 100.8 | -13 | -2 | -9 | -5 | -7.2 |
| Cards | A | 299.0 | 299.0 | +0 | +0 | +0 | +0 | +0.0 |
|  | B | 299.0 | 299.0 | +0 | +0 | +0 | +0 | +0.0 |
| Uploads | A | 175.0 | 185.2 | +6 | +10 | +16 | +9 | +10.2 |
|  | B | 217.8 | 217.8 | -6 | +4 | +2 | +0 | +0.0 |
| Pages | A | 171.8 | 183.0 | +7 | +12 | +17 | +9 | +11.2 |
|  | B | 175.0 | 195.5 | +27 | +13 | +15 | +27 | +20.5 |
| Mean pickup | A | 204.5 | 175.0 | -41.2 | -20.2 | -12.3 | -44.4 | -29.5 |
|  | B | 350.1 | 258.8 | -139.1 | -66.6 | -66.8 | -92.8 | -91.3 |

## Send cost and receiving during a send

Here the device column always names the **local sender that may be busy when the other device publishes**. For device A, the waits are for incoming B → A cards. Each send counter is the mean over productive turns starting inside the writing window on that device. Durations are in ms, rounded to the nearest whole ms by the driver. Counter deltas can include overlapping work. A link count above three need not identify a particular fallback. The matched fixed runs isolate the normal path.

| Measure | Device | Control | Combined | Pair 1 | Pair 2 | Pair 3 | Pair 4 | Mean difference |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Send | A | 449.5 | 375.8 | -79.0 | -74.0 | -76.0 | -66.0 | -73.8 |
|  | B | 310 | 283.8 | -29.0 | -25.0 | -22.0 | -29.0 | -26.2 |
| Links | A | 1096.5 | 7.5 | -1090.0 | -1089.0 | -1087.0 | -1090.0 | -1089.0 |
|  | B | 215 | 3.8 | -214.0 | -208.0 | -211.0 | -212.0 | -211.2 |
| Waiting on preparation | A | 46.2 | 36.4 | -7.0 | -9.8 | -10.8 | -11.7 | -9.8 |
|  | B | 20.3 | 10.7 | -14.2 | -12.1 | -6.4 | -5.5 | -9.5 |
| Waiting on reply | A | 67.0 | 36.9 | -29.8 | -30.0 | -25.8 | -34.7 | -30.1 |
|  | B | 28.6 | 13.1 | -23.3 | -20.8 | -8.5 | -9.5 | -15.5 |
| Overlapping send | A | 179.6 | 132.9 | -42.5 | -40.6 | -41.5 | -62.2 | -46.7 |
|  | B | 97.3 | 59.5 | -60.4 | -51.5 | -19.0 | -20.2 | -37.8 |
| Of which tied at grant | A | 162.9 | 116.9 | -54.2 | -37.4 | -34.5 | -58.0 | -46.0 |
|  | B | 42.5 | 26.4 | -24.6 | -20.4 | -6.1 | -13.3 | -16.1 |
| Later ties | A | 93.3 | 56.4 | -79.8 | -20.1 | -23.3 | -24.3 | -36.9 |
|  | B | 44.3 | 49.5 | +14.5 | +25.8 | -2.8 | -16.9 | +5.1 |

Waits in ms average over **all incoming cards**, including zeroes. They use the [phase 779 boundaries](../2026-12-12-send-overlap/779-boundaries.md). Wait prepare and wait reply are the remaining submission and post-transport portions of the active send. Overlap includes other portions too. Tied is the part of overlap due to a sender that won an earlier tie. Later ties count time waiting behind other send turns. Precommit is an overlapping timer. Links and authority checks are counts per productive turn.

| Trial | Device | Turns | Send | Selection | Prepare | Submit | Subject | Precommit | Links | Authority | Wait prepare | Wait reply | Overlap | Tied | Later ties |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | A | 179 | 455 | 43 | 82 | 125 | 25 | 23 | 1099 | 11 | 48.6 | 67.8 | 183.8 | 171.3 | 121.2 |
|  | B | 225 | 312 | 17 | 57 | 84 | 5 | 19 | 217 | 11 | 22.7 | 34.2 | 110.3 | 48.3 | 37.6 |
| Combined 1 | A | 187 | 376 | 10 | 61 | 76 | 0 | 22 | 9 | 11 | 41.6 | 38 | 141.3 | 117.1 | 41.4 |
|  | B | 220 | 283 | 3 | 45 | 64 | 0 | 18 | 3 | 11 | 8.5 | 10.9 | 49.9 | 23.7 | 52.1 |
| Combined 2 | A | 188 | 368 | 10 | 55 | 77 | 0 | 22 | 3 | 11 | 30.5 | 36.3 | 121.9 | 108.9 | 66.8 |
|  | B | 219 | 287 | 3 | 45 | 65 | 0 | 18 | 4 | 11 | 7.6 | 10.8 | 48 | 21.6 | 61.1 |
| Control 2 | A | 178 | 442 | 43 | 75 | 124 | 25 | 22 | 1092 | 11 | 40.3 | 66.3 | 162.5 | 146.3 | 86.9 |
|  | B | 215 | 312 | 17 | 56 | 84 | 5 | 19 | 212 | 11 | 19.7 | 31.6 | 99.5 | 42 | 35.3 |
| Combined 3 | A | 189 | 375 | 10 | 61 | 76 | 0 | 22 | 9 | 11 | 39.4 | 36.8 | 129.9 | 115 | 58.5 |
|  | B | 221 | 285 | 3 | 45 | 65 | 0 | 18 | 4 | 11 | 13.6 | 16.2 | 71.1 | 26 | 39.4 |
| Control 3 | A | 174 | 451 | 44 | 82 | 123 | 25 | 23 | 1096 | 11 | 50.2 | 62.6 | 171.4 | 149.5 | 81.8 |
|  | B | 220 | 307 | 17 | 55 | 80 | 5 | 18 | 215 | 11 | 20 | 24.7 | 90.1 | 32.1 | 42.2 |
| Control 4 | A | 180 | 450 | 44 | 75 | 124 | 25 | 22 | 1099 | 11 | 45.7 | 71.3 | 200.7 | 184.7 | 83.3 |
|  | B | 223 | 309 | 17 | 56 | 80 | 5 | 18 | 216 | 11 | 18.7 | 24 | 89.2 | 47.7 | 62.2 |
| Combined 4 | A | 189 | 384 | 10 | 56 | 77 | 0 | 22 | 9 | 11 | 34 | 36.6 | 138.5 | 126.7 | 59 |
|  | B | 223 | 280 | 3 | 45 | 63 | 0 | 18 | 4 | 11 | 13.2 | 14.5 | 69 | 34.4 | 45.3 |

## Arrival in run order

Distinct positions and pages carrying the generated cards. Times in ms. Individual percentiles do not add.

| Trial | Direction | Cards | Uploads | Pages | Submit p95 | Pickup p95 | Commit to durable p95 | Commit to display p95 | Arrival p50 | Arrival p95 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | A → B | 299 | 178 | 175 | 991 | 457 | 488 | 595 | 858 | 1475 |
|  | B → A | 299 | 223 | 173 | 755 | 821 | 857 | 912 | 954 | 1623 |
| Combined 1 | A → B | 299 | 184 | 182 | 901 | 532 | 571 | 654 | 789 | 1442 |
|  | B → A | 299 | 217 | 200 | 767 | 681 | 724 | 801 | 822 | 1432 |
| Combined 2 | A → B | 299 | 185 | 184 | 875 | 462 | 502 | 581 | 804 | 1383 |
|  | B → A | 299 | 216 | 190 | 737 | 683 | 726 | 787 | 828 | 1386 |
| Control 2 | A → B | 299 | 175 | 172 | 985 | 497 | 546 | 628 | 864 | 1463 |
|  | B → A | 299 | 212 | 177 | 805 | 759 | 800 | 909 | 932 | 1611 |
| Combined 3 | A → B | 299 | 186 | 183 | 925 | 446 | 485 | 557 | 811 | 1396 |
|  | B → A | 299 | 218 | 190 | 732 | 688 | 728 | 808 | 845 | 1452 |
| Control 3 | A → B | 299 | 170 | 166 | 1381 | 487 | 525 | 599 | 886 | 1846 |
|  | B → A | 299 | 216 | 175 | 753 | 758 | 793 | 870 | 933 | 1492 |
| Control 4 | A → B | 299 | 177 | 174 | 932 | 525 | 568 | 640 | 890 | 1466 |
|  | B → A | 299 | 220 | 175 | 784 | 811 | 850 | 922 | 953 | 1605 |
| Combined 4 | A → B | 299 | 186 | 183 | 905 | 506 | 541 | 602 | 806 | 1388 |
|  | B → A | 299 | 220 | 202 | 747 | 625 | 668 | 763 | 834 | 1417 |

## Waits while both devices write

Short counts cards with at least one preceding short primary range. After short counts those with a competing send as defined above. Multiple counts cards overlapping two or more sends. Yield counts cards whose pickup overlapped an idle receive step yielding mid-sweep. These counts overlap. Already sending and both due are separate components of mean pickup. The latter includes the subset after short reads. The last two columns concern the slowest 15 pickup waits, including shared pages. They are counts of cards delayed by the specific send sequence and distinct target pages for the full tail.

| Trial | Direction | Short | After short | Multiple | Yield | Mean pickup ms | Already sending ms | Both due ms | After short ms | Tail after short | Tail pages |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | A → B | 0 | 0 | 15 | 4 | 211.2 | 110.3 | 37.6 | 0 | 0 | 9 |
|  | B → A | 6 | 6 | 33 | 8 | 384.7 | 183.8 | 121.2 | 9.3 | 1 | 10 |
| Combined 1 | A → B | 0 | 0 | 12 | 9 | 170 | 49.9 | 52.1 | 0 | 0 | 8 |
|  | B → A | 0 | 0 | 16 | 2 | 245.6 | 141.3 | 41.4 | 0 | 0 | 11 |
| Combined 2 | A → B | 0 | 0 | 13 | 14 | 178.7 | 48 | 61.1 | 0 | 0 | 10 |
|  | B → A | 0 | 0 | 31 | 1 | 264.6 | 121.9 | 66.8 | 0 | 0 | 11 |
| Control 2 | A → B | 0 | 0 | 16 | 11 | 198.9 | 99.5 | 35.3 | 0 | 0 | 9 |
|  | B → A | 3 | 3 | 21 | 4 | 331.2 | 162.5 | 86.9 | 4.9 | 3 | 12 |
| Combined 3 | A → B | 0 | 0 | 11 | 12 | 176.4 | 71.1 | 39.4 | 0 | 0 | 8 |
|  | B → A | 0 | 0 | 29 | 3 | 261.7 | 129.9 | 58.5 | 0 | 0 | 12 |
| Control 3 | A → B | 0 | 0 | 13 | 13 | 188.7 | 90.1 | 42.2 | 0 | 0 | 8 |
|  | B → A | 4 | 4 | 23 | 2 | 328.5 | 171.4 | 81.8 | 5 | 0 | 12 |
| Control 4 | A → B | 0 | 0 | 22 | 4 | 219.3 | 89.2 | 62.2 | 0 | 0 | 9 |
|  | B → A | 6 | 6 | 25 | 8 | 356.2 | 200.7 | 83.3 | 9 | 5 | 11 |
| Combined 4 | A → B | 0 | 0 | 22 | 12 | 174.9 | 69 | 45.3 | 0 | 0 | 10 |
|  | B → A | 2 | 2 | 15 | 4 | 263.4 | 138.5 | 59 | 2.9 | 2 | 10 |

## Receiving work

For A → B, counts are B's receiving work. The transport column counts starts of primary transport groups across **all** publishers during observation. One can include probes, use fallback, or involve more than one network operation. Self counts selections of the receiver's own publisher. Cached counts retained peer pages. Width columns count fresh peer selections by total primary positions requested, including existing grouped backlog work. Retry counts cards waiting through an unknown, expired or paused receive result. It does not count transport retries. Times in ms.

| Trial | Direction | Transport | Self | Cached | 1 | 2 | 3 | 4 | 5–8 | Retry | Page to durable p95 | Durable to display p95 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | A → B | 402 | 126 | 25 | 105 | 0 | 1 | 170 | 0 | 0 | 49 | 87 |
|  | B → A | 274 | 60 | 16 | 52 | 11 | 13 | 138 | 0 | 0 | 51 | 108 |
| Combined 1 | A → B | 433 | 140 | 31 | 117 | 0 | 0 | 176 | 0 | 0 | 50 | 89 |
|  | B → A | 369 | 91 | 16 | 89 | 4 | 7 | 178 | 0 | 0 | 63 | 95 |
| Combined 2 | A → B | 420 | 138 | 42 | 108 | 0 | 1 | 173 | 0 | 0 | 52 | 87 |
|  | B → A | 356 | 92 | 21 | 89 | 3 | 5 | 167 | 0 | 0 | 69 | 106 |
| Control 2 | A → B | 416 | 137 | 33 | 110 | 0 | 0 | 169 | 0 | 0 | 55 | 87 |
|  | B → A | 274 | 58 | 19 | 55 | 10 | 13 | 138 | 0 | 0 | 52 | 108 |
| Combined 3 | A → B | 444 | 148 | 37 | 121 | 0 | 0 | 175 | 0 | 0 | 48 | 91 |
|  | B → A | 355 | 91 | 19 | 82 | 3 | 3 | 176 | 0 | 0 | 67 | 98 |
| Control 3 | A → B | 413 | 135 | 26 | 113 | 0 | 0 | 165 | 0 | 0 | 47 | 81 |
|  | B → A | 292 | 66 | 15 | 63 | 10 | 12 | 141 | 0 | 0 | 57 | 107 |
| Control 4 | A → B | 415 | 140 | 41 | 105 | 0 | 1 | 169 | 0 | 0 | 47 | 86 |
|  | B → A | 278 | 58 | 11 | 59 | 11 | 12 | 138 | 0 | 0 | 49 | 109 |
| Combined 4 | A → B | 442 | 147 | 37 | 116 | 0 | 0 | 179 | 0 | 0 | 50 | 85 |
|  | B → A | 329 | 72 | 17 | 70 | 10 | 10 | 167 | 0 | 0 | 66 | 104 |

## Retained aggregates

The two profiles stop writing at 120 seconds. Drain waits for remaining cards. Counts by sender are missing peer cards at that boundary and after drain. Host busy includes Chromium, harness, service and unrelated processes. The linked observations include the load averages bracketing each trial. The order reversals do not control other machine activity. No emulated latency, CPU throttling or phone.

| Run | Host busy | Drain ms | A at stop | B at stop | A missing | B missing |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Control 1](senda1.json) | [51.4%](senda1-host.json) | 1033 | 2 | 1 | 0 | 0 |
| [Combined 1](sendb1.json) | [48.8%](sendb1-host.json) | 1039 | 3 | 2 | 0 | 0 |
| [Combined 2](sendb2.json) | [49.0%](sendb2-host.json) | 526 | 3 | 2 | 0 | 0 |
| [Control 2](senda2.json) | [49.3%](senda2-host.json) | 531 | 3 | 3 | 0 | 0 |
| [Combined 3](sendb3.json) | [48.7%](sendb3-host.json) | 524 | 2 | 3 | 0 | 0 |
| [Control 3](senda3.json) | [49.6%](senda3-host.json) | 1032 | 2 | 3 | 0 | 0 |
| [Control 4](senda4.json) | [50.4%](senda4-host.json) | 1044 | 2 | 3 | 0 | 0 |
| [Combined 4](sendb4.json) | [48.7%](sendb4-host.json) | 1036 | 3 | 2 | 0 | 0 |

Run `node check-send.mjs` in this directory to verify arrival and drain counts, timing partitions, peer observation bounds and paired differences. Only aggregate observations are retained. The timeline controls and per-card partition checks run before raw events are discarded.
