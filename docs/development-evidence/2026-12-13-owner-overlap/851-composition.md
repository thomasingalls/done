# Phase 851 · Fair dispatch and the Window handoff

13 December 2026. Design experiment. [Model](Composed.lean) · [Raw output](composed.txt) · [Earlier isolated turn](../2026-12-12-veil-concurrency/848-starvation.md)

**Keep the barrier continuation and bound a pair.** In a repeated workload with freely reissued reads, a sender that must rediscover an unoccupied Window can wait forever. The existing [barrier](../../../src/crdt/admissionQueue.ts#L1260) attaches to the prepared receive promise. A successor page should never be able to take the continuation's turn. Removing the earlier flush's access to storage still deadlocks, even with one pair.

## What was checked

Both lanes immediately become due after finishing. Each repeatedly starts, yields across asynchronous work and returns. Model at most one ordinary read and one ordinary upload, both presumed eligible and within budget. A single owner arbitrates between contending storage tasks. Distinguish the peer network return, verification and durable decision, Window registration, FIFO, nested application and acknowledgement. Until registration a flush can get ahead of the page. A late barrier can attach outside the FIFO. That continuation gets to post the flush at completion before a later page registers. In particular it never blocks the head it is waiting for.

The narrower policy permits one send alongside an issued read. Once the read returns, no further pairing starts in that read's lifetime. When a send starts alone it runs alone. For comparison the wider policy can refill a free lane while the other still has work, except while promoting. For each policy the owner alternates contested tasks separately from the launch choice.

| Policy | Temporal result |
| --- | --- |
| Narrow, continuation retained | Both lanes reach submission and application infinitely often. 237 product states. The separate explicit search explored 79 reachable states and found no prior-flush ordering violation. |
| Wider, continuation removed | Infinite counterexample. An upload has asked for durability. Receive, commit, register, queue, apply, acknowledge, start the next read. Repeat. Flush can post intermittently but never continuously. |
| Wider, continuation retained | Both recurrent events, 510 product states. |
| Narrow, continuation removed | Both recurrent events, 225 product states. Preventing another read while this upload is outstanding closes that starvation route independently. |
| Narrow, blanket storage exclusion | A queued page behind a flushing sender. Only unrelated ticks remain. No amount of fairness can enable either required operation. |

The two deliberately false impossibility claims produced witnesses with both transports active and with both FIFO jobs present. The failure in the wider arm depends on losing the continuation and the ability to repeatedly overtake an issued barrier. The [Worker channel](../../../src/crdt/workerChannel.ts) also orders requests. This abstract negative is a design hazard. It is not a trace from the released app.

## Limits

Weak fairness for the generic dispatcher, owner service, promotion, delivery of the flush request and settlement of each issued transport. The last two transport assumptions refer only to already issued requests. No fairness assumption says a particular lane wins a new grant. An explicit tick allows delay. Count recurrence of both milestones together. Under these assumptions neither can be satisfied by staying forever in the milestone state. This is the healthy saturated case, with a successful page each time and a retained local opportunity. The [previous intermittent-capacity counterexample](../2026-12-12-veil-concurrency/848-starvation.md) still applies without that condition. There is no promise of elapsed time.

A turn abstracts its own internal verification, storage queue, serialized native commit and readback. A prepared sender is allowed to await that service, never to hold it across the barrier. No unrelated maintenance, self repair, login expiry or endless authority change. The finite-instance temporal search covers unbounded repetition of this workload. It cannot establish that the real event loop, quota or implementation satisfies the premises. Keep the existing journal and publication guards in full.

Use the same pinned checkout and toolchain as [850](../2026-12-12-veil-concurrency/README.md). From a built Veil root, run `lake env lean /absolute/path/to/Composed.lean`. The two service failures and two negative reachability witnesses are intentional. Compare the verdict order and loop states with the transcript.
