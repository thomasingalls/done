# Phase 797 — Defer the signature on a possible idle self check

## Implementation

Use the reversible experiment after 0199. It includes the [phase 794 rules](../2026-12-12-acknowledged-self/794-checks.md) so the older patches remain independent. It changes no default, service, stored format or wire message.

* [The owner](../../../src/crdt/accountReceive.ts) checks current authority before projecting the authenticated cursors, delivery status and bounded acknowledgement proof. Only a selected self turn with the original anchor for this sweep and a settled publisher can defer the primary. Cached originals and grouped peer requests follow their normal paths.
* A deferred primary is still budgeted by its planned widths. The probe planner gets exactly one opportunity. In particular its wanted check changes a cooldown. Re-running it could lose a probe. On actual capture, sign the primary before the probe and keep the normal batch and transport verification.
* After planning, await the fresh authority check and recheck the retention stamp in the live owner before deciding. If the skip fails and the primary is still unsigned, sign it and await another fresh authority check. The final synchronous publication step always checks the stamp and session. A refusal or invalidation cannot turn into a successful skipped read.
* A skip erases any previous outstanding request and publishes none. The peer must have returned a verified empty for this sweep. Each intervening self acceptance must extend the verified prefix within the original eight-position bound. No unsettled submit, planned probe, changed authority, different retained basis or expired observation can qualify. The original check's five seconds cannot be renewed by acknowledgements or skips. A real self read becomes necessary when due. This bounds eligibility and the idle wait, not network completion.

## Instrumentation and tests

The diagnostic Worker counts completed primary and probe signatures separately, checks that the signature count when authority was last checked matches what is eventually used, and marks the final stamp check. Completion observations are recorded on successful passage through those sites. The activity reducer reconciles these with actual requests and probes. A skipped flight must have none of either signature, no fetch, no page or decision, a fresh check and a final fence. An unsigned fallback must become an actual self request, with the extra authority check after signing. The diagnostic build requires the exact source anchors. The earlier comparison builds retain their own unmodified instrumentation.

The [synthetic controls](../../../test/automatic-history-lab/pickup-controls.mjs) reject a signed skip, any attached probe, a missing authority or stamp check and an incomplete final check on fallback, alongside the 4,999/5,000 ms and evidence controls. The signed fixtures exercise a changing prefix, ambiguity, lost submission, authority replacement, an interrupted sweep and clock rollback.

## Simulated latency

The optional [relay](../../../test/automatic-history-lab/arrival-delay.mjs) sits between the application's normal gateway and the disposable loopback account service. It delays each direction independently without parsing or logging requests. Each chunk has its own timer, so a long reply incurs propagation once instead of a separate round trip per chunk. The notification stream uses the same link. The application assets remain local. The relay is absent when the variable is unset.

The [synthetic delay check](delay-control.mjs) received the first stream message in 106 ms including startup and a later one in 42 ms. A concurrent 1 MiB plus one byte echo came back intact. The pilot recorded [all 150 cards](sigpilot.json) on the other device with mean chunk delays 41.3 ms out and 41.2 ms back. It skipped 16 signatures. This [short run](sigpilot-host.json) is excluded from all paired comparisons.

## Reproduction

Build each Worker separately from the same standard runtime. Use the steady-writing harness in the new candidate to time all builds, one at a time. Set LAB_SNAPSHOT to the saved phase 686 disposable fixture. No personal data, production traffic or slowed CPU.

```sh
VITE_ACCOUNT_RANGE_RECEIVE=1 ./node_modules/.bin/vitest run --maxWorkers=2 test/{accountReceiveDriver,accountSelfReceive,accountSyncDriver,receiveEightTurn,receiveSelection,sendDueReceiveYield,receiveQuietPages,receivePageTransport,receiveRepairPolling,deliveryProposal}.test.ts
node --test --test-concurrency=1 --test-name-pattern='a fresh content hint cannot|ordinary Account quarantines a contradictory publisher — batched|lost submit answer reconciles|lost reply and unavailable reconciliation|acceptance committed before renderer death|own-stream reconciliation refuses' test/account-sync/{native,self-poll}.test.mjs test/account-ceremony/content-transfer.test.mjs
node test/automatic-history-lab/pickup-controls.mjs
node docs/development-evidence/2026-12-12-before-signing/delay-control.mjs
./node_modules/.bin/tsc -b --noEmit
LAB_RECEIVE_ACTIVITY=1 LAB_PICKUP=1 VITE_ACCOUNT_LEDGER_PROFILE=1 VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000 VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=1 VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1 ./node_modules/.bin/vite build --config test/automatic-history-lab/arrival.config.mjs --outDir ../early-live
LAB_BUILD="$PWD/../early-live" LAB_OUT="$PWD/../trial.json" LAB_ONE_WAY_MS=40 LAB_STEADY_SECONDS=120 LAB_ARRIVAL=1 LAB_RECEIVE_ACTIVITY=1 LAB_PICKUP=1 ./node_modules/.bin/playwright test --config test/automatic-history-lab/steady.config.mjs
```

| Diagnostic Worker | SHA-256 |
| --- | --- |
| Standard, 0196 | `37da8885e71cd45790db65791deff55b02c9b66a2c3c9d71a0122375ae44d561` |
| Late, 794 | `21028c06873ca63f23139d3d6775bff55cf52a08cbd36167bc30e2f98d55df99` |
| Early, 797 | `cf969b19bda3da15b789f35cbd123c87e03ddf9a066bd38b729df53d6ef3e5a1` |

## Results of the focused checks

The extended build passed 207 cases in ten focused files, TypeScript, the synthetic pickup controls, lint, six native checks, the runtime census, the inventory and 28 inventory/registration tests. The release plan retains its existing 619 unresolved obligations out of 1,197. No full release campaign ran. The three pre-existing formatting differences in the history-create lab configuration remain untouched.

Both generated lost-answer fixtures ran on normal loopback with the early Worker. In the first, the sender recovered the first decision 1,232 ms after the preceding empty check. The marked card was in 1,002 and neither 1,001 nor 1,002 was submitted again. In the second, B actually skipped after a one-position advance at 434 ms. After three lost answers the first decision was recovered 899 ms after the skip, 1,347 ms from the beginning of the original flight. Positions 104–106 were reconciled and the only cold submission was 107. These are separate fault controls. The 40 ms per direction applies to the simultaneous writing runs.

```sh
LAB_BUILD="$PWD/../early-live" ./node_modules/.bin/playwright test --config docs/development-evidence/2026-12-12-idle-self/paired.config.mjs
LAB_BUILD="$PWD/../early-live" ./node_modules/.bin/playwright test --config docs/development-evidence/2026-12-12-acknowledged-self/paired.config.mjs
```
