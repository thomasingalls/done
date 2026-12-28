# Phase 1012 · Which x did Carol target?

Patch 0413 · [tests](Restore.scala) · [phase 926](../intent/926-branches.md) · [phase 940](../intent/940-intention.md)

[The BFT identifier](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/BFT_RGA.thy#L15-L103) separates a chosen order component from the hash of the generating node. Does the authenticated adapter preserve that distinction when a restored holder repeats the same key, counter and predecessor? **Yes in both fixtures.** This uses the repeatable insertion permission from the proposed test. A conflict over an exclusive right would require a policy.

Simulate the second writer from identical key and empty history. Both select the same order. First, repeat even the nonce with a different letter. Second, repeat the letter with fresh occurrence evidence. Carol sees only x, types z after it and r at the front. Bob deletes only x.

| Two creations | Delivery permutations | Result |
|---|---|---|
| Different letters, same nonce | 120/120 | r first, restored sibling and z present, only original x tombstoned |
| Same letter, different nonce | 120/120 | Same result by exact ID |

Each comparison includes the complete ordered rows, hidden payloads, graph heads and verdicts against in-order receipt. A follow-up after z hit the right position in all 240. Without x, neither the insertion after it nor its deletion attached to the sibling. An exact repeated capture counted once. Two independently authorized deletes on the same target retained two distinct signed event decisions for one integrated effect.

Eight damaged or substituted packets left the view unchanged. Four genuinely signed controls exercised an inconsistent order/hash pair, missing edge, cross-field reference and a known target outside declared ancestry. Only the cross-field target remains waiting because resolution is local to one field and this trial has no negative cross-field lookup. It never uses the other field's creation. The other three fail. A writer authorized for both targets can intentionally produce a different valid edit. These checks do not infer intent.

Run `bash run.sh Restore`. Fresh keys vary the tie order. No claim that concurrent sibling order matches Yjs or that separate captures with identical signed inputs can be distinguished.
