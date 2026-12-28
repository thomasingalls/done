# Phase 1017 · Replace the receiver's packets with an authenticated local summary

Patch 0418 · [Reader](Basis.scala) · [independent comparison](Compare.scala) · [complete candidate](../effects/README.md)

**An old deleted letter can be omitted from this replay.** The [published insertion and deletion functions](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/BFT_RGA.scala#L260-L322) need the exact element ID, ordering and referenced element to integrate the edit. The remaining question is whether the evidence authorizing a target, protecting a retry and positioning the next edit can survive discarding old packets. This first candidate keeps a linear table.

## The boundary

Bob builds a separate state from verified received packets. The writer never calls the complete reader. It checks signatures and scope against the same pinned roster and input decoder, keeps one certificate result per immutable slot, and reduces each direct edit to an event digest, original node address, field, author, order, exact target, canonical edge check and any retained letter. A delete also retains its own event identity even when another delete has the same graph address. Owner exclusions and withdrawal contexts survive separately. A device-local key seals the canonical sorted table. A separately held pin binds it to this local scope and generation. Reopen has only that image, pin, roster and key. The encrypted device journal for locally authored work remains separate. No live application data, service or format change.

There are two different implementations. The complete reader runs the published graph check and full interpretation starting with all original signed packets. The replacement reader checks the one permitted direct edge, resolves dependencies with an indexed queue, and calls the same published generic list primitives on original IDs. It never gives a placeholder node a fabricated hash. All new packets undergo authentication before lookup, including retries. The direct-only restriction is checked before summarizing an event. A complete-history or cursor claim would need its own evidence rules. Mixing one into this experiment is refused.

Reopen preserves earlier decisions under this trial's fixed authority and immutable slot answers. Active and historical views are recomputed independently. Retire explicit letter values for tombstones, final refusals, effects blocked by those refusals, and permanently withheld fields. Treat unknown rights and pending anchors separately. Keep the letter if it could still appear. Under these rules a valid delete can lose its effect only by losing the insertion it targets. An owner veto cannot be reversed. If deletes can be revoked independently, content can be restored by Undo, a field can be reinstated or authorization rulings can be reversed, this erasure argument no longer suffices.

## First checks

Six starting cuts included deleted x, excluded x, unseen x, a withdrawn field with an excluded dependency, an absent certificate and a pending child. At the cut, after every late packet and on second reopen, all 66 observations agreed on event decisions, ordered IDs and tombstones, heads, retained letters, highest order, displayed P and Q, and verified owner withdrawals. Includes the original eligibility decisions even when the current projection differs. No comparison of deliberately omitted plaintext, restoration of arbitrary historical displays or independent validation on a new device.

This is a receiver-local cache of earlier verifications. No equivocation by the grant authority, key theft or rollback of both pin and image is covered. No interchange of snapshots, service trust, physical deletion or atomic storage implementation. Both implementations share the cryptographic and event codecs and upstream list operations. The independent evidence concerns replacement and replay. Digest associations remain sensitive metadata. Omitting an explicit letter is not proof of confidentiality, irreversible erasure or bounded space.

Reproduce with `bash run.sh Compare` in the completed series.
