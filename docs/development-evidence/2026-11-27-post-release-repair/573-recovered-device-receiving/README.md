# Phase 573 — receiving after recovery of a never-paired account

Based on `f6142f6b1`. Its packaged reader reproduced `receive:integrity` on the recovered device's signed self-read at epoch 2. Its paired-account recovery at epoch 4 is a working control.

## Receive rule

The membership verifier retains the signed recovery checkpoint digest on the exact historical verified membership, in memory. The composed owner may use its existing `content-checkpoint` baseline for an epoch-2 self-read when the request's exact authority belongs to that history, the recovery digest equals the live baseline ID, and the certified reader is the publisher. The original signature, route, lifetime, generation, prefix and envelope checks still apply. An ordinary pending enrollment at epoch 2 lacks that proof.

An empty reply records no receipt. For a real entry, the owner checks the local envelope and records the signed delivery decision through the existing self-reconciliation path. The ordinary inbound receipt writer and reader retain their epoch floor. The marker, baseline kind, ID, heads and stored authority digest keep their previous meanings. The build's preparation-verifier identity changes, so an unfinished reduction can restart.

## Checks run

- A signed fixture accepted an empty self-read under the exact recovery head, including a lookup of epoch 2 after a subsequent admission. It refused pending enrollment, another digest, the old reader, the wrong publisher, a different head, an expired request and a bad page signature. Two deliberately incorrect variants each failed a focused test. One checked only that a recovery digest existed. The other let the ordinary receipt path use the exception.
- The packaged browser recovered a never-paired account with previously accepted and pruned writing. The service accepted a marked edit while the test dropped every submit reply. The device read that exact position on its own signed stream, advanced its accepted position, and received a subsequent empty page. The test also exercised exact snapshot creation, enrolling another device and reopening. The paired recovery journey exercised detachment, rotation and a second recovery.
- The two-reader tests used the same disposable browser storage, origin and backend across cold opens. The previous writer produced a version-5 reduced store for each recovery, from never-paired and paired accounts. The previous reader, repaired reader and previous reader again authenticated the same stored baseline pointer. Both accounts retained the old writing and the edit confirmed by self-read on the repaired build. Downgrading the direct recovery brought back the previous receive refusal. The paired control remained able to receive.
- TypeScript passed. Seven focused Vitest files passed (51 tests). The client and service recovery Node checks passed 13 of 14. In `test/account-recovery/read.test.mjs` the case that restores a deleted service row and expects `state-changed` received `unavailable`. Running that case alone on the untouched predecessor produced the same refusal at the same assertion. This phase changes no service code. Phase 572's service review is still open.

### How the reduced fixtures were made

On each freshly recovered device the preceding build's reducer returned `skipped / durable-attempt`, even with its upload confirmed. The completed recovery ceremony still occupied the approval progress slot. These runs establish compatibility with a reduced installation. They do not establish that an ordinary fresh recovery automatically reduces in this state.

The fixture verifies that the retained ceremony completed and matches the active joined authority. Under the normal slot permit it sets that test ceremony aside, runs the predecessor's own reducer and restores and reads back the ceremony through authenticated custody. The seed contains an extra test entry point. Both packages used as readers are ordinary builds. The test blocks the service worker on the recovered fixture to select each reader deterministically and checks the actual page asset across swaps.

### Repeating the package comparison

Use a disposable checkout of `f6142f6b1` and the repaired source, each with its normal build dependencies. Set the following on both builds:

```sh
export VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_RANGE_RECEIVE=1
export VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1
```

1. In the clean predecessor checkout, run `pnpm exec vite build --outDir /absolute/path/previous`. Preserve that output as the unmodified reader.
2. In the same disposable checkout, copy the repaired tree's `test/packaged-account/fixtures/recovery-reduction.ts` to the same relative path. Add `import '../../../test/packaged-account/fixtures/recovery-reduction';` to `scripts/performance/send-cost/driver.ts` for this seed build only. Run `pnpm exec vite build --config scripts/performance/send-cost/vite.config.ts --outDir /absolute/path/seed`.
3. In the repaired checkout, run `pnpm exec vite build`, then:

```sh
RECOVERY_PREVIOUS_BUILD=/absolute/path/previous RECOVERY_SEED_BUILD=/absolute/path/seed \
  pnpm exec playwright test --config playwright.packaged-account.config.ts \
  recovered-baseline-rollback.spec.ts recovery.spec.ts
```

The comparison runs against locally generated accounts with virtual passkeys. No live device or service participated.

## At review

By the coordinating session, 2026-11-28, on `aa2ff4e5b`. Codex designed and built this phase. Asked "Should I review Codex's recovered-device fix the way I review my own builders' work?", the operator answered "Yes, review it". This is the only review by anyone but its author so far, and it is not a second security review. No finding here asks for a change before the fix ships.

**Read.** The product change is 41 lines in three files.

- **The exception is as narrow as the record says.** `captureContext` refuses a `content-checkpoint` baseline below epoch 3 unless all of these hold: the caller is the self-reconciliation verifier, the epoch is 2, the reader is the publisher, and the recovery checkpoint digest kept for the verified membership at that epoch equals the baseline's id (`src/crdt/accountInbound.ts` 178 to 190). `historyAuthority` has already bound the request's epoch and head to the verified history by then (177), and `historyReader` still checks the reader afterwards.
- **Nothing else gets the exception.** The new verification mode is passed only by `verifySelfReconciliationPage`. Every branch on the mode inside `verify` tests for the stored or the physical kinds and none tests for `live`, so the new mode behaves as `live` everywhere but in the context check.
- **No inbound receipt is stored for these reads.** In the composed owner every read of the device's own stream takes the self-only path (`src/crdt/accountReceive.ts` 3924 to 3947), which returns the signed decision to the delivery owner and writes no receipt (2270 to 2283).
- **The digest is recorded in one place,** where a recovery proof is verified into a history (`account-protocol/admissionHistory.ts` 291, 312 to 313), from the parsed proof and not from the caller's object. Later histories carry the same membership objects forward (370), which is why a lookup by epoch still finds it after the account moves on, and why a cold open rebuilds it the same way.

**Own variants,** none of them Codex's two (`review-controls.py.txt`, `review-controls.json`, `review-browser.sh.txt`, and the logs beside them). Unit variants ran seven unit files (50 cases; this record does not name its seven, so they may differ): `recoveredSelfRead`, `accountSelfReceive`, `accountInboundControls`, `inboundReceiptContext`, `accountWorkerReceive`, `inboundStoredReceipt`, `accountTransportContract`.

| Variant | What | Result |
|---|---|---|
| V1 | the exception no longer requires the reader to be the publisher | caught: "keeps ordinary admission, another digest, the wrong reader, publisher and authority head ineligible" |
| V2 | the recovery is looked up at the history's current epoch, not the request's | caught: "accepts the exact historical recovery… including after a later admission" |
| V3 | the digest is kept from the caller's object, not from the parsed proof | caught: both cases |
| V4 | the first investigation's relaxation: a content checkpoint accepted from epoch 2 for anyone | caught: both cases |
| V5 | the composed owner verifies every read in the self-reconciliation mode | **not caught** by these files |
| V6 | the exception does not name epoch 2 | not caught, and changes nothing: only a recovery membership has a digest, and below epoch 3 that is epoch 2 |
| B1 | the unsafe relabel: a recovery marker's live baseline is called `recovery-checkpoint` (built, then the upgrade-and-rollback spec) | caught: both cases of the upgrade-and-rollback spec fail. When the relabelled build opens the reduced store, the workspace never appears (spec line 172). This is the whole-device result nobody had run: the relabel stops a reduced recovered device from opening, for a never-paired and for a paired-account recovery |
| B2 | the fix removed: the three product files as at `f6142f6b1` (built, then the never-paired recovery case) | caught: the case fails where it confirms the edit by the device's own signed read (`recovered-receive.ts` 50) |

**Run again on `aa2ff4e5b`.**

- The seven unit files: 50 passed.
- The four packaged browser cases, on a build with the flags this record gives, against Codex's `previous` and `seed` builds still on disk in its run folder (`/private/tmp/done-573.irm5qE/`; not rebuilt here, so that they are what the record says is taken on trust): 4 passed in 2.2 min.
- `test/account-recovery/read.test.mjs`, the failing case: it fails the same way with the service and protocol files as at `8e17c2dbe`, `36b7c39d2` and `60413e4c8` (the release merge). So it is older than the service change (TEST-RECOVERY-READ in the backlog).

Not run again: TypeScript, the other Node recovery checks, lint.

**Findings.** None is a defect in the fix.

1. **V5: nothing fails if the owner uses the self-reconciliation verifier for every read.** The product cannot reach a difference: in the composed owner every read of the device's own stream already takes the self-only path, and a read of another publisher fails the reader-is-publisher condition. A non-composed session (tests and the send-cost driver only) would accept an ordinary read of its own stream at epoch 2 and store a receipt the previous build cannot open. The record's "the ordinary inbound receipt writer and reader retain their epoch floor" is tested at the verifier, not at the owner.
2. **The upgrade-and-rollback spec skips unless two builds from outside the repository are supplied** (`test.skip(!previous, …)`). It is the only control that catches the unsafe relabel (B1), and nothing runs it by default. After a reboot clears `/private/tmp`, repeating it needs a disposable checkout of the previous commit, as this record describes.
3. **The seven unit files of "Checks run" are not named,** so that run cannot be repeated exactly.
4. **The commit left three bookkeeping records stale.** At `aa2ff4e5b`, `pnpm account:crypto-prep` (the runtime census), `pnpm validation:inventory` (the planning inventory) and `pnpm authority:check` (the construction registry) fail. Three source hashes moved; one registered source site moved a line (`src/crdt/accountReceive.ts` 975 to 976, from the added import); and two new test files (`test/recoveredSelfRead.test.ts`, `test/packaged-account/recovered-baseline-rollback.spec.ts`) were not in the inventory. The coordinating session reviewed those changes (no label, template, group or entry point changed) and recorded all three with phase 574's commit: 1,147 obligations and 570 unresolved, from 1,145 and 568.
5. **A freshly recovered device does not reduce** (`durable-attempt`; this record's own finding, filed as "Recovered-device local reduction"). Phase 574's survey makes that matter more: a device that has not reduced takes 6.1 s to open at 2,000 positions, and one that has takes 0.43 s.

**Limits.** One Mac, desktop headless Chromium, generated accounts and virtual passkeys. The previous and seed builds are Codex's. Nothing ran on a phone, on a real device or against production.

**Codex's own review, 2026-11-28** (added in phase 576). Codex reviewed this phase together with phase 572; its review is [`correctness-review-572-573.md`](../572-service-history-review-fixes/correctness-review-572-573.md) in phase 572's record. It keeps this repair. It names the seven unit files of finding 3 above (`recoveredSelfRead`, `accountInboundControls`, `accountSelfReceive`, `inboundMembershipPage`, `inboundReplacementPage`, `inboundStoredReceipt`, `inboundReceiptFloor`; 51 passed), and it finds that the packaged empty-read check can pass before the owner has accepted that reply (TEST-RECOVERED-EMPTY-READ). What was done about each of its findings is in [phase 576's record](../576-codex-review-of-572-573/README.md).
