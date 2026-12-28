# Phase 914 · Does the service have to order edits?

Investigation 1 of 10 · patch 0315 · [facts](facts.ts) · [encrypted split](split.ts) · [Lean](Policy.lean) · [Veil](Split.lean).

**No service order was necessary for eventual agreement in these fixtures.** Keep immutable authenticated events in a set. Reconstruct the view when that set changes. A sender supplies an authenticated stream position and the identity of its own predecessor. The fixture uses generated v2 encryption as a private carrier. No server receipt or sequencing key enters the reader. Both readers have independent credential bindings, writer grants, workspace lineage and the same fixed generation key. Only the transport needs to be blind. Author order within a chain is still meaningful.

Restore A twice. Let one partition see a and its removal, the other b and a child of b. D contributes unrelated z. Merge all five pieces, including two claims at A1, in 120 orders with duplicates. Keeping the first arrival yielded two texts. Selecting the smaller event ID always gave the same text but lets a writer influence the winner and can retract existing work. Withholding both branches always gave z, left their dependents unresolved and retained the conflicting facts. A different seal of the same original identified the same event. A damaged signature failed. A genuine chained edit arriving before its parent waited. An incorrect predecessor did not advance.

**Use withholding as the conservative experimental comparison.** Neither reinstating an edit after undo nor silently erasing local work is an approved application policy. Materialization here is a fresh computation, never subtraction from a live Yjs document. Observers given only one branch cannot tell whether a second one exists. A partitioned malicious mailbox can withhold it forever.

Lean checked four statements. If each isolated exclusive claimant must be published, adding evidence can never withdraw a publication, and both cannot occupy the slot, contradiction follows. The proof is conditional on exclusivity. It says nothing about a representation that can retain both. The union lemma only proves a common deterministic function of the same fact set agrees. It does not prove that the function implements the right semantics. The two remaining statements check the singleton and withdrawal cases.

Veil starts with conflicting observations. Six safety states and 16 product states checked recomputation after exchange and independent progress under weak fairness of those local actions. First-arrival permanence, globally parking unrelated work, and assuming eventual agreement without any exchange each gave the expected counterexample. No assumption of delivery in the safety result.

Scope throughout the new directory is generated data. Signed envelopes are used where explicitly stated. Other tests pass authenticated facts directly. No production verifier, service or format changed. Prior experiments remain separate reference evidence.
