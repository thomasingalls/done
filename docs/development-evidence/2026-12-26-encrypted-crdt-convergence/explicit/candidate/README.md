# Phase 981 · Candidate 0, an encrypted full-history replica

Patches 0376–0382 · [multiplayer requirements](../multiplayer-amendment.md) · [source-view result](../unseen/README.md)

**Use this replica as the candidate from now on.** Every new phase should change the runnable candidate, show a specific failure or establish a property of it. Keep the existing experiments independent. In particular do not replace the ordinary native sequence algorithm. The main obstacle uncovered here is in admission.

## Running slice

[Replica](replica.ts) owns the set of authenticated, encrypted operations. [Document program](notes.ts) composes body text, a named Undo group and nested writing. It works with four generated device credentials assigned either to one person or to three people. All begin with an empty document, fixed distinct client numbers per credential, the same membership and the document key. TypeScript usage inside this experiment:

```ts
import { group } from "./replica"
import { documentProgram, project } from "./notes"

const { device } = group(documentProgram)
const a = device("A"), b = device("B")
const seed = a.edit({ op: "insert", index: 0, text: "xy" })
b.receive(seed.wire)
b.edit({ op: "insert", index: 1, text: "!" })
a.edit({ op: "undo", of: [seed.id] })
a.receive(...b.packets())
b.receive(...a.packets())
// project(a.state().prior).body and project(b.state().prior).body both give "!"
```

The same signed event can be opened from fresh ciphertext. The evidence set only grows. The authorized shared view is derived again and can shrink. This is a correctness reference with exhaustive replay of small histories. It is intentionally expensive. A service need not order the facts or inspect the contents. Confidentiality here assumes intact keys and ordinary library guarantees. The generated harness controls every credential. Real key distribution, lengths and timing, hostile framing, growth limits and durable device storage remain outside this slice.

## Decisions from the comparison

| Claim | Exact targeting establishes | Additional obligation in this candidate |
|---|---|---|
| [Insertion](976-insert.md) | The named anchors exist with the supplied role and offset. | An actual gap at the claimed index in the declared view. Of 224 anchored frames, 112 had no possible cursor, 56 worked elsewhere and 56 worked at that index. A tombstone can be a legitimate anchor. |
| [Undo](977-undo.md) | Which earlier units or newly created slots the compensation uses. | Reproduce an inverse of the explicitly named local suffix at the members' actual declared prefixes. Private grouping is unknowable. A new copy of concurrently deleted text can become visible. |
| [Nested writing](978-container.md) | The old containing creation, including when inherited through another edit. | It must have been available in the declared view. Later withdrawal can hide a valid child. A replacement with the same path never inherits the child's edit. |

Require reproducibility when the protocol claims a particular native operation. A different contract could directly sign an independently permitted effect. No downgrade from a rejected stronger claim. None of these checks proves human intent. Which operations are permitted and which may stay visible are independent decisions. With full text editing rights, an actor refused a false Undo can still deliberately delete the characters.

[Phase 975](975-replica.md) specifies this boundary. [Phase 979](979-merge.md) combines all three operations across 1,440 encrypted delivery orders, including independent native replay, encoded state and a later edit. [Phase 980](980-replay.md) proves the model criterion for a single source-faithful replay of all tracked edits. Neither is a general convergence or refinement proof.

## First failing requirement for the next candidate

**Fault isolation.** A observes B creating a note. A writes to an unrelated empty text field with zero external links. A restored B contradicts B's first event. A's writing vanishes from the provisional view and A's next edit is blocked. The history is retained, but this is an unacceptable coupling for a general-purpose candidate. [Executable counterexample](mixed.test.ts).

Next change the replica at that point. Keep the original signed source for checking what was possible. Distinguish shared eligibility dependencies from observations. Try preserving A's contribution and enabling a subsequent edit without a new signature for A's first edit, silently choosing a B branch or changing the old target. Keep the original negative control. An operation with no raw links can still depend on positions, deleted neighbors, authorization or hidden context. A mere filter on link count is inadequate. The filled gap, grouped inverse, replacement and mixed histories must stay in the comparison. If a valid continuation needs an explicit branch transition, bring back the smallest example before choosing its semantics.

This priority keeps three separate decisions open. Choosing a display treatment for an authorized child, permitting a restoration after revocation, and establishing which facts may retire all require more than the temporary shared visibility rule here. No product, format or authorization change is implied.

## Checks

From the repository root with installed dependencies and Lean 4.36.0 available:

```sh
x=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/explicit
k="$x/candidate"
./node_modules/.bin/tsc -p "$k/tsconfig.json" --pretty false
./node_modules/.bin/vitest run --configLoader runner --config "$k/vitest.config.ts" --no-cache
export LEAN_PATH="$(mktemp -d)"
lean --root="$x/unseen" -o "$LEAN_PATH/Source.olean" "$x/unseen/Source.lean"
lean "$k/Undo.lean"
```

12 candidate tests passed. Separately reran all 17 [unseen-view](../unseen/README.md) tests, 21 [collision](../collision/README.md) tests, and unchanged [pair](../bridge/pair.mjs), [witness](../bridge/witness.mjs) and [withdrawal](../bridge/withdraw.mjs) controls. All passed. Passing includes explicit reproduction of the isolation failure. No user data, deployed formats, application code or service changes.
