# Phase 806 — One fixed send before the change

**169,266 of the previous graph's 187,490 object visits (90.3%) were duplicates.** Across both walks that is 45.1% of all 375,035 object visits. These are counts of distinct objects per walk, summed over six replacements. They do not measure references followed, bytes or time.

[Counting probe](count-at-0206.diff) · [Raw observations](walk-count.json) · [Plan](806-plan.md)

| Stage | Replacements | Retained | Previous | Same objects in both | Previous only | Retired buffers |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Delivery status | 1 | 31,244 | 31,216 | 28,180 | 3,036 | 0 |
| Envelope and submission preparation | 4 | 125,030 | 125,010 | 112,860 | 12,150 | 0 |
| Submit | 1 | 31,271 | 31,264 | 28,226 | 3,038 | 0 |

All six previous graphs retained every byte view by identity here. This says nothing about replacement, invalidation, receipt parser cleanup or a failed verification. Even on this path the release must still visit every previous-only branch and protect all backing buffers.

Apply the diagnostic diff with `git apply --unidiff-zero` in a disposable copy at 0206 only. Use the [phase 764 fixed probe](../2026-12-11-send-storage/README.md) with the warmed seed, order `a` and the same feature flags as [phase 805](../2026-12-12-send-loads/README.md). It instruments both sets after erasure, intersects by object identity and records numeric counts only. The driver requires one observation per prefix scan and the same exact batch in the saved seed at position 1,003. The initial run stopped while printing an omitted timer. Only the console output was changed before rerunning. The counter build is excluded from all time comparisons.
