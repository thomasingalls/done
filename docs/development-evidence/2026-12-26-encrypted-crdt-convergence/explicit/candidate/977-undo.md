# Phase 977 · What can an Undo promise?

Patch 0378 · [candidate program](undo.ts) · [independent live controls](undo.test.ts)

[946](../collision/946-live.md) and [959](../bridge/959-coherence.md) established that live Undo state matters across address changes. Pinned Yjs `src/utils/UndoManager.js` groups tracked transactions by origin and timing. Can a public inverse be independently verified from authenticated sources? Reject a claim about a person's private stack if two honest executions look identical. Drop a plain final-state replay if author order changes the answer.

**Keep an explicit compensating command in this reference.** Require the ordered IDs of the author's own latest contiguous group of body insertions or one latest body deletion. Give the named edits a common tracked origin in Y.UndoManager. Replay **each at its recorded source** before introducing later arrivals. Check that the resulting single Undo changes the declared view and produces exactly the claimed update. An insertion restored by Undo gets a fresh event and can anchor a later edit. General Undo, Redo, multiple consecutive inverses, rich text and nested types remain outside this fragment.

| Check | Observation |
|---|---|
| A produces x then y, with or without a private capture boundary | Same signed editing facts can underlie both executions. Identical native updates and encoded xy. Native Undo leaves x or empty text. Both declared groups replay. No observation proves which personal stack existed. |
| Claim a two-insert group while erasing just the correctly named y | Targets resolve. Compensation fails. B claiming A's Undo also fails. With ordinary delete rights B can issue a direct deletion with those same bytes. |
| B and C independently delete A's x | The same final state gives stack depth 1 when tracking B first and 0 when tracking B after C. The latter ordering cannot reproduce B's transaction. B's own source puts its delete first. |
| B compensates after learning of C's deletion | Native Undo restores x as a new creation. Both receiving orders admitted it and could subsequently write x!. A signer substituting Z with valid structural references failed replay. |
| B inserts ! between A's two insertions | ! survives A's grouped inverse whether B was observed before Undo or delivered afterward. |

First four rows compared both principal configurations. Grouping and compensation were also compared to ordinary live Yjs edits without reconstructing the private stack. The synthetic replay fixes capture timeout to infinity for a declared group.

An important restriction on later reuse follows. In these tests the signers may already read and insert the text. Independent deletion of the old creation does **not** prevent native insertion of another copy. Never interpret support for this compensation as authority to disclose content after a withdrawal. The stronger check buys a verifiable claim about a specified inverse. It gives no general protection against someone already permitted to retype the content. A final snapshot and target addresses alone failed to stand in for the relevant history.
