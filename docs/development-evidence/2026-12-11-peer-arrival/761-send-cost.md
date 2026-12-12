# Phase 761. Does writing on the listener matter?

Yes on this workload. With B writing and A left open but silent, the wait for A to pick up B's accepted position dropped from 2,573 to 175 ms p95. No cards were lost. Both measurements use the same local diagnostic build with the Worker counters enabled. Each is one fresh 120-second run. Use [the phase 760 instructions](README.md) with VITE_ACCOUNT_LEDGER_PROFILE=1 and LAB_STEADY_SECONDS=120. Set LAB_STEADY_WRITER=B only in the second run.

| B → A, p95 ms | Cards | Uploads containing those cards | Enter → submit | Submit → commit | Commit → page | Page → durable | Durable → DOM | Total |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [Both writing](cost.json) | 300 | 174 | 1,104 | 15 | 2,573 | 80 | 125 | 3,490 |
| [Only B writing](silent.json) | 300 | 201 | 1,008 | 25 | 175 | 75 | 93 | 1,261 |

Of the slowest 15 B cards with both writing, an average 2,731 ms of 3,342 ms from commit to page overlapped A sending. When A was silent those intervals averaged 0 and 239 ms. This changes load and history growth on both devices as well as which turns run. It does not isolate a scheduling policy from the work inside those turns.

## Cost inside successful send turns, both writing

| Mean per turn | A | B |
| --- | ---: | ---: |
| Send step | 684 ms | 455 ms |
| Delivery and spool statuses | 70 ms | 48 ms |
| Prepare envelope | 267 ms | 172 ms |
| Prepare submission | 144 ms | 104 ms |
| Submit, including verification and persistence | 203 ms | 130 ms |
| Of which transport | 10 ms | 11 ms |
| Loads / authority checks | 18 / 11 | 18 / 11 |
| Time in loads, across the turn | 453 ms | 287 ms |
| All selection copies | 49 ms | 19 ms |
| Reconstruct expected position | 26 ms | 5 ms |
| Prefix links computed | 1,076 | 191 |
| Record bytes copied | 11,063,982 | 13,239,385 |

132 A and 177 B progress turns include non-card traffic. Times under loads, projections and verification can overlap the driver operations. The first proposed change tackles the delivery portion of selection and rebuilding the expected position (F2 in the November send investigation). It cannot remove the largest costs alone. Retain all authority and storage checks, retry and refusal behavior, precommit verification and scheduling. Index reuse requires the current authenticated selection. Retain reconstruction from the spool if the view has no such entry.
