# Phase 907 · Can an unrelated editor check what arrived?

Patch 0308 · E · [exchange](exchange.ts) · [serial reader](stream.ts) · [controls](sealed.ts).

**Yes for these generated messages given independent authority and key material.** The receiver has public keys, content keys for the epochs it may read, a scoped roster, exclusive grants, the authority at each epoch and a separately fixed boundary. It receives no device signing key, issuer signing key, journal or reference graph. The reference cut is used only for the assertions. The local role map is a fixture with two epochs, an old prefix per credential and a fresh writer for the replacement.

### What crossed the boundary

One generated transaction per encrypted message. The experimental payload carries scope and lineage, publisher, occurrence, update bytes and ordered direct references including slot, role, label and offset. A label recursively commits to the source's immediate references. A receiver extracts the required references from the actual Yjs bytes and resolves them against its own admitted facts. Unknown facts cannot authorize an edit. Equality labels are assumed binding. One contiguous writer run or a pure deletion per original.

The existing v2 encryption and signature functions carry an experimental payload in a private harness. **It is incompatible with ordinary update consumers.** Unlike phase 900, the issuer signs the normal ciphertext digest and does not receive a separate observation. A retired reader cannot recover the new payload from that digest alone. The fixture issuer receives ciphertext, route, position, lengths, nonce, digest, signature and previous link. Its test roster includes a public-key to principal mapping. Verification needs only the public key for the credential. Neither text, occurrence, reference labels, offsets nor which other edit was targeted is sent in plaintext. Length, rate, correlation and identities remain visible. No traffic analysis or key distribution claim.

### Outcomes

- Three fresh recipients per configuration reconstructed the same complete cut as the independent original reader, including materialized Yjs bytes and all compact observations. Delivery included reordering, a dependency before its source and a duplicate.
- A wrong occurrence, omitted edge, malformed update, borrowed writer, changed scope and changed inner publisher left that stream and its later position unadvanced. Carol still progressed. Actor mismatch also failed.
- Damaged signatures, ciphertext, missing historical authority, substituted receipt, wrong previous link, lineage or key failed. Two signed acceptances for one position or a disconnected signed successor stopped the reader. A replay at another position, including after content-key rotation, advanced the cursor once per accepted position with only one semantic effect.
- After rotation, a delayed historical edit still counted. A stale sender, a new credential trying to relay its predecessor's original and a read-only device signing a pure deletion were refused. The last knew the new content key. Bob's local records survived. The retired reader lacked the new generation key.

This is single-threaded, full-index and intentionally conservative. The issuer can sign conflicting or ineligible positions to exercise the receiver. Progress assumes common authority, eventual availability of valid messages and enough processing turns. There is no bounded inbox, adversarial resource guarantee, multi-operation atomic envelope, public format or proof of arbitrary Yjs input safety. Old receipt disagreement detection depends on which signed links are still retained. Check that separately after replacement.
