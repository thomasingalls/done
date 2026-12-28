# Phase 986 · Two failures beyond incidental observation

Patch 0387 · [counterexamples](limits.test.ts)

[929](../intent/929-dependents.md) found a later erasure could disappear with an excluded author. [978](978-container.md) separated the visibility of an admitted child. Does independently replaying every candidate in a reduced context preserve both a withdrawal and the ability to keep editing? **No.**

## Withdrawal lost through an earlier command

B inserts x. C creates and writes hidden inside a note. Owner A types ! after x and withdraws C's note. B's restored copy publishes y at the same position as x. Excluding x blocks !. With an unbroken publishing prefix, A's second command, the withdrawal, is now blocked too. It is still an authentic, independently valid instruction from the stipulated owner.

| Did C see x before creating the unrelated note? | Was A's dependent edit present? | Candidate 0 after conflict | Candidate 1 using only live commands |
|---|---|---|---|
| No | Yes | Text reappears | Text reappears |
| Yes | Yes | Entire note blocked | **Text newly reappears** |
| Yes | No | Entire note blocked | Note eligible and hidden |

All three had no visible note after the withdrawal and before the conflict. Both principal configurations. The last two also ran in reverse order. In the middle row the new rule saves the independently created note, but cannot save the issuer's previous dependent body command. Rendering just the eligible native log loses the instruction that kept the note hidden. This is a new adverse effect of the change. All readers here already have keys and encrypted originals. This demonstrates resurfacing to an entitled reader, not key exposure or a product incident.

Do not use the unguarded projection as the candidate's final presentation contract. Resolving this by preserving every historically valid veto would give a potentially equivocating owner lasting suppression power. Test a separate abstention result for disputed visibility without allowing either conflicting claim to supply content. No product authorization ruling here.

## The smallest blocked writer

B creates a note. C writes q in it at C/1. Another B/1 contradicts the creation. C's author position and native clock (75,0) are now occupied in the evidence but absent from the shared document. The isolated copy still recovers q.

1. Trying a new root z at C/1 produces a real same-position fork. The two native creations reuse the same address.
2. Sending that root operation at C/2 omits the required predecessor.
3. Using the old clock sequence in an isolated branch produces a real prior edge to q. A fresh Yjs replay without q leaves that update pending and the body empty.

An explicit transition or different representation is needed **under these rules**. Continuing after observation alone needs neither. Do not silently drop, copy or relabel the old child. A new lifetime would require an authority rule and preservation of the old branch. No such decision or change in this series.
