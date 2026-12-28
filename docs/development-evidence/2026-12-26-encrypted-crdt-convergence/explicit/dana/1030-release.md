# Phase 1030 · A converged document can still have leaked a letter

Patch 0431 · [Executable split](Split.scala) · [Lean 4](Boundary.lean) · [Earlier retirement theorem](../replacement/Retire.lean)

**The candidate fails confidentiality defined against every existing deletion if it must also disclose current content promptly in a partition.** This is the first operator decision. A separate transcript, agreement step or wait may be needed at disclosure. A newer digest or a faster proof over the same inputs cannot settle it.

## One operation distinguishes the worlds

We exercise the actual opening path, separately from the four structural fault controls.

1. In one world x is visible. In the other, an eligible device has also signed a valid deletion of x that remains outside the view of every party making the decision. For example, Alice and the replacement supplier both know only the prefix. The issuer can be offline. Hold every delivered byte, key, credential, challenge and piece of randomness fixed.
2. The honest releasing reader and Dana perform their full checks. Exactly the same proposal, observer response, invitation and encrypted opening make x readable. This is the positive obligation in the first world and the counterexample in the second.
3. Deliver the missing deletion. The state, including hidden decisions, agrees with replacement over the larger set. x leaves the current view. With the earlier valid delivery and new epoch key, Dana can still read x. A patch to the receiver that blocks rollback cannot erase what Dana could already learn.
4. Give the discloser the larger set before it sends anything. Its comparison now refuses the incomplete proposal even with a genuine old observation. Dana independently rejects that proposal with a covering observation. A benign alternative that adds **only Q** also delays release. That last failure is specific to the exact-inventory implementation. It does not follow from the impossibility argument.

## What Lean checked

`possible_iff` characterizes exact release as a predicate on the available information. All worlds with the same observations must require the same disclosure decision. This equivalence concerns information, with no efficient algorithm implied. `withheld_delete` instantiates the necessary direction with two runs and the same transcript. Include the discloser's observations, not just Dana's. A randomized rule given the same input distribution also cannot always do opposite things in these two cases.

For an already established slot with a fixed grant and exact ancestry, `safe` proves that including every effective restriction relevant to that slot suffices to prevent an unauthorized release. `available` gives the converse progress direction when every reported relevant restriction is genuine. `deleted_parent` and `excluded_parent` separate a deletion of a distinct anchor from an exclusion of that ancestor. These lemmas model effective policy facts, without claiming raw signed requests are automatically effective or that the prototype can infer the absence of an unseen fact. They prove neither the cryptography nor the Scala implementation.

## Decision surface

| Meaning of deleted before join | Positive obligation retained | Price |
|---|---|---|
| Deleted in a named, authenticated join cut | Eligible openings can ship at that cut. Local writes continue independently | An unseen earlier delete outside the cut can arrive too late. Identify who can establish the cut and require honest reporting of what they observed |
| Deleted in an agreed scope before an epoch barrier | Preserve privacy against all restrictions guaranteed to cross that barrier | Wait for sufficient closure evidence or restrict who can make pre-barrier operations effective. Offline devices, restored copies and equivocators complicate closure |
| Deleted anywhere, including an unseen authorized offline action, while allowing immediate complete join | No exact rule when the same transcript can require opposite actions | Delay at least the affected disclosure, or change which actions count for that grant |

A participant's promise to be up to date is weaker than evidence that every relevant effective action must intersect the grant decision. A quorum helps only if the rules ensure that intersection and adequate honest reporting. Waiting for all *known* replicas alone does not account for an unreported restored copy. These are policy and coordination choices. No sequencing service is built in. Until a choice is made the candidate remains a test, with no safe default inferred for a real document.

Run `bash run.sh Split`. This intentionally leaks a **generated** letter in the negative arm.
