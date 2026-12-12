# Phase 793 — Does verified sending preserve a recent self check?

The starting tree is 0193, `2213030a40b169f33896a8ed69052c94b9c72515`. [The exact-cursor experiment](../2026-12-12-idle-self/README.md) directly skipped only 41 dispatches. A changed self position accounted for 286 standalone checks. Can we prove the extension while preserving the original limit? Keep the prior idle experiment and phase 770 envelope candidate separate. No change to a reader identity, service, wire or stored format.

## Evidence available before dispatch

* [Delivery replay](../../../src/crdt/deliveryRecord.ts) checks the submission against the active envelope and verifies its response against the expected predecessor. [Decision verification](../../../account-protocol/positionDecision.ts) checks the signed head, subject and chain link. A retry or a refusal is different from an unambiguous acceptance.
* [Composed self replay](../../../src/crdt/accountSyncState.ts) consumes the contiguous accepted prefix and checks actual source coverage. It retains the previous link and proof for each position. The authenticated projection can also contain independent inbound observations. Require the exact retained decision at every new position to agree with the verified delivery response. An observed tip, a cursor increase, or an allocated envelope alone cannot establish that.
* The [baseline reader](../../../src/crdt/localBaselineReplay.ts) establishes the retained cut and replays its suffix. Require the same retained boundary and checkpoint starting point throughout. A reduction, login invalidation, authority change, owner replacement or rollback of the clock retires the opportunity. No traversal into retired rows.
* [The owner](../../../src/crdt/accountReceive.ts) checks current authority before selecting inside the verified lease and again after signing. Compare within that lease. No original, key or proof leaves it for the scheduling test. A lack of scheduling evidence selects the ordinary signed read. It never certifies content or skips independent verification.

## Candidate and controls

Start with the exact rule in a disposable build. Permit only a contiguous chain from the original verified empty self cursor through at most eight positions, one existing publisher allowance. This is a work bound on the optional comparison, with a normal self read for longer gaps. Use the same five seconds **from preparation of the real self check**. Never move the anchor or restart the clock on upload or reuse. Keep the two-publisher sweep, fresh empty peer result for this sweep, current pending-submission test, earlier repair timer and due-send yield. Keep the existing primary signature and probe scheduling. No reuse with a planned peer probe.

Test real signed evidence, missing or inconsistent links, an intervening submission left undecided, changed authority, a baseline-backed suffix, expiration, repeated reuse and a send in the middle of a sweep. Drop submit replies on the generated pair, check independent recovery and cold reopen. Count actual reuse separately from aggregate differences in requests.

Compare 0193, the archived exact candidate and the extension independently, in both orders, with the phase 686 disposable profiles, two writers at 400 ms for 120 s, on loopback. Keep the previous arrival ordering checks. Record calls, signed work, peer probes, arrivals, original-age bounds and host load. Repeat the main comparison if timings are mixed. Prefer a separate reversible candidate if the benefit is uncertain.
