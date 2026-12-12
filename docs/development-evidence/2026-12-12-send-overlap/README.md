# Phase 780. Peer pickup while the receiver is sending

**Keep the single active turn and the fair alternation. Investigate shortening the sender's local reply work first.** A yield only when receiving wakes from idle would have caught at most one B → A card at the two measured durable preparation boundaries in 599. The overlap is real, but A was generally already giving sending its turn ahead of a due receive. On both runs A spent much more of the overlap handling the local response than waiting on transport.

[Measurement boundaries and reproduction](779-boundaries.md) · [Retained arithmetic controls](check-flight.mjs)

## Runs

One synthetic account. A starts with the deeper own stream. Each row names the **source** of the card. Thus B → A measures the send underway on A. Times in this record are milliseconds. There were 1,199 observed trusted Enter events in the two full runs (299 for B in the first, 300 in each other direction). Every observed card arrived and the number of input calls and keydowns matched. The pilot is separate.

| Run | Source | Busy | Cards | Uploads | Pages | Mean pickup | p95 pickup | p95 Enter to display | Pending at stop | Missing after drain |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [pilot](pilotflight.json) | A | [89.41%](pilotflight-host.json) | 75 | 41 | 41 | 188.4 | 391 | 1653 | 4 | 0 |
| [pilot](pilotflight.json) | B | [89.41%](pilotflight-host.json) | 75 | 53 | 42 | 354.4 | 782 | 1462 | 2 | 0 |
| [1](flight1.json) | A | [89.36%](flight1-host.json) | 300 | 144 | 139 | 328.2 | 805 | 2184 | 3 | 0 |
| [1](flight1.json) | B | [89.36%](flight1-host.json) | 299 | 182 | 132 | 520.4 | 1238 | 2233 | 2 | 0 |
| [2](flight2.json) | A | [84.45%](flight2-host.json) | 300 | 149 | 142 | 298.1 | 855 | 1910 | 4 | 0 |
| [2](flight2.json) | B | [84.45%](flight2-host.json) | 300 | 185 | 139 | 485.6 | 1133 | 2054 | 3 | 0 |

## What overlaps the pickup interval

**Already sending** and **later ties** are disjoint. After signal and in original tie are overlapping subsets of already sending. After progress, after yield and other tie divide the later ties by the immediately preceding turn, including idle results in other. Other sends were granted later with no receive due. Values are per-card means including zeroes. Rounded parts can differ slightly.

| Run | Source | Already sending | After signal | In original tie | Later ties | After progress | After yield | Other tie | Other sends | Total sending |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | A | 134.8 | 129.4 | 97.9 | 99 | 22.3 | 10.1 | 66.6 | 2.1 | 235.9 |
| 1 | B | 204.9 | 194.9 | 204.9 | 184.1 | 116.6 | 57.4 | 10 | 0.0 | 389 |
| 2 | A | 125.1 | 120.1 | 87.4 | 78.8 | 3 | 18.3 | 57.4 | 1.0 | 204.9 |
| 2 | B | 236.5 | 228 | 235.3 | 143.4 | 78.1 | 50.5 | 14.8 | 0.0 | 379.9 |

The first workspace signal after acceptance usually arrived during the send. Even starting the stopwatch there leaves 195–228 ms per B → A card. This is a timing coincidence with a workspace signal, without authenticated knowledge of this card. The next observed grant always went to receiving after an overlapping send. That turn did not always get this card's page.

| Run | Source | Cards | Positions | Sends | Tied cards | Tied sends | With hint | Next receives | Contains page | Wait on hit | p95 on hit |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | A | 183 | 88 | 87 | 142 | 68 | 179 | 183 | 134 | 221 | 469.4 |
| 1 | B | 212 | 128 | 124 | 212 | 124 | 209 | 212 | 191 | 289 | 554.8 |
| 2 | A | 172 | 83 | 82 | 117 | 56 | 165 | 172 | 140 | 218.2 | 383.1 |
| 2 | B | 226 | 134 | 129 | 223 | 127 | 219 | 226 | 206 | 313.9 | 547.3 |

Counts cover cards intersecting a previously chosen send, distinct incoming positions, distinct active sends, cards and sends for which the receiver was already due at send selection, cards with a subsequent signal before the send ended, and cards followed by a receive grant and by a grant containing this page respectively. Only the last two columns are conditional waits among the affected cards. The B → A original ties affected 435 of 438 such cards in 251 of 253 distinct sends. Several cards can encounter the same delay.

## Inside the unfinished send

Exclusive remaining time, per card including zeroes. First status is delivery state before preparation. Dispatch starts after submission preparation and stops before transport. Record includes everything between returning from transport and the final delivery status check.

| Run | Source | First status | Spool | Envelope | Submission | Dispatch | Network | Record | Final status | Other |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | A | 0.2 | 0.4 | 35.2 | 31.6 | 9.5 | 7.7 | 41.9 | 8.2 | 0 |
| 1 | B | 0.4 | 0.4 | 43.7 | 45.8 | 11.5 | 7.8 | 78.9 | 16.4 | 0 |
| 2 | A | 0.1 | 0.4 | 40.6 | 28.8 | 7.7 | 4.9 | 35.6 | 7 | 0 |
| 2 | B | 0.7 | 0.6 | 48.2 | 50 | 12 | 7.6 | 99.2 | 18.2 | 0 |

Beginning at the first content signal observed after service acceptance during that send, again including zeroes.

| Run | Source | First status | Spool | Envelope | Submission | Dispatch | Network | Record | Final status | Other |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | A | 0 | 0.4 | 32.9 | 30.3 | 9.3 | 7.6 | 40.8 | 8 | 0 |
| 1 | B | 0.4 | 0.2 | 39.1 | 43.3 | 11.2 | 7.7 | 76.7 | 16.2 | 0 |
| 2 | A | 0 | 0.2 | 37.8 | 28.6 | 7.6 | 4.9 | 34.2 | 6.9 | 0 |
| 2 | B | 0.2 | 0.5 | 44.3 | 48.4 | 11.7 | 7.6 | 97.4 | 17.8 | 0 |

Operation in progress **at acceptance**, in cards. Envelope preparation is the most common point of intersection. The later stages are still ahead of the card, explaining why reply handling can account for the most remaining time.

| Run | Source | First status | Spool | Envelope | Submission | Dispatch | Network | Record | Final status | Other |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | A | 9 | 5 | 90 | 28 | 6 | 4 | 35 | 6 | 0 |
| 1 | B | 3 | 7 | 93 | 50 | 11 | 3 | 38 | 7 | 0 |
| 2 | A | 5 | 8 | 107 | 8 | 4 | 0 | 30 | 10 | 0 |
| 2 | B | 11 | 2 | 120 | 42 | 8 | 3 | 30 | 10 | 0 |

## What could be moved behind one receive

For a successful send and a signal strictly before the next operation, show remaining work after envelope preparation, after submission preparation, and after the first available one. Every timing except Next p95 divides by **all** cards. Eligible excludes a tie at the original grant. Inclusive includes those ties, so a change going that far would have to protect the sender explicitly. Never add the columns. The last three columns refer to the inclusive either case and count distinct sends, cards whose target was in the next receive, and p95 of that following turn over distinct observed completed turns. No earlier receive was actually performed.

| Run | Source | Eligible cards | Envelope | Submission | Either | Inclusive cards | Envelope | Submission | Either | Distinct sends | Contained | Next p95 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | A | 37 | 20.4 | 15.2 | 22 | 122 | 62.3 | 52.6 | 74.1 | 58 | 87 | 283.1 |
| 1 | B | 0 | 0 | 0 | 0 | 143 | 86.5 | 88.8 | 120 | 84 | 131 | 338.2 |
| 2 | A | 47 | 20.9 | 15.3 | 23.3 | 121 | 64.5 | 45.4 | 70 | 59 | 95 | 292.5 |
| 2 | B | 1 | 0 | 0.4 | 0.4 | 169 | 114.9 | 107.2 | 143.8 | 101 | 153 | 382.2 |

On A → B, touching only sends selected without a due receive would move about 22–23 ms of work per card behind another turn. On B → A the corresponding figures are 0 and 0.4 ms. Even the wider scenario (120–144 ms on B → A) could delay that device's own outgoing writing. The next observed receive sometimes took hundreds of milliseconds. Neither the duration nor the contents of an earlier turn are known. Eligibility, current authority, cut, disk revision, earliest unresolved submission and publisher order would all need fresh checks. In particular a persisted submission makes self reconciliation relevant.

## Slowest five percent per run

Pickup selects the slowest acceptance-to-page observations. Arrival selects by Enter to peer display. Each timing here is a **mean within those 15 cards**, including zeroes. No percentiles have been subtracted.

| Run | Source | Tail | Cards | Pages | During send | Mean pickup | Already sending | Later ties | After progress | After yield | Untied either | Inclusive either |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | A | Pickup | 15 | 6 | 13 | 1002.9 | 270.2 | 534.6 | 0 | 52.1 | 0 | 145.6 |
| 1 | A | Arrival | 15 | 10 | 11 | 588.9 | 222 | 243.1 | 34.3 | 0 | 47.9 | 114.7 |
| 1 | B | Pickup | 15 | 7 | 4 | 1668.3 | 36.7 | 1034.9 | 502.8 | 532.1 | 0 | 0 |
| 1 | B | Arrival | 15 | 9 | 7 | 1494.1 | 95.5 | 876.4 | 394.1 | 482.2 | 0 | 42.3 |
| 2 | A | Pickup | 15 | 7 | 10 | 1030.4 | 268.9 | 473.1 | 0 | 0 | 0 | 124.5 |
| 2 | A | Arrival | 15 | 11 | 11 | 720.9 | 191.5 | 338.8 | 0 | 60 | 18.7 | 83.4 |
| 2 | B | Pickup | 15 | 9 | 5 | 1523.4 | 427.2 | 872.2 | 390.4 | 445.2 | 0 | 282.1 |
| 2 | B | Arrival | 15 | 11 | 8 | 1322.9 | 483 | 653.7 | 284.6 | 369.1 | 0 | 328.3 |

The slowest B → A pickups spent 872–1,035 ms in later tied sends, while their overlap with an already-running send varied from 37 to 427 ms. Treat individual tails cautiously. Those 15 cards shared only seven or nine pages. A scheduling change aimed exclusively at interruption misses much of this delay. Shortening a send helps both kinds of overlap while retaining the existing fairness constraints.

Host activity varied. These are loopback trials with a shared machine and fixed publisher roles. No phone, network shaping, service workload comparison, CPU attribution or user-account observations. All timing partitions were checked at full precision before disposal. Run `node check-flight.mjs` to recheck the saved bounds and rounded totals.
