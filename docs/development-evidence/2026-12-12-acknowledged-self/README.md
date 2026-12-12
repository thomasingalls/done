# Phase 795 — Fewer reads during simultaneous writing

**Keep the extension as a separate candidate.** Four matched pairs consistently saved network calls. The evidence for a faster display is mixed, and the sender and receiver still prepare more signatures between them.

[Plan](793-contract.md) · [Verification, losses and reproduction](794-checks.md) · [Aggregate checks](check-ack.mjs)

## What changed

* In four paired comparisons the extension made 2,525 read calls against 2,962 on control, 437 fewer (14.8%). The reductions were 109, 128, 93 and 107 calls. Each receiver made fewer calls in every pair. Self calls fell from 850 to 338 (60.2%). Fresh peer calls rose by 75, including 34 more that found writing and 41 more empty ones.
* The extension skipped 558 prepared self dispatches. Of those, 482 crossed verified acceptances and 76 used the same position. The oldest use was 4,969 ms. The candidate made 16 real reads classified as expired, 14 as advanced without sufficient scheduling evidence and four as initial. The remaining 304 carried peer probes. The five-second clock and dropped-answer cases are exercised [separately](794-checks.md).
* All 304 planned peer probes on actual self groups went out. Across the four controls there were 310. The immediately following selection consumed writing from 226 of these probes on the extension and 229 on control. None of the skipped selections carried a probe. No self group in these healthy trials returned a decision. A device with an undecided upload pays for a real check.
* Prepared signed reads rose from 3,272 to 3,387 (3.5%). A skip still loads the authenticated view, prepares the signed request and rechecks authority. The skipped turns occupied 8,921 ms in aggregate across both owners and four trials. That is elapsed time, including waits. It does not measure CPU time or predict input delay. A skipped dispatch is a direct count. The net reduction also depends on the number, order and grouping of later selections.
* In the two rounds including the earlier exact-only candidate, that build skipped 49 dispatches. The extension skipped 254, of which 222 depended on verified advances. The smaller number of exact matches on the extended build illustrates that the opportunities themselves change.

## What reached the peer

Every one of 5,980 generated cards across ten runs was observed locally and on the other device after drain. Each two-minute arm included 299 cards in each direction. The counter tables use completed receive groups. The trace edges leave two unmatched transport starts on control, one on the extension and one on the exact build, shown separately. No scheduled selection was counted as a network call merely because it was signed.

* A → B p95 changed by +100, +44, −470 and +3 ms. The mean of run p95s improved by 80.75 ms, but three pairs were slower. The third control was at 1,832 ms, compared with 1,425–1,439 ms in its other runs. Excluding that pair as a sensitivity check changes the mean difference to **49 ms slower**. The report retains all pairs.
* B → A p95 changed by +3, −35, −6 and −88 ms. The mean difference was 31.5 ms faster. The mean p95 from acceptance to page was 11.25 ms slower. Separate percentiles describe different observations.
* Host CPU occupancy averaged 58.08% for control and 54.76% for the extension. The last two extension runs saw 5.5 and 6.31 percentage points less host occupancy. No attempt was made to correct the timings for that difference. These loopback trials do not predict performance on a phone or a network with significant delay.

## Decision and next comparison

This is a demonstrated reduction in request volume. The next comparison worth making is deciding whether a solo self read is needed before signing it, while retaining the actual peer probe decision, fresh authority check, invalidation and original deadline. Measure the number of signatures avoided as well as dispatches and repeat with a realistic network delay. There is little headroom in simply skipping more self dispatches here. Over 89% of the remaining ones carried peer probes.

The series through 0196 leaves the application runtime unchanged from 0193. The independent phase 794 experiment includes its own tests and instrumentation. Neither the phase 770 envelope candidate nor the phase 791 exact-cursor patch should be applied alongside it.

## Procedure

Each arm used a fresh copy of the same generated phase 686 pair. First run control, extended, exact and then reverse that order. With mixed timings, repeat the primary comparison in both orders. The host table gives the actual order and machine-wide activity. A separate [30-second pilot](ackpilot.json) on a [busier host](ackpilot-host.json) exercised the counters and is excluded from all ten-run summaries. Use `node check-ack.mjs` from this folder to reconcile the retained trial aggregates.

## Simultaneous writing

Both profiles enter a new card every 400 ms for two minutes on each disposable copy. Device A starts with 1,000 uploads and B with 101. Name the receiver below. A receives B’s writing. Times are milliseconds. Pair columns give extended minus control. Means average run statistics, without pooling cards.

| Measure | Receiver | Control | Extended | Pair 1 | Pair 2 | Pair 3 | Pair 4 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Read calls | A | 330.25 | 297.75 | -26 | -47 | -28 | -29 |
|  | B | 410.25 | 333.5 | -83 | -81 | -65 | -78 |
| Signed reads prepared | A | 367 | 376 | +10 | -13 | +25 | +14 |
|  | B | 451 | 470.75 | +10 | +9 | +45 | +15 |
| Self dispatches skipped | A | 0 | 44 | +39 | +39 | +49 | +49 |
|  | B | 0 | 95.5 | +86 | +90 | +106 | +100 |
| Via acknowledgements | A | 0 | 42 | +38 | +36 | +47 | +47 |
|  | B | 0 | 78.5 | +70 | +78 | +84 | +82 |
| Self calls | A | 78.5 | 38 | -35 | -44 | -37 | -46 |
|  | B | 134 | 46.5 | -82 | -87 | -87 | -94 |
| Fresh peer checks with writing | A | 174 | 179.5 | +6 | +3 | -2 | +15 |
|  | B | 143 | 146 | -5 | +4 | +3 | +10 |
| Fresh empty peer checks | A | 77.75 | 80.25 | +3 | -6 | +11 | +2 |
|  | B | 133.25 | 141 | +4 | +2 | +19 | +6 |
| Peer probes sent with self | A | 36.75 | 34.25 | -3 | -5 | +4 | -6 |
|  | B | 40.75 | 41.75 | +7 | +0 | +4 | -7 |
| Useful on next selection | A | 19 | 16.75 | -10 | -2 | +6 | -3 |
|  | B | 38.25 | 39.75 | +4 | -1 | +6 | -3 |
| Uploads carrying test cards | A | 216.25 | 217.75 | +6 | -5 | -1 | +6 |
|  | B | 181.25 | 185 | +1 | +4 | +8 | +2 |
| Enter to peer p50 | A | 871 | 863.5 | +25 | +24 | -49 | -30 |
|  | B | 838.75 | 827.5 | +18 | +22 | -47 | -38 |
| Enter to peer p95 | A | 1514.25 | 1482.75 | +3 | -35 | -6 | -88 |
|  | B | 1533 | 1452.25 | +100 | +44 | -470 | +3 |
| Commit to page p95 | A | 691.5 | 702.75 | +80 | -8 | -35 | +8 |
|  | B | 508.25 | 510.25 | +124 | +42 | -115 | -43 |

## Three-way comparison in the first two rounds

These are the only rounds with all three builds. Counts sum both profiles over the two runs. Latencies average the two run p95 values for each direction.

| Build | Calls | Signed | Self | Skips | Via acknowledgements | Probes | Used next | A → B p95 | B → A p95 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Control | 1469 | 1625 | 418 | 0 | 0 | 156 | 116 | 1430.5 | 1532 |
| Exact | 1434 | 1616 | 377 | 49 | 0 | 133 | 99 | 1474.5 | 1548.5 |
| Extended | 1232 | 1641 | 170 | 254 | 222 | 155 | 107 | 1502.5 | 1516 |

## Read activity

Calls count single or batch fetch attempts in completed receive groups. Signed includes inner reads, probes and prepared self signatures discarded without dispatch. Peer progress and empty refer to fresh transport groups. Cached counts productive quiet originals. Reused time includes preparation, never a transport wait. Edge is unmatched transport starts.

| Trial | To | Calls | Signed | Skipped | Skip ms | Self | Probes | Used next | Peer progress | Peer empty | Cached | Positions | Decisions | Edge |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Control 1 | A | 317 | 354 | 0 | 0 | 72 | 37 | 21 | 173 | 72 | 21 | 217 | 0 | 0 |
|  | B | 406 | 444 | 0 | 0 | 130 | 38 | 37 | 147 | 129 | 37 | 186 | 0 | 1 |
| Extended 1 | A | 291 | 364 | 39 | 749 | 37 | 34 | 11 | 179 | 75 | 11 | 222 | 0 | 0 |
|  | B | 323 | 454 | 86 | 1359 | 48 | 45 | 41 | 142 | 133 | 41 | 186 | 0 | 1 |
| Exact 1 | A | 317 | 345 | 4 | 106 | 70 | 24 | 14 | 176 | 71 | 14 | 214 | 0 | 0 |
|  | B | 396 | 447 | 22 | 321 | 112 | 29 | 27 | 151 | 133 | 27 | 181 | 0 | 0 |
| Exact 2 | A | 321 | 365 | 4 | 54 | 77 | 40 | 21 | 165 | 79 | 21 | 216 | 0 | 0 |
|  | B | 400 | 459 | 19 | 262 | 118 | 40 | 37 | 145 | 137 | 37 | 186 | 0 | 1 |
| Extended 2 | A | 290 | 364 | 39 | 620 | 39 | 35 | 16 | 175 | 76 | 16 | 216 | 0 | 0 |
|  | B | 328 | 459 | 90 | 1362 | 46 | 41 | 39 | 147 | 135 | 39 | 189 | 0 | 0 |
| Control 2 | A | 337 | 377 | 0 | 0 | 83 | 40 | 18 | 172 | 82 | 18 | 221 | 0 | 0 |
|  | B | 409 | 450 | 0 | 0 | 133 | 41 | 40 | 143 | 133 | 40 | 185 | 0 | 0 |
| Extended 3 | A | 309 | 395 | 49 | 792 | 42 | 37 | 21 | 178 | 89 | 21 | 220 | 0 | 0 |
|  | B | 349 | 500 | 106 | 1700 | 50 | 45 | 44 | 144 | 155 | 44 | 190 | 0 | 0 |
| Control 3 | A | 337 | 370 | 0 | 0 | 79 | 33 | 15 | 180 | 78 | 15 | 222 | 0 | 0 |
|  | B | 414 | 455 | 0 | 0 | 137 | 41 | 38 | 141 | 136 | 38 | 183 | 0 | 1 |
| Control 4 | A | 330 | 367 | 0 | 0 | 80 | 37 | 22 | 171 | 79 | 22 | 219 | 0 | 0 |
|  | B | 412 | 455 | 0 | 0 | 136 | 43 | 38 | 141 | 135 | 38 | 185 | 0 | 0 |
| Extended 4 | A | 301 | 381 | 49 | 843 | 34 | 31 | 19 | 186 | 81 | 19 | 225 | 0 | 0 |
|  | B | 334 | 470 | 100 | 1496 | 42 | 36 | 35 | 151 | 141 | 35 | 187 | 0 | 0 |

## Distance from original self check at each skip

A zero means an identical cursor. Age is the maximum time in milliseconds since preparation of the real self check. Only the extension build records distances and ages.

| Trial | To | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | Max age |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Extended 1 | A | 1 | 7 | 4 | 8 | 6 | 3 | 6 | 2 | 2 | 4733 |
|  | B | 16 | 11 | 21 | 8 | 7 | 10 | 4 | 6 | 3 | 4228 |
| Extended 2 | A | 3 | 6 | 7 | 5 | 6 | 3 | 3 | 2 | 4 | 4943 |
|  | B | 12 | 10 | 17 | 13 | 16 | 5 | 9 | 6 | 2 | 4556 |
| Extended 3 | A | 2 | 15 | 9 | 7 | 5 | 5 | 5 | 0 | 1 | 4712 |
|  | B | 22 | 12 | 24 | 9 | 15 | 5 | 7 | 6 | 6 | 4730 |
| Extended 4 | A | 2 | 10 | 6 | 9 | 4 | 5 | 3 | 3 | 7 | 4969 |
|  | B | 18 | 11 | 16 | 13 | 11 | 10 | 9 | 6 | 6 | 4878 |

## What still required a real self check

One reason per dispatch in the candidate, in priority order. A planned probe takes precedence over a cursor change. The control had no shortcut. See the [classification and checks](794-checks.md).

| Trial | To | Unsettled | Probe | Initial | Expired | Position changed | Other sweep | Other | Unobserved |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Extended 1 | A | 0 | 34 | 1 | 2 | 0 | 0 | 0 | 0 |
|  | B | 0 | 45 | 0 | 0 | 3 | 0 | 0 | 0 |
| Exact 1 | A | 0 | 24 | 1 | 2 | 43 | 0 | 0 | 0 |
|  | B | 0 | 29 | 0 | 0 | 83 | 0 | 0 | 0 |
| Exact 2 | A | 0 | 40 | 1 | 1 | 35 | 0 | 0 | 0 |
|  | B | 0 | 40 | 0 | 0 | 78 | 0 | 0 | 0 |
| Extended 2 | A | 0 | 35 | 1 | 2 | 1 | 0 | 0 | 0 |
|  | B | 0 | 41 | 0 | 3 | 2 | 0 | 0 | 0 |
| Extended 3 | A | 0 | 37 | 1 | 4 | 0 | 0 | 0 | 0 |
|  | B | 0 | 45 | 0 | 1 | 4 | 0 | 0 | 0 |
| Extended 4 | A | 0 | 31 | 1 | 2 | 0 | 0 | 0 | 0 |
|  | B | 0 | 36 | 0 | 2 | 4 | 0 | 0 | 0 |

## End to end

Each row shows the number of cards, distinct uploads containing them, Enter to peer display, Enter to submission and acceptance to page. The p95s describe separate distributions and cannot be added.

| Trial | To | Cards | Local observed | Uploads | p50 | p95 | Enter to submit p95 | Commit to page p95 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Control 1 | A | 299 | 299 | 213 | 863 | 1570 | 799 | 695 |
|  | B | 299 | 299 | 182 | 847 | 1425 | 937 | 476 |
| Extended 1 | A | 299 | 299 | 219 | 888 | 1573 | 810 | 775 |
|  | B | 299 | 299 | 183 | 865 | 1525 | 925 | 600 |
| Exact 1 | A | 299 | 299 | 211 | 910 | 1480 | 773 | 730 |
|  | B | 299 | 299 | 178 | 853 | 1443 | 978 | 513 |
| Exact 2 | A | 299 | 299 | 214 | 874 | 1617 | 775 | 892 |
|  | B | 299 | 299 | 184 | 819 | 1506 | 930 | 560 |
| Extended 2 | A | 299 | 299 | 213 | 884 | 1459 | 785 | 684 |
|  | B | 299 | 299 | 186 | 853 | 1480 | 928 | 519 |
| Control 2 | A | 299 | 299 | 218 | 860 | 1494 | 767 | 692 |
|  | B | 299 | 299 | 182 | 831 | 1436 | 946 | 477 |
| Extended 3 | A | 299 | 299 | 217 | 839 | 1457 | 772 | 662 |
|  | B | 299 | 299 | 187 | 789 | 1362 | 876 | 461 |
| Control 3 | A | 299 | 299 | 218 | 888 | 1463 | 793 | 697 |
|  | B | 299 | 299 | 179 | 836 | 1832 | 1071 | 576 |
| Control 4 | A | 299 | 299 | 216 | 873 | 1530 | 754 | 682 |
|  | B | 299 | 299 | 182 | 841 | 1439 | 906 | 504 |
| Extended 4 | A | 299 | 299 | 222 | 843 | 1442 | 775 | 690 |
|  | B | 299 | 299 | 184 | 803 | 1442 | 888 | 461 |

## Host observations in execution order

Elapsed includes opening and closing profiles. The last four columns count missing cards by writer at the end of typing and after drain.

| Trial | Busy | Elapsed s | Drain ms | A stop | B stop | A final | B final |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [Control 1](acka1.json) | [62.15%](acka1-host.json) | 133.4 | 1050 | 3 | 3 | 0 | 0 |
| [Extended 1](ackb1.json) | [60.47%](ackb1-host.json) | 132.8 | 1043 | 4 | 2 | 0 | 0 |
| [Exact 1](ackx1.json) | [60.86%](ackx1-host.json) | 132.9 | 1037 | 4 | 2 | 0 | 0 |
| [Exact 2](ackx2.json) | [59.19%](ackx2-host.json) | 132.7 | 522 | 2 | 3 | 0 | 0 |
| [Extended 2](ackb2.json) | [57.71%](ackb2-host.json) | 133.3 | 1560 | 3 | 3 | 0 | 0 |
| [Control 2](acka2.json) | [57.53%](acka2-host.json) | 132.8 | 1038 | 2 | 2 | 0 | 0 |
| [Extended 3](ackb3.json) | [49.99%](ackb3-host.json) | 133.0 | 1044 | 1 | 1 | 0 | 0 |
| [Control 3](acka3.json) | [55.49%](acka3-host.json) | 132.9 | 1046 | 2 | 3 | 0 | 0 |
| [Control 4](acka4.json) | [57.16%](acka4-host.json) | 133.0 | 1036 | 2 | 3 | 0 | 0 |
| [Extended 4](ackb4.json) | [50.85%](ackb4-host.json) | 132.7 | 1038 | 3 | 4 | 0 | 0 |
