# Phase 831 · Interrupted semantic verification no longer drives repeated physical sweeps

**Keep the scheduling change.** During simultaneous writing the two ordinary owners spent 98.16% and 99.10% less time in background audit jobs, including the independent checks. Both completed a full independent comparison after typing stopped. All 598 cards arrived in each trial. The small differences in delivery p95 are not enough to claim a sync speedup.

[Reference integrity](828-reference.md) · [Scheduling and thresholds](829-scheduling.md) · [Native interruption control](830-native.md) · [Prior run](sepbase120.json) · [Candidate](sep120.json) · [Recompute](check-scheduling.mjs)

## During the 120 seconds of writing

| Metric | A prior | A candidate | B prior | B candidate |
| --- | ---: | ---: | ---: | ---: |
| Background jobs stopping before the reference attempt | 4,982 | 8 | 8,927 | 8 |
| Queue time of those jobs, ms | 18,718.4 | 25.8 | 22,372.6 | 21.3 |
| Jobs reaching the reference attempt | 8 | 4 | 31 | 5 |
| Of those, reached after a partial rolling slice | 0 | 4 | 0 | 5 |
| Queue time of reference jobs, ms | 610.3 | 330.4 | 2,115.1 | 197.9 |
| **Total background audit queue time, ms** | **19,328.7** | **356.2** | **24,487.7** | **219.2** |
| Full disk reads started / returned before interruption | 8 / 4 | 3 / 2 | 30 / 16 | 3 / 1 |
| Rows in those returned reads | 34,563 | 17,797 | 66,251 | 4,573 |
| Rows advanced by all background slices | 62,592 | 64 | 120,782 | 80 |
| Completed rolling passes including ordinary work | 15 | 8 | 51 | 23 |
| Ciphertext bytes in those passes | 86,851,894 | 42,615,193 | 347,211,680 | 147,151,160 |
| Longest overlap with a new foreground storage request, ms | 33.5 | 15.6 | 25.9 | 18.6 |
| Peer arrival p95 from this writer, ms | 1,656 | 1,607 | 1,767 | 1,749 |

Every background attempt during writing was forced by outstanding semantic row pressure. The rolling check was never itself overdue at entry. On the candidate all 16 jobs that stopped before replay yielded during the shape transaction. The nine reaching the authority step had each checked a fresh slice and all yielded to foreground work. Six got as far as a bulk read. Ordinary work kept moving the rolling cursor. There was no loop of full reads in place of the old repeated sweeps.

## Including drain and quiet

| Metric | A prior | A candidate | B prior | B candidate |
| --- | ---: | ---: | ---: | ---: |
| Writing stop to independent equality, ms | 4,842.9 | 3,149.0 | 3,858.0 | 2,655.2 |
| Successful verification hold, ms | 1,525.4 | 1,474.6 | 944.8 | 924.5 |
| Additional interrupted attempts after writing | 0 | 0 | 2 | 0 |
| Whole observation, background queue time in ms | 23,471.8 | 1,835.0 | 27,834.1 | 1,156.6 |

The final comparison remains expensive. Neither successful candidate hold overlapped a new foreground request. No owner had an unfinished comparison at the end of observation. The [prior host](sepbase120-host.json) was 42.12% busy and the [candidate host](sep120-host.json) 38.50% busy.

## Remaining cost

The ordinary send path still performs seven shape reads during envelope preparation and three during submission. Those transactions averaged 34.48 → 34.75 ms on A and 20.53 → 21.13 ms on B per completed pair (166 → 171 and 190 → 196 pairs). These are separate from audit jobs. The earlier calibrated cost of counting remains relevant. Bounds alone would miss a deleted interior row. No count or bound was removed here.

## Method and limits

- Repeated the [phase 827](../2026-12-12-warm-audit-scans/README.md) detailed run, earlier build first, then the scheduling change. Two independent desktop Chromium profiles started from fresh copies of the generated near-due fixture on each run. One card per side every 400 ms for 120 seconds, 40 ms simulated each way, then drain and 45 seconds of observation. Automatic history enabled. No envelope experiment, timer overrides, live accounts, CPU throttle or concurrent test suite.
- Use the [phase 820 settings](../2026-12-12-warm-audit-retries/820-method.md) with the detailed scanner in patch 0227 and its later source-anchor adjustments. Previous instrumented Worker SHA-256 `c7abf2c3c22e1c8c72d949c2a82d72452e62c44c7cd24b20087072f61e91654c`. New Worker `8eaa144062e901dd0aa0701b7c973fc963df321eef4243794be16056d2c2f49c`.
- Attribute background jobs by queue grant. A job that reaches the independent authority check or full disk request is counted once in reference time, including its initial rolling slice. All remaining jobs are counted separately. Queue occupancy includes asynchronous waits. The two profiles can run at the same time, so their combined seconds are neither elapsed time nor CPU time.
- Bytes are ciphertext in rolling passes completed during writing, including foreground work in those passes. Partial passes and bytes processed before an interruption without cursor progress are excluded. Full storage reads are counted separately by request and by rows returned before cancellation. These are not measurements of disk I/O. Foreground overlap ends at queue release and cannot tell us how long a key took to display.
- One pair can demonstrate a change in job scheduling and work on these generated accounts. It cannot establish a typical tail latency or a phone result. A timer deadline still needs a running owner and access to the queue. No deadline overrides interruption, authority checks or verification.

Run `node check-scheduling.mjs` in this directory to check delivery, independent equality, attempt accounting, and the reported measurements. Inventory and source census checks passed, including 28 planning tests. The broader release plan still lists 619 unresolved obligations out of 1,197. No full release validation or deployment.
