# Phase 832 · Do ten fresh store checks buy ten different observations?

Scope is the generation of a new upload on ordinary incremental Account owners. Investigate only. No product, storage, authority, retry, count or wire changes. Keep the optional nine-load opening and envelope candidates separate.

## What we know already

The [phase 804 code map](../2026-12-12-send-loads/804-opening.md) identifies seven envelope loads and three submission loads. The [phase 831 candidate](../2026-12-12-warm-audit-scheduling/sep120.json) measured 34.75 and 21.13 ms in the shape transactions of 171 and 196 complete pairs. These are elapsed times nested inside longer verified loads. One of the existing stage names, publication, pools three different writes. Additional delivery, status and response work lies outside the ten.

Expected during an uninterrupted fresh preparation, relative to the preceding check:

| # | Reason | Expected change |
| --- | --- | --- |
| 1 | Select sources | Starting observation |
| 2 | Refuse a halted publication | Same view and counter. A fresh authority check intervenes |
| 3 | Allocation precommit | Reservation only |
| 4 | Allocation readback | New heads row |
| 5 | Grant precommit | Reservation only |
| 6 | Envelope precommit | Grant in heads, then another reservation |
| 7 | Envelope readback | New outbound row |
| 8 | Signing selection | New queue turn. Measure changes across the gap |
| 9 | Signed proposal precommit | Reservation only |
| 10 | Submission readback | New outbound row |

Only 1 and 2 look like a single selection without crossing a reservation, write or task boundary. Check whether any other apparent duplicates are safe. An unchanged retained identity, or an exact reservation, cannot alone rule out an interior deletion on disk. Check this separately from honest-run frequencies. Keep the publication decision, single-use grant, fresh precommit verification, exact readbacks and the bounded rolling audit in scope.

## Plan

1. Instrument only generated test Workers. Split the three publication callbacks. Time shape transactions separately from the whole load and rolling progress, observe changes of the retained view and counter, store counts and intervening queue turns. Inspect both fixed four-source sends and simultaneous writing, with 40 ms simulated each way in the latter. Reject malformed or incomplete ten-check observations. Check delivery and independent replay.
2. Contrast fresh shape checks against the tempting substitutions on generated damaged stores. Also compare the native count and bounds with alternatives that actually answer the same question, at multiple depths. Keep the number of row observations bounded in the product. A proposal that skips detection of a missing interior row is not equivalent.
3. Separate the cost that could be recovered from a specific redundant call from the cost of each repeated native operation. Recommend the smallest worthwhile follow-up. No adoption on the strength of timing alone.
