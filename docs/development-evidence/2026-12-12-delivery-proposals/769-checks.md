# Phase 769. Delivery verification controls

The [fixed comparison](README.md) shows the saving within a send. The [simultaneous comparison](768-writing.md) shows earlier arrival in both directions and the additional uploads observed at this cadence. The runtime through patch 0168 is identical to the runtime measured. Patches 0169 and 0170 add evidence and test accounting. No service changes, public data, release campaign or deployment.

## Scope of the checks

* All 246 Vitest cases in 21 focused files passed. The 14 new cases in test/deliveryProposal.test.ts include signed histories at positions 1, 8 and 35. They compare submission, acceptance and refusal with complete replay, check the fresh durable submission before the reply, and cover damaged signatures, another attempt, duplicates, placement, framing, authority and lease loss, cancellation, witness drift, detached bytes and exceptional-path selection.
* Five Node cases passed for incremental ledger controls and membership retries. The 19 native delivery tests passed in 254 seconds in disposable Chromium, including eight generated durable histories with interruptions and restarts. These exercise the existing complete path and shared replay. The proposal tests and profiled browser sends exercise the selected path.
* TypeScript build checks, formatting and lint passed on the implementation and focused test inputs. The Account crypto census still covers 555 sources. The arithmetic checker verifies the matched fixed inputs, work counters and two-device results.

I removed each protection separately in the disposable checkout and ran its targeted case. I restored the source after each run. Each omission changed the expected verdict and failed its assertion. The final runtime diff matched the timed build byte for byte.

| Omission | Observed failure |
| --- | --- |
| Replay of the proposed delivery | A damaged proposal succeeded |
| Compare the indexed witness to the authenticated counter | The selector returned despite a changed starting witness |
| Compare the recomputed witness to the intended result | A changed ending witness passed |
| Recheck authority before commit | The repeated callback succeeded despite lost authority |
| Final comparison with the live spool witness | A changed witness passed the callback |
| Escalate a newly proved conflict to complete replay | The selected verifier reported success instead of requesting the complete path |

## Test inventory

The new file uses generated evidence inside the existing isolated Vitest process. It owns no external fixture, native browser or service. The existing single-file reporter reconciled all 14 declared case identities and outcomes. I added it to the reviewed Vitest list.

Before registration, the general selection contained 3,180 cases against a pinned count of 3,174. Comparing declarations against the series base accounted for all six additions, one in historyInstallBound and five in verifiedRecords. No prior identities disappeared from either file. With the new file the reviewed general selection has 3,194 cases across 310 stages. Updated both exact count assertions and the file and stage counts. All 28 inventory, general-selection and generated-selection controls passed. The plan has 1,197 obligations, with the same 619 unresolved as before. This records coverage planning only.

## Focused reproduction

From the repository root with the series applied and local dependencies installed.

```sh
node_modules/.bin/vitest run --maxWorkers=2 test/verifiedRecords.test.ts test/incrementalLedger.test.ts test/sendPathMetrics.test.ts test/warmContent.test.ts test/publicationMetadataSelection.test.ts test/accountSyncDriver.test.ts test/accountReceiveLedger.test.ts test/verificationOwnership.test.ts test/accountLedgerCloneBudget.test.ts test/accountLedgerIndexBudget.test.ts test/cpuBudget.test.ts test/accountDelivery.test.ts test/accountBatching.test.ts test/localBaselineWarm.test.ts test/inboundPageLedger.test.ts test/inboundTurnLedger.test.ts test/accountAuthority.test.ts test/warmAuditPressure.test.ts test/warmAuditStart.test.ts test/warmAuditScheduler.test.ts test/deliveryProposal.test.ts
node --test test/incremental-ledger/controls.test.mjs test/account-membership/retry.test.mjs
node --test test/account-delivery/native.test.mjs
node docs/development-evidence/2026-12-12-delivery-proposals/check-proposals.mjs
node scripts/account-crypto-prep/run.mjs
node scripts/release-validation/check.mjs
node scripts/release-validation/plan.mjs
node --test --test-concurrency=1 test/release-validation/inventory.test.mjs test/release-validation/general-tests.test.mjs test/release-validation/generated-tests.test.mjs
```
