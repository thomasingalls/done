# Phase 591 — installing an admitted snapshot through the prepared handoff (option P)

Base: `b67fa9565` plus the three waiting patches, with `test/historyCommandSteps.test.ts` copied from
the main working copy (its phase 586 repair). Worktree
`/Users/thomasingalls/Code/done/.claude/worktrees/agent-a667f19bc117cb8f8`.

**Who decided.** The coordinating session decided to have phase 588's option P built now, as a patch
the operator signs or refuses (reasons in `for-decisions.md`). The operator has not ruled on amending
the 2026-10-12 scope line; signing the patch is their ruling, not yet given. **Security review:
pending;** this joins the operator's bulk Codex review.

## What changed

- `src/crdt/accountReceive.ts:3940-3962`, `receiveHistory`: when the prepared handoff is in use
  (`preparedRemote`, the same switch `receivePage` uses), the install goes through `prepare`, staging
  with `stage(updates, preparedPromotion())` as a receipt does; otherwise `enqueue` as before. A
  `fence-required` result switches the loop to `enqueue` and runs the install again.
- `:2132-2139`, `installHistory` gains `prepared = false`; `:2214-2219`: with it set, an install that
  would make a reduction due (`current.foldDue && !foldBefore`, after the "not needed" skip) stages
  nothing and returns `fence-required` before `foldBlocked` and before any write.
- `docs/account-prepared-remote-handoff-design.md:18-31`: the scope line at :15 kept, with a dated
  amendment (reason, what is allowed, the bar), marked as awaiting the operator.
- Tests: `test/packaged-account/history-install-prepared.spec.ts` (new) and its test-only build
  helper `test/packaged-account/history-install-build.ts` (new). No line added above 983 in
  `accountReceive.ts`; no stored or wire format, service, flag or hook in product code.

## Why it is safe (each claim against the code)

1. **Same checks, same order, one storage task.** `installHistory` is unchanged apart from the early
   return: verification (:2167-2175), the retained-cut check, load, cuts and sync check (:2183-2209),
   the fold branch (:2210-2227), witness and one-transaction commit with its `beforeCommit` recheck
   (:2248-2267), `committed` (:2268), the full readback (:2269), then staging inside `task.step`
   (:2270-2275). It all runs in the one `runCaptureTask` at :2143 on either handoff.
2. **What stays exclusive, and what keeps it so.** The witness-to-commit span and the readback are
   exclusive because they are one storage task: storage tasks are serialized (`accountCapture.ts:340-
   377`), and page input never writes storage itself; it journals in the page
   (`windowAccountMirror.ts:141-146`) and a later storage task flushes it (`accountCapture.ts:620-625`).
   A changed spool witness would still be refused as corruption (`contentStore.ts:741-748, 790-796`).
   The page fence was never what kept these exclusive.
3. **The page applies only a committed, read-back install, after a fresh check.** The page is asked
   only after the storage task has returned (`workerWorkspaceQueues.ts:120-137`); its final job runs
   the receipt's acknowledged finish: fresh authority, retention stamp, and the same `base`, payload
   and custody record as at staging (`accountReceive.ts:2447-2479`; `acknowledgedReceive.ts:19-35`).
4. **A write that lands in between** is journalled under the page's unchanged route, era and key (an
   install changes none of them), flushed by its own storage task after the install's, and applied in
   the page before the snapshot's update; the update applies to the current document and Undo state
   (`admissionQueue.ts:1141-1149`). Yjs updates commute and the snapshot holds accepted writing only
   (phase 571), so nothing typed is overwritten or replayed twice (test 1).
5. **The fold path stays fenced.** Its unsent-writing check reads storage only, so it needs the
   page's journal flushed and no key admitted until the commit; the prepared attempt returns before
   it, and the fenced attempt redoes every check under the fence (test 3).
6. **One handoff at a time.** A second flight, fenced or prepared, is refused before anything runs
   (`workerWorkspaceQueues.ts:66-79`): a reduction commit or baseline change meets the same busy
   refusal it meets behind a receipt; receive is single-lane and waits for the final apply (design
   item 4); a history save waits for the staged promotion (phase 575's `pendingPromotions`) (test 1).
7. **A crash or refusal at each step** (test 2 and 4): before the commit nothing is written; from the
   commit on, any failure closes the owner (`:2277`; both handoffs close the session on a refusal,
   `workerWorkspaceQueues.ts:98-105, 202-228`), and reopening finds the install durable and replays
   it with the page journal's typing. A changed context before the final apply is refused by that
   check, so nothing is applied on the old context. This is the receipt's contract (2026-10-12 design,
   lines 33-46).

## Tests

`history-install-prepared.spec.ts` (packaged config, port 53221): two paired devices, the real
service, Account Worker, handoff queues and page input queue. Its `beforeAll` builds the app from the
current source with test-only gates and seams in the Worker (`history-install-build.ts`): a gate holds
A's install at one point; a seam forces a branch at its real code point; marks reach the test through
the Worker's console. Product source has none of this.

| Test | What it trips | Variants it catches |
|---|---|---|
| 1. A card typed while A's install is held before its storage task, after verification, after the commit, and after the readback before the page's apply, then after it: shows as a card in 18 to 33 ms each, field empty; saved; on the service exactly once; after a reopen once each and the snapshot installed. Held after the readback: B's next card does not reach A, a history save stays busy, a fenced flight is refused (`busy`); after release all complete and the slot is free. | the page held by the install; a receive overtaking the apply; work left busy | V1 always fenced; V4 choice inverted (both: the card does not show) |
| 2. The page reloaded, and in a second round the Worker closed, between the commit and the final apply: the reopened owner finds the snapshot installed (no new attempt), the card shows once and is sent once. | a durable install lost or replayed twice | (no product variant without breaking the build) |
| 3. A fold-due install (seam: `foldDue`, needed) with a card typed while held before the fold check and uploads refused: one prepared attempt, `fence-required`, no commit; then fenced: `history-deferred` for `unsent-writing`; after acceptance still held for A's saved attempt (`durable-attempt`), and after Resume installed, committed `fenced`. | a fold-due install committed past unsent writing that is only in the page journal | V2 no fallback (one unfenced attempt runs the fold check); V3 give up; V6 fold return stages nothing; V7 loop not fenced; V8 retry on the prepared handoff (held for `durable-attempt`: the unflushed card is missed); V9 fenced call flagged; V10 flag omitted |
| 4. Forced `already-installed`, `history-required` (skipped and unverified): slot free, nothing pending, then a normal install; a failed retention check before the handoff: retried, installed; a refusal after verification, failed checks at the start, before and after the commit, and a changed context before the apply: no result, committed only after the commit, the context refused by the final check, and reopening installs or finds it installed. | early returns leaving the slot busy or a promotion pending; a stale context promoted | V5 the prepared attempt skips the retention check |

Variant pass (`variants.py.txt`, each against only its test, file restored and hashed after): 11
variants, 10 caught; **V11 (dropping the verified retired-cut evidence on the prepared attempt) is not
caught**: it needs a reduced device whose snapshot cut lies in retired history, which no test builds.
V1 and V4 were run again after test 1's card check was tightened (it had matched the compose field's
own text); both now fail at the card check.

## Gate (short scenario, small snapshot, one run each; card from its turn to its showing)

After the admission = from the Verify's end (or the install's start, if earlier) to 20 s after it.

| Run | Device | Idle max | Bound | After the admission, max | Verdict |
|---|---|---:|---:|---:|---|
| 591, unreduced, 0 ms | A / B | 127 / 73 | 254 / 173 | 95 / 111 | pass |
| 591, reduced, 0 ms | A / B | 56 / 56 | 156 / 156 | 108 / 102 | pass |
| 591, unreduced, 50 ms | A / B | 50 / 45 | 150 / 145 | 115 / 117 | pass |
| base, unreduced, 0 ms (phase 588) | A / B | 51 / 60 | 151 / 160 | 2,535 / 1,218 | fail |
| base, reduced, 0 ms (phase 588) | A / B | 64 / 70 | 164 / 170 | 379 / 568 | fail |
| base, unreduced, 50 ms | A / B | 46 / 45 | 146 / 145 | 2,601 / 938 | fail |

Every run: nothing typed lost (0 / 0 missing after settling), both devices installed the snapshot.
In the reduced 591 run one card on each device took 189 ms 0.6 s before the Verify ended, before
either install started; its cause is not established. The install still holds the storage queue
(591: 0.6 to 2.7 s, as in phase 588); the page waited 31 to 131 ms for the final apply.

**Larger snapshot: the gate is not read.** One 591 run with two 250,000-character cards put two days
ahead (`LAB_BULK_DAY=2`; checkpoint 1.22 MB, update 0.61 MB). The installs (4.1 / 2.1 s of storage
work) held the page 97 / 78 ms for the final apply. But the long cards slow every card even off the
active day: with nothing running, cards took 90 / 107 ms at the median and up to 159 / 181 ms; 5 to
20 s after the admission, with the installs done, up to 283 / 293 ms. Against the run's pre-bulk idle
bound (147 / 183) that reads as a failure that the install is not causing; this scenario cannot
separate the two (`lab-larger-cards.txt`).

## What ran

Under the shared lock, one at a time (`lab-index.txt`): the new spec while it was written, the variant
pass, the gate runs above, then at the final code `pnpm build` and one run of the packaged `history`
spec with the new one: 8 passed in 5.6 min (the four `history` cases and the four new ones).
Unit, 11 files, 245 passed: `workerWorkspaceQueues`, `reductionInputCutQueue`, `retiredCutVerification`,
`historyFoldOracle`, `accountWorkerReceive`, `admissionQueue`, and the five that pin product text
(`historyCommandSteps`, `automaticServiceHistory`, `reductionInputCut`, `sendPathWalks`, `seam`).
Node: `test/account-history/install.test.mjs`, 7 passed. `pnpm typecheck`, oxfmt and oxlint on the
changed files: clean.

## Decided without asking

The seams' points and the console route for marks; the fold seam forcing `needed` too (an up-to-date
device's snapshot moves no cursor, so it would be skipped before the fold); in test 3, Resume before
the install (A's own saved attempt holds the fold, phase 550's saved-step rule); the gate window
starting at the Verify's end; the larger snapshot's long cards placed two days ahead.

## Not established

A phone; 150 ms; the fold path on a really reduced device (test 3 forces the branch on an unreduced
one); V11's property (verified retired-cut evidence carried into a prepared attempt); a real
authority adoption landing between the readback and the final apply (simulated by replacing the
context object, which is what adoption does to it); the gate for a larger snapshot; why long cards
slow every card even two days away (CARD-RENDER-LARGE-DAY).

## At review

By the coordinating session, 2026-11-29. **This is not a security review;** that is the operator's bulk Codex review, and this phase is on its list.

**Where the operator stands,** since the builder wrote the lines above. Their words, 2026-11-29: "I really don't want to interrupt typing *and* I don't want to give up security, integrity, correctness." and "Let's let it finish." That is leave to build it, not approval. Approval is the operator committing this patch; nothing in the app asks a person to confirm an install. Where this record says "signs", read "commits the patch".

**Read.** The whole product change: thirty lines in `receiveHistory` and `installHistory`. Against it, `installHistory` from its first line to its last, the two handoff queues (`workerWorkspaceQueues.ts`), and the prepared promotion's final check. What I checked for, and found as the record says:

- Every return of `installHistory` stages exactly once, the new one included, so no path leaves the handoff without its final step.
- A refusal thrown before the commit ends the session on either handoff alike: both run through the same `track`, which fails the session on any throw. So the fix adds no new way for a session to close.
- The context a prepared install is checked against at its final step is captured after the commit and the readback, inside the storage task.
- On the fold path nothing is written before the return, and the fenced attempt starts from the fetched bytes again.

**Own wrong variants.** Two, of kinds the builder's eleven do not cover (`review-own-variants.py.txt`):

| Variant | Caught by |
|---|---|
| M1: the prepared install commits the snapshot but hands the page nothing to apply | four cases: the new file's cases 1, 2 and 4 ("the install never reached staged"), and the existing "a returning editor installs admitted cuts after service pruning and keeps its local writing", where the returning device no longer shows the writing it lacked |
| M5: an install found already installed stages nothing on the prepared handoff | the new file's case 4 ("no already-installed result") |

M1 is the one that matters for a device that opens after being away: its page must be given the content it lacked. The existing returning-editor case now runs through the prepared handoff and sees it.

**The gate, recounted** from the builder's five raw runs with my own two scripts (`review-gate-recount.txt`, `review-gate-around-install.txt`). The longest card in the 5 s after the admission: 68 / 80 ms unreduced, 92 / 87 ms reduced, 86 / 105 ms at 50 ms; the base at 50 ms 2,601 / 938 ms. The record's figures are over a longer stretch (20 s) and a little higher; all are under the bounds. The storage task is as long as before (2,696 / 1,087 ms unreduced) and typing goes through it: 7 and 3 cards had their turn while it ran, and every one showed.

**One figure over the bound, which the record also reports.** In the reduced run a card on each device took 189 ms (bound 156) about half a second before either install began, on both devices at the same moment. It is inside my window (one second before the install's task) and outside the builder's reading of the gate. Other builders' tests were running on this Mac. One run cannot say whether it is the machine or the product. The full lab gate (phase 583's) has to run again on this code in any case; that run settles it.

**Merged** into the main working copy. `accountReceive.ts` and the design document were the builder's base byte for byte; the four files' hashes are the hand-back's (`review-sha.txt`). The amendment note in the design document was then reworded by me to carry the operator's later words; nothing else in it changed.

**Run again,** on the merged code, in one hold of the shared lock: the eleven unit files, 266 passed (the builder's 245 and the cases phase 592 added since); `test/account-history/install.test.mjs`, 7 passed; after a fresh build, the packaged `history` file and the new file together, 8 passed (5.6 minutes).

**Not run again:** the builder's eleven variants and its gate runs. The full unit suite runs once before merge, by the operator's decision.

**For the operator.**

1. **This changes how every snapshot install runs, also after a Create and Verify pressed by hand,** on the next release. Committing this patch is your approval of it. If you would rather keep installs as they are, do not commit it.
2. **No check is removed or weakened.** What is new is that typing is accepted while the same checks run. The risk is a mistake in that ordering. Against it: the builder's four browser cases with gates at each point, its eleven wrong variants and my two, the three gate runs, and the Codex review still to come.
3. **Sending and receiving still wait** 0.6 to 4.2 s behind each install. Phase 593's design is about that.
4. **Not settled:** the gate for a larger snapshot (the long cards needed to make one slow every card); the 189 ms card above; the fold path on a really reduced device (the case forces the branch on an unreduced one); a real authority adoption landing between the readback and the final apply (simulated); a card typed during the install on a device that lacks content, as one deterministic case (the lab runs cover it in aggregate: nothing was missing on either device); a phone; 150 ms.
5. **One wrong variant of the builder's is not caught** (V11: the verified retired-cut evidence dropped on the prepared attempt); it needs a reduced device whose cut lies in retired history.
6. **Next, on my list:** the lab gate again on this code.

**Files added at review:** `review-sha.txt`, `review-own-variants.py.txt`, `review-own-variant-M1.json`, `review-own-variant-M5.json`, `review-gate-recount.txt`, `review-gate-around-install.txt`, `review-runs-status.txt`, `review-runs.log.gz`. `for-decisions.md` and `for-backlog.md` are kept as the builder wrote them; their text is merged into `docs/decisions.md`, `docs/product-backlog.md` and `docs/account-history-management.md`.

## After Codex's review (2026-11-29)

Codex recommends committing this phase and found no new route to lost or doubled writing. One sentence above is too strong: "Why it is safe", item 4, says the snapshot "holds accepted writing only". A snapshot is built on the previous admitted one, and one admitted by an earlier build can carry more. The argument rests on applying the admitted update to the current document and keeping the local operation, not on that sentence. The test Codex would add first: a really reduced device whose cut lies in retired history, lacking a card, typed into during the install. See [phase 595](../595-codex-review-2026-11-29/README.md).
