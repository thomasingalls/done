# Phase 771. Two devices writing simultaneously

**Keep this as a separate candidate.** All 4,798 cards arrived. Envelope time, local send time and median peer arrival improved in each of the four pairs in both directions. But the slower B → A direction had a higher p95 in three pairs, including both run orders. The fourth pair reversed that difference. This leaves an unresolved risk to slow arrivals. These comparisons do not establish that the candidate caused a regression.

| Candidate minus control, ms | Pair 1 | Pair 2 | Pair 3 | Pair 4 |
| --- | ---: | ---: | ---: | ---: |
| A mean envelope | −39 | −29 | −49 | −64 |
| B mean envelope | −7 | −7 | −10 | −17 |
| A → B arrival median | −94 | −46 | −25 | −137 |
| B → A arrival median | −117 | −137 | −100 | −501 |
| A → B arrival p95 | −78 | +292 | −152 | −214 |
| B → A arrival p95 | +78 | +175 | +258 | −399 |

Control 3 submitted 299 cards in each direction during its wall-clock window. Every other run submitted 300 per direction. The total shortfall of two inputs was in generation. Nothing was missing after drain.

Use the [phase 766 procedure](../2026-12-11-send-storage/766-writing.md) on the same host and saved phase 686 starting state. Two foreground Chromium profiles press Enter every 400 ms for two minutes each. A starts with 1,000 uploads and B with 101. Each arm gets fresh browser and service copies. Both builds enable automatic history and Worker timing. The control is the same diagnostic client as the phase 768 candidate. Each pair uses the same service implementation on loopback. Reversing the run order helps expose timing drift. No network delay, artificial CPU slowdown or phone.

## Card arrival

In milliseconds, from trusted Enter on the source to first observed saved card in the peer DOM. Uploads are distinct card-bearing positions. Pickup runs from service acceptance to the receiving Worker having the page in hand. Individual p95 values do not add.

| Run | Direction | Cards | Uploads | Enter to submit p95 | Pickup p95 | Arrival median | Arrival p95 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [Control 1](enva1.json) | A → B | 300 | 152 | 1,225 | 792 | 1,178 | 1,870 |
|  | B → A | 300 | 191 | 906 | 2,084 | 1,836 | 2,842 |
| [Candidate 1](envb1.json) | A → B | 300 | 154 | 1,070 | 700 | 1,084 | 1,792 |
|  | B → A | 300 | 191 | 843 | 2,006 | 1,719 | 2,920 |
| [Candidate 2](envb2.json) | A → B | 300 | 151 | 1,273 | 984 | 1,166 | 2,294 |
|  | B → A | 300 | 183 | 965 | 2,250 | 1,763 | 3,085 |
| [Control 2](enva2.json) | A → B | 300 | 150 | 1,286 | 906 | 1,212 | 2,002 |
|  | B → A | 300 | 188 | 912 | 2,029 | 1,900 | 2,910 |
| [Candidate 3](envb3.json) | A → B | 300 | 151 | 1,280 | 888 | 1,150 | 2,045 |
|  | B → A | 300 | 188 | 934 | 2,548 | 1,734 | 3,421 |
| [Control 3](enva3.json) | A → B | 299 | 147 | 1,338 | 895 | 1,175 | 2,197 |
|  | B → A | 299 | 192 | 949 | 2,419 | 1,834 | 3,163 |
| [Control 4](enva4.json) | A → B | 300 | 151 | 1,233 | 943 | 1,168 | 2,071 |
|  | B → A | 300 | 189 | 930 | 2,046 | 1,801 | 2,850 |
| [Candidate 4](envb4.json) | A → B | 300 | 161 | 1,001 | 810 | 1,031 | 1,857 |
|  | B → A | 300 | 200 | 864 | 1,577 | 1,300 | 2,451 |

## Successful send turns

Rounded means in ms. Local is sendStep minus sendNetwork using rounded counters. Envelope, projection and load times overlap. Each turn can include unrelated work in the same Worker. The reporter rounds each mean to whole milliseconds and omits zeros. Selection below half a millisecond is shown as <0.5. These counts include successful non-card sends.

| Run | Sender | Progress turns | Envelope | Selection | Projections | In loads | Local | Send |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | A | 155 | 240 | 33 | 51 | 370 | 525 | 535 |
|  | B | 194 | 165 | 10 | 21 | 258 | 364 | 377 |
| Candidate 1 | A | 156 | 201 | <0.5 | 43 | 374 | 496 | 507 |
|  | B | 193 | 158 | <0.5 | 19 | 253 | 353 | 365 |
| Candidate 2 | A | 155 | 209 | <0.5 | 44 | 387 | 507 | 518 |
|  | B | 187 | 164 | <0.5 | 19 | 270 | 371 | 382 |
| Control 2 | A | 154 | 238 | 32 | 51 | 372 | 525 | 536 |
|  | B | 192 | 171 | 11 | 21 | 264 | 375 | 387 |
| Candidate 3 | A | 154 | 201 | <0.5 | 44 | 368 | 492 | 503 |
|  | B | 191 | 160 | <0.5 | 19 | 260 | 361 | 376 |
| Control 3 | A | 150 | 250 | 34 | 51 | 387 | 545 | 558 |
|  | B | 195 | 170 | 10 | 21 | 258 | 368 | 381 |
| Control 4 | A | 154 | 251 | 34 | 50 | 379 | 532 | 543 |
|  | B | 192 | 169 | 10 | 20 | 263 | 372 | 385 |
| Candidate 4 | A | 164 | 187 | <0.5 | 41 | 343 | 454 | 464 |
|  | B | 203 | 152 | <0.5 | 18 | 247 | 338 | 349 |

## Slowest five percent of B → A arrivals

Times in ms, using the same 15 cards for each component within a run. Overlap is elapsed time spent in the receiving device’s send and receive operations between commit and pickup, including waits inside them. It is not a CPU measure. The 30-second columns are separate arrival p95s for the four successive typing windows.

| Run | Total mean | Enter to submit | Commit to pickup | Overlap sending | Overlap receiving | 0–30 s | 30–60 s | 60–90 s | 90–120 s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | 3,147 | 694 | 2,299 | 1,414 | 881 | 2,047 | 3,110 | 2,838 | 2,971 |
| Candidate 1 | 3,224 | 621 | 2,425 | 1,414 | 1,009 | 1,409 | 3,318 | 2,659 | 2,952 |
| Control 2 | 3,290 | 689 | 2,253 | 1,438 | 813 | 1,975 | 3,457 | 2,919 | 2,996 |
| Candidate 2 | 3,475 | 665 | 2,643 | 2,065 | 574 | 2,014 | 3,586 | 2,880 | 3,264 |
| Control 3 | 3,443 | 708 | 2,553 | 2,058 | 492 | 1,799 | 3,281 | 2,853 | 3,564 |
| Candidate 3 | 4,353 | 891 | 3,059 | 1,558 | 1,499 | 1,530 | 4,845 | 3,004 | 3,421 |
| Control 4 | 3,505 | 652 | 2,707 | 2,197 | 507 | 2,154 | 4,117 | 2,476 | 2,613 |
| Candidate 4 | 2,685 | 691 | 1,813 | 1,352 | 457 | 1,404 | 1,824 | 2,437 | 2,854 |

## What the long waits include

For the slowest 15 B cards in each candidate run, acceptance to pickup averaged 1.81–3.06 seconds. A was busy sending its own work for 1.35–2.07 seconds of that interval. The corresponding control ranges were 2.25–2.71 and 1.41–2.20 seconds. These are averages over slow cards in each run, so they cannot be added to component p95s. The clock stops at page availability and includes any wait for a receive turn. The measurements do not separate scheduling, discovery, waiting for the service and handling earlier pages.

The fourth pair is influential. B → A p95 averaged 2,941 ms on the four control runs and 2,969 on the four candidate runs. The small difference between those averages hides the three adverse pairs and the large favorable one. The candidate used 1,379 card-bearing positions for 2,400 cards, compared with 1,360 for 2,398 in the controls. Both contention and the timing of maintenance can vary even from identical starting states. This experiment did not isolate the effect of maintenance.

A useful next probe would record, for each accepted position, when the receiver first had a pending hint, when its next receive turn was due and granted, which publisher it checked, whether it yielded for a send, and when it actually requested the page. Separate any history-maintenance holds. Use aggregate timings only. The driver alternates lanes that are both due, and a receive sweep can give a due sender its turn after an idle check. The current trace cannot tell which of those events delayed a particular page.

## Interpreting the comparison

The first four runs used control, candidate, candidate, control. B → A p95 was higher in both pairs, even as the median and local work fell. Before deciding whether to carry this into the application, I added one confirmation block with the opposite order, candidate, control, control, candidate. All eight results are retained. The control for each numbered pair is the same diagnostic client as the phase 768 candidate. Both arms use the same release settings and generated service starting point. Each run restores freshly copied profiles. No user data, request logging, network delay, phone or CPU slowdown.

The [arithmetic check](check-envelopes.mjs) validates the matched fixed-history load counts, simulated inputs, observed keydowns, local saves, arrivals and delivery after drain. Each run contributes its own median and p95. Averages across those figures weight runs equally. The percentiles are never pooled and the clocks for individual components can overlap. A peer arrival measures the first saved-card DOM observation. It does not time paint.

Reproduce with the [simultaneous procedure](../2026-12-12-delivery-proposals/768-writing.md). Use LAB_STEADY_SECONDS=120, LAB_ARRIVAL=1 and VITE_ACCOUNT_LEDGER_PROFILE=1 with no LAB_FIXED_ROOT, LAB_FIXED_PROBE or LAB_STEADY_WRITER. The fixed and two-writer bundles differ only in diagnostic instrumentation within each arm.
