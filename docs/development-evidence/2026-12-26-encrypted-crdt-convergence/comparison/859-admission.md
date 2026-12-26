# Phase 859 · One slot, two creations, one dependent delete

**The exclusive allocation can settle which creation occupies the slot and still apply the delete to the wrong one.** With the exact creation reference, that mistake disappears in this model. Without an exclusive grant a correct reference can instead leave a valid edit permanently blocked.

26 December 2026 · patch 0260 · [Veil model](Admission.lean) · [Lean evidence boundary](858-address.md). These are proposed guarantees. The current product deliberately contains the first detected conflict locally.

## Inputs and policy choices

A names the only creation in the ordinary history. In the two competing histories it denotes the credential with the grant or the earlier row of the signed prefix, respectively. B claims the same Yjs slot. These names are fixed before receipt. A does not mean first observed. A third writer edits a view containing A or B. The delete can arrive before either creation. One duplicate of that delete can arrive before or after processing. Either creation may remain absent forever. Unrelated work can repeat indefinitely.

| Scheme | Receiver decides who may occupy the slot | What the delete carries in this experiment |
| --- | --- | --- |
| `legacy` | First creation seen across publishers. Preserve earlier signed position within one publisher. | Slot only, identical in both worlds. |
| `ranges` | Require the assigned credential for new ranges. A later conflicting row from a restored writer has to wait for the prior position, which already uses this slot. | Slot **plus** the creating credential. This gives allocation a favorable comparison. Even this information is identical on a restored copy. |
| `precise` | Same grant and signed-prefix rule. | The specific original the writer observed. It must match before the edit takes effect. |

The delete always comes from another authorized editor. The owner check is on **creation**. A legitimate reference to someone else's creation is allowed. No assertion identifies a creator from the credential carrying arbitrary existing structs.

In `author`, the sender produces the reference and the oracle records `intended`. Only the specification reads that oracle. The receiver uses its observed records and the reference. `history` supplies the scenario and, at B's arrival, the observable difference between another credential and a later same-credential position. The receiver gets no forecast of delivery. The earlier creation monopolizes a restored slot once its prefix arrives. A later row arriving first cannot create there. This is the one-slot projection of prefix verification.

The restored or foreign B branch can be the basis of an edit even though its creation is refused here. That choice deliberately tests offline and provisional work. It does not assert that a healthy new client would author from every invalid history. A protocol that excludes this case owes a reason it cannot arise on another replica, a clone or an old client.

## Results

| Property | First observation | Allocation and owner | Plus exact reference |
| --- | --- | --- | --- |
| Ordinary third-party delete progresses | Pass | Pass | Pass |
| Never affects a different creation | Fails across publishers | Fails on restored writer | Pass, 83 reachable states checked |
| Selects the granted or earlier creation independent of arrival | Fails the stronger spec | Pass | Pass |
| A valid delete of A progresses even with B competing | Can instead delete B | Pass | Pass |
| A delete based on B leaves A intact and reaches a disputed result after A arrives | Wrong target possible | Wrong target possible on restore | Pass |

A failing safety search stops at a witness. There is no frequency estimate. The four allocation temporal properties explored 360 product states in total, including the safety condition outside restore. The five exact-reference properties explored 463. Those are search counts across properties. They do not measure additional histories. No depth cap or state constraints were used.

**First observation.** The third writer deleted A. B arrived first, then the bare delete. The receiver removed B before A arrived. This is the symmetric counterpart of [the independent Account experiment](../856-dependent.md).

**Allocation.** The third writer deleted B from a restored branch. A arrived, then the delete naming its holder. That owner is also B's. The receiver removed A without needing to receive B. Waiting until the conflicting row is noticed is too late.

**Exact reference.** No creation means pending. With A established, the receiver applies a reference to A once and marks one to B disputed. The slot stays assigned even after deletion. The abstract local B copy in a restored history stays saved or separately protected for repair. This models an obligation, with no claim about current durable recovery.

## Assumptions and removal controls

Safety has no fairness premise. Progress starts only once the relevant deliveries have occurred. The sole assumption is weak fairness of `decideDelete`. Once queued with a creation present, the decision remains enabled until taken. No fairness is assumed for messages, duplicate arrival, unrelated work or local repair. If a real queue can repeatedly revoke a turn it must separately justify that assumption.

| Change to the third scheme | Witness or observation |
| --- | --- |
| Remove grant enforcement | No wrong-target effect in 97 reachable states, yet a foreign B can take the slot. The exact A delete becomes disputed indefinitely even after A arrives. |
| Remove prior-position check | A later position of the restored credential wins by arriving first. |
| Ignore the supplied basis | An exact B delete removes A. |
| Send a false basis | The sender names A while the oracle records B. The delete removes A. Binding to a statement alone cannot establish that the writer constructed it faithfully. |
| Requeue an applied duplicate | Two applications, even with no visible letter left. |
| Erase the local branch during reconciliation | A restored copy is lost. |
| Give up when the predecessor is late | The early delete is marked disputed. A later ordinary delivery cannot revive it. |
| Disable decision forever | All safety checks pass in 61 states. A valid delete stays queued even under weak fairness of the disabled action. |
| Remove weak fairness | An enabled ordinary delete remains queued during endless unrelated activity. |

Two deliberately false properties require concrete witnesses of an applied ordinary delete with a duplicate and a disputed restored delete with a separately preserved local copy. Veil reports a repeating run for each. The `commonCreation` formula is an always-property checked by the temporal engine, which labels its counterexample a liveness failure.

## Reproduction

Use the [phase 850 toolchain](../../2026-12-12-veil-concurrency/README.md) with the pinned Veil checkout built. From that checkout run `lake env lean /absolute/path/to/Admission.lean`. Each expected negative has a local `violationIsError false`. Read the trace and check each verdict. The process exit code alone is insufficient.
