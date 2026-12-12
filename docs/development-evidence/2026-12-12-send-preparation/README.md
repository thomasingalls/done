# Phase 801 — Repeated preparation while both devices write

**Start with the automatic-history hint.** After verifying a ledger the owner checks the same records again to learn whether to request a fold. In a separate run that one-bit lookup cost 23.4 ms on A and 20.0 ms on B per new upload. Next consider the cost of replacing an owned view. The service and the send protocol have not changed. The numbers below measure where time passed, without claiming that all of it can be eliminated.

[Plan](799-plan.md) · [Boundaries, controls and reproduction](800-method.md) · [Check the saved results](check-preparation.mjs)

## Four simultaneous-writing trials

Two Chromium profiles on one desktop wrote a card every 400 ms for 120 seconds on fresh copies of the saved generated fixture. A began with 1,000 uploads and B with 101. Their histories and roles differ. Standard uses the runtime through patch 0199. Early uses just the isolated before-signing experiment from phase 797. No other candidates were combined. No production service, personal history, fault injection, hardware slowdown or full release campaign was involved.

| Order | Host busy | Added delay each way, out / in, ms | Acceptances A / B | Enter to peer p95 A → B / B → A, ms |
| --- | ---: | ---: | ---: | ---: |
| [Standard 1](preps1.json) | [52.71%](preps1-host.json) | 41.35 / 41.06 | 157 / 169 | 2,236 / 2,121 |
| [Early 1](prepe1.json) | [47.67%](prepe1-host.json) | 41.63 / 41.15 | 157 / 182 | 1,992 / 1,940 |
| [Early 2](prepe2.json) | [48.81%](prepe2-host.json) | 41.58 / 41.27 | 159 / 178 | 1,756 / 2,136 |
| [Standard 2](preps2.json) | [42.24%](preps2-host.json) | 41.66 / 41.25 | 159 / 180 | 2,065 / 1,981 |

All 2,392 cards were observed locally and remotely after drain. Each arm saw 299 per direction per trial. 1,313 distinct positions carried these markers, counted within each publisher and trial. The service accepted 1,341 positions in the measured intervals. The remaining 28 had no measured card assigned to them. I did not classify their contents. For every writer in every run the count of productive sends, completed envelope preparations and completed submission preparations each matched that writer's service acceptances. Eight additional preparations returned without a new wire. The [30-second pilot](preppilot.json) and [host record](preppilot-host.json) are excluded. The pilot preceded the nested validation timers.

The paired display results are mixed. Both A → B pairs favor Early, while the two B → A comparisons disagree. Two trials per build and changing host load are weak evidence about the effect of scheduling. The preparation costs reproduce closely enough to identify common work.

## Where the time goes

Milliseconds per completed new position. Values average the two run means for that writer, without pooling cards. The first two time columns add to the total. The other columns are included in it. The signing and sealing column includes both counter signatures per write, storage encryption, network sealing, the submission signature and preparing the originals. Authority and ledger verification are separate.

| Build | Writer | Envelope | Submission | Total | Verified loads | Select originals | Signing and sealing | Waiting for durability and storage turn |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Standard | A | 201.0 | 54.6 | 255.6 | 171.1 | 27.9 | 0.9 | 17.1 |
| Standard | B | 138.2 | 46.3 | 184.5 | 123.2 | 8.3 | 0.9 | 13.7 |
| Early | A | 200.6 | 54.9 | 255.5 | 172.1 | 27.6 | 0.9 | 16.9 |
| Early | B | 137.4 | 46.7 | 184.1 | 122.8 | 8.2 | 0.9 | 14.2 |

The two preparations average ten verified loads. Seven belong to the envelope. They read the original spool, check initial permission, check permission at three commits and read back the allocated position and the sealed wire. Three belong to the submission. They select the persisted envelope, check the exact proposal against the authenticated predecessor and read back the submission. The totals exclude status reads and the subsequent submit and response.

The four writes each have a reservation and a commit. On Standard, those eight write intervals together averaged 12.1 / 11.8 ms on A / B. Thirteen authenticated counter reads took 11.5 / 10.0 ms. Seven fresh authority checks took 14.0 / 15.6 ms. The independent proposal check took 10.9 / 9.0 ms including 10.4 / 8.5 ms in its predecessor load. The three postwrite readbacks together took 69.6 / 46.6 ms, a substantial part of the load time already counted. They incorporate changes made durable since the last validation.

| Build | Writer | Shape | Rolling audit | Detached projection | Validation total | Equal records | Prefix | Extend | Install view |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Standard | A | 35.9 | 6.1 | 7.7 | 120.6 | 19.1 | 17.6 | 14.0 | 42.8 |
| Standard | B | 22.0 | 5.9 | 2.0 | 92.7 | 17.8 | 16.3 | 10.7 | 21.8 |
| Early | A | 35.6 | 6.1 | 7.6 | 122.0 | 19.2 | 17.9 | 14.3 | 43.3 |
| Early | B | 23.0 | 5.6 | 1.9 | 91.6 | 17.9 | 16.2 | 10.4 | 21.3 |

The last four columns are inside validation. A warm load still checks shape, audits a bounded slice and compares all prior opened records for equality or an exact prefix. Extending an accepted view then walks both graphs to protect shared buffers and erase everything dropped. Only a small fraction of a verified load is spent detaching the projection. The original source scan costs more on A, but it does not explain most of either device's preparation. The [separate source-selection experiment](../2026-12-12-envelope-preparation/README.md) remains independent.

## Impact on the slowest arrivals

For each trial take the slowest 15 cards in each direction by total display time. These are averages in ms, rounded to the nearest millisecond. Before submit measures work on the writer. During pickup measures work on the receiving device preparing its **own** outgoing writing between the peer's service commit and the first page with that edit. The same send can overlap several cards.

| Build | Direction | Enter to submit | In own preparation | Commit to page | In receiver preparation |
| --- | --- | ---: | ---: | ---: | ---: |
| Standard | A → B | 1,351 | 466 | 871 | 260 |
| Standard | B → A | 933 | 248 | 1,205 | 330 |
| Early | A → B | 1,250 | 396 | 820 | 267 |
| Early | B → A | 901 | 291 | 1,107 | 364 |

Preparation occupies a material fraction of both waits. Even eliminating all of it would leave other work, scheduling and batching to investigate. The overlapping times are observations within the existing schedule. They cannot be treated as predicted reductions in display latency.

## Supplemental timing of validation

The main comparison left part of validation unassigned. Reading [the owner](../../../src/crdt/accountReceive.ts) showed that after a successful verification, `retentionHint` calls `verified.read(records, ...)` to return a boolean. [That method](../../../src/crdt/verifiedRecords.ts) checks every row again before projecting. The existing projection timer starts **after** the comparison. I added a timer around the call and split [view replacement](../../../src/crdt/verificationOwnership.ts) at its two graph traversals.

[One more Standard run](preph1.json) · [Host](preph1-host.json). Same settings with `LAB_PREPARATION_DETAIL=1` at build time and `LAB_STEADY_SECONDS=60` at run time, after patch 0202. All 300 cards arrived. The diagnostic account Worker SHA-256 was `28673448073b6444fd4e526b9c955e0d3c40f3140e9fa81d9811a84f74edcca8`. Rebuilding with the final harness reproduced that digest. The shorter run covers less growth. Keep it separate from the comparison.

| Writer | Accepted | Total preparation | Equal + prefix checks | Additional fold hint | Install view | Protect retained | Walk previous and erase |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A | 83 | 230.2 | 33.0 | 23.4 | 38.9 | 19.8 | 19.1 |
| B | 93 | 158.8 | 29.5 | 20.0 | 18.6 | 10.0 | 8.5 |

The hint ran seven times during envelope preparation and three during submission per new position. The last two columns are inside view installation. The hook times only the synchronous traversal for this adoption. It measures the previous graph visit and any erasure together. It cannot say how many bytes actually needed erasure.

## Recommendation

1. Return the boolean from the successful verification, tied to that exact verified view and revision. Cover both unchanged and extended rows, full replay, baseline reuse and invalidation during a deferred audit. Consume it only when the owner still holds the same result. Preserve the existing conservative behavior if it cannot be used. Keep arbitrary reads on the byte-comparing path. A token alone is insufficient, as the same-token mutation controls in [verifiedRecords.test.ts](../../../test/verifiedRecords.test.ts) demonstrate.
2. Measure that isolated change before tackling the graph walks. A possible next experiment is to avoid traversing an object a second time when the retained traversal already visited that exact object. It would still have to protect shared buffers including subarrays, erase every unretained backing buffer and handle failure and late invalidation. The measured walk times are an upper bound on the opportunity.
3. Keep the independent precommit proof, current authority checks, journal durability, fresh selection after reservation and both durable commit/readback boundaries. Never use a previous task's delivery state to bypass a changed authority or a fork. The other experimental candidates remain off the standard path.

The clipping, write-count and pickup controls passed. The [aggregate checker](check-preparation.mjs) reconciles the timing partitions, clipped incoming overlaps against the original pickup timeline, the accepted positions and card counts. Formatting, lint, pinned runtime census, inventory and all 28 focused inventory tests passed. The unchanged planning report has 619 unresolved obligations out of 1,197. No full unit, browser or release suite ran.
