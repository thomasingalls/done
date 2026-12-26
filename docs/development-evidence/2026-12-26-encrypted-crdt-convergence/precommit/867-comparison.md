# Phase 867 · Stop a conflicting snapshot before reserving storage

**The test-only check kept B! visible and exportable in all four conflicting returns, including after a cold retry.** The incoming checkpoint, both publisher prefixes and links, the installed checkpoint, the checkpoint cuts and the previously saved rows stayed unchanged. Twelve other returns installed normally.

26 December 2026 · patch 0268 · [later delivery](guard.txt) · [deletion inside snapshot](guard-embedded.txt) · [test](guard.mjs) · [controls before this change](../continuity/866-returning.md).

## Question and boundary

An offline device keeps B and types ! after it. Another publisher authored A at the same Yjs writer and clock, deliberately forced in the fixture. The second signed snapshot covers A. In one schedule a later signed page deletes A. In the other, the snapshot already contains that deletion. The assertion here ends at refusal of the snapshot and a repeat on a new owner. Unlike the matching controls we deliberately do **not** deliver the later page after refusal in this test. Whether sync continues matters separately.

The [installer](../../../../src/crdt/accountReceive.ts) checks the authenticated checkpoint and admission, prior installation, authority and cuts. It advances a private copy of the cursors, then appends the update and heads record in one transaction. Promotion follows readback. A post-write stop can leave the next cold view constructed from the disputed update. The [store](../../../../src/crdt/contentStore.ts) also reserves sequence and encryption allocations **before** its beforeCommit callback. A check in that callback alone would spend a reservation on every repeat.

The [test transform](probe.mjs) checks the verified update before spool witness extension and append. It supplies no expected answer or original from the generator. It uses a detached copy of the owner's authenticated census, reopens the authenticated baseline when present, matches the anchor and calls [retentionEvidence](../../../../src/crdt/retentionCoverage.ts) on ordinary rows or the baseline plus physical suffix. This includes saved rows, local captures, envelope contents, installed history and available tip receipts. Counts include repeated observations. They are not counts of independent authors.

1. With [compareOrdinaryCoverage](../../../../src/crdt/identityCoverage.ts), check the existing saved frames and originals first. Then include the candidate as one more saved frame. Preserve individual observations until compared. Applying the candidate to a copy of the document first can hide the differing insertion. A normal Account with a signed fork would have stopped before this probe. We did not change that rule or supply a synthetic competing-receipt set.
2. On ordinary stores also try the current [incoming index](../../../../src/crdt/ordinaryIdentity.ts) with the same incoming frame. It matched the full comparison on all tested ordinary returns. A reduced store lacks that index. The test uses the full comparison there.
3. Recheck the live owner, history permission and authority token. Withhold on disagreement, using an empty handoff without a write. The lab permits only covered inputs. No inconclusive input occurred and this experiment does not decide what to do with one. A blocked checkpoint need not implicate its producer.

| Parent of ! | Ordinary and reduced, both deletion schedules | Result |
| --- | --- | --- |
| Observed A from peer position 1 | 4 covered | Snapshot 2 installed, ! remains |
| Local recreation of A, identical insertion | 4 covered | Same behavior, origin remains indistinguishable |
| Local B at the same slot | 4 conflicts plus 4 conflicts on cold retry | No installation, both prefixes still 0, B! remains |
| Local B at another slot | 4 covered | Snapshot 2 installed, deletion leaves B! |

The [reader assertions](cases.mjs) compare full editor text and master.md, pending state, read-only status, selected publishers' prefixes, cuts, installed metadata and baseline anchor. For refusals they also compare all fake IndexedDB stores' keys and values before and after the live attempt. They do not compare raw database files or claim byte-identical physical storage across reopen. Each successful later delivery advanced only the second publisher to 1 after the first reached 2.

This probe is expensive by construction. It walks retained evidence twice for independent prior and combined verdicts, including replay. It is a reference for these examples, not a proposed implementation at scale. There is no proof of stable local inputs if typing occurs during preparation.

## Reproduce

From the repository root with Node 26.15.1, installed dependencies and Playwright Chromium. The [loader](load.mjs) composes with the [existing generated setup](../continuity/864-reduction.md) in memory. The scheduler stays offline while the test drives authenticated operations. The two transcripts omit the two-line host localStorage warning.

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/precommit
for k in guard guard-embedded; do
  CUT_CASE="$k" node --import "./$p/load.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
done
```
