# Phase 1003 · What the spare address cannot do

Patch 0404 · [controls](disclosure.test.ts)

[995](995-offline.md) kept the original private C/1 off the shared path. Does that also hold for the subsequently blocked C2/2? **No.** This matters for an offline writer who typed after the anchor but never sent that command. The new petition itself contains no edit. The proof required by [1000](1000-reserve.md) nevertheless depends on the complete signed blocked insertion.

A recipient given the petition, approval, both versions of A2's anchor and the restart naming the blocked insertion waits. Even a further authenticated append does not close that gap. Supplying the exact earlier packet allows `r` to appear. The entitled recipient can now read `z` and its index from the decrypted evidence even though it never shows up in the projection. No packet carrying `q` is needed. A digest alone establishes neither the historical insertion nor its dependency. No automatic release of a previously private packet is implied or implemented.

| Bytes of generated envelopes | Petition and approval | Blocked edit | Both anchors | Restart | Six packets |
|---|---:|---:|---:|---:|---:|
| One person | 762 | 768 | 492 | 815 | 2,837 |
| Multiplayer | 766 | 770 | 496 | 817 | 2,849 |

These are lengths for one-character test commands. The six-packet input omits the original private note and both B packets. Reopening the fake IndexedDB journal after a lost append completion reproduced the exact private `q`, the earlier `xz` and the current `r` on their respective cuts. This reuses the authenticated append-only byte store and retained in-memory keys, with the detached verifier on load.

**One spare buys one transition.** Insert `r` before a live `w`, then dispute that right anchor too. The grant remains valid, `rw` is preserved on the original cut and the current body is empty. The old position cannot be silently reused. Neither the local helper nor a signed second transition at position 4 can publish `s`. Both tests passed on both rosters. Another approval, broader prior authority, or a different continuity rule would be needed. No general impossibility result follows.
