# Phase 908 · Who can vouch for a forgotten edit?

Patch 0309 · F · [reader and checked pages](checkpoint.ts) · [join](join.ts) · [retirement](retirement.ts).

**A returning reader can verify complete observations supplied by an untrusted custodian if it kept its own commitment. A new reader lacks that anchor.** In these trials self-contained local observations and authenticated complete pages agreed. Removing the last available copy made a legitimate edit wait indefinitely, even with an otherwise healthy network. That is a progress failure for any policy promising unconditional return after retirement.

## Start with an independent cut

A producer with a real device signing key offered a generated checkpoint. The new reader verified the producer signature but returned `needs independent history` without independent reconstruction. With independently specified stream ends, a roster, authority history and old decryption keys, replay in reverse delivery order reproduced the exact manifest. The test continued from that reconstruction and matched uninterrupted encrypted replay. The code only compares in-memory checkpoint bytes. It never uses an unverified offered structure as the start of a reader.

Six newly signed alterations failed comparison, including changes to only a label, range, pure deletion record or signed link while document bytes stayed the same. A correctly signed stale snapshot failed too. Missing final positions, substituted target head, signature damage and a fork during replay failed separately. If a newcomer receives only a self-consistent producer bundle and the same producer supplies the expected result, those checks have no independent basis. Neither a producer signature nor a bare list of tips proves the plaintext semantics. This trial assumes the roster and target are independently established. It does not derive freshness from the producer or model a durable installation.

## Retire the issuer's originals

Alice created abc, then advanced her own stream. Bob deleted a and saved his next offline deletion of b. Remove Alice from the available evidence sources. Compare the next decision from the same cut. All rows use the same materialized document, cursors and heads. Bob's local journal remains available independently.

| Checked evidence left | Exact retry of delete a | New delete b | Delete naming a restored twin |
| --- | --- | --- | --- |
| Local complete entries | Repeat | Admit | Dispute |
| No entries | Inconclusive | Inconclusive | Inconclusive |
| Alice only | Inconclusive | Inconclusive | Dispute |
| Bob only | Repeat | Inconclusive | Inconclusive |
| Both complete external pages | Repeat | Admit | Dispute |

Each page includes creation ranges and labels, labels of pure deletion events, and the per-position links. One independently remembered digest per nonempty stream binds the whole page, including its scope, lineage, stream and cut. Only complete page verification restores knowledge of all previous deletion identities in that stream. A missing page cannot clear the uncertainty flag. A wrong stream, stale page, truncation or changed bytes failed verification. The pages are generated in memory. An external provider would need encrypted transport and storage. Never publish these raw identifiers. Hydration is from an immutable cut with later work replayed afterwards. It does not replace a live stream underneath later writes.

The signed retry and fresh delete also worked in reversed arrival order after full restoration. Without the pages Bob's position stayed put and Carol still advanced. The journal was unchanged. No promise of progress for a suffix behind a withheld proof.

## A third kind of observation

A link for an older position distinguished a real duplicate from another valid service-signed history at that position. The compact creation table alone could determine neither. The bare reader after retirement returned `retired-unknown` for the older alternative. The independent old-receipt comparison detected the fork with the link page restored. Do not silently downgrade the fork rule on retirement. This diagnostic is separate from the query reader. A future owner must route old-position evidence through it before treating any retired receipt as settled.

This is evidence about which observations are necessary in the tested schemes. It does not establish that one link per position is a lower bound, that every recipient should have old content keys, or that deleting any original is safe today. It assumes clean admitted prefixes, fixed facts within each authority period and availability of an independently checked root. The private hidden-descendant copy in phase 906 remains separate.
