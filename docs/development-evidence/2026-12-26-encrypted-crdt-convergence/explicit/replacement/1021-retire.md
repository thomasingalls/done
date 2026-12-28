# Phase 1021 · What is safe to omit repeatedly?

Patch 0422 · [Lean 4](Retire.lean) · [reader](Basis.scala) · [earlier locality proof](../effects/Effects.lean)

[Phase 1014](../effects/1014-model.md) asked which facts affect admission. Can an omitted **letter** later become necessary to display one of these chains? The answer is no for the rule below. It depends on a stronger condition than simply being invisible at the cut.

* Each immutable direct chain names exact creators and grant slots. The semantics distinguish eligibility of an anchor from whether its own character is displayed. The modeled tombstone needs a correct exact deletion and a grant for its issuer.
* Earlier verified permissions cannot change to a different answer. A missing answer can arrive later. Evidence, exclusions, permanent invalidity, correctly addressed deletions and field withdrawals persist. A change to this policy invalidates the reuse argument.
* `ancestors` shows that admission in the future requires every member of that chain to have remained possible at the cut. `needed` adds the field and the creation's own tombstone. A deleted ancestor does not by itself justify dropping the child's character.
* `displayAfterCut` and `repeated` prove display agreement through a finite sequence of payload reductions for any later input extending all cuts, on **the same independently supplied ordered rows**. This last qualification matters. No theorem here justifies removing the structure needed to compute that order. No delivery fairness needed.
* Concrete controls distinguish deletion of x from exclusion. With x missing, a pending z can become visible even though x never does. Undoing a delete independently permits a dropped character to reappear in the original model and violates the extension premise.

This is an abstract sufficient criterion. In the Scala trial a denial of an ancestor propagates, a malformed direct edge cannot be repaired by unrelated facts, and active deletions require admitted targets. The implementation is conservative about some unresolved facts. Correspondence with the Scala compactor, authenticated evidence, full graph validity, concealment, retention of the local author branch and order reconstruction are outside the Lean theorem. The differential checks the implementation separately.

Reproduce with `lean Retire.lean`, here Lean 4.26.0-rc2 with no extra packages.
