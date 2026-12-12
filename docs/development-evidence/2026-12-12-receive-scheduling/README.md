# Phase 775. Receive scheduling during simultaneous writing

**The main delay was the receiving device doing its own sends.** In two full B → A runs that accounted for 824 of 1,152 ms and 1,055 of 1,442 ms per card on average. Only 203 and 242 ms came from finishing sends already chosen by the time the card was accepted. Another 621 and 813 ms came from sends granted afterward while a receive was also due. The next content signal was visible after a median of 6.9 and 7.4 ms. Almost all of the wait was inside active turns. The final target transport averaged 16 and 25 ms.

### Why some cards wait for multiple turns

1. B produced 192 and 172 card-bearing positions while A produced 148 and 135. A has the deeper initial history. The profiles, device roles and workload are fixed, so the comparison does not isolate which difference caused that imbalance.
2. A can be busy sending when B publishes. The [content notification](../../../src/crdt/accountReceive.ts#L5156) wakes receiving but supplies no trusted position. At [selection](../../../src/crdt/accountReceive.ts#L1773) the next range is bounded by the tip A previously verified. With no known backlog, [the width is one](../../../src/crdt/receiveSelection.ts#L12). Even after the signal, the resulting read may stop short of the card. In 241 and 243 cases a short read began preparation after a signal.
3. A verified page makes progress and updates the observed tip. [The scheduler](../../../src/crdt/accountSyncDriver.ts#L283) makes receive due immediately after progress and alternates when both lanes are due. The new send can occupy a whole turn before A asks again. For 228 of 300 and 252 of 299 B → A cards, a send won such a tie immediately after a productive read whose final primary range could not reach the waiting position. These specific sends accounted for 446 and 581 ms per card averaged across **all** B → A cards. The corresponding figures were only 41 and 52 ms for A → B.
4. Every one of the slowest 15 B → A pickups in each run encountered that sequence, as did the slowest 15 by total arrival. The slowest pickups shared just nine and five pages. Even a small sample can expose the scheduling sequence. Its frequency and effect on p95 are less certain. An additional [mid-sweep yield](../../../src/crdt/accountSyncDriver.ts#L606) occurred on 12 and 11 of those 15 pickup waits. Self reads used only 97 and 64 ms of those waits directly, but a yield can let another long send start.

### Next experiment

Try **one wider primary peer request** when a fresh content hint is pending, still starting at the authenticated cursor. Keep the existing turn order for the comparison. In 245 and 257 B → A waits a short request had the target within four positions of its cursor. This is potential reach, not a promise that those positions could have been returned, verified or displayed together.

Use at most four positions within remaining publisher credit. Never guess a later starting cursor or speculatively issue another range beyond the verified tip. Preserve self reconciliation, publisher rotation, byte limits, single-position fallback, authority checks, signature and prefix checks, exact retained originals and cold replay. A hint permits no admission. The [original range policy](../../performance-experiments/2026-10-29-worker-catchup/phase285/README.md) and [width tests](../../../test/receiveEightTurn.test.ts#L18) deliberately kept probes at one. This proposal needs a separate experiment that exercises empty, partial, oversized, expired and conflicting replies. Check [the owned allowance](../../../src/crdt/accountReceive.ts#L1871) as well as wire width. Widening the wire alone may still leave additional positions for later turns.

Compare the exact short-read-then-send count, time to durable receipt and to display, both writers' submit delays, total service work and fairness with a quiet third publisher. A wider read may extend verification, and prefetched pages can make pickup look faster without improving display. If the ties persist, test one bounded continuation after verified progress separately, with a ceiling on how long a due sender waits. No such change was made here.

[Four-pair envelope repeat](773-repeat.md) · [Boundaries, definitions and reproduction](774-probe.md) · [Aggregate checks](check-pickup.mjs)

## Runs

Same saved phase 686 starting point with 1,000 uploads for A and 101 for B. Writers on separate foreground Chromium profiles press Enter every 400 ms for two minutes on loopback. The 30-second pilot checked the instrumentation and is reported separately. Both complete runs used the runtime through patch 0170, automatic history and all existing checks enabled, plus the same diagnostic Worker. Counts are cards, distinct uploaded positions containing them, and distinct page observations. Signals count cards with a subsequent workspace content signal before pickup. Signal times condition on seeing one. The signal cannot be tied to a specific card. All durations in ms.

| Run | Host busy | Cards | Positions | Pages | Arrival p50 | p95 | Pickup p50 | p95 | Signals | Signal p50 | p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [Pilot](pilotpickup.json) A → B | [73.4%](pilotpickup-host.json) | 75 | 41 | 41 | 951 | 1666 | 249 | 519 | 75 | 3.3 | 9.7 |
| [Pilot](pilotpickup.json) B → A | [73.4%](pilotpickup-host.json) | 75 | 55 | 48 | 1368 | 2137 | 719 | 1294 | 75 | 4.7 | 24.8 |
| [1](pickup1.json) A → B | [80.6%](pickup1-host.json) | 300 | 148 | 147 | 1247 | 2216 | 306 | 1018 | 300 | 4.6 | 12.2 |
| [1](pickup1.json) B → A | [80.6%](pickup1-host.json) | 300 | 192 | 155 | 1847 | 3176 | 1065 | 2272 | 300 | 6.9 | 26.4 |
| [2](pickup2.json) A → B | [89.9%](pickup2-host.json) | 300 | 135 | 134 | 1305 | 2910 | 300 | 1480 | 300 | 5.5 | 20.8 |
| [2](pickup2.json) B → A | [89.9%](pickup2-host.json) | 299 | 172 | 131 | 2208 | 3607 | 1368 | 2676 | 299 | 7.4 | 36.7 |

## Accounting for pickup

Each group reports means across **the same cards**. Pickup means the 15 slowest by pickup. Arrival means the 15 slowest by Enter to peer DOM. These can be different cards. Repeated pages and scheduling choices contribute once per waiting card. The numbers describe time spent waiting for work, including any delays within it. They cannot establish the savings from eliminating a turn.

| Run and group | Cards | Pages | Wait | Own send | Authority + history | Self read | Earlier peer work | Target fetch | Of which transport | Other receive | Outside turns |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 A → B All | 300 | 147 | 395 | 285 | 15 | 23 | 23 | 29 | 10 | 19 | 1 |
| 1 A → B Pickup | 15 | 7 | 1311 | 1044 | 52 | 57 | 92 | 33 | 14 | 32 | 2 |
| 1 A → B Arrival | 15 | 12 | 1086 | 867 | 26 | 31 | 90 | 35 | 14 | 35 | 1 |
| 1 B → A All | 300 | 155 | 1152 | 824 | 33 | 19 | 200 | 36 | 16 | 39 | 2 |
| 1 B → A Pickup | 15 | 9 | 2547 | 1709 | 45 | 97 | 581 | 54 | 31 | 60 | 3 |
| 1 B → A Arrival | 15 | 11 | 2377 | 1627 | 78 | 83 | 468 | 55 | 34 | 63 | 3 |
| 2 A → B All | 300 | 134 | 451 | 311 | 20 | 30 | 34 | 33 | 13 | 22 | 1 |
| 2 A → B Pickup | 15 | 6 | 1655 | 1281 | 85 | 151 | 43 | 55 | 15 | 39 | 1 |
| 2 A → B Arrival | 15 | 8 | 1035 | 812 | 47 | 79 | 39 | 30 | 12 | 27 | 2 |
| 2 B → A All | 299 | 131 | 1442 | 1055 | 40 | 21 | 227 | 49 | 25 | 48 | 3 |
| 2 B → A Pickup | 15 | 5 | 3500 | 2860 | 135 | 64 | 336 | 42 | 21 | 59 | 4 |
| 2 B → A Arrival | 15 | 6 | 3436 | 2824 | 113 | 70 | 322 | 45 | 22 | 61 | 4 |

The target includes its own preparation, request and return or retrieval of a retained page. Earlier peer work covers previous fetches, verification, persistence and publication through turn end or the next prepare. Other receive includes the sweep and status prelude. Outside turns is the residual computed before rounding the displayed columns to whole milliseconds. Rounding can move a total by a few ms.

## When the receiver gives time to its own send

The first four timing columns split send overlap by the observed scheduler decision. Already chosen covers a send granted before acceptance. Both due covers later grants when the receive lane was eligible and due as well. Other covers later grants without a due receive. After short is the subset of both due immediately following a productive receive whose final primary request could not extend to this card. That request must have begun transport after the commit. The count columns are numbers of cards experiencing the condition at least once. Yield means an idle read explicitly gave a due sender its turn mid-sweep.

| Run and group | Own send ms | Already chosen | Both due | Other | After short | Both due cards | After short cards | Multiple sends | Yield |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 A → B All | 285 | 134 | 151 | 0 | 41 | 108 | 23 | 53 | 7 |
| 1 A → B Pickup | 1044 | 363 | 681 | 0 | 363 | 15 | 7 | 15 | 2 |
| 1 A → B Arrival | 867 | 321 | 546 | 0 | 365 | 12 | 7 | 11 | 1 |
| 1 B → A All | 824 | 203 | 621 | 0 | 446 | 245 | 228 | 205 | 49 |
| 1 B → A Pickup | 1709 | 156 | 1553 | 0 | 731 | 15 | 15 | 15 | 12 |
| 1 B → A Arrival | 1627 | 175 | 1453 | 0 | 738 | 15 | 15 | 14 | 10 |
| 2 A → B All | 311 | 138 | 174 | 0 | 52 | 91 | 29 | 58 | 14 |
| 2 A → B Pickup | 1281 | 376 | 905 | 0 | 120 | 15 | 3 | 15 | 0 |
| 2 A → B Arrival | 812 | 202 | 610 | 0 | 98 | 10 | 2 | 9 | 0 |
| 2 B → A All | 1055 | 242 | 813 | 0 | 581 | 263 | 252 | 237 | 70 |
| 2 B → A Pickup | 2860 | 783 | 2077 | 0 | 1419 | 15 | 15 | 15 | 11 |
| 2 B → A Arrival | 2824 | 859 | 1965 | 0 | 1352 | 15 | 15 | 15 | 12 |

## Which reads fell short

Short, after signal, beyond tip and within four count cards with at least one preceding short primary range. After signal requires that its preparation started after the next signal. Beyond tip means the card lay beyond the then-known observed position. Within four means the position was among the next four from that request's cursor. A card can encounter several reads, so these conditions need not hold on the same one. The final request can then have the position within its observed tip (known) or ask for a single position (width 1). Multiple ties counts cards waiting through at least two subsequent send grants with both directions due. Retry counts intervening receive turns ending unknown, expired or paused.

| Run and group | Short | After signal | Beyond tip | Within four | Known | Width 1 | Signals | Multiple ties | Retry |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 A → B All | 28 | 25 | 28 | 28 | 30 | 239 | 300 | 5 | 0 |
| 1 A → B Pickup | 7 | 7 | 7 | 7 | 7 | 12 | 15 | 2 | 0 |
| 1 A → B Arrival | 7 | 6 | 7 | 7 | 7 | 13 | 15 | 1 | 0 |
| 1 B → A All | 250 | 241 | 249 | 245 | 256 | 190 | 300 | 70 | 0 |
| 1 B → A Pickup | 15 | 15 | 15 | 15 | 15 | 6 | 15 | 13 | 0 |
| 1 B → A Arrival | 15 | 14 | 15 | 15 | 15 | 4 | 15 | 12 | 0 |
| 2 A → B All | 39 | 34 | 39 | 39 | 43 | 249 | 300 | 9 | 0 |
| 2 A → B Pickup | 3 | 3 | 3 | 3 | 3 | 13 | 15 | 0 | 0 |
| 2 A → B Arrival | 2 | 2 | 2 | 2 | 2 | 13 | 15 | 0 | 0 |
| 2 B → A All | 264 | 243 | 264 | 257 | 268 | 164 | 299 | 102 | 0 |
| 2 B → A Pickup | 15 | 15 | 15 | 15 | 15 | 2 | 15 | 13 | 0 |
| 2 B → A Arrival | 15 | 15 | 15 | 15 | 15 | 4 | 15 | 13 | 0 |

## Inside the receiver's own sends

Clipped to the pickup interval, so a card can span work from several sends. The submission column covers preparation of the signed submission. The submit prelude includes selection and authority checks. Recording includes verification and storage of the reply. Each segment extends to the next boundary.

| Run and group | Delivery + spool status | Envelope | Submission | Submit prelude | Send transport | Record reply |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 A → B All | 24 | 101 | 64 | 15 | 11 | 70 |
| 1 A → B Pickup | 84 | 336 | 350 | 56 | 28 | 191 |
| 1 A → B Arrival | 73 | 257 | 315 | 43 | 23 | 157 |
| 1 B → A All | 92 | 316 | 147 | 35 | 20 | 215 |
| 1 B → A Pickup | 174 | 721 | 287 | 89 | 47 | 391 |
| 1 B → A Arrival | 160 | 687 | 269 | 89 | 44 | 378 |
| 2 A → B All | 27 | 121 | 53 | 16 | 21 | 73 |
| 2 A → B Pickup | 95 | 696 | 170 | 60 | 87 | 175 |
| 2 A → B Arrival | 65 | 430 | 102 | 43 | 55 | 118 |
| 2 B → A All | 107 | 434 | 175 | 48 | 33 | 258 |
| 2 B → A Pickup | 180 | 1620 | 347 | 162 | 118 | 434 |
| 2 B → A Arrival | 184 | 1623 | 347 | 137 | 102 | 431 |

## Checks and limits

All 1,199 generated cards in the full runs were observed locally and on the peer after drain. B produced 299 keydowns in the second two-minute run. The pilot delivered all 150. The pickup intervals matched the original independent lane overlaps and summed at full precision. The [arithmetic checks](check-pickup.mjs) also verify the retained rounded totals. The diagnostic build succeeded with existing dynamic import warnings. No full unit suite or release campaign.

The synthetic timeline checks, original arrival controls, repeat and pickup arithmetic, formatting and lint passed. The planning graph changed only for the six lab files, plus its manifest digest. The 555-source runtime census matched. All 28 focused inventory controls passed. The planning report retains 619 unresolved obligations of 1,197. No new release credit.

The envelope experiment remains separate at its documented base after 0173. It reproduced its recorded tree and reversed cleanly there in a disposable index. Applying it over 0175 directly fails on the changed inventory digest. Use its recorded base for comparison or regenerate that inventory if combining the two later.

These are two short instrumented trials, with overall host activity of 80.56% and 89.94%. The second was slower. No slowdowns were injected. The results cannot separate host contention from individual operations, identify a signal's exact source position, establish phone performance, or predict the counterfactual latency of a scheduling change. The original envelope repeat includes [one unsuccessful timing attempt](773-repeat.md) with no attributable boundary.
