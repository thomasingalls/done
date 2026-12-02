# Phase 602 — Proving that local Account history can be deleted

**Proposed contract for the next reduction or baseline replacement.** Give the storage owner a deletion plan only when (1) the current evidence agrees while the originals are still available, and (2) the exact replacement preserves that history and can prove coverage on a fresh open with only what survives. Both checks belong in read-only preparation, before reserving any chunk sequences. The existing complete-cut, protocol, authority, journal and atomic-exchange checks still apply. This design builds on the adopted phase 599 evidence boundary and the phase 601 cold captures at `711460a21`. [Decision](../599-coverage-same-identity-design/README.md) · [Owner evidence](../601-owner-coverage-captures/README.md)

## 1. Check the current evidence before it can be lost

Capture one authenticated inventory under the owner. Keep two inputs separate. **Saved frames** are state and update bytes in their original row boundaries. **Originals** are the individual update bytes recovered from authenticated source capsules, verified envelopes and receipts (own and peer), and verified installed checkpoints. Include carried and unallocated sources, as well as originals the proposed cut would retire. Keep the protocol distinction between accepted positions, verified attempts and locally durable sources. A position, source ID, snapshot hash or visible string cannot substitute for the underlying observation. Preserve raw frames before applying or merging them. Accumulate overlap evidence across the whole cut, including across publishers, epochs, batches and verifier callbacks.

| Current carrier | Inputs to the source check |
| --- | --- |
| Complete history, no baseline | Physical content rows and the originals authenticated by full ledger replay. |
| Complete history with a stored baseline | Check full physical history. Also authenticate and replay the stored baseline with its actual suffix, since it supplies the rebase input. Compare overlapping observations across both representations. Each existing coverage obligation must still be satisfied by its own saved representation. |
| Reduced baseline plus suffix | The predecessor’s authenticated snapshot, carried sources, terminal receipts, installed checkpoint, and the physical suffix with its own content and originals. Require the existing cut and reject a reappearing physical prefix. Previously retired rows are unavailable. |

The [reference comparator](../../../../test/coverage-identity/reference.ts) gives the decision rule. `compareCoverage(current.saved, current.originals)` must return `covered` for a complete deletion cut. Compare saved against saved, original against original, and intersections between them, including when both originals have exact saved-row matches. Preserve the demonstrated-conflict result even if merging the rows makes it disappear. Account for every expected frame using the verified census and replay obligations before issuing success. An empty list needs an authenticated empty obligation. A missing opener or a decoder that was never called cannot establish it. A cached signature or replay result that omits the original bytes would leave this check incomplete. [Full and baseline replay](../../../../src/crdt/localBaselineReplay.ts)

## 2. Prove the particular replacement will stand on its own

Build the candidate using the settled cut, then apply the planned physical deletion list to a detached inventory. Use the **encoded authenticated candidate** and the survivors of that exact list. The current planner requires zero surviving physical logical rows. The candidate itself still carries the snapshot, outstanding sources and their consumption, own and peer frontiers, retained receipts and installed checkpoint. Verify the proposed anchor against its expected predecessor and revision, scope, authority, journal era, counter and spool witness. A later real suffix belongs to a later cut. [Planner](../../../../src/crdt/localRetentionPlan.ts) · [Baseline encoding and replay](../../../../src/crdt/localBaselineReplay.ts)

Check both assertions against the same candidate.

1. **Faithful transfer.** With the old observations still available, require the candidate’s saved frames to cover the old saved frames and authenticated originals. Compare any candidate originals in that same pass so an old and a new concrete claim meet directly. Keep the existing exact replayed snapshot comparison and comparison of retained protocol obligations, including overall outstanding sources, next selection, positions, attempts, receive frontiers and installed history. An extra unrelated item can pass directional coverage. [Projection comparison](../../../../src/crdt/localBaselineShadow.ts)
2. **Independent cold replay.** Start a new comparison from the candidate bytes, the actual survivor set, and the authority and allocation inputs a cold owner is entitled to use. Re-authenticate and enumerate its surviving originals through the baseline reader. Require `covered` again. The source collector, retired originals, builder’s document, old receipt cache and transfer result are outside this reader’s inputs. In particular, a split witnessed by a deletion that the plan removes can justify transfer but cannot justify future reopening.

In test-oracle notation, `old` and `next` each contain their own `saved` and `originals` arrays. Each call below starts with an empty comparison context. Array concatenation preserves individual frame boundaries. A future implementation can stream these inputs while preserving all constraints needed for later intersections.

```ts
const source = compareCoverage(old.saved, old.originals);
const transfer = compareCoverage(next.saved, [...old.saved, ...old.originals, ...next.originals]);
const reopen = compareCoverage(next.saved, next.originals);
```

Check 2 requires both `transfer` and `reopen` to return `covered`, together with exact projection equality. The dry run uses the verified cut’s allocation metadata. The physical chunk reservation can later advance the counter without supplying any Yjs evidence. A failure discovered only after the exchange would be too late to preserve the source. The current planner already verifies each enumerated deletion disposition and replays a projected successor before issuing its private plan. Extend those boundaries with the stricter comparison; the final durable readback still authenticates what was actually written.

## Failure, interruption and retry

| Observation during preparation | Result for this reduction |
| --- | --- |
| Current authenticated observations establish `coverage-identity-conflict` | Report the source conflict, preserve both observations, and issue no plan. A clean-looking candidate cannot clear it. |
| Current evidence is missing or fails authentication, authority or an existing replay invariant | Preserve the existing failure and its provenance. A capacity or activity skip would misdiagnose it. |
| Current coverage is `pending` or `unresolved` | Withhold deletion and preserve the exact frames. A dependency arrival or newly available evidence can justify a fresh attempt. Inconclusive evidence alone cannot establish corruption. |
| Current evidence passes, but transfer, exact projection or candidate-only replay fails | Reject this candidate before reservation and keep the predecessor. Record the failing stage and verdict, without content or identities. A candidate-only conflict is evidence against this replacement. A retry on identical evidence has no reason to yield a different coverage verdict. |

Keep expensive comparisons in budgeted preparation and dispose of plaintext evidence on cancellation. For the first implementation, compute the two checks afresh. Resumable subchecks may help only if the comparison still sees every original and every cross-batch intersection. Existing per-update positives, an old verifier identity, or an unchanged physical prefix cannot certify the next cut. A later optimization must demonstrate the same complete verdicts.

Bind success to the existing single-use private plan. Its validity depends on owner lifetime, current authority, exact old inventory (including predecessor pointer, chunks, counter and sealed rows), exact candidate bytes and anchor, proposed era and deletion set. The composed owner flushes and checks the scoped journal, settles outstanding attempts and promotions, and rechecks eligibility on final queue entry. A changed row, late low sequence, append, compaction, rebase, nonempty journal, handoff, expired owner or changed authority invalidates this attempt. Replan under the resulting state. A fresh plan must check both sides again. [Composed owner](../../../../src/crdt/accountReceive.ts) · [Commit preflight and readback](../../../../src/crdt/contentStore.ts)

Keep the existing reserve and replace transactions. The only inventory change allowed between them is the plan’s own authenticated reservation. A crash there can burn the reservation while the predecessor and journal era remain usable. In the replacement transaction, compare the complete reserved inventory and recheck the journal and commit guards before the exact store exchange. After commit, compare the expected disk image, authenticate the actual baseline and replay it before releasing the fence and switching the journal writer. An uncertain readback follows existing close/recovery behavior. A lost reply can take the authenticated already-removed path without granting a second deletion or asserting retrospective agreement of retired rows. [Atomic exchange](../../../../src/crdt/localRetentionStorage.ts) · [Input and journal fence](../../../../src/crdt/reductionInputCut.ts)

## Evidence and next slice

A disposable probe replayed the signed phase 601 fixtures with the unchanged phase 600 comparator. The source was the last cold capture before reduction, including the merged row in the compact-first case. The candidate side was the actual cold capture after reduction. The probe evaluated all three verdicts for diagnosis; a production planner would stop when the source check fails.

| Fixture | Current | Transfer | Candidate only | Proposed action |
| --- | --- | --- | --- | --- |
| Honest emoji, direct reduction retires both split witnesses | covered | covered | unresolved | Keep the predecessor |
| Same history, ordinary compaction first | covered | covered | covered | Eligible if the existing checks pass |
| Direct reduction retains one split witness | covered | covered | covered | Eligible if the existing checks pass |
| Two signed live claims at the same clocks, both retired | conflict | conflict | covered | Preserve the source conflict |

Two additional controls exercised the other direction. Substituting `XYZ` for `ABC` at identical clocks produced internally covered old and new sets but a transfer conflict. Adding an unrelated item passed all three coverage comparisons but changed the replayed snapshot bytes. These results explain why the transfer check and exact state equality belong together. Nine tests passed in Node with fake-indexeddb and generated writing. This run characterizes the evidence on either side of a completed exchange. It does not test a prospective write guard. To repeat, apply the [test-only probe](reference-probe.patch) in a disposable checkout of `711460a21` with the locked dependencies and run `node_modules/.bin/vitest run --maxWorkers=1 test/coverageIdentityOwner.test.ts`.

**Next bounded phase.** Run the checks in a test-only dry run on the actual detached removal candidate *before* reservation. Match the matrix above, including both complete and baseline-backed predecessors and a non-deleting predecessor with full history. Check a pending suffix, a carried partial capsule and an installed checkpoint. Verify that each refusal leaves the counter, rows, pointer and era unchanged. On a passing fixture, change an input after preparation and confirm the old plan cannot commit. Drop a required original at collection time and require the incomplete inventory to fail, even if the remaining comparisons all pass. Reuse the existing reserve/abort and lost-reply controls. Ordinary Account content compaction can discard evidence before the reduction planner ever sees it. Its separate guard should check the pre-merge observations and the projected merged state plus surviving originals before retiring its covered rows. The compact-first control establishes one successful history.

**Separate compatibility decision.** This proposal governs permission to create a new reduced state. When a device already holds an inconclusive baseline, the old deletion may have removed its last independent witness. Whether and how that existing device may open, edit, sync or recover remains an explicit product decision. The test-only dry run can proceed without making that decision or changing the production verifier.
