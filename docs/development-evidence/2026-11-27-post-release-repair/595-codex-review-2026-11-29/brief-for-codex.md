# Brief for Codex: where the post-release repair work stands, and what needs review

2026-11-29. Written by the coordinating session (Claude) at the operator's request, to bring you up to date. The operator's words to me: "i'm going to pass some work on to codex - review for now, maybe implementation."

Facts here were checked at the head named in section 1. Each phase has a record under `docs/development-evidence/2026-11-27-post-release-repair/`, and each record ends with an "At review" section by me: what I read, my own wrong variants, what I did not establish. I point at the records and do not repeat them.

## 1. Where the code is

- Working copy: `/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1`, branch `claude/history-size-and-sending`, `HEAD` `d2d4d73ee` (phase 592). It is 24 commits past `60413e4c8` (PR 66): phases 566 to 592.
- Two reviewed changes are not committed. They are in that working copy, and as patch files that apply in this order on `HEAD`'s tree (`git apply`; the folder is git-ignored, so use the full paths):
  - `/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/patches/0008-phase-591-snapshot-install-prepared.patch`. Phase 591. **It waits for the operator's approval.** Resulting tree `28f87c2ce365797cf7a22887263a8258773b3e55`.
  - `/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1/patches/0009-phase-593-install-readback-design.patch`. Phase 593: a design and its evidence, nothing built. Resulting tree `f195fe767610f7451244e4bebfee85883d7c5028`.
- Nothing on this branch past PR 66 is released or deployed. The operator has cleared the service-side phases you reviewed (570, 572) to deploy ("hold can be lifted"); it has not been reported done.
- `VITE_ACCOUNT_HISTORY_AUTO` is off everywhere except lab builds.

## 2. What the work is for, and the operator's conditions

The aim since the 2026-11-27 release is automatic service history: snapshot Create, Verify by a second device, and Prune, without a person having to run them. The conditions, in the operator's words:

- 2026-11-27: "it's important to me that we don't create an unskippable pause on user input if we're running maintenance tasks automatically".
- 2026-11-29: "I really don't want to interrupt typing *and* I don't want to give up security, integrity, correctness." Both halves, not a trade.
- On switching it on: "i'd like to see it working after the whole set of planned work is done, but probably yes".
- Second-device admission stays: "keep so long as it's doing meaningful security work".
- No service-side switch: "no i don't want to be able to fiddle with the server without a deploy". No request logging on the service.
- Limits come from measurement; they may slow work, never block it. Tests are "designed to trip the condition we're looking to guard against, and to use histories of large enough size if that's a factor".

Where it stands. The command runs beside sync (575), its requests are paced (578), it shows progress (579), the scheduler starts under steady typing (580), triggers on uploads (584), discards its own unsendable snapshot (590) and no longer restarts on empty hints (592). The first lab gate (583) failed on one thing: installing an admitted snapshot held typing for up to 5.8 s. Phase 588 found the cause, phase 591 is the fix, and the gate is running again now (phase 594). Its result is not in.

## 3. What you have already reviewed

For orientation only: the 569 plan review, the 570 security review, the 571j investigation, the 573 design review, the 572 and 573 correctness review (filed in phase 576), and the first round of 578. Round 2 of 578 acted on your four findings (the check at dispatch, the last-place floor, the progress check before the expiry, prune on stop).

## 4. What needs review, in the order I would take it

### A. Phase 591: a snapshot install through the prepared handoff (patch 0008)

First, because the operator's decision on the patch waits on it.

- **Where.** About thirty lines in `src/crdt/accountReceive.ts`: `installHistory` gains `prepared`, and `receiveHistory` chooses `prepare` or `enqueue`. The queues are in `src/crdt/workerWorkspaceQueues.ts`; the final check is `preparedPromotion` in `accountReceive.ts`. Amended in place: the scope line of `docs/account-prepared-remote-handoff-design.md`, and the 2026-10-09 paragraph of `docs/account-history-management.md`.
- **Record.** `591-snapshot-install-prepared/README.md`. Its "Why it is safe" makes seven claims with file and line. Phase 588's record has what the install does step by step.
- **The claim.** An install that does not make a reduction due is checked, committed and read back in its one storage task while the page keeps taking input, then applied to the page in the receipt's final step after the receipt's fresh context check. No check is removed. An install that would make a reduction due returns before any write and is redone fenced.
- **What I would attack.**
  1. Whether the page fence gave a non-fold install anything the storage queue does not. The record says only the same-key journal rebind. `verifySyncState` and the `beforeCommit` recheck now run with the page's journal not flushed.
  2. `foldDue` is decided before the fold return. Can writing that is only in the page's journal change whether it is set? By my reading it follows from the cuts and the retired frontier alone (`inboundLedger.ts`, `applyHistoryReceiveCuts`).
  3. The final step's context check was written for receipts: the same `base`, payload and custody record, and the retention stamp. Is that enough for an install when a membership adoption, a rotation, a local reduction commit or a second install lands between the readback and the final apply? The browser case simulates an adoption by replacing the context object; a real one is not driven.
  4. Typing journalled during the install is flushed by a later storage task, and the snapshot's update is applied to the current document and Undo state. Is there a later check that assumes the page already held the snapshot when that writing was made?
  5. A crash at each point. The page and the Worker going away are tested; a killed process is not.
- **Checked by me, by reading:** every return of `installHistory` stages exactly once; a refusal before the commit ends the session on either handoff through the same `track`, so no new way to close a session.
- **Known weak.** One wrong variant is not caught (the verified retired-cut evidence dropped on the prepared attempt); the fold path is forced by a test seam on an unreduced device; there is no single case of a card typed during the install on a device that lacks content (the lab covers it in aggregate, and `history.spec.ts` "a returning editor…" covers the lacking device); one card at 189 ms against a bound of 156 ms just before the installs of one lab run; a larger snapshot not measured cleanly.

If you find a way to lose writing, apply it twice or leave a device in a wrong state here, the operator should hear it before anything else in this brief: it decides whether patch 0008 is committed.

### B. The history command's path: phases 575, 578 as it now stands, and 579's observer

- **575, `8a1bbe03b`.** `src/crdt/historyBesideSync.ts`, `historyOwner.ts`, `historyCommand.ts`, `historyReceiveFence.ts`, `accountReceive.ts`, `src/account/scopedTransport.ts`. The command runs outside the storage queue and enters it only for short steps; one history command or baseline change at a time per owner; a lifetime that every authority change and local reduction retires. At my review six of twelve wrong variants passed the delivered tests, the largest group being three ways to lose the owner's turn; four cases were added. The live owner's wiring is pinned by source text, not by behaviour. Filed: HIST-TURN-HELD (a save waiting for a staged handoff holds the turn with no limit of its own), HIST-SAVE-INTERRUPTS-REDUCTION.
- **578, `06e26af1d`.** `src/account/requestPacing.ts`, `historyPacing.ts`, `scopedTransport.ts`, `historyMaintenance.ts`, `privateDeliveryHttp.ts`, `src/crdt/historySource.ts`. You saw round 1. What I would look at in the final state: that a signed request is never left waiting and is signed afresh after a capacity refusal; that the two floors (one second, and ten seconds for the last place, which the operator approved) can neither starve sync nor be starved for good; that `readHistorySource`'s replay verifies what it did.
- **579, `25e0a067b`.** The observer on the command (`src/crdt/historyCommandProgress.ts`, `HistoryCommandSteps.observe`); its facts reach the page through the session snapshot. Claimed display only. Question: can an observer change pacing or an outcome, and does anything but counts and step names cross to the page?

### C. Phase 582, `f6191dbde`: local reduction on a recovered device

`src/crdt/retentionAttempts.ts` (`completedRecovery`). A retained lost-device-recovery record now counts as settled, so reduction may remove old local history, when the joined installation is active, the record verifies under the account's pin with the ceremony's own `verifyLostRecoveryProgress`, its content key is sealed, and its outcome authority equals the installed authority exactly. **The operator has not ruled on this rule and is waiting for your view.** Weak: the unit file uses a stand-in for the ceremony's verifier, and the real one ran only in two browser cases that need a special build. Not run on a reduced recovered device: enrolling another device, a rotation, a second recovery.

### D. Phase 586, `af29e5d97`: typing ends a reduction commit attempt

`src/crdt/reductionInputCut.ts`, wired in `accountReceive.ts`, `contentStore.ts` and `localRetentionStorage.ts`. Input before the commit's era switch ends the attempt with nothing written; a commit cut past its reserve leaves the session open (`reductionFailureCloses`), where a failure there used to close it. Attack: what is left after a cut at each check point (`cut?.check()`, and `cut?.last()` before the replace exchange), and whether a failure that should close the session can now be taken for a cut. Three of my four wrong variants passed the delivered tests, all in the owner's wiring; two cases were added.

### E. The scheduler, flag off: phases 580, 584, 590, 592

`src/account/automaticHistoryMaintenance.ts`. Lower priority: every command reads and checks the catalog itself, so the scheduler decides only what to try and when. The questions worth an independent look: can any sequence repeat a Discard or a Prune, or loop; and does 590 ever discard a snapshot that is not this device's own (it relies on the owner's word `saved` and never reads `canDiscard`). Phase 590 amends phase 126's "never automatically discard"; phase 592 amends phases 126 and 580 (a hint alone no longer ends a paused sequence). At my review of 592 I found one stall, fixed in the phase, and one variant that ran a Prune again without end, now tested.

### F. Two designs, neither built

- **`docs/account-local-retention-switch-design.md` (phase 587). The operator asked me to call this one out to you.** It changes how a local reduction commits, so that the time typing is locked out stops growing with history. It changes the stored format (a new `history` value under counter v5, a retirement record, deletion deferred to outside the input fence) and amends nine recorded contracts and decisions. It opens with a section for the reviewer. Measured since (phase 589): on a desktop an ordinary reduction commit holds typing for 88 to 153 ms, so the change is needed only for a first reduction (about half a second at 14,400 rows) and after a long gap; no phone was measured. The questions: is the removal contract sound, and is it worth its cost.
- **`docs/account-install-readback-design.md` (phase 593, patch 0009).** The readback after an install would extend the ledger continuation over the two new rows and fall back to `checkFull` on any refusal, with the same verdicts and errors as `checkFull`. Section 4.2 is the argument; I followed it and did not re-derive it line by line. Evidence: a generated comparison of 438 cases and 11 on reduced devices, and 13 wrong variants caught, two of them only after I asked for the missing kinds of case. Weak: the unreduced comparison uses a replica of `validate`; reduced devices at small size; no joined device in the fixture; three fault forms the fixture could not build.

### G. Two behaviours that exist today, found in phase 593

- **COVERAGE-SAME-IDENTITY.** A saved update counts as covering a received one when applying the received one changes nothing (`sameDocState`), and Yjs skips an item whose identifier it holds. So a saved update with other text under the same identifiers passes `checkFull` (`inboundLedger.ts`, the coverage check; probe in the 593 record). Rows are sealed with authenticated encryption. Whether the ledger should also compare bytes is the operator's decision; your view is wanted. It is the same property as the question about identifiers at admission raised on 2026-10-31, which I have not re-checked at this head.
- **LEDGER-CONTINUATION-DELIVERY-CONFLICT.** After the service refuses a position it had accepted, the continuation refuses a peer receipt that `checkFull` accepts, and the owner closes where a cold open would succeed.

## 5. Working beside what is running

- A lab gate is running on this Mac now (phase 594), with timed browser runs. Timed runs take a lock: the directory `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/locks/browser` (`mkdir` takes it, removing it releases it, `owner` inside says who). The packaged tests use port 53221 and the lab uses 54611, 54624 and 54625. If you time anything or run browser tests, take the lock or wait for it: your runs and its runs spoil each other's numbers.
- Generated accounts in throwaway profiles only. Never a real browser profile or a real account, and nothing against production.
- `reports/` in that working copy is a separate onboarding review the operator commissioned. It is not part of this.

## 6. What helps when your review comes back

The operator hands me your file. I file it unchanged in the phase's record, check each finding against the code, and have it fixed in the same phase. That goes fastest with one section per phase and, for each finding: the file and line, the sequence that reaches it, a control where you have one (a failing case or a probe), and whether it is a defect or a choice for the operator. Where a record of mine is wrong, say so: I correct it.

Natural stopping points: after A; after B; after C and D; then F.

## 7. If the operator asks you to implement

None of this is assigned. These are the items I would name if asked, each with its backlog entry or record:

- The cheaper readback (INSTALL-READBACK-CONTINUATION), only after phase 591 is settled and the design is reviewed; the comparison becomes a permanent test first.
- The false refusal after a delivery conflict (LEDGER-CONTINUATION-DELIVERY-CONFLICT).
- Tests phase 591 lacks: a reduced device whose snapshot cut lies in retired history (for the uncaught variant and the real fold path), and a card typed during the install on a device that lacks content.
- A reduction's progress save also holds typing (REDUCE-SAVE-FENCE): a decision the operator has not been asked for yet.
- The scheduler's status view (H6) and automatic prune on the snapshot (H8), in AUTO-HIST-STAGES.
