# Phase 827 · An overdue replay repeatedly starts a physical scan

**The timestamp repair works.** The product check completed on both profiles after short and sustained writing. A separate problem remains while both people type. The independent replay stays due, repeatedly triggering a scan even when the rolling scan has just finished. In the detailed run, the physical-only jobs spent 33.27 of 40.57 combined device-seconds in the transaction checking the counter and store shape.

[Clock repair](824-clock.md) · [Browser comparisons](825-browser.md) · [Scan questions](826-plan.md) · [Detailed trace](auscan120.json) · [Host](auscan120-host.json) · [Recompute](check-scans.mjs)

## How the repetition starts

1. [Ordinary loads](../../../src/crdt/contentStore.ts) already check one batch of up to 16 old rows, subject to the 128 KiB rule. [A rolling pass](../../../src/crdt/warmContent.ts) ends at a fixed target. Its own deadline is 256 appended rows or five minutes. Ordinary reads and background checks both advance this cursor.
2. [The independent semantic check](../../../src/crdt/accountReceive.ts) has its own pressure. Completing the physical pass resets the rolling counter only. [The scheduler](../../../src/crdt/warmAuditScheduler.ts) sees the maximum of the two pressures. At 1,024 rows or logical positions, a job can start even during input. In the measured accounts the row counter for semantic verification reached the threshold first. Neither device reached 256 outstanding rolling rows or 1,024 logical positions in the measured writing jobs.
3. [Each background turn](../../../src/crdt/accountCapture.ts) calls the physical checker first. Only the background turn that finishes a pass proceeds to the semantic attempt. A foreground read can finish it instead. In either case the rolling cursor is back at zero. If foreground work interrupts the semantic attempt, the semantic pressure stays high, and the next background job starts another scan or picks up one already underway. The interruption is correct. The coupling of the two jobs is expensive.

## Measured during 120 seconds of writing

Two generated desktop Chromium profiles submitted 299 cards each. All 598 arrived in both the ordinary repaired trial and its separate detailed repeat. A physical-only job here is a settled background job that did not reach the authority step for replay or request a full read. Attribute by queue grant during typing. Counts and durations exclude ordinary foreground scans and exclude the final background jobs that reached a reference attempt.

| Detailed repeat | A | B |
| --- | ---: | ---: |
| First physical-only job, seconds after typing began | 63.59 | 60.08 |
| Physical-only jobs | 4,827 | 8,796 |
| Rolling scan itself due at entry | 0 | 0 |
| Forced solely by outstanding semantic row pressure | 4,827 | 8,796 |
| Peak rolling / semantic rows | 104 / 1,883 | 68 / 1,983 |
| Peak semantic positions | 185 | 164 |
| Time occupying storage queue, s | 18.36 | 22.21 |
| Counter and shape transaction, s | 15.67 | 17.60 |
| Counter authentication, s | 0.15 | 0.24 |
| Bounded row read and comparison, s | 2.44 | 4.21 |
| Other, s | 0.10 | 0.16 |
| Jobs interrupted without advancing / seconds spent | 1,036 / 3.22 | 1,379 / 3.09 |
| Already pending at grant / seconds spent | 121 / 0.014 | 171 / 0.019 |

The last two rows overlap. Avoiding grants with existing pending work alone would save very little. Most time went to jobs that advanced the cursor successfully. The [less detailed repeat](825-browser.md) measured 18.81 and 22.90 seconds, consistent with the extra instrumentation leaving the problem visible.

| Whole passes involving some background work, including their foreground slices | A | B |
| --- | ---: | ---: |
| Passes completed during typing | 10 | 38 |
| Ended on other loads without starting replay | 2 | 6 |
| Ended on background work, reached reference attempt | 8 | 32 |
| Of those, interrupted for queued work | 8 | 32 |
| Reference jobs, additional seconds | 0.44 | 2.49 |
| First → last target in same view | 8,175 → 8,921 | 3,678 → 4,652 |
| Rows rechecked from previous targets, first pass excluded | 76,594 | 153,014 |
| Rows newly in scope after first target | 746 | 974 |

Across consecutive targets in the same view 229,608 of 231,328 rows (99.3%) were already within the preceding pass. That counts overlapping positions, not proof the disk bytes remained identical. The scope includes foreground and background reads. It cannot be used to claim 99.3% of the time could be saved.

A reached independent equality 9.25 seconds after typing stopped. It yielded once to capture during drain and again to a flush during quiet, then completed. B finished after 2.42 seconds. No triple timers. The longest overlaps with a new foreground storage request during typing were 18.0 and 35.9 ms. These are queue observations, not the time a key waited. Peer-arrival p95 was 1,805 and 1,915 ms. There is no basis here for claiming a phone result or a general change in sync speed.

## Why the transaction costs so much

Within the shape transactions, intervals leading up to delivery of the three stores' count callbacks or interruption during those intervals took 10.91 and 11.11 seconds. The browser may batch native work or delay callback delivery. To isolate the cost, the [calibration](shape-cost.mjs) used a fresh Chromium page, intercepted all networking, generated three stores of evenly distributed 512-byte values, and rotated three transaction variants. Each variant reads the metadata row and counts the metadata store. The table varies counts and first/last key cursors for the three data stores only. Six warm-up rounds, 60 retained observations per cell. [Raw samples](shape-calibration.json).

| Total rows | Counts and bounds, median / p95 ms | Bounds alone | Counts alone |
| ---: | ---: | ---: | ---: |
| 1,024 | 0.7 / 0.8 | 0.3 / 0.4 | 0.6 / 0.7 |
| 4,096 | 1.8 / 1.9 | 0.3 / 0.4 | 1.7 / 1.8 |
| 8,192 | 3.1 / 3.9 | 0.3 / 0.6 | 3.1 / 3.8 |
| 32,768 | 10.5 / 11.5 | 0.4 / 0.6 | 10.4 / 11.2 |

Counting grows with history on this browser. The calibration omits real ciphertext, HMAC verification, competing traffic and the Worker. It is an attribution control only. Bounds alone miss a missing interior row. The same cost also appears in ordinary upload preparation. Across 167 and 187 completed pairs, the seven envelope and three submission shape reads averaged a combined 34.87 and 20.42 ms per pair. These are separate from the background totals.

## Next bounded experiment

Separate scheduling of a physical scan from scheduling of a semantic retry on the ordinary owner first. Keep both due states and the forced attempt at 1,024. After a completed physical pass, retain only the fact that the semantic attempt is pending. A foreground finish should wake that attempt too. Never retain a partial replay as verification. A retry should run the fresh authority and independent full storage check, with a bounded delay after interruption and a prompt wake at quiet. Running full reads continuously in place of continuous slices could be worse.

Preserve the rolling check on each warm load, the physical deadline and forced progress during activity. Do not waive authentication, current shape, exact evidence, owner lifetime, suspension or resume checks. A full reference read can currently rebuild a view on a differing row. It must not bypass a refusal the original physical path would have produced. Test damaged interior rows and changed counters, resume, replacement, input priority, a foreground last slice and sustained writes. Compare attempts, completion, bytes, occupancy and foreground delays before adopting. Keep reduced-baseline oracle scheduling separate until measured. No policy change in these patches.

## Reproduction and limits

Use [phase 825](825-browser.md) with patch 0227 and 120 seconds. Diagnostic Worker SHA-256 `c7abf2c3c22e1c8c72d949c2a82d72452e62c44c7cd24b20087072f61e91654c`. Both runs used 40 ms simulated latency each way and a 45-second observation after drain. Detailed host busy time was 42.98%. Run `node shape-cost.mjs` to print a new independent calibration, or `node check-scans.mjs` in this directory to recompute the recorded summaries without a browser. The earlier run lacks view ordinals, so target overlap is reported only for the detailed repeat.

The audit probe controls cover stage ordering, interrupted accounting, pressure thresholds and missing markers. Typechecking, formatting and lint passed for the repair and focused scripts. The 108 focused product tests, prior probe checks and 28 inventory tests passed. The pinned runtime census matches 555 sources. The wider plan still reports 619 unresolved obligations out of 1,197. No full validation campaign, account service change or deployment.
