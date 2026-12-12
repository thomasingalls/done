# Phase 794 — Verify the intervening self positions

## Scope

The extension is a standalone alternative to the [exact-cursor experiment](../2026-12-12-idle-self/791-checks.md). Build each from the runtime in 0193. The separate envelope experiment is absent from every arm. The diagnostic flags and fixture are the same in all three. No service, protocol, schema or default build setting changes.

## What the scheduler can use

A real empty self read records the owner's authority object, publisher, verified prefix and link, observed tip, checkpoint origin, retired boundary and the time the request was prepared. An empty result on the other publisher identifies this two-publisher sweep. A different sweep cannot borrow that peer result. A due send can interrupt the sweep and change the self prefix before it resumes.

For an advanced prefix the owner checks the following inside the same authenticated load that projects the current cursors.

1. Require the original authority object, a quiet current self cursor, unchanged checkpoint and retained boundary, an open delivery stream, agreement with its accepted prefix, and no undecided submission.
2. Walk forward from the original link for at most eight accepted positions. Require a retained predecessor match, the submission, and exactly one verified response matching the retained proof byte for byte. Decode that original and check acceptance, position, credential, workspace, epoch and non-final status. End at the projected self link. A retry retaining multiple responses takes the normal read path.
3. Return only eligibility with the cursors. The normal load already verified signatures, submission binding, self continuity and source coverage. This test cannot supply or approve any of that evidence. It adds no storage read. The check can revisit up to eight decisions on successive opportunities. It keeps no envelope or response buffer between them.
4. Sign and schedule as usual. The owner rechecks current authority and the retention stamp. Only the same original anchor object can qualify. The other cursor must still match, its empty result must be fresh, and a planned peer probe always travels. A manual read, a larger sweep, isolation of a disputed position and an unsettled upload keep their ordinary path.

Skipping a solo dispatch installs no outstanding request, advances no publisher, grants no new empty proof and does not change the selector’s streak. The scheduler retains the original anchor. Its next wait is at most the time left in the original five seconds, including time spent waiting on the first read. An earlier repair timer wins. A late or invalidated result cannot re-establish eligibility. A real check becomes necessary at expiry. This bounds eligibility and the requested idle wait. It does not impose a five-second completion guarantee on an already busy owner or an unavailable service.

## Tests

* The signed self-projection tests use real verified decisions and source coverage. The unit fixture supplies submission presence in the delivery map and models a retained frontier. A suffix of eight above a retained position qualifies, nine from zero falls back, and a changed frontier refuses reuse. This is a projection fixture, not an extra on-disk conversion. Chromium uses the real submit path.
* The timing control reuses at 250, 4,000 and 4,999 ms, then requires a read at 5,000 ms. It separately forces pending delivery after verified advances, a planned peer probe, invalidation, rollback and a changed peer at the boundary. The original cases exercise due-send yielding, reset during a read and the earlier repair deadline.
* All 19 one-at-a-time removal controls failed their named assertion. They covered the span cap, predecessor, submission, response uniqueness, proof bytes, accepted position, pending delivery, both checkpoint fields, retired frontier, final link, quiet cursor, authority identity, epoch, credential, workspace, expiry, renewing the timer and disabling the extension. Initially the test for an accepted position behind the self cursor also triggered the pending guard. A separate position ahead isolates the alignment check. The removal runs used a disposable source copy restored between cases.
* The six focused native cases passed. They cover a disputed range, a hint during a narrowed retry, lost submission answers, cold retry when reconciliation also fails, renderer death after durable acceptance and refusal of a different valid envelope.
* [The paired fault test](../2026-12-12-idle-self/paired-loss.mjs) forwarded both submissions and dropped both successful replies. A recovered the first decision on a pending self read 1,291 ms after the preceding empty check. Positions 1,001 and 1,002 each left once, B showed the marked card from 1,002 once and cold A sent nothing. The unit case explicitly puts a lost reply after eligible advances. The browser fault case establishes recovery on an actual pair without requiring that particular interleaving.

## Focused checks and inventory

All 207 cases in ten Vitest files passed, including the three new projection and timing cases. TypeScript, the pickup counter controls, lint, the runtime census, the generated inventory and 28 inventory and registration tests passed. The general selection still has 3,205 cases. The planning command still lists the existing 619 unresolved obligations out of 1,197. No full release campaign ran. The formatter accepted 17 files. The history-create lab config still has three existing formatting differences in the same blocks as the base. Its only edit here updates the source anchor used for the late join probe.

## Reproduction

Use this candidate in an isolated checkout with the phase 686 generated fixture in LAB_SNAPSHOT. Each trial copies its own two Chromium profiles and loopback service. There is no network delay injection, processor emulation or additional service request logging.

```sh
VITE_ACCOUNT_RANGE_RECEIVE=1 ./node_modules/.bin/vitest run --maxWorkers=2 test/{accountReceiveDriver,accountSelfReceive,accountSyncDriver,receiveEightTurn,receiveSelection,sendDueReceiveYield,receiveQuietPages,receivePageTransport,receiveRepairPolling,deliveryProposal}.test.ts
node --test --test-concurrency=1 --test-name-pattern='a fresh content hint cannot|ordinary Account quarantines a contradictory publisher — batched|lost submit answer reconciles|lost reply and unavailable reconciliation|acceptance committed before renderer death|own-stream reconciliation refuses' test/account-sync/{native,self-poll}.test.mjs test/account-ceremony/content-transfer.test.mjs
node test/automatic-history-lab/pickup-controls.mjs
./node_modules/.bin/tsc -b --noEmit
LAB_RECEIVE_ACTIVITY=1 LAB_PICKUP=1 VITE_ACCOUNT_LEDGER_PROFILE=1 VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000 VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=1 VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1 ./node_modules/.bin/vite build --config test/automatic-history-lab/arrival.config.mjs --outDir /private/tmp/done-peer.ZtgLbpsd/ack-live
LAB_BUILD="$PWD/../ack-live" ./node_modules/.bin/playwright test --config docs/development-evidence/2026-12-12-idle-self/paired.config.mjs
LAB_BUILD="$PWD/../ack-live" LAB_OUT="$PWD/../trial.json" LAB_ARRIVAL=1 LAB_RECEIVE_ACTIVITY=1 LAB_PICKUP=1 LAB_STEADY_SECONDS=120 ./node_modules/.bin/playwright test --config test/automatic-history-lab/steady.config.mjs
```

| Diagnostic Worker | SHA-256 |
| --- | --- |
| Standard | `37da8885e71cd45790db65791deff55b02c9b66a2c3c9d71a0122375ae44d561` |
| Exact cursor | `fa9ff8bfb89cbd83c72fde620d626c4cbc0da4e27bdf2358916b84192092c75d` |
| Extended | `21028c06873ca63f23139d3d6775bff55cf52a08cbd36167bc30e2f98d55df99` |

The standard and exact builds are the archived Workers from phase 791. All arms use the same postprocessing. Only the extended Worker records distance from the original position and age when a call is skipped. Zero means no advance. Each successful skip still costs a primary signature and a fresh authority check. The sums of distances can count the same accepted upload more than once. Count skipped dispatches separately from the change in overall calls.

## Loss immediately following reuse

[The second fault test](after-reuse.mjs) makes both profiles write until B actually skips a self dispatch after a verified advance. It then submits a marked B card and drops the subsequent successful answers. The test requires the pending read to start after submission, with no intervening verified empty result before recovery. It also checks each lost answer against a distinct submitted position, the number of real pending decisions, single display of the card on A and on cold B, and every position sent on cold B.

The first version blocked **every** cold submission and timed out waiting for an idle sender. A diagnostic repeat showed three decisions recovered for 105–107 and a new submission at 108 repeatedly blocked by the test. The assertion needs to exclude resubmitting recovered positions while allowing later work. The corrected test lets the network through and requires every cold submission to be accounted for and above the recovered positions.

B reused an empty check across one accepted position at 412 ms. It recovered the first lost decision 931 ms after the skip, 1,355 ms from the start of the actual original self flight. It recovered 104–106 without repeated submissions. The only cold submit was 107. These are measurements of one schedule in a generated account. The unit test forces the individual timing boundaries deterministically.

```sh
LAB_BUILD="$PWD/../ack-live" ./node_modules/.bin/playwright test --config docs/development-evidence/2026-12-12-acknowledged-self/paired.config.mjs
```
