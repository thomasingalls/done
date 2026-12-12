# Phase 786 — Verification and reproduction

[Detached selection](README.md) · [Predecessor](784-predecessor.md) · [Writing pairs](785-writing.md)

The runtime is identical to 0185. No scheduling, envelope preparation, service, format, verification authority or rollout changes. Keep the two send changes together for the next comparison. The increase in primary transport starts deserves attribution before any scheduling change. In particular distinguish useful peer progress, self reconciliation after a possibly lost reply, cached reads and empty requests. Preserve fair turns and actual lost-reply recovery.

## Checks

* 361 Vitest cases passed across 27 focused files with range receive enabled. The 25 delivery proposal cases include 11 new cases. One additional assertion in this patch counts storage reservations separately from precommit proposal checks. A revoked authority must fail before reserving even if precommit would refuse later.
* Eight selected native delivery cases passed in 123 seconds, including eight generated durable histories within the last case. These check the existing persistence and replay path. The delivery proposal tests and profiled browser sends exercise the selected path. Five incremental ledger and membership controls passed. The Node runner warned about localStorage and multiple Yjs imports during those controls.
* The optional send detail probe built after updating its observation anchors. Its project marker is emitted once at the entry to the selection, including fallback. The timing comparisons do not use that additional instrument. The existing pickup controls and [aggregate checks](check-send.mjs) passed.
* TypeScript, formatting and lint passed. The runtime census still contains 555 sources. The two inventory assertions initially rejected 3,205 versus the previous 3,194 cases. Comparing 0183 with the current general selection showed exactly the same 310 stages. Only test/deliveryProposal.test.ts changed its case list. All 14 prior identities and outcomes precede the 11 additions. The single-file reporter matched all 25 in order. Both exact counts now reflect those cases. All 28 inventory checks passed. Planning still reports 619 unresolved obligations out of 1,197. No full validation campaign ran.

## Removal controls

Each temporary change in the disposable checkout failed its intended test. The original source was restored after each and checked against the timed runtime.

| Omitted protection | Observed failure |
| --- | --- |
| Predecessor position | An entry filed at the right index with the wrong signed position passed selection |
| Exact self cursor position | A stale cursor was allowed |
| Equality of the cursor and predecessor links | A different predecessor link was allowed |
| Exclusion of an existing response | A previously answered position selected the shortcut |
| Authenticated spool witness equality | The changed witness returned signing input |
| Comparison with the transported submission | The changed submission reached acceptance |
| Fresh authority before using the response | A response reservation occurred before the later check stopped it |
| Erasure of the reply submission on exit | Detached bytes survived the authority error |

## Focused commands

```sh
VITE_ACCOUNT_RANGE_RECEIVE=1 ./node_modules/.bin/vitest run --maxWorkers=2 test/verifiedRecords.test.ts test/incrementalLedger.test.ts test/sendPathMetrics.test.ts test/warmContent.test.ts test/publicationMetadataSelection.test.ts test/accountSyncDriver.test.ts test/accountReceiveLedger.test.ts test/verificationOwnership.test.ts test/accountLedgerCloneBudget.test.ts test/accountLedgerIndexBudget.test.ts test/cpuBudget.test.ts test/accountDelivery.test.ts test/accountBatching.test.ts test/localBaselineWarm.test.ts test/inboundPageLedger.test.ts test/inboundTurnLedger.test.ts test/accountAuthority.test.ts test/warmAuditPressure.test.ts test/warmAuditStart.test.ts test/warmAuditScheduler.test.ts test/deliveryProposal.test.ts test/accountReceiveDriver.test.ts test/accountSelfReceive.test.ts test/receiveEightTurn.test.ts test/receiveSelection.test.ts test/sendDueReceiveYield.test.ts test/privateDeliveryHttp.test.ts
node --test --test-name-pattern='first submission|invalid responses|contradictory prefix|authority is reauthenticated|close drains|actual early-return|eight generated' test/account-delivery/native.test.mjs
node --test test/incremental-ledger/controls.test.mjs test/account-membership/retry.test.mjs
node test/automatic-history-lab/pickup-controls.mjs
node docs/development-evidence/2026-12-12-send-selection/check-send.mjs
node scripts/account-crypto-prep/run.mjs
node scripts/release-validation/check.mjs
node scripts/release-validation/plan.mjs
node --test test/release-validation/general-tests.test.mjs test/release-validation/generated-tests.test.mjs test/release-validation/inventory.test.mjs
```

## Reproducing the comparisons

Use the [fixed setup](../2026-12-11-send-storage/README.md) with the warmed offline seed, then the [simultaneous setup](../2026-12-12-hinted-peer-read/README.md) with the original phase 686 seed. Generated accounts only. No added latency, throttling or request logging. Each invocation restores fresh disposable copies. Fixed and simultaneous builds use distinct instruments. None uses the separate phase 770 experiment. Worker entry digests follow.

| Build | Patch | File | SHA-256 |
| --- | --- | --- | --- |
| turn-fixed | 0183 | accountOwner.worker-C_8OBVK-.js | `963b9a2894e9195baa7038102e9c4bc13cbf86f0415e189d28c4c9691f49db2c` |
| narrow-fixed | 0184 | accountOwner.worker-DBRIhKJ1.js | `028fc444a2045f23b2062fff1671720d79d1ad37078a982743874a013cbed7b6` |
| prefix-fixed | 0185 | accountOwner.worker-D5SB9POv.js | `c7a518e82e5166e8bac53a0a53ae669e6c97189a601a6acac946a43b692cc4b4` |
| hinted-live | 0177 (same runtime as 0183) | accountOwner.worker-1ECTd_9j.js | `230a3f9b96279f4ecfe5f4843b5b006c9ac693143835cc5372164caa508ea210` |
| prefix-live | 0185 | accountOwner.worker-C4mhBAz2.js | `c660066974ca272273222d1c957e8e1a9a1e362caa7557f6240362749b708c8a` |

Build with Vite at the respective patch, choosing either LAB_FIXED_PROBE=1 or LAB_PICKUP=1. Use the same flags in each arm. LAB_SEND_DETAIL is off in these comparisons. The simultaneous control reuses the timed phase 776 wider-read bundle. The driver at 0185 summarizes both arms with identical boundaries.

```sh
export VITE_ACCOUNT_LEDGER_PROFILE=1 VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000
export VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=1 VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1
LAB_FIXED_PROBE=1 node_modules/.bin/vite build --config test/automatic-history-lab/arrival.config.mjs --outDir "$PWD/../prefix-fixed"
LAB_PICKUP=1 node_modules/.bin/vite build --config test/automatic-history-lab/arrival.config.mjs --outDir "$PWD/../prefix-live"
```

With LAB_FIXED_ROOT set to the generated fixed profile directory and LAB_SNAPSHOT to the saved near-due fixture, run the three fixed comparisons separately. The offline source identity check is in the driver. Only timing aggregates are saved.

```sh
fixed_comparison() {
  LAB_FIXED_ORDER=abba LAB_BUILD="$PWD/../$1-fixed" LAB_ALTERNATE="$PWD/../$2-fixed" LAB_OUT="$PWD/../$3.json" \
    node_modules/.bin/playwright test --config test/automatic-history-lab/steady.config.mjs
}
fixed_comparison turn narrow 783-fixed
fixed_comparison narrow prefix 784-predecessor
fixed_comparison turn prefix 784-combined
```

Then run the writing pairs with LAB_FIXED_ROOT unset, in the order measured.

```sh
node docs/development-evidence/2026-12-12-receive-scheduling/run-trials.mjs \
  senda1/hinted-live/120/pickup sendb1/prefix-live/120/pickup \
  sendb2/prefix-live/120/pickup senda2/hinted-live/120/pickup
node docs/development-evidence/2026-12-12-receive-scheduling/run-trials.mjs \
  sendb3/prefix-live/120/pickup senda3/hinted-live/120/pickup \
  senda4/hinted-live/120/pickup sendb4/prefix-live/120/pickup
```
