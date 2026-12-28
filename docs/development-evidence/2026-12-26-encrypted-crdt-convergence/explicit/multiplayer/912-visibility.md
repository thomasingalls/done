# Phase 912 · Which past writing does a new reader learn?

Patch 0313 · F–G · [generated disclosure check](visibility.ts).

**Sharing the lossless snapshot disclosed deleted text to a new reader who had no earlier decryption key.** The writer inserted `keepgenerated-before-membership`. Another author deleted the suffix. A verified lossless cut showed only `keep`. In the fixture an existing device intentionally encrypted that cut to generation two. Using only generation two, the recipient opened the new ciphertext and inspected the Yjs item contents in the offered document. The original suffix was still present.

This recipient was authorized to open the newly offered payload. Old encrypted messages were never opened by the recipient. The result concerns what the payload itself discloses. It establishes nothing about the released application, which has a different product boundary. Refusing installation after the offer arrives cannot undo disclosure.

A control re-encoded this generated document with garbage collection enabled. That particular deleted string disappeared, and the visible text stayed the same. The resulting document bytes no longer matched the exact checkpoint. This is no general erasure guarantee or evidence of equivalent future targeting, undo or replay. It also says nothing about metadata, journal copies or separately disclosed originals.

## Choice to settle before selecting a join mechanism

- **Full retained history.** An explicitly authorized new participant may learn earlier and deleted writing. Independent replay is possible if complete authentic evidence is still available. Storage or custodianship, authority freshness and old key access remain obligations.
- **A new starting point with restricted history.** Define the allowed projection before sending any bytes. Establish its meaning independently of the snapshot producer. Decide how old offline edits and future references to retired slots can be checked, recovered or kept separate. Merely changing the key, discarding the old key or enabling Yjs garbage collection did not establish these properties.
- **No new member without the required evidence.** Preserves the existing checks. A genuinely new reader may have to wait indefinitely after history is retired. A returning reader with its own commitment has a different path.

An application can choose among clearly declared policies. The replication layer must say what a join discloses and what guarantees it can actually establish. Do not silently use the first policy for a workspace that promises the second.
