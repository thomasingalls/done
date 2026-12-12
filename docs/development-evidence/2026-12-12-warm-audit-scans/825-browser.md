# Phase 825 · Product clock at both writing durations

[Repair and tests](824-clock.md) · [30 s](aufix30.json) · [120 s](aufix120.json) · [Recompute](check-clock-repair.mjs)

Each device reached independently verified equality after both trials. The observer saw no checkpoint triggering all three timers, including during interrupted inspections. In the previous matched short [control](../2026-12-12-warm-audit-retries/README.md), neither device finished in the observation window. The previous long controls also had no completed equality across four device runs.

| Writing | Device | Cards delivered | Enter to peer p95, ms | Time from typing stop to equality, ms | Successful queue hold, ms | Inspection checkpoints |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 30 s | A | 75 | 1,608 | 2,293 | 1,169 | 31,670 |
| 30 s | B | 75 | 2,371 | 1,987 | 616 | 11,043 |
| 120 s | A | 299 | 1,672 | 4,357 | 1,417 | 37,026 |
| 120 s | B | 299 | 1,600 | 2,797 | 939 | 16,762 |

No new foreground request arrived during the four successful holds. In each trial B yielded once during drain before finishing in quiet. All 39 independent attempts during sustained writing (6 on A, 33 on B) yielded to queued work. The longest observed overlap with a new foreground storage request during typing was 32.7 ms on A and 26.0 ms on B. These are elapsed storage queue intervals. They do not measure key latency. The peer timings vary by run and direction, including a slower B to A short-run p95 than the previous control. These measurements establish audit completion on this fixture, not a general sync speedup.

Physical-only jobs still occupied 18.81 and 22.90 seconds during sustained writing. A ran 4,960 jobs and B ran 8,144. The jobs advanced through 62,464 and 108,144 rows respectively, including repeated passes. That work is investigated separately.

Use the [phase 820 settings](../2026-12-12-warm-audit-retries/820-method.md) with patch 0225, default CPU yielding, the generated near-due profiles, 40 ms simulated each way, and a 45-second observation after drain. No timer override or other candidate. Both runs used diagnostic Worker SHA-256 `711d4180672a30389b3b99855762ffc984ab83fad8b772a0bdecf74c6f8ce385`. Host busy fractions were [34.96%](aufix30-host.json) and [41.17%](aufix120-host.json). Run `node check-clock-repair.mjs` in this directory.
