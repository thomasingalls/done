# Phase 791 — Restrict reuse to a verified idle pair

## Candidate

The control is 0190, the runtime of 0187. No envelope experiment, wire, service, stored format or build default changes. The prototype keeps the existing publication, discovery and notification policies.

The composed scheduler passes a sweep identity only for exactly two eligible publishers. The private check records an empty peer result for that sweep and a recent empty self result for this owner. An empty attempt that fails, an unverified transport reply or an interrupted page supplies no new credit. Completion after invalidation cannot install credit. The identity survives a yield to sending. A different sweep, authority or reader set cannot spend it. Manual callers, receive-only owners, a stopped publisher and single-position isolation take the regular path.

The owner loads its current authenticated inbound and delivery view after any yield. It still selects the publisher normally, signs the primary, lets the ordinary probe planner make its one stateful decision and checks the owner and retention stamp. Reuse applies to a solo self selection only. Both publishers need the same quiet cursor, including prefix, link and starting point. A pending submission, a closed delivery stream or a mismatch with the accepted position also prevents reuse. A committed send can advance the cursor, so even many successful sends rule this out. Changing that constraint would be another experiment.

The unused request is erased and no outstanding page is installed. There is no transport, receipt, decision, new empty verification or progress credit. The normal before and after durable status checks still run. The lane completes an idle sweep that really did check the peer. Neither the prior self check nor its time is refreshed. The scheduler uses the shorter of the repair timer and the remaining five seconds from preparing that self check. Dirty work, failures, retries, sending and the existing per-publisher allowance retain their own rules.

## Focused controls

* The ten focused Vitest files passed all 204 cases, including five new cases. A yielded two-publisher sweep takes a real self turn when a submission appears while sending. A clean yield can finish on the earlier check. The same test excludes single-publisher and larger sweeps. Additional cases exercise stale completion, clocks including rollback, both authority bindings, peer and self cursors, expiry without renewal, probes, failed results and the independent durable census.
* Twelve temporary removals each failed the selected assertion, then the source was restored. These removed probe protection, each authority binding independently, each exact cursor independently, the sweep identity, expiry, generation fencing, rollback invalidation, the unresolved-submission guard, the original deadline, and reuse itself. The first authority control changed both bindings together, which allowed the remaining comparison to mask a deletion. The final control changes one at a time.
* Six focused native cases passed. The submission answer was lost, accepted progress survived renderer death, an unavailable reconciliation retried the same submission after a cold open, a different local envelope was refused, a contradictory batched peer was isolated, and a hint could not widen a disputed retry. The hint fixture initially failed to build because its injection site named the old signature. Updating the anchor restored that case. These cases test existing guarantees. Single-device reconciliation does not itself exercise paired reuse.
* Type checking, changed-file lint, the pickup counter controls and 28 inventory checks passed. The runtime census still covers 555 files. The unchanged planning report has 619 unresolved obligations out of 1,197. No full validation campaign ran.

## Observation

The first 30-second diagnostic pilot delivered 150 cards. There were eight reused selections and 265 read calls. It is separate from the full comparisons. The measured candidate adds a reason breakdown for checks that still dispatched. Count first the unsettled projection, then a planned probe, then no matching self result, an expired check, a changed position, a different sweep, and any remaining guard. This categorization observes already computed values only. It does not call selection, probe planning or verification again.

A reused selection contributes one signed primary and zero transport attempts, empty replies, decisions and positions. The optional Worker transform records its category at the private return. The original page and matched-durability events require an actual page path. The earlier control Worker has no reason breakdown. Both use the same postprocessing and enforce the same timing and card checks.

## Reproduction

Run in the checkout containing the candidate. Keep a separate copy of the control build from 0190. Both use the phase 786 release flags, Worker timing and read activity. The measurement uses only generated accounts and a private loopback service.

```sh
VITE_ACCOUNT_RANGE_RECEIVE=1 ./node_modules/.bin/vitest run --maxWorkers=2 test/{accountReceiveDriver,accountSelfReceive,accountSyncDriver,receiveEightTurn,receiveSelection,sendDueReceiveYield,receiveQuietPages,receivePageTransport,receiveRepairPolling,deliveryProposal}.test.ts
node --test --test-concurrency=1 --test-name-pattern='a fresh content hint cannot|ordinary Account quarantines a contradictory publisher — batched|lost submit answer reconciles|lost reply and unavailable reconciliation|acceptance committed before renderer death|own-stream reconciliation refuses' test/account-sync/{native,self-poll}.test.mjs test/account-ceremony/content-transfer.test.mjs
node test/automatic-history-lab/pickup-controls.mjs
./node_modules/.bin/tsc -b --noEmit
LAB_RECEIVE_ACTIVITY=1 LAB_PICKUP=1 VITE_ACCOUNT_LEDGER_PROFILE=1 VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000 VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=1 VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1 ./node_modules/.bin/vite build --config test/automatic-history-lab/arrival.config.mjs --outDir ../creditfinal-live
```

The account Worker SHA-256 values were `37da8885e71cd45790db65791deff55b02c9b66a2c3c9d71a0122375ae44d561` (control) and `fa9ff8bfb89cbd83c72fde620d626c4cbc0da4e27bdf2358916b84192092c75d` (candidate). Set LAB_SNAPSHOT to the saved phase 686 fixture. Each trial copies its own service and profiles. The host runner records machine-wide CPU occupancy. There is no added network or processor delay and no service request logging.

## Lost answers on an actual pair

The [independent paired check](paired-loss.mjs) opens both copied profiles with the instrumented build, waits for an authenticated empty self read on A, enters a marked card, forwards uploads and drops their replies in Chromium. It requires a pending self read with a signed decision within five seconds of the empty result. It also checks the position carrying the marker on B, the number of decisions, a single visible card on B, and an empty cold self poll and settled sender after reopening A, with no resubmission.

The first fault fixture allowed only the first upload through, then blocked later uploads. It recovered a decision but B never displayed the card. The corrected fixture showed why. A submitted positions 1,001 and 1,002 and the generated marker was in 1,002. With both uploads forwarded and both replies lost, recovery of the first decision took place 1,261 ms after the preceding self check. Both decisions were recovered. The final run also required every forwarded answer to have HTTP status 200 and exactly one dispatch per submitted position. It recovered the first decision in 1,284 ms and observed the same two positions and card. There was no resubmission before or after restarting A. The fault test covers two real publishers. The unit test forces the narrower schedule where a send becomes due between two slots of the same sweep.

```sh
LAB_BUILD="$PWD/../creditfinal-live" ./node_modules/.bin/playwright test --config docs/development-evidence/2026-12-12-idle-self/paired.config.mjs
```
