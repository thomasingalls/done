# Phase 792 — Reusing an empty self check under simultaneous writing

**Keep the candidate separate.** Across four paired trials the reuse arm made 2,294 delivery read calls against 2,433 on the control, 139 fewer (5.7%). Only 41 selections actually skipped dispatch. There was no repeatable speedup. Median arrival took longer in all eight directional comparisons and p95 in seven. The control had 2,720 signed inner reads and the candidate 2,608, counting the 41 signatures prepared then erased. None of the dispatches in the steady workload reconciled a pending upload. All 4,800 cards reached the peer.

The deeper receiver A skipped just four dispatches. B skipped 37. Of the 570 self dispatches remaining, 273 carried a planned probe, 286 saw an advanced local cursor, four had no matching initial check and seven were past the original deadline. Of the candidate probes 184 supplied verified writing on the next selection, against 199 of 287 on the control. Every planned probe on a self check still required a real request. The number of opportunities can change with scheduling.

The difference in calls includes 92 fewer self reads and 54 fewer empty peer reads, offset by seven additional productive fresh peer reads. It cannot all be credited to skipping. Signed decisions from successful sending move the local cursor. The exact-cursor test disqualifies most apparently redundant standalone checks on this workload. The 41 skipped turns still occupied 650 ms in total preparing requests and doing the fresh checks. This is elapsed time, not CPU or a measure of input waiting.

## Interpretation

* B → A mean run p95 rose from 1,665 to 1,770 ms. Commit to page p95 rose by 100 ms. A → B mean run p95 rose from 1,708 to 1,790 ms. In that direction Enter to submission p95 rose by 76.5 ms while commit to page p95 fell by 14 ms. These are independent percentiles. They do not establish which individual cards were delayed.
* Host occupancy averaged 75.0% on control and 75.9% with reuse. The candidate ran on a busier host in the first three pairs. In the last it ran on a quieter host and both p95s were still higher. There is too little evidence to assign the slowdown to the optimization or the load. The direct saving is small, particularly on A, and the added state and reset paths need a stronger benefit.
* The next question is whether a contiguous extension by independently verified local acceptances can preserve the original deadline. [The self projection](../../../src/crdt/accountSyncState.ts) checks the prefix, accepted decisions and coverage. A higher number alone proves no continuity. Before testing any wider shortcut, establish that every step since the last check is that verified extension, including on baseline-backed stores. Keep real reads for any unresolved submission, changed retained basis, conflicting link, peer probe or expired deadline. This experiment does not authorize or implement that change.

[Plan](790-plan.md) · [Controls and reproduction](791-checks.md) · [Check the counts](check-credit.mjs)

The sequential record keeps the runtime from 0190. The optional phase 791 patch in the handoff applies after 0193. The separate phase 770 envelope candidate was never applied.

## Simultaneous writing

Both profiles enter a new card every 400 ms for two minutes on each disposable copy. Device A starts with 1,000 uploads and B with 101. Name the receiver below. A receives B’s writing. Times are milliseconds. Pair columns give reuse minus control. Means average run statistics, without pooling cards.

| Measure | Receiver | Control | Reuse | Pair 1 | Pair 2 | Pair 3 | Pair 4 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Read calls | A | 257.5 | 247.5 | -31 | -16 | -15 | +22 |
|  | B | 350.75 | 326 | -34 | -25 | -14 | -26 |
| Signed reads prepared | A | 285.25 | 279.25 | -26 | -10 | -14 | +26 |
|  | B | 394.75 | 372.75 | -31 | -21 | -9 | -27 |
| Self dispatches skipped | A | 0 | 1 | +0 | +1 | +0 | +3 |
|  | B | 0 | 9.25 | +7 | +12 | +11 | +7 |
| Self calls | A | 52.75 | 49.5 | -4 | -9 | -8 | +8 |
|  | B | 112.75 | 93 | -18 | -25 | -14 | -22 |
| Fresh peer checks with writing | A | 157.5 | 153.25 | -22 | +3 | -1 | +3 |
|  | B | 126 | 132 | -4 | +15 | +2 | +11 |
| Fresh empty peer checks | A | 47.25 | 44.75 | -5 | -10 | -6 | +11 |
|  | B | 112 | 101 | -12 | -15 | -2 | -15 |
| Peer probes sent with self | A | 27.75 | 30.75 | +5 | +5 | +1 | +1 |
|  | B | 44 | 37.5 | -4 | -8 | -6 | -8 |
| Useful on next selection | A | 12.5 | 13.5 | +7 | +5 | +1 | -9 |
|  | B | 37.25 | 32.5 | +1 | -5 | -9 | -6 |
| Uploads carrying test cards | A | 197 | 197 | -8 | +7 | -1 | +2 |
|  | B | 166.5 | 165.75 | -8 | +8 | -4 | +1 |
| Enter to peer p50 | A | 969.25 | 1004.75 | +80 | +46 | +10 | +6 |
|  | B | 973.5 | 1008.75 | +31 | +18 | +67 | +25 |
| Enter to peer p95 | A | 1664.75 | 1769.75 | +196 | +96 | +2 | +126 |
|  | B | 1708 | 1789.75 | +44 | -20 | +157 | +146 |
| Commit to page p95 | A | 815.25 | 915.25 | +141 | +18 | +51 | +190 |
|  | B | 667 | 653 | -62 | -28 | +60 | -26 |

## Read activity

Calls count single or batch fetch attempts in completed receive groups. Signed includes inner reads, probes and prepared self signatures discarded without dispatch. Peer progress and empty refer to fresh transport groups. Cached counts productive quiet originals. Reused time includes preparation, never a transport wait. Edge is unmatched transport starts.

| Trial | To | Calls | Signed | Skipped | Skip ms | Self | Probes | Used next | Peer progress | Peer empty | Cached | Positions | Decisions | Edge |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Control 1 | A | 252 | 273 | 0 | 0 | 46 | 21 | 5 | 166 | 40 | 5 | 200 | 0 | 0 |
|  | B | 342 | 381 | 0 | 0 | 107 | 39 | 30 | 129 | 106 | 30 | 168 | 0 | 0 |
| Reuse 1 | A | 221 | 247 | 0 | 0 | 42 | 26 | 12 | 144 | 35 | 12 | 192 | 0 | 0 |
|  | B | 308 | 350 | 7 | 136 | 89 | 35 | 31 | 125 | 94 | 31 | 160 | 0 | 0 |
| Reuse 2 | A | 261 | 297 | 1 | 14 | 54 | 35 | 16 | 157 | 50 | 16 | 205 | 0 | 0 |
|  | B | 342 | 394 | 12 | 182 | 97 | 40 | 34 | 138 | 107 | 34 | 176 | 0 | 0 |
| Control 2 | A | 277 | 307 | 0 | 0 | 63 | 30 | 11 | 154 | 60 | 11 | 198 | 0 | 0 |
|  | B | 367 | 415 | 0 | 0 | 122 | 48 | 39 | 123 | 122 | 39 | 168 | 0 | 0 |
| Reuse 3 | A | 242 | 271 | 0 | 0 | 45 | 29 | 14 | 156 | 41 | 14 | 199 | 0 | 0 |
|  | B | 332 | 381 | 11 | 173 | 96 | 38 | 32 | 129 | 107 | 32 | 167 | 0 | 1 |
| Control 3 | A | 257 | 285 | 0 | 0 | 53 | 28 | 13 | 157 | 47 | 13 | 201 | 0 | 0 |
|  | B | 346 | 390 | 0 | 0 | 110 | 44 | 41 | 127 | 109 | 41 | 172 | 0 | 0 |
| Control 4 | A | 244 | 276 | 0 | 0 | 49 | 32 | 21 | 153 | 42 | 21 | 201 | 0 | 0 |
|  | B | 348 | 393 | 0 | 0 | 112 | 45 | 39 | 125 | 111 | 39 | 169 | 0 | 0 |
| Reuse 4 | A | 266 | 302 | 3 | 46 | 57 | 33 | 12 | 156 | 53 | 12 | 204 | 0 | 0 |
|  | B | 322 | 366 | 7 | 99 | 90 | 37 | 33 | 136 | 96 | 33 | 172 | 0 | 0 |

## What still required a real self check

One reason per dispatch in the candidate, in priority order. A held probe takes precedence over a cursor change. The control had no shortcut. See the [classification and checks](791-checks.md).

| Trial | To | Unsettled | Probe | Initial | Expired | Position changed | Other sweep | Other | Unobserved |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Reuse 1 | A | 0 | 26 | 1 | 4 | 11 | 0 | 0 | 0 |
|  | B | 0 | 35 | 0 | 0 | 54 | 0 | 0 | 0 |
| Reuse 2 | A | 0 | 35 | 1 | 1 | 17 | 0 | 0 | 0 |
|  | B | 0 | 40 | 0 | 0 | 57 | 0 | 0 | 0 |
| Reuse 3 | A | 0 | 29 | 1 | 0 | 15 | 0 | 0 | 0 |
|  | B | 0 | 38 | 0 | 0 | 58 | 0 | 0 | 0 |
| Reuse 4 | A | 0 | 33 | 1 | 2 | 21 | 0 | 0 | 0 |
|  | B | 0 | 37 | 0 | 0 | 53 | 0 | 0 | 0 |

## End to end

Each row shows the number of cards, distinct uploads containing them, Enter to peer display, Enter to submission and acceptance to page. The p95s describe separate distributions and cannot be added.

| Trial | To | Cards | Local observed | Uploads | p50 | p95 | Enter to submit p95 | Commit to page p95 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Control 1 | A | 300 | 300 | 197 | 1021 | 1791 | 888 | 952 |
|  | B | 300 | 300 | 165 | 1010 | 1825 | 1108 | 758 |
| Reuse 1 | A | 300 | 300 | 189 | 1101 | 1987 | 975 | 1093 |
|  | B | 300 | 300 | 157 | 1041 | 1869 | 1147 | 696 |
| Reuse 2 | A | 300 | 299 | 202 | 957 | 1734 | 816 | 806 |
|  | B | 300 | 299 | 173 | 967 | 1695 | 1021 | 596 |
| Control 2 | A | 300 | 299 | 195 | 911 | 1638 | 836 | 788 |
|  | B | 300 | 299 | 165 | 949 | 1715 | 1013 | 624 |
| Reuse 3 | A | 300 | 300 | 196 | 985 | 1621 | 803 | 850 |
|  | B | 300 | 300 | 164 | 1039 | 1855 | 1075 | 701 |
| Control 3 | A | 300 | 300 | 197 | 975 | 1619 | 870 | 799 |
|  | B | 300 | 300 | 168 | 972 | 1698 | 1047 | 641 |
| Control 4 | A | 300 | 300 | 199 | 970 | 1611 | 816 | 722 |
|  | B | 300 | 300 | 168 | 963 | 1594 | 993 | 645 |
| Reuse 4 | A | 300 | 300 | 201 | 976 | 1737 | 891 | 912 |
|  | B | 300 | 300 | 169 | 988 | 1740 | 1224 | 619 |

## Host observations in execution order

Elapsed includes opening and closing profiles. The last four columns count missing cards by writer at the end of typing and after drain.

| Trial | Busy | Elapsed s | Drain ms | A stop | B stop | A final | B final |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [Control 1](credita1.json) | [81.06%](credita1-host.json) | 135.8 | 1042 | 2 | 3 | 0 | 0 |
| [Reuse 1](creditb1.json) | [82.59%](creditb1-host.json) | 134.6 | 1070 | 2 | 5 | 0 | 0 |
| [Reuse 2](creditb2r.json) | [73.08%](creditb2r-host.json) | 135.2 | 1056 | 3 | 5 | 0 | 0 |
| [Control 2](credita2r.json) | [71.42%](credita2r-host.json) | 133.3 | 523 | 2 | 2 | 0 | 0 |
| [Reuse 3](creditb3.json) | [75.56%](creditb3-host.json) | 135.3 | 532 | 2 | 2 | 0 | 0 |
| [Control 3](credita3.json) | [72.41%](credita3-host.json) | 134.6 | 1045 | 2 | 3 | 0 | 0 |
| [Control 4](credita4.json) | [74.96%](credita4-host.json) | 134.2 | 1040 | 2 | 2 | 0 | 0 |
| [Reuse 4](creditb4.json) | [72.38%](creditb4-host.json) | 134.5 | 1048 | 2 | 2 | 0 | 0 |

## Measurement boundaries

The same control and candidate Workers ran throughout. The builds, eligibility rules and fault tests are in [phase 791](791-checks.md). Real Chromium on loopback with the saved generated fixture, automatic history on, no artificial latency or CPU slowdown. This is a desktop traffic experiment. It does not measure phone latency, invalid authority on a live account, a production service budget or a writer with a permanently silent peer.

* One control failed the existing timestamp-order assertion. A measured card had submit, service acceptance marker, page, durable receipt and display at 824.9, 870.0, 854.3, 918.5 and 987.4 ms after Enter. This puts the measured acceptance marker 15.7 ms after page pickup. The marker is a service-side observation on a different clock, not the physical instant of commit. The trace cannot assign the inversion to a particular cause. There was no summary. Exclude that entire comparison, including the [unmatched candidate](creditb2.json) and its [host observation](creditb2-host.json). Repeat both runs in the same order with the unchanged 2 ms check. Those names end in r.
* The original fixed-window tally failed on that replacement pair. Each writer in each arm has 300 keydowns, 300 independent peer arrival observations, no missing cards after drain and 299 local and remote samples strictly within the four 30 s bins. The final arrival bin includes the tail beyond 120 s. The last four local displays are **unconfirmed**. All four remote displays were observed. Keep the pair for its full peer measurements. The last two pairs supplement the four fixed bins with local presence after drain and the count of late keydowns. This uses the same in-memory observations after typing, with no change to the workload, Worker, timing order assertion or completion test. The [aggregate check](check-credit.mjs) pins the four exceptions individually.
* All activity counts here come from completed client flights. An in-progress boundary contributes neither a result nor an inferred dispatch. Earlier builds recorded no skip reasons. A selection that reuses a self check consumes a signature and contributes no page. Useful probes count a later authenticated result from the next cached selection, not everything returned in a batch. Some speculative pages are never used.
* Keep the [30-second pilot](creditpilot.json) and [host sample](creditpilot-host.json) separate. The host measure is occupancy across the whole machine, including the runs themselves. Do not treat it as a measure of a particular process or use it to scale elapsed times.

## Repeating the comparisons

Use the diagnostic builds and saved disposable fixture from phase 791. Run from the application root with LAB_SNAPSHOT set. The launcher writes into the parent directory and refuses to overwrite results. The first pair used control first, the next two used reuse first, and the final pair used control first. The runner commands below assume the candidate instrumentation and the final observer. New results should check full local presence rather than inheriting the four recorded bin exceptions.

```sh
LAB_RECEIVE_ACTIVITY=1 node docs/development-evidence/2026-12-12-receive-scheduling/run-trials.mjs \
  credita1/rxsend-live/120/pickup creditb1/creditfinal-live/120/pickup \
  creditb2r/creditfinal-live/120/pickup credita2r/rxsend-live/120/pickup
LAB_RECEIVE_ACTIVITY=1 node docs/development-evidence/2026-12-12-receive-scheduling/run-trials.mjs \
  creditb3/creditfinal-live/120/pickup credita3/rxsend-live/120/pickup \
  credita4/rxsend-live/120/pickup creditb4/creditfinal-live/120/pickup
node docs/development-evidence/2026-12-12-idle-self/check-credit.mjs
```
