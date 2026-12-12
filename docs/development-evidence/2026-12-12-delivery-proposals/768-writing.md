# Phase 768. Two devices writing simultaneously

**Keep the change.** All 2,400 cards reached the other device. Peer p95 fell by 595 and 400 ms from A to B, and by 403 and 404 ms from B to A. These are paired improvements of 12–25%. A fixed send also improved in both orders. Two comparisons on one machine cannot predict the improvement on a phone.

Use the [phase 766 procedure](../2026-12-11-send-storage/766-writing.md) on the same host and saved phase 686 starting state. Two foreground Chromium profiles press Enter every 400 ms for two minutes each. A starts with 1,000 uploads and B with 101. Each arm gets fresh browser and service copies. Both builds enable automatic history and Worker timing. The control is the same diagnostic client as the phase 766 candidate. Each pair uses the same service implementation on loopback. The reversed pair helps expose timing drift. No network delay, artificial CPU slowdown or phone.

## Card arrival

In milliseconds, from trusted Enter on the source to first observed saved card in the peer DOM. Uploads are distinct card-bearing positions. Pickup runs from service acceptance to the receiving Worker having the page in hand. Individual p95 values do not add.

| Run | Direction | Cards | Uploads | Enter to submit p95 | Pickup p95 | Arrival median | Arrival p95 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Control 1](propa1.json) | A → B | 300 | 141 | 1,447 | 1,131 | 1,308 | 2,401 |
|  | B → A | 300 | 179 | 1,072 | 2,437 | 2,068 | 3,264 |
| [Candidate 1](propb1.json) | A → B | 300 | 154 | 1,268 | 623 | 1,090 | 1,806 |
|  | B → A | 300 | 198 | 927 | 2,035 | 1,511 | 2,861 |
| [Candidate 2](propb2.json) | A → B | 300 | 151 | 1,297 | 897 | 1,110 | 2,031 |
|  | B → A | 300 | 190 | 947 | 2,179 | 1,855 | 3,004 |
| [Control 2](propa2.json) | A → B | 300 | 136 | 1,471 | 1,062 | 1,295 | 2,431 |
|  | B → A | 300 | 176 | 1,008 | 2,384 | 2,166 | 3,408 |

## Successful send turns

Rounded means in ms and bytes. Local is sendStep minus sendNetwork using rounded counters. Loads and proposal checks overlap. Each turn can include unrelated work in the same Worker. The copy counter measures only record copies. These counts include successful non-card sends.

| Run | Sender | Progress turns | Both checks | Record bytes copied | In loads | Local | Send |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | A | 144 | 105 | 11,238,538 | 390 | 613 | 624 |
|  | B | 182 | 78 | 13,256,136 | 268 | 428 | 442 |
| Candidate 1 | A | 158 | 25 | 8,630 | 358 | 502 | 512 |
|  | B | 202 | 21 | 7,339 | 251 | 351 | 361 |
| Candidate 2 | A | 155 | 26 | 8,708 | 368 | 523 | 534 |
|  | B | 194 | 22 | 7,495 | 253 | 361 | 373 |
| Control 2 | A | 140 | 110 | 11,143,572 | 400 | 633 | 644 |
|  | B | 180 | 82 | 13,287,918 | 263 | 430 | 442 |

## Trade-offs and remaining wait

* For 600 cards in each run, the control used 320 and 312 card-bearing uploads, the candidate 352 and 341. The candidate consumed about 10% more positions at this sustained cadence. More positions mean more history to maintain. There was no change to the publication timers, batch limits or allocation policy. The 1,024-position trigger may arrive sooner under this load.
* In the candidate, the 15 slowest B cards still spent 2,211 and 2,472 ms on average waiting between service acceptance and pickup. A was sending for 1,573 and 1,587 ms of those intervals. Overlap includes awaits and does not prove that the entire wait can be removed.
* This run does not establish a local typing improvement. The final 30-second window on A had a local saved-card p95 of 65 and 66 ms for control and 61 and 90 ms for candidate. B had 64 and 71 ms for control and 65 and 67 ms for candidate. These measure DOM availability after Enter, not paint or the time to display a key.
* In the two candidate runs A spent 228 and 236 ms on average preparing the envelope. Within a productive send, all loads together took 358 and 368 ms. Timers overlap. A useful next comparison is source selection and allocation inside envelope preparation with identical saved sources, followed by simultaneous writers. Keep the fresh publication predicate and the independent source ordering, admission and attempt checks.

The [aggregate check](check-proposals.mjs) recomputes the reported comparisons and checks that every counted input arrived. Reproduce the fixed arm with [the selected fixture](README.md) and the two-writer arm with LAB_FIXED_ROOT and LAB_FIXED_PROBE unset, LAB_ARRIVAL=1 and LAB_STEADY_SECONDS=120. Both use VITE_ACCOUNT_LEDGER_PROFILE=1 when building. Leave LAB_STEADY_WRITER unset.
