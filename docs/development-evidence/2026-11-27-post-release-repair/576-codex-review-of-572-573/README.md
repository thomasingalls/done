# Phase 576 — Codex's review of phases 572 and 573: filed, and its findings acted on

Records and one test file. No product code changes, and nothing on the service changes.

**What the review is.** On 2026-11-28 the operator wrote of phase 572, "i'll have codex look at this and the recovered device work together", and, asked who should security-review the service fixes, answered "i've just asked codex". Codex's answer is [`correctness-review-572-573.md`](../572-service-history-review-fixes/correctness-review-572-573.md) in phase 572's record, written by Codex on 2026-11-28 and filed here unchanged. It calls itself a correctness review. It keeps both repairs and reports no defect that should block either.

**The hold on deployment is not lifted by this phase.** Phases 570 and 572 change the account service and have waited for a security review before deployment. Whether Codex's review is that review is the operator's to say. Until they do, the coordinating session treats the hold as standing and calls neither phase security-reviewed.

**Base:** phase 575, tree `881fd0d1e8346b398c1573ac90eacdd14fc9409a`. Phase 575 had no commit when this was written: at the operator's request of 2026-11-29 the phases from 575 on wait as patches for their signature (`docs/decisions.md`).

## The findings, and what was done about each

| # | Codex's finding | Checked by the coordinating session | Done |
|---|---|---|---|
| 1 | Medium. The red recovery test assumes a membership change that never committed. | Confirmed with a probe of its own (`probe.test.mjs.txt`, `probe.log`). After a decision is deleted and restored, admission answers `{ ok: false, refusal: 'unavailable' }`, no successor row is written, and the old recovery read answers `unavailable`. With the decision left alone, admission commits, one successor row is written, and the old read answers `state-changed`. | The case is split in two, as the review asks, and each asserts admission's answer. `test/account-recovery/read.test.mjs` passes 9 of 9; it had one failing case. TEST-RECOVERY-READ is resolved. |
| 2 | Medium. The packaged client signs an expiry 30 s ahead, which changes what the 35,000-row measurement means. | Confirmed by reading. `HISTORY_EXCHANGE_REQUEST_LIFETIME_MS` is 30,000 (`account-protocol/historyExchange.ts` 30) and is what the client signs (`src/account/historyMaintenance.ts` 321). The 60 s constant is how far ahead a verifier accepts an expiry. The service checks the signed expiry again just before it commits (`account-service/historyCheckpoint.ts` 858). | SVC-MUTATION-TIME is corrected and a dated correction is added to phase 572's record. **The error was the coordinating session's:** its review of phase 572 wrote that work cut off at 10 s "can still commit inside the request's 60 s lifetime". |
| 3 | Low. A census continuation shares its proof byte arrays with its caller. | Read at the lines the review cites (`account-service/delivery.ts` 899, 1036). Not run again. | Filed as SVC-CENSUS-PROOF-BYTES. No code change: the review finds no current caller that writes those bytes and asks for the fix when that interface next changes. |
| 4 | Low. The packaged empty-read check can pass before the owner has accepted that reply. | Read (`test/packaged-account/recovered-receive.ts` 23). Not run again. | Filed as TEST-RECOVERED-EMPTY-READ. |

**What finding 2 changes.** At 35,000 service rows, in phase 572's in-process measurements:

- A publish or admit took about 17 s with nothing else running. Through the real route its reply is cut at 10 s and the work can still commit, because 17 s is inside the 30 s the client signed.
- A prune took 65.4 s with a card every 50 ms. With a packaged client that prune **cannot commit at all**: the service refuses at its final check once the signed expiry has passed. The 65.4 s run committed only because its harness held the service clock still. It shows the proofs converged under that traffic; it does not show that a prune of that size finishes.
- A longer HTTP timer alone does not fix the second case.

Still not known: how many rows the service holds for the affected account. The 35,000 is that account's desktop's saved device records. The coordinating session will not read the service's count; the operator could, or could time one Create or Prune.

## The two cases

`test/account-recovery/read.test.mjs`, in place of "a competing valid membership head invalidates recovery read; corrupt accepted history cannot be hidden":

- **Corrupt accepted history cannot be hidden.** A decision is deleted: the recovery read is refused `unavailable`. The row is restored byte for byte, in the same service process: an admission is refused `unavailable`, no successor row is written, and the read is still refused `unavailable`.
- **A competing valid membership head invalidates recovery read.** Before the admission the request reads through position 1. The admission answers `device-admission-successor` and writes one successor row. The old request is then refused `state-changed`.

**Controls** (`controls.py.txt`, `controls.json`, `controls.log`): two wrong variants of the service, each run against the file and then restored.

| Variant | What | Result |
|---|---|---|
| K1 | a failed ledger is not quarantined, so restored bytes verify again (`account-service/publisherTips.ts`) | caught by the first case |
| K2 | a recovery read does not compare the membership head it was prepared against (`account-service/lostDeviceRecovery.ts` 578 to 583) | **not caught**: the old request is still refused `state-changed` |

K2 is a finding of this phase. The second case shows that an out-of-date request is refused; it does not show which check refuses it. Another check answers first or as well, and which one was not looked into (TEST-RECOVERY-HEAD-CHECK, filed).

## Not done, and not established

- Whether this review lifts the hold on deploying phases 570 and 572 (the operator's).
- The service's row count for the affected account, and a timed Create or Prune on it.
- Findings 3 and 4 were read, not run again.
- Which check refuses in K2.
- The other recovery node files were not run. The full unit suite was not run; by the operator's decision it runs once before merge.

## Files

| File | What |
|---|---|
| `README.md`, `evidence.json` | this record |
| `probe.test.mjs.txt`, `probe.log` | the coordinating session's probe of finding 1, and its output |
| `controls.py.txt`, `controls.json`, `controls.log` | the two wrong variants and their results |
