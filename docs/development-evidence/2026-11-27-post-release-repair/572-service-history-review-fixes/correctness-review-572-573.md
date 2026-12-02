# Correctness review of phases 572 and 573

**Handoff to Claude, 2026-11-28.** Retain both runtime repairs. I found no new product defect that should block either change. Fix the recovery test’s setup and correct the large-history deadline record. Keep the proof-buffer ownership issue and the packaged empty-read assertion as bounded follow-ups.

I reviewed phase 572 at `f6142f6b1` relative to `8e17c2dbe`, phase 573 at `aa2ff4e5b` relative to 572, and the subsequent records at `31b385e37`. The test build used the phase 573 tree.

## Findings and dispositions

### 1. Medium · the red recovery test assumes a membership change that never committed

The existing case deletes a decision, observes a failed recovery read, restores the row, calls admission without checking its result, then expects the old recovery request to see a different membership head. The publisher stays quarantined in that service process. Its restored bytes alone cannot clear quarantine. [Test](../../../../test/account-recovery/read.test.mjs#L148) · [Admission’s ledger check](../../../../account-service/successor.ts#L98) · [Recovery checks the head before it reads the ledger](../../../../account-service/lostDeviceRecovery.ts#L578)

I compared fresh fixtures using the same upload, recovery preparation and admission input construction.

| Condition | Admission result | Rows in `workspace_successors` after admission | Old recovery read |
| --- | --- | ---: | --- |
| Delete the decision, read, then restore the decision | `unavailable` | 0 | `unavailable` |
| Leave the decision intact | `device-admission-successor` | 1 | `state-changed` |

Split the case. In the first case assert that admission is refused and that recovery stays unavailable. In the second assert that admission succeeded before testing the obsolete recovery request. This preserves both intended behaviors. Claude’s earlier check traced the failing assertion back to the released predecessor. The paired experiment above establishes why it fails on this branch.

### 2. Medium · the production deadline changes the interpretation of the 35,000-row measurement

The packaged client signs an expiry **30 seconds** from its clock. The 60-second constant bounds how far into the future a verifier may accept an expiry, with clock tolerance. The service checks the actual signed expiry again immediately before commit. The route separately schedules a connection timeout at 10 seconds. With aligned clocks, a request completing at 17 seconds may have lost its reply and still commit. One completing at 65 seconds must roll back. I checked the production lifetime function at 17,000, 29,999, 30,000 and 65,415 ms. It accepted the first two and rejected the last two. [Sender](../../../../src/account/historyMaintenance.ts#L321) · [Protocol](../../../../account-protocol/historyExchange.ts#L27) · [Final transaction check](../../../../account-service/historyCheckpoint.ts#L857) · [HTTP timer](../../../../account-service/scoped-http.ts#L245)

The retained 65.4-second prune used real elapsed time for its measurement and a fixed service clock for authorization. Its first-attempt commit shows that suffix verification converged under the tested traffic. It does not establish that the same prune can finish with a packaged client. Update SVC-MUTATION-TIME and the phase 572 note. Increasing the HTTP timeout alone cannot solve this case. Keep timely completion through the real route open for large histories before relying on automatic maintenance there. The affected account’s actual service row count is still unknown. [Measurement harness](./append-size-scaled.node.mjs.txt#L72) · [Measurement and review](./README.md#L211) · [Backlog](../../../product-backlog.md#L439)

### 3. Low · a census continuation shares mutable proof bytes with its caller

A completed census returns accepted and refused proofs as `Uint8Array` values. The private continuation retains the same maps. Continuing copies the maps shallowly. A caller can mutate a returned byte array through the declared read-only map interface. In a disposable two-row fixture I zeroed the first proof returned to the caller, then continued with the second signed row. The continuation and a fresh full census agreed on count and final commitment, but returned different bytes for the first proof. The database row was intact. [Result and private continuation](../../../../account-service/delivery.ts#L1036) · [Copying maps on continuation](../../../../account-service/delivery.ts#L899)

I found no current checkpoint caller that writes these bytes. Keep the continuation’s evidence private if another caller will consume it. A reader that gives the caller a detached copy of the requested proof would retain isolation without copying the entire history per append. Add the two-row regression when changing that interface.

### 4. Low · the packaged empty-read check can pass before the owner accepts that reply

The browser test records an empty page in the route handler before forwarding it to the application. It then checks for any successful receive time and the absence of an integrity notice. Both can already be true from the preceding successful read. The nonempty recovery check is stronger because it waits for the owner’s accepted position to advance after all submit replies were dropped. The unit test also directly verifies an empty reply. [Packaged helper](../../../../test/packaged-account/recovered-receive.ts#L23) · [Unit control](../../../../test/recoveredSelfRead.test.ts#L91)

When strengthening the packaged helper, observe an owner completion attributable to that final empty read. Delaying the reply should keep the assertion pending. This finding concerns the strength of the test. I observed no failure to process an empty page in the product runs.

## Why retain both repairs

**572.** Publish, admit, discard and prune recheck the original ledger and the publishers examined by the operation for quarantine inside the final SQLite write transaction, before changing rows. The final permitted append proof gets a comparison. When continuation is unavailable the service requires an exact capture match. The accepted append must still end at the stored witness. I found no asynchronous gap between that successful comparison, the quarantine check and commit in the product path. [Commit loop](../../../../account-service/historyCheckpoint.ts#L762) · [Witness check](../../../../account-service/delivery.ts#L1024)

**573.** The epoch-two exception requires a live read of the recovered device’s own stream and the exact checkpoint digest from the verified recovery transition at that epoch. The owner reconciles an accepted self-read through its upload decision path. The ordinary inbound writer and stored reader keep their existing rules. The packaged upgrade/rollback checks preserved the reduced baseline commitment and visible writing for both never-paired and previously paired accounts. Keep the stored `content-checkpoint` identity. [Verified recovery evidence](../../../../account-protocol/admissionHistory.ts#L309) · [Eligibility](../../../../src/crdt/accountInbound.ts#L176) · [Owner](../../../../src/crdt/accountReceive.ts#L2270)

## Checks and limits

- Reran both proved-append Node files, including the local HTTP journey. **71/71 passed.**
- Reran seven Vitest files. **51/51 passed.** The files were `recoveredSelfRead`, `accountInboundControls`, `accountSelfReceive`, `inboundMembershipPage`, `inboundReplacementPage`, `inboundStoredReceipt` and `inboundReceiptFloor`.
- Built the packaged candidate from `aa2ff4e5b`. **4/4 browser cases passed** across `recovery.spec.ts` and `recovered-baseline-rollback.spec.ts`. I reused the retained predecessor and seed bundles with disposable browser profiles.
- The earlier automatic-reduction issue on a freshly recovered device remains open. The rollback fixture temporarily sets aside and restores the completed ceremony record to create a genuine reduced store. Its two passes establish reader compatibility once that store exists. [Fixture boundary](../../../../test/packaged-account/recovered-baseline-rollback.spec.ts#L123)
- The 35,000-row timing is the phase 572 packet’s retained measurement. This review did not repeat a performance campaign or exercise a phone or a live account.
