# Phase 622 — Resume the planner's exact identity comparisons

**The 36,864-row planner produced a complete, single-use removal plan with cuts every ten seconds.** The table uses the same fixture, real interruption and completion definitions as phase 613. Earlier rows are transcribed from that phase's [per-attempt results](../613-whole-planner-interruptions/attempts.jsonl). Only the resumable rows are new. Each schedule starts with an empty preparation database. No removal was executed.

| Planner | Saved records | Cut interval | Result | Elapsed s | Cuts | All opened rows | Extra opens vs uninterrupted | Fresh verification units at abandoned cuts |
| --- | ---: | ---: | --- | ---: | ---: | ---: | ---: | ---: |
| before | 36,864 | none | completed | 21.78 | 0 | 73,728 | +0 | 0 |
| before | 36,864 | 5 s | unfinished at horizon | 30.05 | 5 | 221,184 | +147,456 | 32,651 |
| before | 36,864 | 10 s | completed | 69.61 | 5 | 291,360 | +217,632 | 15,448 |
| before | 36,864 | 20 s | completed | 90.33 | 4 | 331,776 | +258,048 | 28,198 |
| before | 44,900 | none | completed | 25.60 | 0 | 89,800 | +0 | 0 |
| before | 44,900 | 5 s | unfinished at horizon | 15.05 | 3 | 134,700 | +44,900 | 81,418 |
| before | 44,900 | 10 s | unfinished at horizon | 110.07 | 9 | 528,492 | +438,692 | 29,754 |
| before | 44,900 | 20 s | completed | 113.31 | 5 | 493,900 | +404,100 | 28,246 |
| after | 36,864 | none | completed | 23.35 | 0 | 73,728 | +0 | 0 |
| after | 36,864 | 5 s | unfinished at horizon | 30.06 | 5 | 221,184 | +147,456 | 37,124 |
| after | 36,864 | 10 s | unfinished at horizon | 90.05 | 8 | 386,688 | +312,960 | 32,177 |
| after | 36,864 | 20 s | completed | 91.80 | 4 | 331,776 | +258,048 | 34,476 |
| after | 44,900 | none | completed | 29.16 | 0 | 89,800 | +0 | 0 |
| after | 44,900 | 5 s | unfinished at horizon | 15.05 | 3 | 134,700 | +44,900 | 80,486 |
| after | 44,900 | 10 s | unfinished at horizon | 110.07 | 9 | 515,244 | +425,444 | 43,419 |
| after | 44,900 | 20 s | completed | 116.34 | 5 | 493,900 | +404,100 | 31,564 |
| resumable | 36,864 | none | completed | 19.67 | 0 | 73,728 | +0 | 0 |
| resumable | 36,864 | 5 s | unfinished at horizon | 30.05 | 5 | 221,184 | +147,456 | 48,866 |
| resumable | 36,864 | 10 s | completed | 48.14 | 4 | 263,968 | +190,240 | 0 |
| resumable | 36,864 | 20 s | completed | 39.31 | 1 | 147,456 | +73,728 | 20,482 |
| resumable | 44,900 | none | completed | 24.94 | 0 | 89,800 | +0 | 0 |
| resumable | 44,900 | 5 s | unfinished at horizon | 35.04 | 6 | 314,300 | +224,500 | 63,025 |
| resumable | 44,900 | 10 s | unfinished at horizon | 110.13 | 9 | 555,052 | +465,252 | 44,274 |
| resumable | 44,900 | 20 s | completed | 112.48 | 5 | 493,900 | +404,100 | 34,420 |

The existing encrypted preparation journal already authenticates decrypted receipt results against their exact inputs. The full reference replay hands the planner each original frame before erasure, including all members of a received page and installed checkpoints. The spool verifier compares every own envelope and retry against its source frames. The planner uses those verified members in their original order and multiplicity. A stream-fork record with no returned plaintext still takes the previous independent envelope-opening path. Reduced predecessor and replacement evidence still uses its own authenticated replay.

A successful identity comparison can now be saved in the existing positive coverage-receipt representation. Its separate domain binds both roles, their order, each original frame boundary and the current preparation-journal context. Only the exact same evidence can hit. An inconclusive verdict, a contradiction, a missing update or cancellation cannot write success. A cut inside an unfinished comparison can repeat that comparison. A cut still discards the current inventory and an eventual deletion still requires the ordinary complete current-state checks. This phase did not introduce a stored cursor, stored plaintext, new schema or commit permission.

The focused journal test saves, authenticates, imports and hits a positive comparison on a fresh journal. It rechecks reordered frames, a changed payload, a changed role and an unsupported frame. A cancellation escapes. The physical owner test compares replay-fed original bytes against independent fresh opens for a multi-update envelope and an installed checkpoint. The four focused suites passed 67 tests, including the existing comparator differential.

One generated Account per depth per measurement arm. The configured horizon is three consecutive cuts without another durable gain. Opening work is counted every 32 rows. A stopped arm is not proof that no later run could finish. The real-time figures vary with machine load. [Final per-attempt data](attempts.jsonl). Set `PLANNER_VERSION=resumable`, `PLANNER_ROWS=36864` or `44900` and `PLANNER_RESULTS` to an absolute JSONL path, and run `node_modules/.bin/vitest run --config test/account-maintenance-depth/planner.config.ts test/account-maintenance-depth/planner.test.mjs`. The 36,864 / ten-second completion is asserted on the resumable arm.
