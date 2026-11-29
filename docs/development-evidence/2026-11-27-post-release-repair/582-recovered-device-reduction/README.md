# Phase 582 — local reduction completes on a recovered device

Based on `06e26af1d` (phase 578). The builder's worktree was made from `main` (`60413e4c8`) by mistake; on the coordinating session's instruction it was switched to `06e26af1d` with `git checkout --detach` before any reading counted. Built. **A security review is owed before release.**

## Answers

**1. What happens today.** A lost-device recovery saves its progress (`kind: 'lost-device-recovery'`) in the custody record's `approval` slot through the legacy view of the slot (`src/account/ceremonyVault.ts` 201; `src/account/lostDeviceRecovery.ts` 345, 361, 366) and nothing ever clears it: no product code saves that slot empty. The reducer's check (`src/crdt/retentionAttempts.ts`, approval branch, base lines 62 to 72) knew one kind of legacy record, an additional device's own enrollment with `content.certification`. A recovery record has none, so the check answers "not settled" and the owner returns `durable-attempt` at all three call sites (`src/crdt/accountReceive.ts` 1160 to 1176, 1286 to 1300, 2099 to 2111). It does so for good: the record is persisted, so every reload reads it again, and the only later write to the slot on a joined device, a device approval, keeps it as `previous` (`src/account/approvalProgress.ts` 22 to 28, 44 to 52; `src/account/membershipVault.ts` 141). A detachment changes nothing (`account.detached` also answers `durable-attempt`). The scheduler then parks reduction and blocks the sync hold on every history (`src/crdt/automaticLocalRetention.ts` 607 to 611), and the History panel tells the person that an unfinished step "has to finish" (`src/ui/LocalHistoryMaintenance.tsx` 81), which on a recovered device is not true and never will be. Shown by test: the new unit file run on the base code fails its four completed-recovery cases (direct, paired, after the account moves on, under a later completed device approval) with `false` (`unit-on-base.txt` in the scratch folder, summarised in `evidence.json`); phase 573 saw the same end to end on `f6142f6b1`.

**2. What the retained record protects.** While the ceremony is unfinished it is the exact pending intent, the saved login and the key reservation, kept so that a retry after a lost commit reply is exact (decision 2026-10-09, "Recovery restart boundary", `docs/decisions.md` 4351 to 4357; `lostDeviceRecovery.ts` 369 to 370). After the installation exists, nothing reads it: `resumeLostDeviceRecovery` and `finishLostDeviceRecovery` stop at an installed account (`lostDeviceRecovery.ts` 343 to 344, 360), a new recovery needs a fresh slot (169 to 170), and a joined device's own ceremonies use only the slot's `membership` view. The reducer's only reader is this check. Reduction never meets an unfinished recovery: the check runs inside `withAccountProgressCustody`, which refuses any joined installation that is not `active` (`src/crdt/accountProgressCustody.ts` 44 to 45), and before installation there is no account content to reduce. A recovery reads no local history (its checkpoint comes from the service's reads, `prepareRecoveryCommit`), and its installation evidence (checkpoint, successor, binding) lives in the joined marker, which reduction keeps (`src/crdt/joinedAccount.ts` 122, 218 to 222). No rollback check reads the slot; reduction does not change the slot (`writeJoinedApproval`, `joinedAccount.ts` 481 to 492). So after installation it protects nothing that reduction could lose. The rule it trips: "a retained … enrollment, rotation or recovery attempt that depends on old evidence postpones retirement" and "outstanding durable … attempts postpone retention" (`docs/account-local-retention-evidence.md` 19, 140 to 144; decision 2026-10-13, `docs/decisions.md` 4531 to 4545). Completed attempts may stay retained without holding (`docs/account-local-retention-fences.md` 78 to 82).

**3. When it counts as settled.** When the joined installation is `active` and the retained record, verified by the ceremony's own `verifyLostRecoveryProgress` under this account's pin, has its content key sealed and an outcome authority exactly equal to the authority this device installed. Only `finishLostDeviceRecovery` installs that authority (`lostDeviceRecovery.ts` 396 to 417), and no later write changes a joined marker's `authority` (`joinedAccount.ts` 465, 496, 520, 536, 910, 1109). The device observes all of it locally, from authenticated custody.

## What changed

`src/crdt/retentionAttempts.ts`: line 6 imports the verifier; lines 66 to 67 send a `lost-device-recovery` legacy record to `completedRecovery`; lines 83 to 101 are `completedRecovery`. It returns false for an original device, for a record the verifier refuses (it catches, so the check holds instead of failing), for a missing key or outcome, and for any outcome other than the installed authority. It never writes. A later device approval is still decided first (unchanged), and the history and rotation channels are unchanged.

## Why this is safe (for the security review)

- Nothing that is unfinished becomes settled. Every saved step before installation either cannot reach the check (no active installation: refused as before) or fails one of key, outcome or equality.
- The record is counted, not cleared: if any future step needs it, it is there unchanged. The ceremony's steps, what it stores, formats and the service are untouched.
- Equality is with `marker.authority`, fixed at install, not the latest membership, so a recovered device that later enrols another device stays settled; a detached device still holds.
- A forged record would need the custody root (AES-GCM under it); this is not a trust boundary the change moves.

## Tests

`test/recoveredReductionAttempt.test.ts` (new, 9 cases). It runs the real check and the real slot views; the custody permit, the ceremony's verifier and the connection check are stand-ins (the verifier derives the outcome as the real one does). Every case also asserts the slot was not written.

| Variant (`variants.py`, scratch) | Caught by |
|---|---|
| V1 any retained recovery counted settled | holds at every saved step; refused record; original device |
| V2 settled before its key is sealed | holds at every saved step |
| V3 settled for any verified outcome, not the installed one | holds at every saved step |
| V4 compared with the latest membership proofs | stays settled after the account moves on |
| V5 cleared from the slot instead of counted | the five settled cases (slot written) |
| V6 a refused record fails the check | holds, without failing, for a refused record |
| V7 recovery decided before a later device approval | keeps a later device approval in charge |
| V8 a settled approval ends the check before rotation | an unselected rotation still holds |

Not a variant: dropping the original-device check, which the catch already covers (an original source has no installed authority).

`test/packaged-account/recovered-reduction.spec.ts` (new, 2 cases, never-paired and paired): recover through the product, write a marker, then in the send-cost driver (the ordinary composed owner, sync on) make 1,200 edits, call the reducer until it removes history, check the reduced store (version 5, a baseline), reopen through the saved recovery route, see the marker, and confirm a new edit by the recovery self-read on the reduced store. It needs `RECOVERY_REDUCTION_BUILD` (a send-cost build with the released flags) and skips without it.

## What ran

- Builds: `pnpm build` (default flags, for `recovery.spec.ts`): passed, initial JS 316.3 of 350.0 kB. The send-cost build with the released flags (`VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000 VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1 VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=0`) into the scratch folder.
- Browser, under the shared lock. **Run 1** (11:29:42 to 11:31:45): `recovery.spec.ts` 2 passed (1.2 min, 27.0 s); the new spec's two cases failed in the test itself, `AdmissionError: Pending input is full`, because it queued 100 edits per call without waiting (pending input holds 256). **Run 2** (11:33:54 to 11:34:48), the new spec only, edits in batches of 50 each saved before the next: 2 passed (20.6 s, 32.0 s). The product did not change between the runs.

| Case | Rows before | Reducer said | Rows removed | Rows after | Reopened, self-read |
|---|---|---|---|---|---|
| never-paired, epoch 2 | 2,426 | `activity-or-journal`, then `removed` | 2,611 | 0 (version 5, new baseline) | yes, no `receive:integrity` |
| paired, epoch 4 | 2,420 | `activity-or-journal`, then `removed` | 2,605 | 0 (version 5, new baseline) | yes, no `receive:integrity` |

Rows are the content, heads and outbound stores; "removed" is the reducer's own count. Neither case ever answered `durable-attempt`. The negative control in the browser is phase 573's run of the same journey on `f6142f6b1`, not repeated here (one browser run per phase).

- Unit, after the change: `recoveredReductionAttempt`, `automaticLocalRetention`, `localHistoryMaintenance`, `reductionHoldDutyCycle`, `nativeLostRecoveryController`, `recoveredSelfRead`: 6 files, 77 passed. On the base code the new file: 4 failed, 5 passed (answer 1).
- Variants: 8 of 8 caught, each against the new file only.
- `tsc -b --noEmit`: passed. `oxlint` and `oxfmt --check` on the three files: clean.
- Not run: the node suite, `test/local-baseline/*.spec.ts` (browser), `test/account-recovery/*` (Chromium, fixed port), the upgrade-and-rollback spec.

## Decided without asking

The settled event and its three conditions; holding rather than failing on a record the verifier refuses; the browser case through the send-cost driver with an environment variable, as phase 573's rollback spec does; 1,200 edits, above the automatic policy's 1,024-record minimum; a second browser run of the new spec alone, after my test's own slip in the first.

## Found and left

- Even with this change, the History panel's saved-attempt sentence (`LocalHistoryMaintenance.tsx` 81) still names only a snapshot, an approval or a removal. No product sentence changed in this phase.
- The packaged case does not run under `pnpm build` (TEST-PACKAGED-FLAGS).

## Not established

The browser case reduced through the driver's direct call, not the automatic scheduler. Not run after reduction on a recovered device: enrolling a further device, a rotation, a second recovery, or an older build reading the store (phase 573 showed `f6142f6b1` reading a reduced recovered store, not `60413e4c8`). A phone, a real account or production. The unit file's verifier is a stand-in; the real verifier on real records ran only in the browser case.

## At review

By the coordinating session, 2026-11-29. This is not a security review; one is owed before release. The operator has not ruled on this change, and it is listed for them.

**Read.** All of `retentionAttemptsSettled` with the change, `verifyLostRecoveryProgress`, `resumeLostDeviceRecovery` and `finishLostDeviceRecovery`, the custody permit (`accountProgressCustody.ts`), and the two rules the record cites. The code is as the record says:

- A later device approval is still decided first. A recovery record is looked at only as the slot's earlier record, or as its only one.
- The check reads and never writes, and it holds on anything it does not recognise: a record the verifier refuses, a missing key or outcome, an original device, or an outcome that is not exactly the installed authority.
- Nothing reads a recovery record once its installation exists. Resume and finish both return at an installed account, and a new recovery refuses a slot that is not fresh.
- The permit admits only an active joined installation, so an unfinished ceremony never reaches the check.
- If some later write did change the installed authority, the check would hold again, which pauses reduction as today. It would not pass wrongly.

**The rule it relies on.** `docs/account-local-retention-evidence.md`: "A retained proposal/admission, unresolved discard/publication, enrollment, rotation or recovery attempt that depends on old evidence postpones retirement." `docs/account-local-retention-fences.md`: "Completed membership proof chains and the exact selected completed rotation can remain retained". The builder reads a completed recovery as outside the first and like the second, and the coordinating session agrees. That is a reading of the rule, not the operator's ruling.

**Own wrong variants.** Four (Q1 to Q4), written from the code before reading the builder's script (`review-controls.py.txt`, `review-controls.json`): the outcome compared by its base only; a refused record counted as settled; a recovery recognised only while it is the slot's top record; settled before the content key is sealed. The delivered unit file caught all four.

**Merged** into the main working copy on top of phase 579, which was not in the builder's copy. The product diff applied unchanged, and the three files' hashes are the hand-back's (`review-sha.txt`). The builder's variant script is filed here as `variants.py.txt`. In the decisions entry one attribution was corrected: the operator agreed with a recommendation to put the effort into reduction completing; they did not ask for it.

**Run again,** on the merged code. The new unit file: 9 passed. The six unit files the builder ran: 77 passed. A fresh `pnpm build` and a released-flag send-cost build of the merged code (phase 579 and this phase together), then the new browser file once under the shared lock: 2 passed in 53 s, the never-paired case (19.5 s) and the paired case (32.9 s) (`review-browser.log.gz`).

**Bookkeeping at review.** The runtime census was recorded again (532 sources; `retentionAttempts.ts` has no domain label and no cryptographic call of its own). The inventory has 787 test files, 781 required; the plan 1,151 obligations, 574 unresolved (two more of each, for the two new test files). The nine checks passed on the tree as saved.

**Not run again:** `recovery.spec.ts` (the builder's run stands: 2 passed), the builder's eight variants. No node file ran for this phase. The full unit suite runs once before merge, by the operator's decision.

**For the operator.**

1. This changes when a recovered device may remove its old local history. It was built inside the existing rules as the builder and the coordinating session read them. Your ruling and a security review are owed before it is released.
2. The unit file uses a stand-in for the ceremony's verifier. The real verifier on real records ran only in the two browser cases.
3. Those browser cases need a special build and skip without it, so no routine run includes them (TEST-PACKAGED-FLAGS).
4. Not run on a reduced recovered device: enrolling another device, a rotation, a second recovery. The browser cases called the reducer directly, not through the automatic scheduler. No phone.

**Files added at review:** `review-sha.txt`, `review-controls.py.txt`, `review-controls.json`, `review-controls.log`, `review-browser.log.gz`, and the builder's `variants.py.txt`. `for-decisions.md` and `for-backlog.md` are kept as the builder wrote them; their text is merged into `docs/decisions.md` and `docs/product-backlog.md`.

## After Codex's review (2026-11-29)

Codex recommends approving the rule as written; the ruling is the operator's. One precision: "key sealed" checks the shape of the sealed key in the record (a valid reservation and a 48-byte ciphertext); it does not decrypt it afresh. The matching active installation is what shows the recovery completed. That matters if this check is ever reused to resume a ceremony. See [phase 595](../595-codex-review-2026-11-29/README.md).
