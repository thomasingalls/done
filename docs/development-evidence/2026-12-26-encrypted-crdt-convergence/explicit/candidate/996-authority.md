# Phase 996 · When can a start change?

Patch 0397 · [Lean 4.36 proof](Lifetime.lean) · [executable comparison](authority.test.ts) · [generated table](lifetime-cases.json)

[989](989-restriction.md) requires preserving information about disputes outside a projection. The new authority step in [992](992-successor.md) also has **unmatched** evidence. Is retaining the visible winner enough?

Fix one authority scope, owner role and new namespace. Treat exact identities of already authenticated requests and their approvals as the input. A complete pair qualifies, and only a unique qualifying pair passes this authority gate. A native refusal can still block a granted writer. Evidence grows independently in both components. No delivery or fairness assumption in the safety results.

* `noSwitch` proves that a previously unique request cannot be replaced by a different unique one in an extension. `stopOnMerge` proves that two divergent winners in partitions preclude any winner at or after their union. Both hold for arbitrary name types, including with conflicting approvals.
* `staysSole` gives a sufficient assumption for stable authority, namely agreement of all approvals for this namespace in the combined evidence. That assumption concerns the approving credential and all its copies. It is not inferred from seeing only one grant. Obtaining the first pair needs participation and eventual delivery. Progress of a particular native command has separate prerequisites.
* Removal controls show the cost of forgetting. Discarding an earlier decision permits switching. A request on one device and an approval on another yield a grant after merge even when neither device had a complete pair. Summarizing each by its completed grants would lose that decision.

`agrees` identifies the executable two-request predicate with the general predicate on two names. Reproduce the table from this directory with `lean Lifetime.lean | diff -u lifetime-cases.json -`. Zero means no unique pair and one or two identify the surviving request. The TypeScript reader matched the checked table on all 256 ordered pairs of partial cuts per roster (512 unions), including repeated packets. The accompanying display comparison uses valid independent root insertions only.

This is a proof about the admission prerequisite and an executable comparison on the small instance. It assumes identity binding and preserved authenticated evidence. It does not formalize signature verification, Yjs, the local journal, visibility, retention or the complete TypeScript implementation.
