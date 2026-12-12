# Phase 766. Write on both devices after reducing comparison overhead

**Keep the phase 765 change.** In both orders, mean local work per successful send and Enter-to-peer p95 fell on both devices. All 2,400 generated cards arrived. The slower direction still took 3.41–3.65 seconds at p95. The scan speeds up repeated loads but does not reduce their number.

Two foreground Chromium profiles each added a card every 400 ms for 120 seconds. Each arm used fresh copies of the same phase 686 service and profile data. A began with 1,000 positions, B with 101. Automatic history and the incremental ledger were on. Control uses the code at 0165. Candidate uses the exact scan in 0166. Both used the same Worker counters and service observation hook, with the fixed-send hooks off. Order was control, candidate, candidate, control. No phone, artificial delay or CPU slowdown. This is a busy two-writer workload on one machine.

## Peer arrival

Times in ms. The direction is from the device pressing Enter to its peer. All rows contain 300 cards. Uploads count distinct positions carrying those cards. Submit is the first handoff to transport. Pickup is from the service commit to the peer having the page in hand. Arrival ends at the first peer DOM observation of a saved card. Component percentiles need not add.

| Run | Direction | Uploads | Enter to submit p95 | Pickup p95 | Arrival median | Arrival p95 |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| [Control 1](scana1.json) | A → B | 128 | 1,515 | 1,213 | 1,408 | 2,593 |
| | B → A | 167 | 1,072 | 2,845 | 2,326 | 3,823 |
| [Candidate 1](scanb1.json) | A → B | 139 | 1,399 | 1,200 | 1,295 | 2,300 |
| | B → A | 178 | 1,041 | 2,363 | 2,180 | 3,410 |
| [Candidate 2](scanb2.json) | A → B | 133 | 1,447 | 1,159 | 1,433 | 2,538 |
| | B → A | 168 | 1,066 | 2,846 | 2,261 | 3,648 |
| [Control 2](scana2.json) | A → B | 123 | 1,530 | 1,264 | 1,494 | 2,691 |
| | B → A | 161 | 1,198 | 2,788 | 2,458 | 3,790 |

The p95 differences were 293 and 153 ms for A → B, 413 and 142 ms for B → A. That is a 4–11% improvement in these pairs. The B → A pickup component actually rose 58 ms in the second pair. Two comparisons do not establish a general latency bound. Each candidate also made more uploads for the same writing, with 317 and 301 card-bearing positions across devices against 295 and 284 in the corresponding controls. Faster turns changed the batch contents in these runs.

## Work in a successful send

Means in ms, using rounded counters. Scans add verifyCompare and verifyPrefix. Local subtracts sendNetwork from sendStep. Loads include queued work. Overlapping timers cannot be added to recover the total. These turns also include non-card traffic. Other activity on the Worker can contribute to the deltas. Only the [fixed comparison](765-scan.md) holds every upload and storage operation constant.

| Run | Sender | Progress turns | Scans | In loads | Local | Including transport |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Control 1 | A | 131 | 147 | 453 | 677 | 689 |
| | B | 170 | 97 | 291 | 455 | 467 |
| Candidate 1 | A | 142 | 77 | 397 | 629 | 640 |
| | B | 181 | 69 | 266 | 431 | 444 |
| Candidate 2 | A | 136 | 79 | 414 | 657 | 670 |
| | B | 171 | 70 | 287 | 459 | 473 |
| Control 2 | A | 127 | 151 | 473 | 706 | 718 |
| | B | 165 | 100 | 304 | 470 | 483 |

The slower B → A cards still wait while A sends. Of the 15 slowest B cards in each candidate run, mean pickup wait was 2,925 and 2,939 ms. A was sending during 2,402 and 2,349 ms of that interval, respectively. This is wall-clock overlap, not CPU attribution. The next place to separate costs is the speculative delivery check and its two full-record loads. In the fixed runs the proposal checks still took about 82 ms together and copied history remained substantial. A narrower check would need to prove the same precommit decisions against the same fresh authority and stored rows, including refusal and damage cases. No lease should cross an await or transport boundary.

## Reproduction and scope

Use the [arrival procedure](../2026-12-11-peer-arrival/README.md) with VITE_ACCOUNT_LEDGER_PROFILE=1 at build time and LAB_STEADY_SECONDS=120 at run time. Leave LAB_STEADY_WRITER, LAB_FIXED_PROBE and LAB_FIXED_ROOT unset. Run the control and candidate builds in the stated order. The [aggregate check](check-send.mjs) recomputes the table inputs, checks the fixed load sequence and counters, and requires complete delivery of the counted keydowns. The harness independently rejects inconsistent positions, missing or duplicate durable observations and out-of-order boundaries. The fixed run used a separate profile with saved offline cards. The live runs started before that warm-up and used the untouched generated seed.

## Verification

* The focused Vitest run passed 232 tests in 20 files, including verified record ownership, invalidation, byte tails, CPU cancellation, warm audits, incremental delivery, storage authority, batching and inbound replay. TypeScript, formatting and lint passed.
* The incremental-ledger control for a late completion failed to build on the unmodified 0165 source and the candidate. It targeted a revision test that occurs twice. Pinning the fault to the check after verification and immediately before adoption makes only that guard disappear. The ordinary bundle rejected stale reuse and the three individually damaged bundles exposed it as expected. The assertions were unchanged. Node warned about multiple Yjs imports when loading independent bundles in one process. The control compares plain records. No Yjs objects pass between bundles.
* Four membership and retry checks passed. All 19 native delivery tests passed in 249 seconds, including eight generated durable histories, witness removal and changing authority while a signature was pending. The arithmetic controls for peer arrival and the retained fixed/live aggregates passed.
* The runtime census changed only the digest of verifiedRecords.ts. All 555 sources still match. The test inventory updates the diagnostic inputs, the incremental fault control and the verified-record tests. The graph and manifest match and all 11 inventory checks passed. The existing plan still has 619 unresolved obligations out of 1,196. No full test suite, release-validation campaign, signed commit or deployment was run.

Focused reproduction from the repository root, using the checked-in dependency versions.

```sh
node_modules/.bin/vitest run --maxWorkers=2 test/verifiedRecords.test.ts test/incrementalLedger.test.ts test/sendPathMetrics.test.ts test/warmContent.test.ts test/publicationMetadataSelection.test.ts test/accountSyncDriver.test.ts test/accountReceiveLedger.test.ts test/verificationOwnership.test.ts test/accountLedgerCloneBudget.test.ts test/accountLedgerIndexBudget.test.ts test/cpuBudget.test.ts test/accountDelivery.test.ts test/accountBatching.test.ts test/localBaselineWarm.test.ts test/inboundPageLedger.test.ts test/inboundTurnLedger.test.ts test/accountAuthority.test.ts test/warmAuditPressure.test.ts test/warmAuditStart.test.ts test/warmAuditScheduler.test.ts
node --test test/incremental-ledger/controls.test.mjs
node --test test/account-membership/retry.test.mjs
node --test test/account-delivery/native.test.mjs
node docs/development-evidence/2026-12-11-peer-arrival/check-arrival.mjs
node docs/development-evidence/2026-12-11-send-storage/check-send.mjs
node_modules/.bin/tsc -b --noEmit
node scripts/account-crypto-prep/run.mjs
node scripts/release-validation/check.mjs
node scripts/release-validation/plan.mjs
node --test test/release-validation/inventory.test.mjs
```
