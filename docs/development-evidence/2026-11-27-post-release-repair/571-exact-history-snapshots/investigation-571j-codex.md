> Filed by the coordinating session at the review of phase 571. The operator gave Codex the same investigation prompt on 2026-11-28 and pasted its answer; it is unchanged below the line. Codex ran no browser (its sandbox refused the process check, and it stopped there, as the prompt required): where it writes "[ran]" it means it read the logs the first investigation recorded. It reaches the same conclusions, and adds one pointer for the receiving defect: the verifier already accepts a `recovery-checkpoint` baseline at epoch 2, and the history replay uses that kind. Its links point into session scratch and into this checkout.

---

# Investigation 571j

**[inferred] For the operator.** The test went ahead before either edit reached the service. Both exact snapshots correctly stopped at position 3. When the test waited for the two actual uploads, recovery showed both edits. Keep the exact rule. Make the test prove acceptance before Create and rerun it before shipping.

**[code]** The release has a separate receive bug. A browser that recovers directly from a never-paired account can restore its writing and then show **Receiving: blocked**. The same receive check is present in the released client. The operator’s two already-paired accounts are outside the membership state that triggers this refusal. [Receive verifier](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/src/crdt/accountInbound.ts:158)

**[ran] Evidence boundary.** The sandbox refused the required `ps` check. I stopped that line of work and launched no browser runs. I extracted the SQLite, worker and UI observations below from browser logs in the designated scratch directory. `[ran]` on those observations means I read the recorded evidence, with each browser run attributed to its log.

## 1. Timeline at the tip

**[ran]** In the recorded failing run, the original device’s `delivery_decisions` contained only accepted rows. Its ordinals matched its positions, all at epoch 1. The worker’s sealed payloads identify the text independently of the HTTP responses. [Failing tip trace](/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/571j/tip1.log:42)

| Step | Service and snapshot state | What the device showed |
|---|---|---|
| [ran] Account created, then “Uploaded without pairing” typed | Position 1 was already accepted and carried the device label. The first OK after typing brought the accepted head to 2. Position 2 carried the owner identity. | “Uploaded without pairing” was visible. |
| [ran] Offline, then “Offline writing before pairing” typed | The accepted head stayed at 2. While the original browser reopened offline, its worker sealed position 3 with the day and list structure. | Both edits were visible after reopening. |
| [ran] Back online, second OK | Position 3 was accepted. Its payload carried neither edit. | Both edits remained visible. |
| [ran] Submit route blocked, third edit typed | At T+5.00 the worker sealed position 4 with **all three edits**. SQLite still held only positions 1–3. | All three edits were visible. |
| [ran] Create 1 and Create 2, T+6.57 and T+7.38 | Both admitted snapshots cut at position 3, named zero handoff sources and stored 2,020 characters each. Their state vectors had two writers, with 4 and 6 changes. | The original device still showed all three edits. |
| [ran] Prune, T+7.58 | Positions 1–3 kept their decision rows and had their payloads replaced with prune stubs. Position 4 still had no decision. | The original device still showed all three edits. |
| [ran] Recover, T+9.51 | Recovery opened snapshot 2 at position 3. The original stream still had no row for position 4. | The new browser showed none of the three edits. It later accepted its own new edit at epoch 2, position 2, and made snapshot 3 at original-device position 3 and recovered-device position 2. |

**[inferred]** Both named edits were *never accepted in the failing run*. The test blocked the same upload that contained the supposedly uploaded edits and the intentionally unsent edit. Its two response predicates match any OK from the submit endpoint. [Packaged test](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/test/packaged-account/recovery.spec.ts:336)

## 2. Why the exact snapshots lack the edits

**[ran]** The acceptance-gated tip control matched “Uploaded without pairing” to accepted ordinal and position 4, then “Offline writing before pairing” to accepted ordinal and position 5. Both were accepted before the first cut. The replay from promotion genesis contained both texts, both snapshots cut at 5, and recovery showed both. The deliberately blocked third edit at position 6 stayed absent. The case passed through enrollment of the next device. [Acceptance-gated tip trace](/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/571j/A-tip-accepted.log:57)

**[code]** Create takes the service-provided heads and replays through those positions. The phase 571 producer copies that replay into the snapshot. The recorded failure is fully accounted for by the cut at 3, and the control shows that cold replay reproduces the accepted writing for this account shape. [Cut selection](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/src/account/historyMaintenance.ts:631), [Replay and Create](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/src/crdt/historyCommand.ts:347)

## 3. Why the recovered device stops receiving

**[code]** `joinedContext` verifies a recovery reading for a recovery marker, then labels the live inbound baseline `content-checkpoint`. `captureContext` rejects that kind below membership epoch 3. Direct recovery from the original epoch-1 account produces epoch 2. The verifier already recognizes a distinct `recovery-checkpoint` kind at epoch 2, and the history replay path uses it. The live receive owner wraps the rejection as `AdmissionError` with code `receive-refused`, and the sync driver halts the receive lane with reason `integrity`. [Joined baseline](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/src/crdt/joinedAccount.ts:630), [Recovery epoch](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/account-protocol/recoveryTransition.ts:228), [History replay baseline](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/src/crdt/historySource.ts:206), [Error wrapper](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/src/crdt/accountReceive.ts:2221), [Lane halt](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/src/crdt/accountSyncDriver.ts:448)

**[ran]** The trace identifies the rejected read as the recovered credential reading **its own** stream at epoch 2, after position 1, with limit 1 and an empty reply. The same refusal appears at the base with old snapshots and with no snapshot. There was no old-device entry or finalization proof in the failing reply. The original device received normally in the acceptance-gated controls. Its epoch-1 context uses `promotion-genesis`. [Base refusal trace](/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/571j/B-base-accepted.log:107), [Original-device context](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/src/crdt/inboundLedger.ts:60)

## 4. What the released behavior is

- **[ran] No snapshot at recovery, base `0976dd619`.** With positions 4 and 5 confirmed, the recovery reader opened genesis, replayed positions 1–5, and showed both accepted edits. The blocked third edit was absent. Ordinary Receiving subsequently blocked. [Base without snapshots](/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/571j/C-base-nosnap.log:80)
- **[ran] Old-rule snapshots, same base.** The cut-5 snapshots recovered both accepted edits **and** the blocked third edit. With the original timing, the old-rule cut-3 snapshots also recovered all three. The logged first Create at cut 3 had an empty replay of the test edits and all three texts after the local merge. [Base with confirmed acceptance](/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/571j/B-base-accepted.log:88), [Base with original timing](/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/571j/O-base-original.log:74)

**[ran]** The recovery reader, joined context, inbound verifier and sync driver are byte-identical at the base and the recorded release commit `dc6003f2d`. I did not exercise that release package or a deployed service. **[inferred]** The defect in the release is the live receive halt after recovery. The no-snapshot control shows that initial recovery can restore accepted writing despite that halt.

## 5. Which earlier statement was wrong

**[inferred]** The builder’s initial statement that recovery omitted **two accepted edits** was wrong for the reproduced failure. Their rows never existed. Finding 4 of 571i was correct about recovery of accepted writing in this case. Its heading, “nothing depends on the snapshot carrying the producer’s own writing,” was too broad if read literally. The legacy merge was the only shared copy of the three unaccepted edits in the original-timing base run. Finding 4 itself already described that rescue for unsent edits. The receive defect persisted even when the legacy merge made all three edits visible. [Builder’s initial finding](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/docs/development-evidence/2026-11-27-post-release-repair/571-exact-history-snapshots/README.md:90), [Earlier finding 4](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/docs/development-evidence/2026-11-27-post-release-repair/570-service-history-proved-append/investigation-571i-exact-snapshots.md:95)

## 6. What this means for the exact rule

**[inferred]** The exact rule can stand. Phase 571 should land with a packaged test that proves the two specific uploads were accepted before Create, verifies their positions are covered by the signed cuts, and separately proves the third edit stayed unaccepted. If snapshot 3 is meant to carry the recovered device’s new edit, that upload needs the same gate. The repeated base control caught the later generic OK waking on position 1 while the new edit was still waiting to be sealed at position 2. [Repeat base control](/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/571j/E2-base-nounsent.log:110)

- **[inferred] Land exact snapshots after the corrected test passes.** This keeps the operator’s chosen contract and its cost. A new snapshot cannot rescue an edit that never uploaded if its only device is lost. The pre-existing receive halt remains a separate product defect.
- **[inferred] Repair receive before shipping the phase.** This delays the phase for an inbound-context change and compatibility checks for existing recovered browsers and later membership states. It would let the end-to-end gate require both recovered content and a healthy receive check.
- **[inferred] Keep the old merge if the operator chooses to preserve rescue of unsent edits.** This gives up exact verification of new snapshots and leaves the receive defect in place. [Operator’s recorded decision](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/docs/decisions.md:8981)

## 7. Who is affected

**[inferred]** The trigger is recovery directly from epoch 1 into epoch 2. A never-paired original device can send and receive before recovery. Its recovered replacement can show restored writing, save and send new writing, and still display **Receiving: blocked**. The refusal itself deletes no writing. An edit that never uploaded can remain on the detached old browser. If that browser is gone and no older snapshot or handoff carried the edit, the recovered account has no copy. [Detached-copy behavior](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/src/account/accountTransitionNotice.ts:8)

**[inferred]** Having one active device today is insufficient to predict the bug. An account that paired in the past has already reached epoch 3 or later, so its next recovery clears this threshold. The operator’s two accounts, with two paired devices each, should restore their accepted writing without this particular refusal if they recover. The code cannot establish the sync state or contents of either account. I touched neither. [Certified joined context](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/src/crdt/joinedAccount.ts:594)

## 8. Can an updated verifier refuse every old-producer snapshot even when nothing is unsent?

**[inferred] False as a general claim.** The repeat base control measured equality between the released merge and independent replay for both pre-recovery snapshots once the relevant edits were accepted at the cut. The updated verifier accepts equality, and the mixed-version fixture explicitly covers that case. An old proposal can still be refused if its local merge includes a change beyond the signed cut, even if that change uploads before verification. A fresh proposal at a cut covering the change is the relevant retry. A universal guarantee for every long-lived account was outside this evidence. [Equality control](/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/571j/E2-base-nounsent.log:84), [Updated verifier](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/src/crdt/historyCheckpoint.ts:188), [Mixed-version fixture](/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/test/account-history/exact-snapshots.test.mjs:88)

## Runs, overlap and checkout

**[ran]** The diagnostic logs recorded these durations. The base runs used the ten phase 571 product files from `0976dd619` with diagnostics and the instrumented test.

| Recorded browser run | Browser / total | Result |
|---|---:|---|
| [ran] Tip, original timing | 34.0 / 39.2 s | Expected writing absent |
| [ran] Tip, confirmed acceptance | 19.9 / 25.5 s | Passed |
| [ran] Base, confirmed acceptance and old snapshots | 30.3 / 36.2 s | Only the assertions excluding the third edit failed |
| [ran] Base, confirmed acceptance and no snapshot at recovery | 16.8 / 22.3 s | Passed |
| [ran] Base, no unsent edit before the original device’s Creates | 18.2 / 23.6 s | Passed |
| [ran] Base, original timing | 29.2 / 34.5 s | Old merge restored all three edits |
| [ran] Base, repeat with equality diagnostics | 18.2 / 23.5 s | Passed |

**[ran]** The logs report no overlapping test processes and record SHA-256 verification after restoration. Some logs were still being written while I reviewed the evidence. I could not independently verify their process-overlap checks after the sandbox denied `ps`. I ran no browser or build and edited no checkout files. The final `git status --short` matched the supplied `571c/tip-status.txt` **byte for byte**.
