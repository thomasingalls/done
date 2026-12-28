# Phase 1037 · A superseded signature may remain in circulation

Patch 0438 · [Lean 4](Grant.lean) · [Executable switch](Agreement.scala)

The [earlier four-voter proof](../intent/Close.lean) counts double signers. Reconsideration deliberately allows an honest witness to sign a different proposal. Does this permit two different certified grants even if the relay keeps every signature?

**No in the stated one-parent model.** Lean checked two results for arbitrary fact and cut types, finite vote histories of any length and one possibly unconstrained position out of four. Each signature is counted by position. Identical retries represent the same vote.

* `includes`. Every certified cut contains every registered fact. This uses a common honest position in the acknowledgment and closing sets. The honest log covers everything the position acknowledged before it voted. The persistence rule extends this to all its later votes.
* `unique`. Any two certified cuts are equal, including the grant and key identities represented by the cut type. Their honest common voter can have superseded earlier proposals, but each superseded proposal omitted a registered fact. By `includes` neither certified proposal can be one of those. Both must be its last choice.

`Log` models the no-reopening rule by requiring the first choice to contain all acknowledgments that an honest position ever issues for that parent. In Scala the acknowledgment path closes irreversibly on first vote. Each change needs a registered fact absent in the old choice and preserves that choice's inventory. The implementation also checks the entire registered inventory in the replacement. Treating three promises of a row as sufficient, even in different sets, relaxes the evidence the model needs for a switch.

The proof assumes authentic signatures, fixed distinct positions, stable names, a pinned parent interpreted identically and correct serialized logs for all honest positions. Separate field parents get separate proof instances. It proves no connection to actual Scala serialization, no crypto implementation correctness, no independence for cross-field dependencies, no authorization policy, no availability and no guarantee of progress in a partition. Run `lean Grant.lean`. The two results report only `propext` and `Quot.sound`.
