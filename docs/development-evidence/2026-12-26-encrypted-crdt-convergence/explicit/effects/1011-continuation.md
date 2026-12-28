# Phase 1011 · An authorized writer can exhaust a fixed order field

Patch 0412 · [control](Continue.scala) · [origin](1009-three.md)

[The export](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/BFT_RGA.scala#L278-L322) accepts a peer-chosen comparable value. Can this adapter continue after any admitted input at its old maximum? **No.** With signed, authorized x at 9223372036854775807 and no other edits, the first attempt at z threw `ArithmeticException: long overflow` in `Graph.View.insert` on 0411. The underlying ordered list had already integrated x successfully.

The experimental generator now takes a BigInt successor. The string order in the export stays unchanged. Keep 19-digit padding for small values. For each additional decimal digit prefix one L, which sorts after every digit. Reject noncanonical target stamps. Equal lengths compare by digit, distinct lengths by prefix. This preserves earlier fixture identities. Size scales with representation length. No allocation proportional to clock magnitude.

On the repaired adapter, signed x at the former maximum, 10^19 − 1 and 10^80 − 1 permitted both subsequent insertions and reproduced rxz. The 18 engine and 144 authenticated schedules still passed. Run `bash run.sh Three Offline Continue`. This repairs a finite representation counterexample in the experimental code. Resource exhaustion from very large inputs, bounded parser budgets and adversarial scheduling remain separate questions.
