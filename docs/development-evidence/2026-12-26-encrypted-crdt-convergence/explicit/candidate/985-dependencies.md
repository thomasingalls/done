# Phase 985 · Recheck meaning when a contribution leaves

Patch 0386 · [controls](dependencies.test.ts)

[976](976-insert.md), [977](977-undo.md) and [978](978-container.md) distinguish targeting from possible commands. Can a surviving set of direct references stand in for the second replay in [983](983-isolation.md)? Require both positive and negative outcomes on the encrypted replica.

**No.** A link-count optimization would incorrectly pass the first two cases below.

| Change to the author's context after signing | Verified result |
|---|---|
| A creates xy. B deletes x. C inserts ! at zero before y. B/1 later forks. | Both anchors still name A's x and y. Now the same frame can be made only at index one. Refused at the signed cursor. |
| A creates x then y. B deletes x. A compensates both insertions. B/1 forks. | The original effect targets only y. Removing B would make the inverse erase both letters. Block the inverse and leave xy. |
| B creates a note. C writes inside, A withdraws the note. A restored B contradicts the creation. | The child and withdrawal both pass their individual historical checks. Neither enters shared state. The control action had no native links. A dependent on the alternate B text anchor is also blocked. |
| The note is irrelevant to A's grouped inverse. C inserts ! between A's two units. | Whether the fork was discovered before or after signing the inverse, the cold replay keeps !. A continues with ?. |
| A and C saw opposite B/1 note creations at identical native coordinates. Each wrote independently to body text. | Both contributions survive. A2 appends to the combined result. C verifies it. Neither B note is integrated. Withholding the first branch leaves the last command waiting. |

Each actor signs the source it actually selected in the fixture. The cursor change is only a counterfactual. No command was patched in transit. These are targeted examples, with no universal completeness claim about command reproducibility on arbitrary native histories.

**Still blocked.** An author whose own first writing truly used the disputed note cannot issue a later independent root insertion on that chain. The first position is occupied and its native client may already have allocated clocks. The packet set preserves the writing. A writer-lifetime decision remains separate from observation isolation.
