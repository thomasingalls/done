# Phase 847 · Two failure reproductions in Veil

12 December 2026. A design check against the [phase 843 driver findings](../2026-12-12-sync-concurrency/843-inventory.md) and [phase 846 Window dependencies](../2026-12-12-sync-concurrency/README.md). Leave the JavaScript models, the serial scheduler and all owner code alone. Both failures require a proposed change to the scheduling rules. Neither demonstrates a production incident.

## Who earned progress?

[Attribution.lean](Attribution.lean) splits one ordinary read into the first status sample, resolution (including durable acceptance when applicable) and the classification from the second sample. One independent, authenticated upload acknowledgement can move the device's own prefix once. Permit either result order. The independent obligation compares the published outcome with what this peer operation actually did. In particular a timeout with no peer decision stays unknown. It must not clear failures or update the last successful check.

| Admission and observation | Veil explicit search |
| --- | --- |
| Single flight, sum of both prefixes | 29 states, no violation |
| Overlap, use peer advance only | 35 states, no violation |
| Overlap, put the sum back | Four transitions to a false report |

The failing trace starts with self 4, peer 6. Begin the peer check at 10. Accept the self receipt, making the sum 11. The peer result is unknown. The receive classifier now reports progress even though the peer is still at 6. All four effects can occur on one thread. Mutual exclusion of individual storage jobs cannot prevent it.

The fixture also allows idle, expired, a durable page and a blocked result. A block takes priority. The search stops at its first violation per configuration. Only the unknown trace is claimed as a negative example here. The earlier product [probe](../2026-12-12-sync-concurrency/driver-boundary.mjs) supplies distinct outcome and timing evidence. These finite states omit same-stream repair, a second reader, authority changes, transport retries and publication details. With more than one operation on a publisher, a per-publisher difference alone would also be unsafe. Bind progress to the durable decision of the particular live attempt.

## What must be allowed to finish?

[Barrier.lean](Barrier.lean) uses two process states. For this one flush and one page, a queued flush must precede a queued page. An already registered page keeps a later barrier outside the FIFO. That follows from the [Window barrier](../../../src/crdt/admissionQueue.ts#L1260). The JavaScript model instead stores a literal FIFO. Both consider a page committed in the Worker before Window registration, when the two sides disagree about what is pending.

| Storage policy | Result |
| --- | --- |
| Allow an earlier flush, retain the current head through nested apply | 33 states, no premature deadlock |
| Remove the flush exception | Request durability → enqueue flush → commit and read back page → register → enqueue page. The flush needs storage. The page needs the flush. Neither can release the other. |
| Remove direct nested application | The owner has the page head and awaits an apply that would need a free head. The model disables that nested step in this configuration. This additional control is a dependency illustration only. |

Two symbolic witnesses check reachability. With a queued flush the model can grant storage **after** staging and then take the page head. With registration first the page can finish and the flush can enqueue later. The second refers to arrival of the Window request. The sender may already have asked for durability.

The barrier's inductive invariant says the page cannot be finishing or applied behind a still queued flush. The solver checked initialization and ten actions with proof reconstruction enabled. The printed theorem samples the page-head obligation. That safety property would also hold in a deadlock. An explicit termination predicate requires both sides to finish, so a reachable state with no successor and an outstanding obligation is separately a failure. Every nonterminal action advances a phase and there is no idle action here. Repeated work and arbitrary delay belong to the separate temporal experiment.

## Design obligations

Attribute a completion to its checked operation. Keep the reservation against incompatible sync work outside the storage queue. Let a prerequisite flush run with the normal journal, lifetime and authority checks. Reserve the existing queue head for nested application and acknowledgement. Retain the cold replay path on failure. The positive arms assume one live generation and successful storage and ignore delays inside each atomic action. They do not prove these assumptions are true at any proposed code boundary.
