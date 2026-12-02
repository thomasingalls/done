# Request to Codex: the design of the recovered-device receiving fix, and the security review of phase 572

Written by the coordinating session on 2026-11-28, for Codex, at the operator's request. Two separate things are asked. Part A is a design question about a fix that is **not built**. Part B is the security review of a commit that **is built**, which the operator said they would bring to you.

Worktree: `/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1`, branch `claude/history-size-and-sending`, at `f6142f6b1` (phase 572). Nothing on this branch is pushed or deployed. No agent is editing the tree while you read. Please do not edit tracked files. Use only generated test accounts in throwaway profiles, open no real browser profile or real account, and run nothing against production.

Where to answer: beside this file if you can write there (`design-review-codex.md` for part A, and `../572-service-history-review-fixes/security-review-codex.md` for part B), or give the operator the text. For each claim, say whether you ran it or read it.

---

## Part A. A browser that recovers a never-paired account shows "Receiving: blocked"

### The defect

Backlog entry HIST-RECOVERED-EPOCH2-RECEIVE in `docs/product-backlog.md`. It is in the released app. You reported on it in `../571-exact-history-snapshots/investigation-571j-codex.md`; the first investigation is `investigation-571j-never-paired-recovery.md` beside that.

- `joinedContext` (`src/crdt/joinedAccount.ts` 594 to 684) verifies a recovery marker's reading (`marker.v === 3`, `verifyRecoveryReading`, 630 to 649) and then labels the live inbound baseline `content-checkpoint` (652), as it does for every joined device.
- `captureContext` (`src/crdt/accountInbound.ts` 158 to 173) refuses `content-checkpoint` below membership epoch 3, and `recovery-checkpoint` below epoch 2.
- Recovering a never-paired account goes from epoch 1 to epoch 2 (`account-protocol/recoveryTransition.ts` 228), so the recovered device's receive context is refused.

### What was tried, and why it stopped

The coordinating session's plan, from your pointer, was to label a recovery marker's live baseline `recovery-checkpoint`. It briefed a builder to do that and to stop without building if the label reached anything stored, hashed, signed or sent. The builder stopped. Its report is `investigation-573-stop-report.md` in this folder, and its probe is in `probe/`.

**The finding.** The kind is inside a digest that every device stores and checks:

- `baselineScope` (`src/crdt/localBaselineAuthority.ts` 63 to 80) digests `b.baseline`, the whole `{kind, id}`, with the baseline heads, the service, the workspace, the reader, the publisher and the installation.
- That digest is written as the local baseline's `authority` (`src/crdt/localBaselineReplay.ts` 591), under the baseline's HMAC.
- On every read it is compared, and a difference is `refuse('scope')` (`localBaselineReplay.ts` 744 to 752).
- The live context is what flows there: `inbound: b.base` at open (`joinedAccount.ts`, about 1151) and `inbound: base` in the live receive owner (`src/crdt/accountReceive.ts` 513 to 535, 635).

So a recovered device that has already built a local baseline under `content-checkpoint` would have it refused once its label became `recovery-checkpoint`. By the builder's reading (not run), that refusal reaches the open path (`src/crdt/contentStore.ts` 454 to 592, `src/crdt/localBaselineShadow.ts` 150 to 210), and a reduced device has deleted the rows before its cut, so its writing would not load.

**Evidence, and its limits.**

- *Ran, by the builder:* `probe/kind-scope.probe.test.ts.txt`, on the repository's `memberFixture` with real crypto. A local baseline prepared under `content-checkpoint` replays under the same label and is refused, `Local baseline refused: scope`, when only the kind is changed. The fixture's installation is `'original'`, not `'joined'`; the digest takes the kind either way. Log: `probe/kind-scope.log`.
- *Read, by the coordinating session:* `baselineScope`, the write at 591 and the comparison at 744 to 752. It ran nothing.
- *Not run by anyone:* a whole-device open after a relabel.
- *Who could be affected:* any device with a recovery marker that has built a local baseline. The released build has local reduction on (`VITE_ACCOUNT_RETENTION_AUTO` is 1 in `../../2026-11-27-release-repair-publication/candidate-build.json`), and a device builds its baseline by itself at 1,024 records. That includes devices recovered from paired accounts (epoch 4 or later), which receive normally today. Whether any device in the field is such a device is not known; nobody has looked at a real account.

**Where else the kind goes,** by the builder's reading:

- `preparationContext` (`src/crdt/retentionPreparationBinding.ts` 36 to 54) puts `b.baseline` in an HMAC stored with resumable preparation data; a mismatch only marks it stale (`src/crdt/retentionPreparationStorage.ts` 276 to 279).
- An in-memory pin (`src/crdt/localBaselineReuse.ts` 54), never stored.
- Not the wire, not inbound receipts (they hold `baseline.id` only: `accountInbound.ts` 496, 675, 715), not history install or the catalog request.
- `captureContext` is the only place that reads the kind to decide anything.

**Why the two epoch rules exist,** by the builder's reading of the history:

- `content-checkpoint`: added in `684f4f067` as `a.tip !== 3`, when a content checkpoint came only from adding a device (genesis 1, admission 2, certification 3); `50ddd68fc` made it `a.tip < 3` so later epochs pass.
- `recovery-checkpoint`: added in `730ecc0f7`; recovery creates `epoch + 1`, so 2 is the earliest.
- Both need an admission history, which `captureContext` checks the reader and publisher against (174 to 186).

**Other places that build a context from a recovery marker or reading:**

- `src/crdt/accountRotation.ts` 223 to 236: fixed `content-checkpoint`, but under the rotated epoch (3 when rotating from 2), so it passes today.
- `src/crdt/replacementSource.ts` 103 to 155: labels a recovery reading `content-checkpoint` when building a replacement checkpoint. Found, not traced.
- `src/crdt/historySource.ts` 182 to 215: already `recovery-checkpoint`, with id `recovery.head`, for history replay. The live path's id for the same recovery is `recoveryCheckpointDigest` (`joinedAccount.ts` 130 to 135), and its heads are `intent.heads` where replay uses `epoch.heads`.

### The options as the coordinating session sees them

1. **Leave the label; change only the receive check.** A baseline that came from a verified recovery is accepted from epoch 2, whatever it is labelled. Nothing stored, hashed or sent changes. It adds an exception to the `content-checkpoint` rule, and the label stays inaccurate for recovered devices.
2. **Relabel, and make the stored digest treat the two labels alike** for a recovered device. The receive rules are untouched and the live label becomes accurate. It changes the code that guards stored local history.
3. **Leave the defect for now.** Nothing is lost, sending works, and by 571j's run F it clears once a device is added and the app is reopened.
4. Relabel and let affected devices fail to open, or relax the rule for every joined device (571j's probe). Neither is proposed.

The coordinating session leans to option 1, for one reason: its worst failure is that receiving stays blocked, while option 2's worst failure is a device whose writing does not load. That is a judgement from reading. Nothing of option 1 is designed in detail, built or tested, and the operator has not chosen. Please argue against it if it is wrong.

### Questions

1. **Is the finding right and complete?** Is there any other place where the baseline's kind is stored, hashed, signed or sent? For option 1: is there any place where a whole inbound context is serialized or hashed, so that a new field on it would change something stored?
2. **Which design, or another?** If option 1: what is the exact rule, and where should the fact "this baseline is a verified recovery" come from: the marker, carried on the context by `joinedContext`, or something `captureContext` can establish for itself from the admission history it is already given? What does the `content-checkpoint` rule at epoch 3 protect against in practice, given that the context is built by the device's own code from a marker it verified, and does the exception weaken that?
3. **Which device states could either design strand?** In particular: a device recovered from a paired account with a stored baseline; a never-paired recovery that is still blocked and may have reduced while blocked (ledger verification may not call `captureContext` when no inbound receipts are stored, `src/crdt/inboundLedger.ts` 930; not established); one that added a device afterwards and reopened; one that rotates or recovers again from epoch 2.
4. **Should rotation and the replacement source follow the same rule,** or stay as they are?
5. **The two ids and the two sets of heads for one recovery baseline:** harmless, as the builder reads it, or a defect waiting?
6. **What must the tests trip?** The operator's standard is that a test is designed to trip the condition it guards and has a wrong variant it catches. Name the conditions you would require before this ships.

---

## Part B. Security review of phase 572, the fixes from your review of phase 570

The operator, 2026-11-28: "i'll have codex look at this and the recovered device work together". The recovered-device work is not built, so only phase 572 is ready. Until you have looked, phase 570's service change and these fixes stay undeployed.

- **Commit:** `f6142f6b1`, on top of `8e17c2dbe`. `git show f6142f6b1 -- account-service/` is the whole product change: `historyCheckpoint.ts`, `delivery.ts`, `publisherTips.ts`.
- **Record:** `../572-service-history-review-fixes/README.md`. Its "At review" section is the coordinating session's review; its "For the security review" section is the builder's.
- **Your review that it answers:** `../570-service-history-proved-append/security-review-codex.md`.

What it does, against your three points and one of the coordinating session's:

1. **P1, quarantine at commit.** After the round holds and before the seal, the grant and any write, the mutation calls `checkQuarantine` for `before.original` and every value of `publisherSnapshots` (`historyCheckpoint.ts` 786 to 793; `publisherTips.ts` 69 to 71, 448 to 452). It is the owner's own `check`, so a full quarantine set refuses `ledger-integrity` and a closed owner refuses `unavailable`. The ordering with no upload at all is now refused too, which the code before phase 570 committed.
2. **P2, the last proof.** `APPEND_PROOFS = 8`: eight proofs at most, then one more look and comparison that can commit; nine write transactions an attempt, four attempts (`historyCheckpoint.ts` 97 to 100, 775 to 785).
3. **P3, the continuation's input.** `CompleteLedgerCensus` (`delivery.ts` 811 to 1077): a class with a private field, exported as a type only, made only when no verified tip stood in, bound to the account, the stream and the authority object by identity. Anything else throws `CensusContinuationError`, which never quarantines.
4. **The fallback.** With no append view, the exact comparison (`historyCheckpoint.ts` 769 to 773). The builder argues no capture can reach it.

What was shown, and by whom:

- The builder's 13 variants: 12 caught; removing the fallback is caught by nothing, as expected for an unreachable branch.
- The coordinating session's 7 further variants: 3 were caught by nothing as delivered (after the last proof the round committing without the complete comparison; a continuation onto a capture that starts from a verified tip; the commit check ignoring a closed owner or a full quarantine set). Four cases were added and all 7 are caught.
- Run on the final tree: 206 account-history node cases, the size case at 2,207 covered uploads, the five packaged browser files (12 of 12). The full unit suite was not run.

What the review is asked to establish:

1. **Coverage and placement of the commit check.** Are `before.original` and `publisherSnapshots` every ledger a mutation decides on or writes? Does `ledgerKey` match the key each failure path quarantines under, including the original device's ledger and an empty one? Is there truly no await from `BEGIN IMMEDIATE` to `COMMIT`? No test can interleave inside that span; it is argued from the code being synchronous.
2. **`CompleteLedgerCensus`.** Is one made only when no verified tip stood in? Can one be forged or built any other way? Is binding to the authority object by identity enough? Can `CensusContinuationError` only be raised before any row is read?
3. **The budget.** Is the comparison after the eighth proof the same look and comparison as every other round? (A test now fails if it is not.) Can the bound still block at size?
4. **The tightening.** Is refusing the no-upload ordering, and refusing on a full quarantine set or a closed owner, what you intended?
5. **Whether phase 570 with these fixes may be deployed.** Two things bear on that which the fixes do not address. Reads can still be starved by steady uploads, as you noted. And the builder's run at 35,000 service rows (`../572-service-history-review-fixes/size-35k.log.gz`) showed a proving round of 0.39 to 0.60 s, mostly synchronous; a commit held 0.87 s; and each publish and admit taking about 17 s with nothing else running, against a route that drops a reply at 10 s (`account-service/scoped-http.ts` 245 to 248). By reading, that time is older than phases 570 to 572: these four actions verify every ledger from its first row. It is filed as SVC-MUTATION-TIME. **35,000 is not known to be any real account's size on the service;** the coordinating session took it from a device's saved record count and was wrong to call it the account's size.
