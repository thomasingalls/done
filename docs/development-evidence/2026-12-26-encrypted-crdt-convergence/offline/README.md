# Phase 863 · Establishing an exact creation reference offline

**Capture the association when the edit is made. Let shared admission wait for evidence, while local editing and saving continue.** An offline device can remember “I deleted this particular B” without asking a service. It cannot unilaterally establish that B will be the shared creation at that clock. On reconnect, discovering an A there must never turn the edit into “delete A”.

26 December 2026 · patches 0262–0264 · [originals and dependency probes](861-footprint.md) · [restores and real receipts](862-restored.md) · [Lean](Transfer.lean) · [proof output](proofs.txt) · [previous comparison](../comparison/README.md).

This investigation proposes a rule for future work. It changes no product behavior and selects no stored or wire representation. The earlier JavaScript and Veil results remain independent.

## Two moments, one obligation

At **local admission**, resolve each external dependency of each original update in the exact version used to prepare that update. Keep that observation with the accepted command through journal replay, durable copy, lock and restart. In the small experiment, a creation is a source occurrence, an offset and the sources behind it. If two insertions of `!` have identical bytes but refer to different letters, even a later deletion of the exclamation must distinguish them. Internal dependencies are part of the same original. Writer-clock order also matters for edits to otherwise unrelated text.

At **shared admission**, require evidence that the references in the edit resolve to those *same* creations. Retain the prior [exclusive allocation and signed prefix condition](../comparison/859-admission.md) on newly created slots. An original from another writer can still be a legitimate target. Enforce the check before handing the update to Yjs, including its pending queues. The sender and receiver have different knowledge.

| Stage | What can be established | If the evidence is absent or contrary |
| --- | --- | --- |
| Offline save | The authoritative local pre-state and ordered originals can identify the target in this local branch. Later edits can depend on that provisional identity. | Preserve work. Never substitute today's occupant for a lost observation. Local acceptance makes no promise of shared validity. |
| Preparing to send | Resolve each provisional dependency to a verified creation, using the exact authoring evidence. A genuine local creation can go first. | Wait for its proof. If the branch loses, retain it and its dependents for repair. Never rebuild a stale command against the winning text. |
| Receive, reopen and replay | Validate authority and continuity, derive the required edges independently, and check that the authenticated references and actual target creations agree. | Missing means wait outside live Yjs. A contradiction blocks that effect. Neither permits silently skipping a signed position or advancing a snapshot cut. |
| Reduction or transfer | Show that a surviving original, verified checkpoint interpretation or equivalent evidence preserves the same answer for all outstanding and still admissible references. | Keep the relevant evidence. Equal document bytes or clock counts alone are insufficient. |

The conservative trial would resolve predecessors before releasing dependent updates. This can delay later work on the same ordered stream, indefinitely if evidence never arrives. Do not bypass the stream, force a network round trip per key or split an atomic command to make this work. An ordered group might instead establish earlier sources and validate dependent ones together, on isolated state, before *any* member is admitted. That requires ruling out circular justification and defining the fate of an invalid group. A speculative send that arrives before proof also needs durable pending behavior. Neither variant was implemented or timed.

## How to get from a private original to a shared fact

1. **Keep the original occurrence fixed.** The current capture ID, source index and exact source provide a local starting point for the tested edits. Also keep the creation's scope, exact dependencies and covered offsets. A random ID is useful for lookup. It proves neither exclusive ownership nor protection from rollback. A carried foreign struct retains its established identity. A retransmission does not create another author.
2. **Verify the association at publication.** [Current allocation](../../../../src/crdt/accountEnvelopePreparation.ts) records the source ID, index and capsule digest locally in a particular position and order. The [envelope body](../../../../account-protocol/envelope.ts) gives peers the actor and updates. It does not expose that local mapping. A potential common name is an unambiguous creation in an authenticated, non-forking accepted history, down to the original and offset. A local owner with proof of the exact source-to-envelope association can relate the two, including a reverified retry. Check the original dependencies as well as the bytes. A signed receipt proves the service decision for an upload. The service has not established the meaning of its encrypted Yjs contents.
3. **Check the other end independently.** Reconstruct the authorized creation in that history and its meaning, accounting for earlier references, valid retransmissions and carried data. Never take the first carrier as the creator. A bare position, a locally regenerated envelope or the device credential alone cannot establish the association. Legitimate resealing after a refusal can change the transport identity. An independently verified connection to the same original must survive that change.
4. **Preserve provenance across a cut.** [Baseline replay](../../../../src/crdt/localBaselineReplay.ts) carries unconsumed sources and consumed indices of partially used capsules, and retains signed boundary evidence. It does not promise a mapping from every retired slot to its original authorship. One and three original transactions produced identical Yjs checkpoint bytes in phase 861. A common verified base can anchor future work **only if** its interpretation is shared and the transition accounts for every reference that can cross it, including an offline returning device. A local reduction or a fresh installation cannot independently rename the same creation. Never infer the missing past of a legacy edit from the state it encounters.

## Restore is the deciding case

An image taken before an edit may later create a competing branch, even with the same credential. A new writer number on ordinary open reduces accidental reuse. It gives no proof about clones. A copy taken after the edit can retain its original and dependencies. Two physical copies of identical evidence are indistinguishable as separate acts. For this experiment they represent one logical occurrence. An independent recreation with a different capture is conservatively distinguished even for equal text.

In phase 862 a **saved envelope** was sufficient to recover a lost acceptance for a first upload under unchanged authority. An earlier copy with the very same A and capture ID sealed a different envelope. The service returned the decision for the first upload. The owner stopped publication and kept A. A copy with B and a copy that independently retyped A also stopped. Do not upgrade any of these to success based on plaintext similarity, positional equality or the appeal of recovering an identical copy. The stronger signed-conflict policy remains in force. A separate certified recovery that replaces credentials must rely on the shared authenticated history for old origins. It cannot recover an unsent local original merely by obtaining the account keys.

Already admitted writing and its dependents must survive intact, including [legacy AX!](../../2026-12-03-history-followups/753-identity-repair.md). Preserving the original branch is different from authorizing it to merge. This work authorizes no deletion, rebase, automatic resolution, movement of a disputed cursor or reinterpretation of previously visible writing.

## What Lean checked

[Transfer.lean](Transfer.lean) imports the existing phase 858 address requirement. It checks arbitrary finite lists of dependency lookups, including repeats. Roles and slots can be the keys. A lookup either resolves to a creation or is unavailable. The same ordered dependencies must be derived from the same authenticated original on both sides. A name is abstract. The proof assumes a common meaning for resolved names, never a particular serialization.

- `transfer` proves that comparing the sender's frozen observations to the released names and checking the same names against the receiver's current targets gives pointwise identity if those names have stable meanings. Other entries in the two views may differ.
- `slots` gives a narrower alternative. If honest senders check the frozen association before release, recipients check it before application, and all verified assignments are single-valued per slot across the relevant histories, the slots themselves can serve as implicit references. The proof derives agreement on the used slots from partial lookups and uniqueness. **The current protocol does not guarantee these premises.** A receiver seeing only the slots cannot observe whether an old or faulty sender checked its basis. This explains why the phase 858 impossibility result still applies when a competing branch can send.
- `available` and `usable` establish that complete matching observations can pass, either with those implicit names or with a verified inverse for explicit names. `distinguishes` connects the latter to the earlier separation condition. `absent` proves missing evidence cannot pass.
- `ancestry`, `restore`, `rebound` and `unstable` check the differing parent, correct branch, incorrect reconstruction and inconsistent naming cases. Even two successful local checks fail to establish correct targeting if the same name resolves differently. Reconstructing the claim against the wrong view also passes when the claim is internally consistent.

These are structural proofs, with no scheduler or fairness assumption. They do not prove that the extraction covers all Yjs uses, implement the correspondence between local and public names, verify the client code or establish progress, delivery, bounded storage or repair. A deliberately false but consistent declaration remains possible for an authorized editor. The experiment concerns what that editor declared and actually referenced. It cannot establish human intention.

## Next bounded question

Can a verified prefix, a common base and the evidence retained for still-local sources preserve the association through a reduction while a stale copy returns? Compare a proven ancestor, one missing ancestor and a conflicting ancestor. Include the same-capture pre-seal restore and a dependent edit already queued. Require both the original and a joining reader to reach the same decision while preserving local work. Test the implicit-slot hypothesis separately from explicit references. Stop before choosing a storage or transport design. This will tell us where an independent reader actually needs more evidence.

## Reproduce

Run the two linked probes for their respective observations. For this proof, from this directory with Lean 4.36.0 available, compile the unchanged phase 858 module into a temporary directory, then check the new file.

```sh
out=$(mktemp -d)
lean -R ../comparison ../comparison/Address.lean -o "$out/Address.olean"
LEAN_PATH="$out" lean Transfer.lean
```

All eleven printed declarations checked. Only `propext` and `Quot.sound` appeared in the dependency report. No new Veil search, release checks or product changes were needed for this structural comparison.
