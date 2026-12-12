# Phase 777. Simultaneous writing with a wider primary peer read

**Keep the single wider primary read in the sequential series.** In all four matched pairs both writers saw a lower median and p95 from Enter to the other screen. The mean of the four p95s went from 3,250 to 2,156 ms B → A (34% lower) and 2,162 to 1,901 ms A → B (12% lower). Every run delivered all 600 cards after drain.

The targeted sequence almost disappeared. On B → A, 939 of 1,200 control cards waited through a send chosen while both lanes were due immediately after a productive read that was too short. With the wider read, 20 of 1,200 did. A → B went from 43 to zero. Time in those sends fell by 463 ms per B → A card on average. Pickup p95 improved by 947–1,428 ms in that direction, and commit to durable receipt improved by 955–1,386 ms. Both effects survived the order reversals. These deltas have different starting points and quantiles and cannot be added.

**Cost and limits.** Across both receivers, primary transport groups started 1,869 times on control and 1,955 with wider reads (+4.6%). The 2,400 cards per arm also occupied more uploads (1,321 → 1,367). The change improves pickup without a demonstrated saving in network or service work. Enter to first submit p95 improved in all eight directional comparisons. The last display step was mixed, including a 46 ms p95 increase in one B → A run. Host activity ranged from 79% to 87%. Cards on a page share waits. These short desktop comparisons cannot establish an effect on mobile, with an actual network delay, or on accounts with many active publishers.

While waiting for B → A pickup in the wider runs, 187–226 ms per card on average still overlapped sending already in flight and 159–186 ms overlapped sends selected with both lanes due. Those costs and the first submit delay remain worth separating before changing scheduling priority. The envelope experiment is absent from both builds.

[Planning, checks and run order](README.md) · [Aggregate checker](check-hinted.mjs)

## Matched comparisons

The direction is named by the source. Arrival starts at trusted Enter and stops at the first saved card observed in the other profile's DOM. Pickup, durable and display times start at service acceptance and stop at page availability, durable receipt and the same DOM observation respectively. Submit measures Enter to first submit. Each p95 comes from **individual cards** in one direction in one run. The two build columns are the means of four run-level measurements. The pair columns subtract control from wider, in milliseconds except where named. A negative timing means faster with the wider build.

| Measure | Source | Control | Wider | Pair 1 | Pair 2 | Pair 3 | Pair 4 | Mean difference |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Submit p95 | A | 1314.0 | 1226.5 | -105 | -115 | -4 | -126 | -87.5 |
|  | B | 995.0 | 922.0 | -70 | -114 | -73 | -35 | -73.0 |
| Pickup p95 | A | 982.2 | 765.5 | -110 | -309 | -186 | -262 | -216.8 |
|  | B | 2405.8 | 1239.0 | -947 | -1034 | -1258 | -1428 | -1166.8 |
| Commit to durable p95 | A | 1036.2 | 814.5 | -104 | -325 | -195 | -263 | -221.8 |
|  | B | 2460.0 | 1295.2 | -955 | -1044 | -1274 | -1386 | -1164.8 |
| Commit to display p95 | A | 1130.8 | 897.8 | -135 | -323 | -224 | -250 | -233.0 |
|  | B | 2577.5 | 1427.5 | -989 | -970 | -1273 | -1368 | -1150.0 |
| Arrival median | A | 1190.5 | 1119.0 | -22 | -122 | -60 | -82 | -71.5 |
|  | B | 1958.0 | 1132.8 | -763 | -798 | -915 | -825 | -825.2 |
| Arrival p95 | A | 2162.0 | 1901.0 | -234 | -368 | -200 | -242 | -261.0 |
|  | B | 3250.0 | 2156.0 | -1109 | -1039 | -1092 | -1136 | -1094.0 |

### Scheduling and other outcomes

A card counted behind a send must have waited for a prior primary peer request that started transport after acceptance, had insufficient width to return it, and made receive progress. The very next grant had to go to a send while receiving was also due. The duration is the overlap of these sends with the pickup interval, averaged across **all** cards. See the [exact timing boundaries](../2026-12-12-receive-scheduling/774-probe.md). Counts are per run. Page to durable and durable to display start at later boundaries and measure the remaining work separately.

| Measure | Source | Control | Wider | Pair 1 | Pair 2 | Pair 3 | Pair 4 | Mean difference |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Cards behind send after short read | A | 10.8 | 0.0 | -7 | -22 | -9 | -5 | -10.8 |
|  | B | 234.8 | 5.0 | -213 | -221 | -248 | -237 | -229.8 |
| Time behind those sends | A | 16.9 | 0.0 | -11.3 | -32.4 | -15.8 | -8.2 | -16.9 |
|  | B | 473.8 | 11.1 | -419.2 | -447.2 | -505.5 | -478.8 | -462.7 |
| Transport starts | A | 288.2 | 307.0 | -1 | +24 | +27 | +25 | +18.8 |
|  | B | 179.0 | 181.8 | -13 | +18 | +5 | +1 | +2.8 |
| Page to durable p95 | A | 79.8 | 75.8 | -2 | -2 | -3 | -9 | -4.0 |
|  | B | 90.5 | 82.2 | -3 | -14 | -5 | -11 | -8.2 |
| Durable to display p95 | A | 112.0 | 112.2 | -8 | -2 | +16 | -5 | +0.2 |
|  | B | 129.2 | 136.8 | +1 | -12 | +46 | -5 | +7.5 |
| Cards | A | 300.0 | 300.0 | +0 | +0 | +0 | +0 | +0.0 |
|  | B | 300.0 | 300.0 | +0 | +0 | +0 | +0 | +0.0 |
| Uploads | A | 145.5 | 151.2 | +6 | +10 | +4 | +3 | +5.8 |
|  | B | 184.8 | 190.5 | +7 | +5 | +2 | +9 | +5.8 |
| Pages | A | 145.5 | 145.2 | +3 | +2 | -3 | -3 | -0.2 |
|  | B | 146.5 | 142.2 | -10 | -6 | -5 | +4 | -4.2 |
| Mean pickup | A | 342.1 | 283.0 | -17.0 | -78.8 | -78.5 | -62.3 | -59.1 |
|  | B | 1249.1 | 495.3 | -653.4 | -714.5 | -854.7 | -792.4 | -753.8 |

## Arrival in run order

Distinct positions and pages carrying the generated cards. Times in ms. Individual percentiles do not add.

| Trial | Direction | Cards | Uploads | Pages | Submit p95 | Pickup p95 | Commit to durable p95 | Commit to display p95 | Arrival p50 | Arrival p95 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | A → B | 300 | 148 | 148 | 1337 | 807 | 850 | 973 | 1113 | 2103 |
|  | B → A | 300 | 187 | 153 | 957 | 2195 | 2247 | 2387 | 1860 | 3129 |
| Wider 1 | A → B | 300 | 154 | 151 | 1232 | 697 | 746 | 838 | 1091 | 1869 |
|  | B → A | 300 | 194 | 143 | 887 | 1248 | 1292 | 1398 | 1097 | 2020 |
| Wider 2 | A → B | 300 | 154 | 146 | 1225 | 794 | 857 | 942 | 1106 | 1930 |
|  | B → A | 300 | 192 | 142 | 923 | 1360 | 1403 | 1604 | 1123 | 2223 |
| Control 2 | A → B | 300 | 144 | 144 | 1340 | 1103 | 1182 | 1265 | 1228 | 2298 |
|  | B → A | 300 | 187 | 148 | 1037 | 2394 | 2447 | 2574 | 1921 | 3262 |
| Wider 3 | A → B | 300 | 148 | 141 | 1318 | 815 | 857 | 928 | 1156 | 1969 |
|  | B → A | 300 | 184 | 136 | 992 | 1292 | 1336 | 1458 | 1167 | 2322 |
| Control 3 | A → B | 300 | 144 | 144 | 1322 | 1001 | 1052 | 1152 | 1216 | 2169 |
|  | B → A | 300 | 182 | 141 | 1065 | 2550 | 2610 | 2731 | 2082 | 3414 |
| Control 4 | A → B | 300 | 146 | 146 | 1257 | 1018 | 1061 | 1133 | 1205 | 2078 |
|  | B → A | 300 | 183 | 144 | 921 | 2484 | 2536 | 2618 | 1969 | 3195 |
| Wider 4 | A → B | 300 | 149 | 143 | 1131 | 756 | 798 | 883 | 1123 | 1836 |
|  | B → A | 300 | 192 | 148 | 886 | 1056 | 1150 | 1250 | 1144 | 2059 |

## Waits while both devices write

Short counts cards with at least one preceding short primary range. After short counts those with a competing send as defined above. Multiple counts cards overlapping two or more sends. Yield counts cards whose pickup overlapped an idle receive step yielding mid-sweep. These counts overlap. Already sending and both due are separate components of mean pickup. The latter includes the subset after short reads. The last two columns concern the slowest 15 pickup waits, including shared pages. They are counts of cards delayed by the specific send sequence and distinct target pages for the full tail.

| Trial | Direction | Short | After short | Multiple | Yield | Mean pickup ms | Already sending ms | Both due ms | After short ms | Tail after short | Tail pages |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | A → B | 11 | 7 | 12 | 9 | 288.6 | 128.4 | 67.5 | 11.3 | 6 | 7 |
|  | B → A | 238 | 219 | 207 | 59 | 1138.3 | 200.4 | 638.8 | 434 | 13 | 10 |
| Wider 1 | A → B | 0 | 0 | 17 | 12 | 271.6 | 135.4 | 56.4 | 0 | 0 | 7 |
|  | B → A | 6 | 6 | 36 | 28 | 484.9 | 218.9 | 164.3 | 14.8 | 4 | 8 |
| Wider 2 | A → B | 0 | 0 | 19 | 5 | 280 | 129.2 | 68.8 | 0 | 0 | 8 |
|  | B → A | 10 | 10 | 32 | 25 | 504.1 | 200.9 | 186.2 | 22.4 | 8 | 6 |
| Control 2 | A → B | 24 | 22 | 37 | 5 | 358.8 | 142 | 112 | 32.4 | 2 | 6 |
|  | B → A | 247 | 231 | 217 | 55 | 1218.6 | 212.8 | 665 | 469.6 | 15 | 7 |
| Wider 3 | A → B | 0 | 0 | 25 | 11 | 290.8 | 124.3 | 73.3 | 0 | 0 | 7 |
|  | B → A | 0 | 0 | 34 | 32 | 516 | 226 | 173.4 | 0 | 0 | 7 |
| Control 3 | A → B | 13 | 9 | 23 | 6 | 369.3 | 169.5 | 99.3 | 15.8 | 2 | 6 |
|  | B → A | 263 | 248 | 230 | 63 | 1370.7 | 191.6 | 773.9 | 505.5 | 15 | 6 |
| Control 4 | A → B | 16 | 5 | 35 | 12 | 351.8 | 152.5 | 93.2 | 8.2 | 1 | 7 |
|  | B → A | 255 | 241 | 235 | 66 | 1268.7 | 177.5 | 743.1 | 486.1 | 15 | 9 |
| Wider 4 | A → B | 0 | 0 | 26 | 16 | 289.5 | 122.2 | 82 | 0 | 0 | 7 |
|  | B → A | 4 | 4 | 30 | 27 | 476.3 | 187.4 | 159.4 | 7.3 | 3 | 8 |

## Receiving work

For A → B, counts are B's receiving work. The transport column counts starts of primary transport groups across **all** publishers during observation. One can include probes, use fallback, or involve more than one network operation. Self counts selections of the receiver's own publisher. Cached counts retained peer pages. Width columns count fresh peer selections by total primary positions requested, including existing grouped backlog work. Retry counts cards waiting through an unknown, expired or paused receive result. It does not count transport retries. Times in ms.

| Trial | Direction | Transport | Self | Cached | 1 | 2 | 3 | 4 | 5–8 | Retry | Page to durable p95 | Durable to display p95 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | A → B | 315 | 94 | 23 | 221 | 0 | 0 | 0 | 0 | 0 | 77 | 109 |
|  | B → A | 199 | 30 | 3 | 142 | 21 | 5 | 1 | 0 | 0 | 90 | 125 |
| Wider 1 | A → B | 314 | 97 | 33 | 81 | 0 | 0 | 136 | 0 | 0 | 75 | 101 |
|  | B → A | 186 | 27 | 3 | 27 | 18 | 16 | 98 | 0 | 0 | 87 | 126 |
| Wider 2 | A → B | 310 | 91 | 21 | 79 | 0 | 1 | 139 | 0 | 0 | 76 | 117 |
|  | B → A | 190 | 28 | 2 | 31 | 15 | 18 | 98 | 0 | 0 | 78 | 123 |
| Control 2 | A → B | 286 | 82 | 23 | 204 | 0 | 0 | 0 | 0 | 0 | 78 | 119 |
|  | B → A | 172 | 19 | 2 | 119 | 30 | 3 | 1 | 0 | 0 | 92 | 135 |
| Wider 3 | A → B | 303 | 99 | 38 | 75 | 0 | 0 | 129 | 0 | 0 | 87 | 120 |
|  | B → A | 173 | 26 | 5 | 30 | 16 | 15 | 86 | 0 | 0 | 88 | 177 |
| Control 3 | A → B | 276 | 78 | 26 | 198 | 0 | 0 | 0 | 0 | 0 | 90 | 104 |
|  | B → A | 168 | 20 | 1 | 109 | 37 | 2 | 0 | 0 | 0 | 93 | 131 |
| Control 4 | A → B | 276 | 82 | 34 | 194 | 0 | 0 | 0 | 0 | 0 | 74 | 116 |
|  | B → A | 177 | 23 | 1 | 121 | 27 | 6 | 0 | 0 | 0 | 87 | 126 |
| Wider 4 | A → B | 301 | 96 | 36 | 75 | 0 | 2 | 128 | 0 | 0 | 65 | 111 |
|  | B → A | 178 | 23 | 6 | 28 | 18 | 19 | 90 | 0 | 0 | 76 | 121 |

## Retained aggregates

The two profiles stop writing at 120 seconds. Drain waits for remaining cards. Counts by sender are missing peer cards at that boundary and after drain. Host busy includes Chromium, harness, service and unrelated processes. The linked observations include the load averages bracketing each trial. The order reversals do not control other machine activity. No emulated latency, CPU throttling or phone.

| Run | Host busy | Drain ms | A at stop | B at stop | A missing | B missing |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Control 1](widea1.json) | [79.2%](widea1-host.json) | 1585 | 2 | 5 | 0 | 0 |
| [Wider 1](wideb1.json) | [79.8%](wideb1-host.json) | 1599 | 3 | 3 | 0 | 0 |
| [Wider 2](wideb2.json) | [80.3%](wideb2-host.json) | 1060 | 5 | 3 | 0 | 0 |
| [Control 2](widea2.json) | [85.5%](widea2-host.json) | 1053 | 5 | 5 | 0 | 0 |
| [Wider 3](wideb3.json) | [85.5%](wideb3-host.json) | 1044 | 2 | 2 | 0 | 0 |
| [Control 3](widea3.json) | [86.6%](widea3-host.json) | 1043 | 2 | 6 | 0 | 0 |
| [Control 4](widea4.json) | [85.7%](widea4-host.json) | 1561 | 2 | 4 | 0 | 0 |
| [Wider 4](wideb4.json) | [82.5%](wideb4-host.json) | 1058 | 2 | 2 | 0 | 0 |

Run `node check-hinted.mjs` in this directory to verify arrival and drain counts, timing partitions, peer observation bounds and paired differences. Only aggregate observations are retained. The timeline controls and per-card partition checks run before raw events are discarded.
