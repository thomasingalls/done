# Phase 821 · The owner repeats physical passes while the semantic audit waits

**Zero of four device runs observed the independent equality check finish.** All 91 settled reference attempts were interrupted by the queued-work guard. Four more had reached verification when observation ended. Both devices kept receiving writing. All 1,200 cards arrived after drain, with Enter to peer p95 between 1,719 and 1,864 ms.

[Plan](819-plan.md) · [Method](820-method.md) · [Run 1](audit1.json) · [Run 2](audit2.json) · [Recompute](check-audits.mjs)

## During typing

Each row spans two minutes. Holds sum queue occupation of settled jobs on that device. The last column measures only the remaining hold from the first new foreground storage request to release, where one arrived during the turn. No new local append was observed inside those turns. A key can still arrive before the Worker handles it. No estimate here measures key latency.

| Run | Device | Turns | Physical-only hold, s | Reference attempts | Reached full verification | Reference hold, s | Longest reference hold, ms | Longest measured overlap, ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | A | 4,680 | 18.69 | 8 | 2 | 0.58 | 130 | 26.5 |
| 1 | B | 8,796 | 23.25 | 29 | 11 | 1.81 | 125 | 20.7 |
| 2 | A | 4,728 | 18.62 | 3 | 0 | 0.17 | 71 | 17.4 |
| 2 | B | 8,681 | 22.95 | 31 | 14 | 2.02 | 202 | 29.0 |

The earlier timer could see 27 full-verifier starts here, totaling 880 ms from entry through unwinding. It missed 44 earlier reference interruptions. The reference jobs together occupied 4.58 s. They returned 186,346 rows across repeated disk reads. The other 26,814 jobs occupied 83.52 s and advanced through 351,888 rows in slices. Occupancy includes asynchronous waits and repeated scans of the same records.

## After typing

Between typing and last arrival, two more reference attempts stopped. After drain each profile was observed for at least 45 seconds. All 18 settled reference attempts in this interval reached verification. Every one ended in initial inspection, before the witness stage. The first new storage request during those jobs was labelled capture 13 times and flush five times. Capture includes multiple callers. No user action was required to produce that interruption. Together these attempts occupied 95.20 s across four devices, including 93.29 s inside verification. An additional 33.77 s went to other settled audit turns. In-flight work is excluded.

| Run | Device | Quiet reference attempts settled | Longest hold, s | Last unfinished verification started after typing, s | Last observed stage |
| --- | --- | ---: | ---: | ---: | --- |
| 1 | A | 4 | 7.44 | 33.67 | verify |
| 1 | B | 4 | 12.33 | 34.93 | verify |
| 2 | A | 4 | 7.50 | 33.68 | verify |
| 2 | B | 6 | 10.28 | 34.95 | verify |

The physical cursor is useful. Ordinary loads and background jobs advance the same pass, and the observation found 154 completed passes across writing, drain and quiet. Every settled reference attempt followed a newly completed physical pass in its turn. After interruption the physical cursor has already reset. A retry therefore works through the rows again. The semantic check cannot continue the discarded candidate. Its pending count keeps the start rule under pressure even when the physical counter has reset. All measured turns started at or above the 1,024 threshold.

These observations show wasted work and a risk of indefinitely deferred confirmation under sustained contention. They do not prove the audit will never complete or that a user waited through an entire hold. The next measurement separates timer waits inside inspection from actual ledger work. No changes to the scheduler or verifier.
