# Phase 878 · When does the application meet the proof's assumption?

**The proof needs every way a device can learn about writing to be visible in the evidence.** That now has a precise statement, a table of which ways were tested, and three limits. One claim made in phase 875 was wrong and is withdrawn.

26 December 2026 · patch 0279 · test only · [Evidence.lean](Evidence.lean) · [output](evidence.txt) · [snapshot counterexample](settled.mjs) · [output](settled.txt).

## The assumption, taken apart

[Cut.lean](Cut.lean) assumes an author names only the common starting point, earlier accepted uploads, or its own upload. `honest` now derives that from facts about devices. An author's document can hold a creation only because it started with it, received it from something the service accepted earlier, or typed it. And its own originals are sent in the order it made them.

| How a device can come to hold writing | Where the evidence is | Status |
| --- | --- | --- |
| The common starting point | Every device has it | Assumed |
| Another device's stream | Signed positions | [874](874-order.md) |
| A snapshot | Named in the signed reply | [874](874-order.md), [875](875-computed-scope.md) |
| Another life of the same device | Its own stream | [876](876-restored-copies.md) |
| Handoff to a new device | Listed in the signed reply | [877](877-handoffs.md) |
| Handoff from lost-device recovery | Listed in the signed reply | Not tested |
| A removed device's stream | Its final position is in the reply | Listed after a real removal ([883](883-existing-rules.md)). Reading it on a surviving device not tested |
| Writing under an earlier key | Needs the older key kept | Not tested |
| Import of older local data | Assumed to become its own typing | Not examined |
| Its own typing, sent in order | Its stream | By reading: uploads take the next unsent originals in order ([accountEnvelopePreparation.ts](../../../../src/crdt/accountEnvelopePreparation.ts), line 60) |

The list came from searching for every place the application applies an update to a document. A new way of delivering writing would have to be added to it, or the guarantee stops holding without any visible failure.

`ownStream` shows that leaving out even one stream breaks the result when that stream is the reader's own.

## What a clean comparison proves

The application compares what creations look like. `sameLook` states what follows: the author meant something with **the same content** as this device's creation. It does not say it is the same one. `neverOffered` is the exception from phase 876. If no evidence contains this device's creation, the author cannot have meant it.

So the rule delivers equal content at every named identifier, not equal identity. Two identical creations that have both been uploaded remain out of reach.

## Correction: a snapshot does not settle an identifier

Phase 875 said an admitted snapshot could settle identifiers the way starting text does. **It cannot.**

1. `A` is covered by an admitted snapshot. A faulty device also claimed `C` at that identifier, beyond the snapshot's cut.
2. A healthy device had read only `C` when it went offline. It deletes `C` and uploads later.
3. A reader that treats the snapshot as settled stops the faulty stream, trusts the healthy one, and deletes `A`.

The [test](settled.mjs) reproduces this. Deleting `C` before the snapshot and deleting `A` after it are **the same bytes**, so nothing in the update says which happened. `snapshotDoesNotSettle` proves that both uploads satisfy the assumption.

`settled` gives the condition that does work: the author already held the creation when it wrote. Starting text qualifies because every device begins with it. A snapshot qualifies only for an author known to have installed it, and an upload does not say so today.

**The cost is availability.** Phase 875 kept one faulty device from stalling others near starting text. That protection does not extend to anything written since. A faulty device can re-claim any later identifier and make healthy edits near it wait.

## Reproduce

```sh
cd docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
out=$(mktemp -d)
lean Cut.lean -o "$out/Cut.olean"
LEAN_PATH="$out" lean Evidence.lean
node settled.mjs   # from the repository root, with its path
```

Checked with Lean 4.34.0, as before. The proofs cover the argument, not the TypeScript.
