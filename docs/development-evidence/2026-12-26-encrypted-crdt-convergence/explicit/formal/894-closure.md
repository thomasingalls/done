# Phase 894 · Which rows can settle together?

**Two settled readers of the same delivered history admit exactly the same rows in this model.** This proof covers arbitrary finite sequences of successful admissions. It includes a late restored copy trying to reuse an occupied slot. It does not need a common delivery order or a promise to deliver every row.

Patch 0295 · experiment C · [closure proof](Closure.lean) · [executable dependency check](Reader.lean).

A row is one publisher position. The history fixes the authenticated facts, with one body per position, one permitted publisher per writer, and a common starting interpretation. A reference identifies a full origin, including its occurrence, offset and ancestry. The proof is parametric in that identity type. It would also prove agreement on bad identities if both sides had discarded the same distinction. Keeping the right meaning requires separate tests.

## The part that needed proof

A successful row has all preceding positions, covers only its granted writers and resolves every required target to the same creation. It cannot replace an occupied slot with a different origin. Repeating an exact birth adds no new assignment. Delivery, waiting and unrelated jobs do not change this projection.

The occupancy check makes a simple monotonicity argument invalid. A second reader could have more rows and discover a competing assignment. The inclusion proof considers each successful step on the left and a settled execution on the right. Every prior success on the left has already been shown to be present on the right. Suppose the right refuses this row because of an occupant.

- Its grant forces the occupant to be in this same publisher's stream.
- An earlier occupant was already checked on the left, with the same meaning.
- At the same position the two readers have the same authenticated body.
- A later occupant required admission of this very row.

Thus the step is already present or remains enabled on the right. Applying inclusion both ways gives equality. Separately, uniqueness and no substitution hold even before settlement. No scheduler can make a wrong target safe by delaying it.

## Boundary

The Lean scan gives a decisive mismatch priority over missing edges. Its two verdict equivalences and refinement theorem connect a faithful slot index to the relational rule. Scope, shape, grants, the decoded footprint and immutable per-row validity are inputs. Grant and occupancy are checked explicitly. Earlier positions start at zero in Lean. Well-formed originals must integrate once their dependencies are present. This last assumption needs checking in the Yjs implementation. A signed fork falls outside the fixed history. Local preservation, rendering, cryptography, liveness and persistence are separate obligations.

With Lean 4.36.0, from here, run the following. Both files checked. The eight printed dependency reports contained only the standard axioms `propext`, `Classical.choice` and `Quot.sound` or subsets.

```sh
out=$(mktemp -d)
lean Closure.lean -o "$out/Closure.olean"
LEAN_PATH="$out" lean Reader.lean
```
