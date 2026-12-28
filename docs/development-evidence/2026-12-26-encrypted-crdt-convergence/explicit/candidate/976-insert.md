# Phase 976 · A legal gap in the declared view

Patch 0377 · [insertion differential](insert.test.ts)

[Lean-Yjs's indirect correspondence](https://github.com/iasakura/lean-yjs/blob/6a1bfe1949602ccc7596b24de0fb0555c5d158ae/LeanYjs/Indirect/Algorithm/Equivalence.lean#L185-L217) and [944](../collision/944-native.md) use legitimate origins. Does exact addressing alone establish that an author could have emitted a particular plain Y.Text insertion? If some pair is unreachable, keep a separate rule for claims about native editing. If it is reachable at a different cursor, make clear what the command promises.

**Two authentic anchors can describe no current gap.** A inserts xy. C inserts ! offline between the two cells. B independently inserts z there, then deletes z. The legitimate C command still passes after B's work arrives and yields x!y. Give C's original frame to the same signer with B's work now included in the declared view. The named x and y remain independently present. In xzy and again in xy there is no index producing that frame. In the latter the actual Yjs gap is the deleted z followed by y. A fresh insertion naming the invisible z is legitimate. Rejecting all deleted anchors would lose honest work. Checking only visible neighbors would accept the stale declaration.

## Bounded differential

Start with abc. Try every deletion mask and either no extra character or a fill at every remaining cursor. Cross the resulting views with all four original insertion frames. Repeat with one and multiple principals. Reuse genuine original frames under different declared sources as counterfactuals. The concrete xy substitutions above are separately signed. Compare each against every native cursor, the signed index, and a second calculation walking native structure.

| Outcome among 224 structurally addressable trials | Count |
|---|---:|
| Same frame possible at the declared index | 56 |
| Same frame possible only at another index | 56 |
| No position produces the frame | 112 |

For all 224 the gap from the physical predecessor and next visible unit (or end) located exactly the index found by native execution, including absences. A checked per-index boundary pair suffices for this part of the unformatted ASCII comparison given the other structural checks and fixed numbering. The pairs were derived locally from full views. No compact authentication or incremental maintenance of that information was tested. Canonical bytes remain the candidate oracle. See pinned Yjs 13.6.31, `src/types/YText.js`, `findPosition` and `minimizeAttributeChanges`.

**Candidate consequence.** If the operation promises a specific cursor, require that cursor. If it promises an insertion into some legal source gap, the moved 56 can be allowed. Neither rule concerns the cursor in the destination. These are validity checks on an existing algorithm, with no change to sequence ordering.
