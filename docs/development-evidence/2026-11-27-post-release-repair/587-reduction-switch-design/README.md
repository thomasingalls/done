# Phase 587 — design for the reduction commit's format change: written, not built

Base `b67fa9565` (phase 580). Worktree
`/Users/thomasingalls/Code/done/.claude/worktrees/agent-ab3e1ad84c57ad6d4`. The only changes are the
design, [`docs/account-local-retention-switch-design.md`](../../../account-local-retention-switch-design.md),
and this folder. Nothing under `src/`, `test/`, `scripts/` or `account-service/` changed.

**Outcome.** The design works out phase 585's option C: a small switch inside the fence and the
retired rows deleted afterwards. Its "For the reviewer" section lists the nine contracts and decisions
it amends, the five things most likely wrong with it and six questions. My judgement there: sound in
principle, the only option found whose fence does not grow with rows, but large, one-way for the
released build and unmeasured; measure first. **Codex review is required before any build.**

## What I read

- Phase 585's record, `fence.probe.ts.txt`, `probe-1600.json`, `probe-3200.json`,
  `lab-base1-summary.txt`, `evidence.json`, `for-backlog.md` (read only, in its builder's worktree).
- `docs/account-local-retention-removal.md`, `-fences.md`, `-evidence.md`, `-resumption-design.md`,
  `-readers.md`, `-reader-rollout.md`; `docs/storage-compatibility.md`; investigation 05; the
  decisions of 2026-10-13 (`decisions.md:4531-4555`), 2026-10-28 (`:5953-5967`), 2026-10-29
  (`:5970-6011`, `:6103-6107`) and the operator's words at `:8875`; `completed.md:14156-14163`;
  the backlog entry REDUCE-COMMIT-FENCE (`product-backlog.md:1140-1152`).
- Code: `localRetentionStorage.ts`, `journalEra.ts`, `windowAccountMirror.ts`,
  `workerWorkspaceQueues.ts` in full; the commit and readers in `contentStore.ts` (150-620, 860-1190,
  1430-1600, 1900-1945); `admissionQueue.ts:1120-1230`; `accountReceive.ts` (1130-1280, 2420-2500,
  4160-4220); `accountWorkerRuntime.ts:95-139`; `accountCapture.ts:760-799`; `localBaselineAnchor.ts`,
  `localBaselineMetadata.ts`, `storageCompatibility.ts` in full; parts of `localBaselineStorage.ts`,
  `localBaselineShadow.ts`, `contentRecord.ts`, `contentRotation.ts`, `startupClassification.ts`,
  `warmContent.ts`, `retentionPreparationStorage.ts`, `custody.ts`, `ownedStartup.ts`, the UI messages.
- `git diff --stat` of the reader files between `5d0705fc2`, `60413e4c8` and the base: empty, so the
  released build's readers are the base's.

## What I measured

Nothing. Phase 585's probe runs on fake IndexedDB in Node, where a transaction that touches no row
does no row-sized work by construction; the deciding number is Chromium's. Section 10 of the design
names the measurement the builder must make first and the numbers that would kill the design. No
test, probe or browser ran; the shared lock was not taken.

## What I decided without asking

- A new `history` value under counter v5 rather than counter v6, because the released parser refuses
  v6 as damaged and an unknown `history` value as app-update-required.
- The retired-row list as one signed metadata record with per-block digests over keys and ciphertext.
- A fence that refuses a non-empty journal (no flush), keeping the reserve and the switch in one
  storage task; the flush-and-accept-suffix variant is left as an open question.
- Rotation waits for deletion to complete; a 16-chunk limit for the new commit.
- Not to recommend the application-upgrade interlock.
- To add alternative E (small commits by cadence; first reduction manual), not in 585's list.
- Not to read phase 586 (another builder's).

## Not established

- That every reader outside the content-store chokepoints keeps away from retired rows.
- Every in-fence number for the proposal except those taken from 585; any phone number.
- What the released build shows on an Account workspace when it meets the new format.
- Whether the commit starves under steady typing.
- No new product sentence is proposed.

## At review

By the coordinating session, 2026-11-29. A design only; no code, so nothing to run.

**Read:** the whole design document. **Checked:** five of its citations against the code and `docs/decisions.md` (a counter version outside 3 to 5 goes to the ordinary parser; an unknown `history` value throws `StorageCompatibilityError`; the startup census refuses more than 18 metadata keys before parsing; "Explicit manual first conversion may occupy this fence"; the 2026-10-13 counterexample), beside the four checked for phase 585. All hold.

**Added to the document,** marked as the coordinating session's, under "For the reviewer": that it adopts the design as the one the operator asked to be recorded; that the ordinary case has not been measured (the released build reduces once 1,024 records have accumulated, far below the 14,435 rows of the measured commit), so the measurement comes before anything else; and where a security reviewer should look first (risks 1 and 4). The builder's text is otherwise unchanged; its sha256 as handed back is in `evidence.json`.

**Not established,** as the document says: every figure for the proposed fence is an estimate; the released build's refusal of the new format is by reading; not every reader of the content stores was traced.

**Owed:** a reminder to the operator before they pass work to Codex (their request). The design is listed for that review in `docs/progress.md`.

## After Codex's review (2026-11-29)

Codex recommends deferring this format change as written. Its four gaps: a block already deleted cannot be told from one lost before its deletion; typing would resume before the store is semantically reopened, which weakens the existing verification before acknowledgment; a lock-order hazard between the Worker's storage task and the page's head when a forced local append is waiting; and compatibility when a store on the new format grows from 16 to 17 chunks. It asks for a phone measurement of a first or long-gap reduction before paying those costs. See [phase 595](../595-codex-review-2026-11-29/README.md).
