# Phase 991 · Authorize one new writer

Patch 0392 · [implementation](grant.ts) · [checks](grant.test.ts)

[The invitation experiment](../intent/930-invite.md) bound an incoming key to a roster transition. [Candidate 1](990-candidate-one.md) needs to keep the principal and start a different writing history. **Can a holder restored with just the old credential start a competing shared writer?** Try one reserved successor of Carol's original C, with a new native client 76 and a fresh Ed25519 key. No replacement of any existing credential or document key.

The generated document pins the initial roster, an independent random document name, exactly one approving credential A and the address assignment. C signs a request containing that name, parent, generation, address, new key and exact proposed first root insertion. The new key signs the statement too. A signs the request ID in a separate encrypted control message. Later writing requires C and the new key and names the exact start in its source. Verify identities before slot accounting. Control positions are in a distinct message class. Re-encryption alone leaves the identity unchanged.

This is explicit permission to start fresh. The request does not need to prove why Carol wants it or transmit a previously private draft. The approver learns the first proposed command. The experiment assumes A can independently identify the right request. A signature by the restored C cannot tell the approving party which copy is legitimate. In the single-person case A is another credential, in multiplayer it is Alice. This is a trial policy, with no transfer of Carol's author identity to Alice.

Two focused checks passed. Both roster configurations reject the wrong approver, parent, scope, position, address, substituted first command or public key. An outer signer cannot alter a later command or its position or use another request's proof. These are credential checks on generated statements only. Native validity, disagreement between approvals and the effect on historical visibility require the replica. No new transport for the product.
