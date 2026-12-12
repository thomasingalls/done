# Phase 823 · Why the background check keeps restarting

**Three nested timers repeatedly made each other due.** Sharing the time of the last yield within a single audit allowed both generated devices to finish the independent check after typing stopped. This is diagnostic evidence. The product still has the original behavior.

[Plan](819-plan.md) · [Method](820-method.md) · [Repeated audit attempts](821-retries.md) · [Clock reproduction](822-clocks.md) · [Recompute timer results](check-clocks.mjs)

## Matched short comparison

Both runs used the final probe, 30 seconds of simultaneous writing, two desktop Chromium profiles and simulated 40 ms latency each way. All 150 cards arrived in each run. Settled quiet attempts include only jobs that started after the last card arrived. An interrupted attempt can run for seconds and still have no verdict.

| Last yield | Device | Quiet attempts, settled | Inspection checkpoints | With all three timers | Inspection elapsed / in timers, ms | Independent equality after typing |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| [Independent](auagain.json) | A | 4 | 1,192 | 1,190 | 19,739 / 19,628 | Unobserved |
| Independent | B | 6 | 2,334 | 2,328 | 39,490 / 39,051 | Unobserved |
| [Shared](auclock.json) | A | 1 | 31,580 | 0 | 438 / 175 | 2.28 s |
| Shared | B | 1 | 11,084 | 0 | 281 / 110 | 1.39 s |

Independent timers consumed 58,678.8 of 59,229 measured inspection milliseconds across both profiles (99.1%). All ten settled quiet attempts stopped at a queued-work check. One stopped before inspection and contributes no checkpoints. Both profiles had another verification in flight at cutoff. With the shared timestamp, the first quiet attempt on each device finished the inspection, verified the ledger and reached equality. Whole queue holds were 1,113.8 and 629.4 ms respectively. Neither had a new foreground storage arrival during that hold.

The [exploratory control](autimers.json) used an earlier timer probe before adding the shared timestamp option. It also found 1,762 triples over 1,765 quiet checkpoints, 28,405.7 of 28,849.2 ms awaiting timers and no equality. It is separate from the matched comparison.

## Sustained writing

[Phase 821](821-retries.md) observed zero independent completions in four device runs, even with 45 seconds after drain. The [shared-timestamp diagnostic](auclocklong.json) used the same two-minute workload and quiet interval with more detailed timer instrumentation. Both writers submitted 299 cards under the time-based loop. All 598 appeared locally and remotely. The benchmark schedules each next card at least 400 ms from the last iteration's start, so the count can vary.

| Device | Physical-only jobs while typing | Their total hold | Interrupted reference attempts while typing | Quiet inspection checkpoints / triples | Quiet reference hold | Equality after typing |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| A | 4,640 | 18.31 s | 8 of 8 | 37,011 / 0 | 1.52 s | 4.14 s |
| B | 7,471 | 22.06 s | 24 of 24 | 16,729 / 0 | 0.99 s | 2.68 s |

The first quiet attempt succeeded for each. During typing, the physical-only jobs still advanced through 57,824 and 98,192 rows, counting repeated scans. The 32 interrupted reference attempts added 2.91 device-seconds of occupancy. Longest measured overlaps with a newly queued foreground request were 43.5 and 21.6 ms. These are storage intervals. They cannot establish key wait, and the maximum on A exceeded the phase 821 maximum of 29 ms. Enter to peer p95 was 1,805 and 1,747 ms, inside the earlier range. These few instrumented trials cannot resolve a typing or peer speedup. They do show that the quiet completion problem can be addressed independently of the repeated work under pressure.

## Recommendation

1. Share only the last completed cooperative yield within one audit task, with no global owner state. Keep every live check, including the guard after waking, and the eight-millisecond budget. Keep independent full verification and the existing handling of disagreements. Test non-sharing across tasks and owners, input and cancellation while paused, and damaged evidence. Repeat the busy and quiet comparisons with attention to the longest foreground overlap.
2. Investigate the separate cost of repeating physical passes during sustained input. Preserve the forced audit bound and require a fresh physical check whenever reuse cannot be justified. Nothing here proves that a check or scan can be skipped.

## Evidence and checks

Runs in execution order. Each host record covers the whole machine during that Playwright process. Host activity varies and the experiments were sequential. No phone or user account was involved.

| Run | Host busy | Diagnostic Account Worker SHA-256 |
| --- | ---: | --- |
| [Exploratory](autimers-host.json) | 38.78% | `57421f7261f9d2eed5ba2c602ea8096efe39a1b66bf76478b8a8a4f5daf61053` |
| [Shared, 30 s](auclock-host.json) | 37.50% | `1988261b0832948191ce861dc09b9141711eb9afce42c9a7806a8f80a333098d` |
| [Shared, 120 s](auclocklong-host.json) | 47.19% | Same shared Worker |
| [Independent, 30 s](auagain-host.json) | 42.14% | `c1c5ae611f8e9d4d497b595c7d004d26668783b6393f3bdbeb7c0ea0ba00ed8d` |

Run `node check-audits.mjs` and `node check-clocks.mjs` in this directory. They check the archived samples, including delivery counts, timing relationships and consistency with inner replay. For the original 120-second traces use patch 0221's probe. The generated timer build is described in [phase 822](822-clocks.md).

The deterministic clock and hook controls passed, as did the readback, status, pickup and preparation controls. The 31 focused warm-audit tests and 28 release inventory tests passed. Formatting and lint checks passed for the new scripts. The runtime census still matches 555 sources. The inventory and graph were refreshed for the test harness. The general release plan still reports 619 unresolved obligations out of 1,197. No full suite, release gate, product, service or deployment change.
