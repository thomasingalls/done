# Phase 814 — A history write can move a full replay onto the next send

**One of 1,432 submission readbacks took 1,141.4 ms. Its full ledger replay took 1,118.9 ms.** The other 1,431 took at most 30.5 ms. The outlier loaded an already open view. It made no full physical read. One long replay can land in different operations depending on when the device saves history progress.

**[Follow-up — the same invalidation can let a newly disputed edit reach storage](815-boundary.md)**

[Plan](812-plan.md) · [Method and verification boundaries](813-method.md) · [Recheck the aggregates](check-readbacks.mjs)

## Why it happens

A write through [History coordination](../../../src/crdt/historyBesideSync.ts) ends with a custody refresh, including on an interrupted reservation. The [receive owner](../../../src/crdt/accountReceive.ts) checks the authenticated record and expected payload and calls `invalidateAuthority(true)`. This retires the ordinary proof of coverage as well as invalidating permissions. The [verified view](../../../src/crdt/verifiedRecords.ts) can still satisfy a read of identical rows. That path does not rebuild the discarded proof. On a changed view, even an exact match of the entire old prefix cannot extend a missing proof. The full verifier reconstructs it. The [submission readback](../../../src/crdt/accountDelivery.ts) is one place that can first observe the change.

The two devices each made one history refresh in every trial. All eight cleared a present proof. Each was followed by a full check for a missing proof with an equal old prefix. There were zero to five intervening unchanged validations. None of those eight checks was the independent audit. All finished. Every run also had a separate 332–354 ms check on B with proof intact and an event outside the supported incremental kinds. The probe does not decode that event further.

| Trial | A's next full check | ms | B's next full check | ms |
| --- | --- | ---: | --- | ---: |
| Standard 1 | Capture task | 1,105.7 | Capture task | 595.5 |
| Shared 1 | Capture task | 1,110.9 | Allocation readback | 618.6 |
| Shared 2 | Capture task | 1,184.2 | Capture task | 595.3 |
| Standard 2 | Submission readback | 1,118.9 | Receive status | 633.3 |

Capture is the storage task label. It does not distinguish every caller. In Standard 2 the affected status call was **after** a fetch. Its elapsed time was 720.9 ms, including 70.4 ms behind capture. These trials cannot attribute an earlier round's 438 ms first-sweep observation retrospectively.

## The long submission

Standard 2 on A spent 4.1 ms checking store shape, 0.6 ms on the rolling audit and 1,136.4 ms validating. Inside validation, comparing the prefix took 4.0 ms and adopting the result took 13.3 ms. The replay itself breaks down as follows.

| Part | Elapsed ms |
| --- | ---: |
| Inspect rows | 376.0 |
| Witness and installed authority | 36.1 |
| Verify outbound spool | 13.3 |
| Delivery evidence | 123.4 |
| Inbound evidence | 186.2 |
| Self receive and memo retention | 126.4 |
| Coverage observations | 138.4 |
| Index and finalization | 113.8 |
| Cleanup | 5.3 |

One replay overlapped four B → A pickup windows. Two were among the 15 slowest arrivals. Across those 15, A's submission readbacks overlapped pickup for an average 166.13 ms per card. The one full replay contributed 136.87 ms of that mean. It contributed 11.63 ms averaged across all 300 cards. This explains how the previous metric could be high while the p95 per read stayed low. It does not identify which events occurred in the old traces.

## Same simultaneous-writing comparison

All 2,398 synthetic cards arrived locally and remotely after draining. Same generated near-due fixture, automatic history enabled, 120 seconds per run, 400 ms between cards on each device, 40 ms simulated in each direction including notifications. Observed mean delay was 41.27–41.84 ms out and 41.05–41.13 ms back. Host busy includes unrelated work. Shared adds only the optional phase 807 cleanup. Both arms include the maintenance flag repair. No real accounts, phone, throttling or service request logging.

Counts and read times are A / B. Arrival is Enter to first peer DOM observation, A → B / B → A. Times are ms.

| Run | Host busy | Submissions | Read median | Read p95 | Read max | Arrival median | Arrival p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [Standard 1](rbstd1.json) | [45.50%](rbstd1-host.json) | 168 / 186 | 18.1 / 11.3 | 21.6 / 14.7 | 30.5 / 15.9 | 1,039 / 1,051 | 1,761 / 1,705 |
| [Shared 1](rbopt1.json) | [45.71%](rbopt1-host.json) | 172 / 192 | 15.8 / 10.1 | 19.1 / 12.7 | 22.2 / 14.8 | 1,011 / 997 | 1,634 / 1,637 |
| [Shared 2](rbopt2.json) | [47.49%](rbopt2-host.json) | 173 / 189 | 15.5 / 10.0 | 18.7 / 12.8 | 25.0 / 15.3 | 1,026 / 1,020 | 1,696 / 1,935 |
| [Standard 2](rbstd2.json) | [54.35%](rbstd2-host.json) | 168 / 184 | 18.7 / 11.7 | 23.3 / 15.4 | 1,141.4 / 18.7 | 1,071 / 1,048 | 1,704 / 1,784 |

For the 15 slowest arrivals per direction per trial, the following counts refer to the **receiving** device's own outgoing submissions. Shared reads overlapped two or more of these cards. One card can also wait across multiple sends. Each cell gives A → B / B → A.

| Run | Affected cards | Distinct reads | Shared reads | Most cards per read | Mean overlap ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Standard 1 | 9 / 15 | 12 / 16 | 1 / 5 | 2 / 3 | 10.73 / 26.65 |
| Shared 1 | 14 / 14 | 20 / 14 | 3 / 4 | 3 / 2 | 15.85 / 18.61 |
| Shared 2 | 15 / 11 | 18 / 13 | 6 / 3 | 3 / 3 | 19.39 / 18.39 |
| Standard 2 | 10 / 15 | 16 / 21 | 2 / 2 | 2 / 2 | 15.37 / 166.13 |

Buffer cleanup again improved ordinary read medians. Arrival p95 in B → A moved in opposite directions between pairs. Keep the candidate separate. A single stall in these generated accounts says little about its frequency in everyday writing. Neither readbacks nor history refreshes explain the entire peer delay.

## Checks

Run `node check-readbacks.mjs` here to check the four saved runs. Counts reconcile with committed positions, markers and the original phase timings. Envelope and submission preparation still made seven and three verified loads, and four and three authority checks respectively. Focused controls for readbacks, status, pickup and preparation passed. The previous status checker reproduced its original results. Focused lint, formatting, runtime census and 28 registration and inventory checks passed. The existing planning report still lists 619 unresolved obligations of 1,197. No full unit, native or release campaign.
