# Phase 772. Verification and handoff

The implementation and tests travel together in the separate experiments/phase-770/envelope-candidate.patch in the handoff folder. It applies after 0173. The normal series keeps the runtime, tests, and inventories from 0170. [Fixed comparison](README.md) · [Simultaneous writing](771-writing.md).

## Independent controls

The direct preparation tests exercise a fresh allocation, an interrupted allocation with a burned attempt, a raw-owner fallback, a closed carrier and a changed authority. A refusal at the initial check forbids even a witness read. Refusals during position, attempt and final persistence allow exactly the preceding writes. Post-write damage to either the allocation or wire must stop readback. The projection tests check that detached temporary bytes are erased and returned bytes can be changed without affecting saved data.

* One signed fixture consumes index 1 before index 0, keeps a later capsule waiting, extends through allocation, attempt and wire, then consumes the remaining two originals. It compares the ordered pending IDs and exact used indexes against cold reconstruction after each step and checks that old views were untouched.
* Another starts after 24 accepted positions, repeats an already exhausted capsule and adds 40 new ones. The selected lease returns the same next 32 as full selection. A separate model puts an older retry ahead of later positions. The baseline case replays a partially consumed retained capsule and extends it through the suffix.
* In 120 generated histories the existing source fixture supplies independent ordered capsule metadata and a running list of allocated originals. Each batch, including the idle result, is compared with the full selector. The existing byte limit, actor, ordering and attempted-reuse controls remain.

The native spool fixture used two source mutations that referred to the old shape of preparation. The early-return control now uses the selected number. Only the deliberately broken retry control carries the old grant to the sealing step. The production selector still makes a new grant mandatory.

## Test results on the candidate

* 337 passed across 26 Vitest files. One optional wide fold sweep requires FOLD_WIDE and was skipped. The focused retained-baseline, carried-source and continuation cases ran.
* 12 Node cases passed, covering membership retries, successor replay and incremental controls. Separate test bundles emitted the existing Yjs duplicate-import warning. Node also emitted its localStorage experimental warning.
* All 24 native spool cases passed in 205 seconds, including eight generated crash histories, the two revised source controls and the missing-witness control. These tests cover the original record path. The indexed path is exercised by the verified owner tests and profiled browser sends.
* Each of ten one-at-a-time omissions in a disposable checkout made the selected test fail by assertion. I restored each file after that test. The complete runtime diff after these checks is byte-identical to the timed diff.
* Type checking, formatting, lint, the aggregate arithmetic check, the 555-source runtime census and 28 inventory controls passed. The candidate includes its census, test graph and plan digests. The plan retains the previous 619 unresolved obligations out of 1,197. No full test suite or release campaign was run.

| Deliberate fault | Test observation |
| --- | --- |
| Do not index a new source | Warm set lacked two cold entries |
| Leave spent capsules in the set | Warm set retained two entries after exhaustion |
| Remove a whole capsule at its first allocation | Lost the remaining source |
| Ignore used indexes within a capsule | Three originals selected instead of two |
| Ignore the 32-source bound for projection | 40 capsules copied instead of 32 |
| Ignore an earlier reopened position | Selected position 4 instead of 1 |
| Skip initial authority check | Witness read occurred after authority was lost |
| Skip authority check before commit | Envelope returned despite refusal |
| Omit detached source erasure | Temporary source bytes still contained data |
| Omit detached wire erasure | Temporary wire still contained data |

## Reproduce the focused checks

Apply the experimental patch on the indicated series tree before running these commands. The native tests need the existing Chromium and historical Git fixture inputs. The fault injections above were temporary edits, not test switches in the runtime.

```sh
node_modules/.bin/tsc -b --noEmit
node_modules/.bin/vitest run --maxWorkers=2 test/verifiedRecords.test.ts test/incrementalLedger.test.ts test/sendPathMetrics.test.ts test/warmContent.test.ts test/publicationMetadataSelection.test.ts test/accountSyncDriver.test.ts test/accountReceiveLedger.test.ts test/verificationOwnership.test.ts test/accountLedgerCloneBudget.test.ts test/accountLedgerIndexBudget.test.ts test/cpuBudget.test.ts test/accountDelivery.test.ts test/accountBatching.test.ts test/localBaselineWarm.test.ts test/inboundPageLedger.test.ts test/inboundTurnLedger.test.ts test/accountAuthority.test.ts test/warmAuditPressure.test.ts test/warmAuditStart.test.ts test/warmAuditScheduler.test.ts test/deliveryProposal.test.ts test/envelopePreparationProjection.test.ts test/spoolBatch.test.ts test/localBaseline.test.ts test/localBaselineReuse.test.ts test/sendPathWalks.test.ts
node --test --test-concurrency=1 test/incremental-ledger/controls.test.mjs test/account-membership/retry.test.mjs test/account-successor/client-replay.test.mjs
node --test test/account-spool/native.test.mjs
node docs/development-evidence/2026-12-12-envelope-preparation/check-envelopes.mjs
node scripts/account-crypto-prep/run.mjs
node scripts/release-validation/check.mjs
node scripts/release-validation/plan.mjs
node --test --test-concurrency=1 test/release-validation/inventory.test.mjs test/release-validation/general-tests.test.mjs test/release-validation/generated-tests.test.mjs
```
