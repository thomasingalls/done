# Phase 930 · Where does the newcomer start?

Investigation 5 · [generated invitation](invite.ts) · patch 0331

The newcomer independently knows a predecessor roster and its head. Three of its four credentials certify the replacement bound to that parent. The replacement fixture regenerates the keys even for repeated names. The new member proves possession of a signing key. Approval binds the parent, challenge, role and both public keys. After approval a generated group key is delivered by WebCrypto RSA-OAEP with a second quorum approval over the request and encrypted package. The resulting 32 bytes matched the sender's key. This is a private harness with in-process peers, not a proposed wire protocol.

Substituting another successor, repeating one introducer's signature three times, changing recipients, altering bytes, changing the challenge or using an earlier invitation after following replacement all failed. An isolated member knowing only the earlier root accepted a genuine grant from the old group answering the same challenge. A fresh request alone cannot establish that the group is current. The trial assumes the new credential really belongs to the intended human and that the approving authorities know the correct key and recipient. Their signatures alone do not prove the encrypted contents. Test key use independently on a known shared state.

A dishonest relay can withhold the successor. A current independent head is necessary to exclude that stale view. A member already holding a key can deliberately disclose it. No directory, identity proof, real group governance, key erasure or production invitation was implemented.
