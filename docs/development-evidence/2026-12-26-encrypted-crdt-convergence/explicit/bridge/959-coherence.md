# Phase 959 · A coherent source for a native deletion

Patch 0360 · run `node pair.mjs` · [pair](pair.mjs) · [fixture](basis.mjs)

**A recipient can distinguish the two claims with a verified source view.** [Byzantine RGA](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/BFT_RGA.thy#L76-L103) checks the referenced creation. [Lean-Yjs indirect simulation](https://github.com/iasakura/lean-yjs/blob/6a1bfe1949602ccc7596b24de0fb0555c5d158ae/LeanYjs/Indirect/Algorithm/Equivalence.lean#L185-L217) keeps the same names. Our extra question from [945](../collision/945-later.md) and [948](../collision/948-coherence.md) is whether the same two target names justify both a native command before repair and one after it. Failure with complete evidence would stop the witness investigation.

## Run

A generated writer issues xy with a separate same-writer continuation dot. A second original issues UV. Both start at 73/0 under the same credential, in distinct delivery positions. Both are stipulated eligible in an experiment-only recovery view. A same-position conflict separately stops. An independently signed C deletion travels inside an encrypted envelope. Repeated with one principal, then Alice (two devices), Bob and Carol. Carol has no local author state supplied through the message. Bob's grant is idle here. The receiver independently has the authorized candidate tables. Distinct scopes and generated keys, one fixed roster and common document key per configuration.

| Claim | Result in both configurations |
|---|---|
| Delete both original xy or both UV | Same native range. Different named effects. Each fits its own accepted source. |
| One original 73 range with x and V | A separate lookup per component among all sources accepts the splice. No one original source justifies both. Disputed even with a valid signature. |
| Delete x and V together after projection | Real grouped native operation, two addressed ranges. Same named targets as the splice. Eligible. |
| Direct named-action contract | Both target lists resolve identically. This would give up the claim that these effects faithfully represent the supplied native update. |
| Swapped source, omitted reference, damaged ciphertext, absent source | Dispute, dispute, authenticated opening fails, wait respectively. Re-encryption preserves inner identity. |

An earlier zz branch changes both addresses. Another qq branch changes them again. Compare to native reauthoring on final numbers with the original observations, delivering the extra runs afterward. The reader translates, delivers twice and rebinds the two deletion ranges on the live Undo stack. Native serialized state, pending status and text agreed after application, Undo and Redo at both depths in both configurations.

| Extra runs | Raw late application | Translated | Correct Undo | Stale stack Undo |
|---|---|---|---|---|
| zz | zx.UV | zzy.U | zzxy.UV | zzzyy.U |
| qq and zz | qzxy.UV | qqzzy.U | qqzzxy.UV | qqqzzzy.U |

## Boundary

The fixture uses the [existing native editor](../collision/README.md) with a deliberately small, independent addressing example. Ordered root runs are specified inputs. The command carries a digest of a complete source table and the issuer names the targets. The recipient checks each decoded address in that **one** independently available table. The authenticated run covers both frames of xy. Each letter is addressed by its run and offset. No original is rewritten. No assertion that a particular human saw a table, that an issuer could authorize one, or that arbitrary transactions are covered.

Caveats include lab JSON serialization, generated messages of fixed shape, local signatures and encryption, a fixed list of verified sources, ASCII, gc disabled and only one live undo group. No general decoder, allocation algorithm, partial branch selection, arbitrary descendants, UI state transfer or production authority rule. A reconstructed document does not contain the live stack. [946](../collision/946-live.md) covers other private state. Try removal of the earlier table next, explicitly retaining a receiver-authenticated commitment.
