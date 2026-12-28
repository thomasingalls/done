# Phase 973 · Which old views are possible?

Patch 0374 · [Lean 4](Source.lean) · [signed head experiment](heads.test.ts)

[Lean-Yjs's causal delivery model](https://github.com/iasakura/lean-yjs/blob/6a1bfe1949602ccc7596b24de0fb0555c5d158ae/LeanYjs/Network/CausalNetwork.lean#L24-L49) and the [earlier conditional target result](../bridge/962-proof.md) leave a premise for us. Can a finite declared subset actually be delivered first under the checked dependencies? Does abbreviating it to its tips silently relax this condition? Require the same judgments as the explicit reader. A change to the omission control rules out the abbreviation as a drop-in replacement.

## Proof boundary

Lean 4.36.0, standalone. The relation points from each registration to every immediate prerequisite. A legal delivery assigns distinct natural-number times with prerequisites strictly earlier. Ties are unnecessary. Gaps are allowed.

* `possiblePrefix`. Given **one** legal finite schedule of the archive, a set is closed exactly when some legal schedule has precisely that set before a boundary. Keep the original relative order in each of two blocks and shift all excluded facts past the boundary. Conversely anything needed by an event in the first block occurs even earlier. There is no global sequencing requirement on incomparable registrations. This is about possible delivery in this model. An application must also establish its mandatory floor, authority and rules for integrating those deliveries.
* `roundTrip`. In a graph with a height decreasing toward dependents, a selected subset equals the ancestors of its maximal elements, including themselves, exactly when it is closed. Following dependents upward must reach a head. Closure prevents additions during the reverse walk. A finite legal schedule supplies such a height by subtracting event times from an upper bound.
* `portable`. Two archives give the same expansion from the same tips if they agree on **all immediate prerequisites** for every reachable event. They may disagree elsewhere. This is the intended interface for the proof carrier. No assertion that a particular digest implements it.

The first two report only Lean's propext, Classical.choice and Quot.sound. The last reports no axioms. No sorry or project axioms. This proves neither the graph construction from native observations nor the TypeScript implementation. It assumes no hidden causal edge is required by policy. It says nothing about a particular real delivery, renderer or signer honesty.

## Executable comparison

Sign the maximal registration IDs **and a commitment to the exact selected IDs** with the floor, names, delta and address digest. Recover the selected graph from the independently pinned archive. Expand tips, require their canonical form and check the reconstructed selection against its commitment before normal validation. All **592** paired outcomes matched including **40** identical destination updates. Withholding a required non-tip row from the proof withheld the edit.

The Lean two-node example and native xy control explain the additional commitment. A/1 inserts xy. B/1 deletes x. C/1 acknowledges both. Omitting B/1 changes visible text from y to xy while preserving the sole head C/1 and *every assigned address*. The unabridged declaration missing B/1 is invalid. With only tips and the address digest, the reader silently fills the missing deletion and accepts a redundant effect. Removing the selection check reproduced exactly this change. With the binding, it refused. A dishonest signer can still explicitly declare the complete set despite having missed a fact privately. A protocol defining a command as operating over all ancestors by construction would be making a different claim. The size estimate in [972](972-cost.md) excludes this added commitment, mode and key-name change.