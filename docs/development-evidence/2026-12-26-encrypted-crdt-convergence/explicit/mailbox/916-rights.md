# Phase 916 · Can editing permission be a replicated fact?

Investigation 3 · patch 0317 · [signed rights](authority.ts) · [Lean](Power.lean) · [Veil](Delegation.lean).

**A deterministic policy converged. It changes what withdrawal promises.** This separate authority fixture uses two independently signing root credentials A and B from Alice, Bob C and Carol D. A authorizes C, C delegates to D, A withdraws C, B independently grants D a fresh right. D's two signed edits have identical text and cite different grants. A mailbox supplies no total order. The receiver verifies the signed roster identities against a fixed root and lineage. Every withdrawal on the cited path must explicitly preserve an edit for that edit to survive it. No ambient inheritance from the new grant.

All 720 orders ended with the old path withdrawn and the new one usable. In 180, D's first edit was permissible before the withdrawal arrived. Replaying a signed preservation exception kept its exact named edit. A second root withdrawal without the exception overrode it. Unauthorized withdrawals, altered signatures, incomplete chains and wrong subjects were distinguished. The signature comparison uses generated rights records only. No human-entered data or content-key distribution.

Lean proved the intersection rule for vetoes on a fixed valid path and the conditional indistinguishability result. If a reader sees the same authenticated evidence for an edit created just before and just after a concurrent withdrawal, it cannot preserve the first and reject the second by wall time. Veil checked 30 safety states and 65 product states with weak processing fairness. Caching a past decision or overlooking an ancestor's withdrawal permitted the child after revocation. No proof covers arbitrary delegation or key rotation.

A shared stable final prefix as in phase 905 can preserve established history. A replicated removal rule without that prefix can withdraw previously visible work. Neither stops a party that kept old decryption keys from reading old ciphertext. The evidence says to keep the policy explicit. No policy was adopted for the application.
