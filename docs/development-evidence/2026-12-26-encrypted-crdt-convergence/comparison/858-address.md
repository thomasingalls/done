# Phase 858 · What a deletion must distinguish

**For a legitimate third-party delete to work, its receiver must be able to tell its target apart from every different creation that could have produced the same request.** For a receiver that has already settled on one creation, this distinction is also sufficient to decide the abstract delete once the evidence is available. The [Lean proof](Address.lean) isolates that claim from any particular delivery policy.

26 December 2026 · patch 0259 · [experiment](../856-dependent.md) · [design](../README.md). No change to Account behavior.

## The question Lean checks

Fix one recipient with creation A at the contested slot. Hold its other observations and schedule fixed, including any random choices. Let `observe` give the entire available distinction between sender histories. It can include authenticated context, later replies or a trusted statement. The algorithm can consult that evidence and the processing turn. It has no argument for the hidden creation the sender observed.

For an authorized, delivered delete in a ready execution, the recipient must eventually apply it to A if the target was A. For any other target it must never apply it to A. These are the two directions of `Contract`. Its existential counts an effect at some finite turn. Duplicate handling, availability of evidence, queue progress and which creation should have won are separate obligations.

- `necessary` fixes a turn when the valid delete takes effect. If a different creation gives the receiver exactly the same observations, the same computation applies the delete at that turn in the other history. This proof quantifies over all response functions within that observation boundary, without a finite retry bound.
- `sufficient` exhibits the equality decision on the first ready turn for evidence with decidable equality that separates A from all other possible targets. This assumes validated evidence. The proof does not supply a way to produce it.
- `legacy` instantiates the ambiguous pair at 73:0. `separateDevices` shows how naming the creating credential can distinguish this particular pair. `clone` supplies two different originals created under the same credential, writer and clock. A device grant alone cannot distinguish them. `exactOrigin` treats the exact item as an abstract witness, leaving its realization open.

## Where the result stops

The domain of possible targets matters as much as the evidence. If the construction prevents reuse even across restore, or no dependent operation can escape a provisional branch until its creation has an agreed identity, that can shrink the domain. If fresh evidence arrives from elsewhere, the two observations may differ. The result requires neither a new field nor a particular allocation mechanism. A correct reference identifies the observed creation. An authorized writer remains able to delete a different item deliberately.

The proof is about a conditional end-to-end property. It does not derive evidence equality for the application from its implementation. The independent [frame and signed Account experiments](../856-dependent.md) provide the concrete examples. The core Lean file has no imports. Run `lean Address.lean` with Lean 4.36.0. All six declarations checked. Five use no axioms and `sufficient` reports only `propext`.
