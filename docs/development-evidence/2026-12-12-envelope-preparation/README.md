# Phase 770. Source selection and allocation

**Experiment only.** The product series keeps the implementation through 0170. [Simultaneous writing](771-writing.md) shows why. The separate candidate with implementation, controls and inventory is in experiments/phase-770 in the patch handoff. See [check details](772-checks.md).

**On the same four saved cards, mean envelope preparation fell from 215.1 to 174.1 ms.** Local processing per send fell from 436.0 to 385.0 ms. Each comparison used the control through 0170 and the candidate on the same host, with independent service processes and freshly restored disposable Chromium profiles.

## Which bytes move

Previously, preparing an envelope copied the sources map and positions three times. The initial selection also decoded every capsule up to the next batch, even when every original in a capsule was already allocated. The fresh, validated owner now supplies separate answers to those three questions.

1. For a new allocation, select a prefix of capsules with unused originals. Full verification builds an ordered set of IDs from first-capture order and exact used indexes, including the authenticated baseline's partially consumed capsules. A continuation adds new IDs once and removes an ID only after all of its originals have been allocated. This set contains identifiers only and lives as long as the verified view. A resumed allocation instead selects the exact references of the first position without a wire. This can be an older retry.
2. After allocation, read back the attempt count from the fresh view after checking that the reserved position is present and still open.
3. After saving the envelope, read back only the wire from the requested position. Copy the persisted bytes for the caller. Erase the detached selections.

For a new position, the window stops after the first whole capsule that brings the unused count to 32 or the unused byte count to 64 KiB, or on exhaustion. The ordinary selector can stop earlier. Including whole capsules preserves canonical decoding and hashing. Bytes copied for a capsule can exceed the batch byte bound, particularly with an oversized singleton or a partly consumed capsule. The window is a superset of every legal next batch because source lengths are positive and batching never skips an intervening unused source. Actor, kind, epoch, count and byte boundaries are still decided from the decoded originals. Unindexed and raw owners keep full source selection.

The selector is synchronous inside the current carrier lease. No reference into the verified owner crosses an await. The authorization checks still run initially and before each of allocation, invocation grant and envelope persistence. Witness advancement, reservation, counter checks, readback, replay and fresh authority checks are unchanged. Only a newly acknowledged invocation grant can seal an envelope. No schema, service, wire or batching changes.

The set adds one ID per capsule with outstanding originals and is copied on ledger extension. A large unsent backlog can make that copy expensive. A metadata scan for earlier unsealed positions and the existing per-load verification work remain. The experiment measures a deep accepted history with a short outgoing queue.

## Fixed comparison

[Recorded aggregates](fixed.json). Repeat the [phase 764 procedure](../2026-12-11-send-storage/README.md) using the saved four-card fixture and LAB_FIXED_ORDER=abba. The control is the phase 767 candidate bundle. Both use the incremental ledger, coordinated 2,000 ms batching, range receive, automatic history and retention, resumable preparation and diagnostic counters. The fixture checks the same ordered capsule hashes and indexes against the saved seed at position 1,003. Times in milliseconds. Timers overlap.

| Run | Send | Transport | Local | Prepare envelope | Select sources | All projections | All loads |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | 1,239.9 | 798.4 | 441.5 | 219.8 | 23.3 | 42.5 | 259.7 |
| Candidate 1 | 1,029.7 | 642.0 | 387.7 | 177.0 | 0.4 | 33.7 | 246.0 |
| Candidate 2 | 1,027.2 | 644.9 | 382.3 | 171.1 | 0.4 | 31.9 | 242.0 |
| Control 2 | 1,138.1 | 707.7 | 430.4 | 210.4 | 24.7 | 41.1 | 263.3 |

The selection timer covers the selector after projection. Building the window runs inside the projection timer. Local is send minus transport, excluding the variable service startup wait. All four sends had the same 17 warm selections in the same order, seven during preparation, 11 authority checks, 272 physical rows audited, 11 comparisons and six prefix checks. The copyRecords counter stayed at 16,506 bytes. That counter excludes structured cloning.
