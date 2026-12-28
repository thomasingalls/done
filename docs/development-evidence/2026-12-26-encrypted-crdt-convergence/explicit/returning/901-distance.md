# Phase 901 · How much must an absent author bring back?

**What matters here is how far the target publisher advanced.** An old A creation was independently verifiable with its original receipt and opening alone after 63 uploads from B, another device of the same person. After 63 more uploads from A, the same test needed 63 additional digests to reach A's new head.

Patch 0302 · [generated comparisons](depth.test-cases.ts) · [two policies and their assumptions](900-membership.md) · [previous retained-window experiment](../898-depth.md).

## Depth

One publisher, two Yjs writers. Same small generated histories as phase 898. For each of the N creations separately, Bob edits just the prefix through that creation, deleting the character it supplied. Carol has retired all labels after verifying the entire history. Every success had to match the encoded Yjs state of the complete independent reader. Each proof query starts again from the same unmodified cut. Counts are successful valid deletions, with N opportunities in each row.

| N | Cut alone | Receipt with single-history assumption | Anchored, evidence at disconnection only | Anchored, later help | Mean / max additional bytes |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 0 | 4 | 1 | 4 | 48 / 96 |
| 16 | 0 | 16 | 1 | 16 | 240 / 480 |
| 64 | 0 | 64 | 1 | 64 | 1,008 / 2,016 |

The oldest author package was copied before the rest of the stream was generated. Other queries use the independent per-position packages as issued. The one standalone anchored success per row was the latest creation. Withholding one later digest or reversing the extension prevented reconstruction. Here each further position of the same publisher requires one link calculation with one 32-byte digest. The author could carry a portion of that path if it was already available before disconnecting. A later helper needs no signing key. Availability of that path after pruning remains an open requirement.

- Receiver retains one raw 32-byte head per nonempty stream beyond the phase 897 zero-window cut, which already retains materialized state, cursors and deletion flags. Authority and historical verification context must remain available.
- Author's one-position response measured 335–336 encoded bytes. Add four 32-byte values for previous link, salt, ciphertext digest and creation label, plus publisher, position, span and the actual new edit and its references. The extra bytes in the table cover just the later raw digests. The fixture uses strings and objects in memory. There is no wire size estimate.
- Retaining **all** 64 labels locally cost 2,048 raw label bytes plus ranges in phase 898. An archive that keeps every later digest also grows with history. Moving work to the returning author changes who holds the evidence and when it is needed. It has not eliminated that cost.

## Edges of the answer

| Trial | Outcome |
| --- | --- |
| Cross-source deletion, either proof first | With only one proof, neither letter was removed. With both, the result matched full replay. A changed offset was disputed. |
| Identical child update under two identical-looking occurrences | The proof for the child alone distinguished its ancestry during a later deletion. The reader retained no parent label. Full admission had previously checked the parent. |
| Lost acceptance reply and independent retyping | Without another copy both local observers withheld a decision. A helper returning the right proof identified the accepted retry and kept the retype separate. |
| Never offered, unoccupied target | A dependent edit waited for its source. No proof filled the absent position. |
| Earlier deletion with no newly made slots | Proving the target did not establish the deletion's identity. Proving that deletion itself settled its reoffer as a repeat. |
| Different later deletion | Full replay admitted it. Phase 897 still withheld it despite evidence for the target and one prior deletion. Its conservative forgotten-deletion flag does not say whether **all** past deletion identities were checked. This is a limitation of that policy. It is not a general impossibility result. |
| Other device of the same principal advances by 63 | No additional digest. Wrong grant or skipped sender position still failed the separate proposal checks. |

A positive result does not tell a new reader whether an arbitrary snapshot came from the admitted operations. It also cannot prove that an unseen event never happened. Keep a lost reply distinct from an unoffered creation and preserve both while undecided. The generated inputs do not exercise an actual reconnect, restart, key rotation, pruning implementation or privacy of a new exchange. [Reproduction commands](899-premises.md).
