# Phase 835 · Keep the count, revisit the opening selection

**The present count plus end keys is the fastest equivalent option tested here by median.** Across 338 fresh uploads we found one clear opportunity to combine two verified selections. Reusing an earlier answer at another task or across a reservation has a concrete failure case. The production paths remain unchanged.

[Questions](832-plan.md) · [Probe and tests](833-method.md) · [Ten timings and forced interleaving](834-sends.md) · [Calibration](shape-options.mjs) · [Samples](shape-options.json)

## Three ways to check the same store shape

Each transaction reads a dummy counter and counts the metadata store, then checks content, heads and outbound. All stores have unique, ordered primary keys. The expected keys in these generated fixtures are numeric, as in the Account stores. For each data store:

1. **Count and bounds.** Compare native count, first and last, as in [warmContent](../../../src/crdt/warmContent.ts).
2. **Advance and bounds.** Check first and last. For a count above one, advance the first cursor by the expected count minus one and require it to land on that same maximum. Fewer rows exhaust the cursor. More rows put the cursor before the maximum. Empty and one-row stores are decided by the two ends alone.
3. **Key list.** Read up to the expected count plus one, then check length and both ends. Retains keys proportional to history. The largest store tested had 14,098 keys.
4. **Bounds only, diagnostic.** This deliberately weaker control omits the count.

Median / p95 in ms per transaction across all three stores. One fresh desktop Chromium 151.0.7922.34 page, no network, ascending noncontiguous keys, synthetic 512-byte values. Rotate the four operations, discard eight warm-up rounds at each depth, retain 60 samples per cell. The middle two distributions match the first observed B and fixed A counts. These transactions omit cryptography, competing app work, real ciphertext and the rolling reads. Do not multiply this calibration by ten and present it as a product measurement.

| Total rows | Count and bounds | Advance and bounds | Key list | Bounds only |
| ---: | ---: | ---: | ---: | ---: |
| 1,024 | 0.9 / 1.2 | 1.0 / 1.3 | 1.1 / 1.3 | 0.5 / 0.7 |
| 2,718 | 1.6 / 2.2 | 1.7 / 2.2 | 1.9 / 2.4 | 0.5 / 0.9 |
| 7,225 | 3.1 / 3.5 | 3.2 / 3.5 | 4.2 / 4.8 | 0.7 / 0.9 |
| 32,768 | 11.1 / 11.6 | 11.4 / 11.7 | 16.1 / 17.4 | 0.6 / 0.9 |

The three exact shape predicates agreed in 42 controls, 14 cases applied to each store. Bounds alone missed six differences, a missing and an extra interior row in each store. All four predicates accepted an interior key replacement with unchanged count and ends. Shape is only an early warning. The owner still needs the rolling comparison against authenticated bytes, independent replay and full reads on acquisition and resume. The separate real-carrier controls in phase 833 reproduced a deletion with an unchanged authenticated counter and bounds.

## Recommendation

1. Keep the existing count at every actual warm load. The [phase 804 joint opening](../2026-12-12-send-loads/804-opening.md) can retain the current authority and halt checks while eliminating one load. Recompare it in isolation on the repaired scheduler, in both orders. It previously improved preparation but had mixed peer results. Even removing all the cost of the second load would account for only about 9.2 / 7.3 ms of 254.1 / 175.5 ms in this run.
2. For a larger opportunity, address the cost inside the verified loads. The existing nested counters measured 103.56 / 70.24 ms in validation. Installing the retained result accounted for 47.39 / 22.73 ms and exact and prefix comparisons together accounted for 39.96 / 35.60 ms. These are components of validation. The separate [phase 807 ownership traversal](../2026-12-12-verified-buffers/README.md) already targets the former. Recompare it independently before combining candidates. Do not substitute counter or object identity for byte equality.
3. A material reduction in the number of count operations beyond the joint opening needs an explicit argument for preserving detection at each durable boundary. No live product has been changed or tested with weaker guards. No phone or reduced-owner timings were taken.

Run `node check-sends.mjs` and `node check-options.mjs` here to check the recorded results. The [diagnostic calibration](shape-options.mjs) can be rerun separately with Playwright installed. No generated credentials or content are in the records.
