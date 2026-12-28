# Phase 960 · What must a returning author bring?

Patch 0361 · run `node witness.mjs` · [test](witness.mjs) · [inclusion checks](index.mjs)

**An old checked source table can leave the receiver. Its independent association with this document cannot simply be dropped.** Closest results are [Snapdoc](https://martin.kleppmann.com/papers/snapdoc-pets19.pdf), [proof-carrying validity](https://publikationen.bibliothek.kit.edu/1000180970/158755065) and [920](../mailbox/920-index.md). The additional question is whether selective evidence for the exact old addresses in [959](959-coherence.md) suffices after those addresses have been reused. Failure would require keeping a larger local basis even with an available author.

## What was retained

For the isolated generated trial, an independently verified unique address table is committed with a binary hash tree. A device locally keeps its root as a permitted source **in this scope**. The signed deletion binds one such root, its native deletion and names. The returning writer can carry the addressed leaves with ordinary inclusion paths. These are supplemental test data. An application would need to protect those too. The receiver checks the whole footprint against this one permitted root. Current bindings map the checked names to local Yjs coordinates.

The old reader compares the source table directly and computes expected effects from native characters unique in the fixture. The reduced reader is given a current serialized snapshot, its own current name table, a retained root set, the receipt IDs and verification context. It has no access to the retired source table or old author frames in the decision function. The harness still holds both for comparison. No disk deletion. A new copy without the anchor has a negative control even with a complete witness.

| Generated comparison | Result |
|---|---|
| Two scopes × three sources (either original or the repaired pair) × two later views × good and false claims | 24/24 agreed, 12 eligible and 12 disputed. Serialized native state, visible text, pending status and subsequent local insertion matched. False claims ran as separate counterfactuals. |
| Remove all evidence, either leaf, repeat one leaf, change an association or damage a sibling path | 72/72 withheld without consuming the edit or changing the document. Delivery of correct evidence then succeeded. |
| Serialize the applied result again and re-encrypt the same command | 12/12 recognized the prior inner ID without another proof or effect. |
| Reader lacks the old root | 12/12 waited even with paths. Keeping the two pre-repair roots alone also did not justify the post-repair root. |
| Accept a root supplied only by the author | An internally consistent table binding 73/0 to x and 73/1 to V made the impossible original splice eligible. Pinning the accepted root withheld that offer. |

Small two-branch case in uncompressed JSON. Old table 401 bytes for five units. Both paths together 575 bytes. One retained digest is 32 binary bytes. The latest nine-unit table still costs 721 bytes. A tiny source is cheaper to transmit whole. These figures exclude receipt indexes, native document bytes, clocks outside this query, authorization, encryption and transport.

## What remains unresolved

This is conditional evidence reuse. A commitment without its leaves cannot answer a query. An offline author may choose a perfectly legitimate view the receiver never checked. A path from a self-asserted root is inadequate for such a view. We have **not** shown that retaining one root per view is bounded, how to store the least information, or how to derive all legitimate views from a common checked cut. Existing current bindings and the duplicate index still grow. Both tested replacement depths are generated independently. We reserialize the result to test retry. No general induction over arbitrary replacements.

The witness reveals membership, equality labels, offsets, path shape and approximate position to a recipient. A permitted reader could distinguish old alternatives via bindings. Withholding from a newcomer prevents this particular operation from being applied. This is not a general history-privacy theorem. Missing evidence is inconclusive, distinct from a supported dispute. We did not prove absence, provide guaranteed archival availability or decide to withhold indefinitely. The next policy comparison concerns withdrawal of a required creator.
