# Phase 595 — Codex's correctness review of the automatic history work: filed unchanged, each finding checked

2026-11-29. No product or test file changes. Nothing here is built, and nothing here is a decision of the operator's.

**Filed unchanged:** `correctness-review-codex.md` (Codex's review of `d2d4d73ee` plus patches 0008 and 0009; its hash and those of its control files in `evidence/`, where its own links point, are in `evidence.json`), and `brief-for-codex.md`, the brief the coordinating session wrote for it at the operator's request.

**The operator's words.** Asking for the brief: "i'm going to pass some work on to codex - review for now, maybe implementation". Handing over the result: "keeping you up to date. no work has started in codex yet, certainly not while the phase 594 lab gate is there". Codex's recommendations below are Codex's. The operator has ruled on none of them here.

## What Codex found, and what the coordinating session found on checking

Checked by reading the code at this tree. I did not run Codex's controls again: the lab gate (phase 594) is making timed runs on this Mac, and each fix will start from Codex's control as a failing test.

| Item | Codex | My check |
|---|---|---|
| **591, the install through the prepared handoff (patch 0008)** | Recommends committing it. No new route to losing accepted writing, applying a snapshot twice, or switching the journal era under an edit. Its own control on the real page and Worker queues kept a concurrent edit and its Undo. | Nothing to add against it. Its correction of the record is right (below). |
| **590, automatic Discard** | **Fix before enabling.** The scheduler decides from one answer and then sends the bare command; by the time the owner runs it, it can cancel this device's snapshot that has become sendable, or a different, healthy snapshot the device made meanwhile. Two controls on the real service. | **Confirmed, and my review was wrong** (below). `runHistory` waits for the workspace to be durable and then for the owner's turn (`accountReceive.ts:4134-4143`); the owner's Discard decides afresh from whatever is saved, and a saved attempt that is waiting or sendable is cancelled (`historyMaintenance.ts:605-615`). |
| **593, the cheaper readback design (patch 0009)** | **Revise before building.** When compaction replaces old rows in the same change that adds an install, the store gets shorter; the prototype looks for the install past the old length, misses it, and refuses a store the complete check accepts, with no fallback. | **Confirmed.** The prototype decides on `slice(before.length)`, and the continuation it opts into also accepts replaced content. It is a false refusal, not a false acceptance. My recount and my variants stayed inside the builder's kinds of case; none had compaction in the same change. |
| **578, pacing: a replay request can expire while it is signed** | A liveness defect: the replay's read and source exchanges set a 30 s expiry, await the signature and send without looking at the time left; the main exchange does look. Reproduced with a clock jump. Verification is not weakened. | **Confirmed** (`historySource.ts:333-350`, against `historyMaintenance.ts:330` onward). |
| **582, reduction on a recovered device** | Recommends approving the rule as written. "Key sealed" is a check of the field's shape, not a fresh decryption; the matching active installation is the witness. Lifecycle cases after reduction are still untested together. | Agree with the precision. The ruling is the operator's. |
| **587, the reduction commit's format change (design)** | Recommends deferring it. Four gaps: a block already deleted cannot be told from one lost before deletion; typing would resume before the store is semantically reopened, which weakens verification before acknowledgment; a lock-order hazard between the Worker's storage task and the page's head; compatibility at 16 to 17 chunks. And measure a phone first. | Read against the design, not re-derived. I agree it should not be built as written. |
| **586, typing ends a reduction commit attempt** | Keep. "Nothing written" is shorthand: after the reservation commits, its sequence range stays used even when a key cuts the attempt. The keep-open exemption is by object identity and ends at `last()`. | Agree; my wording is corrected below. |
| **575, 579, 580, 584, 592** | Keep each. Noted limits: the owner's turn has no deadline of its own (HIST-TURN-HELD); the bound is on scheduling, not on a finished snapshot; the 4,096-position refusal is untouched (HIST-REPLAY-BOUND); a rejected snapshot and its replacement can look alike to the scheduler. | Nothing to add. |
| **The complete check compares identifiers, not text** | A stronger case than the one phase 593 filed: two updates with the same identifiers and different text, both kept byte for byte, give different documents by order, and the check accepts both. Comparing whole rows would refuse honest compaction, so it needs a comparison of content at the point where independently evidenced edits first meet. No such collision seen in an account. | Not re-run. A separate change, and a decision. |
| **The quick check's false refusal after a delivery conflict** | Repair it: fall back to the complete check when that conflict already exists; keep the conflict, do not relax the peer's check. | Agree. |

## Where Codex shows the coordinating session wrong

1. **Phase 590.** My review said the scheduler's discard could not reach a different snapshot "by any path found", on the reasoning that nothing can run between the decision and the command's entry into the owner's turn. That is wrong. The command is issued and then waits, first for durability and then for the owner's turn, and a command from the page runs in that wait. I also rated "a blocked snapshot is discarded even if it has become sendable" as the cost of one more Create. It contradicts the phase's own rule that a snapshot Resume can still send is never discarded.
2. **Phase 593.** I told the operator the cheaper check and the complete check gave the same verdict and error in 438 and 11 generated cases. That is true of those cases. The design as written is still not safe to build, because the cases never mixed compaction with an install.
3. **Phases 589 and 587.** I wrote that an ordinary automatic reduction holds typing "under 100 ms on a desktop". The measured fences were 88 ms at 1,150 rows, 103 ms at 2,088 and 153 ms at 4,071: only the smallest is under 100 ms.
4. **Phase 586.** "Ends the attempt with nothing written" was shorthand. After the reservation transaction, its sequence range stays used.
5. **Phase 591's record, "Why it is safe", item 4** says the snapshot "holds accepted writing only". A snapshot is built on the previous admitted one, and one admitted by an earlier build can carry more (`docs/account-history-management.md`, the 2026-11-28 follow-up). The argument does not need that sentence: it rests on applying the admitted update to the current document and keeping the local operation.

Each of these records has a dated note pointing here.

## Not done here

- No fix is built: not 590's conditional discard, not the 593 design's revision, not the replay expiry, not the delivery-conflict fallback, not the test Codex names for 591 (a really reduced device whose cut lies in retired history, lacking a card, typed into during the install).
- Who builds them, the coordinating session's builders or Codex, is the operator's to say.
- Codex did not run the browser timing gate or kill a browser process, and says so.

## For the operator

1. **Patch 0008 (phase 591):** Codex recommends committing it. The lab gate's second run has not reported. The approval is yours.
2. **Phase 582's rule:** Codex recommends approving it as written. Yours.
3. **Automatic Discard (phase 590) must be fixed before automation is switched on.** The flag is off, so nothing released is affected.
4. **Phase 593's design needs revising before any build; phase 587's should wait.** I agree with both.
5. **Three repairs for the queue:** the replay request's expiry, the false refusal after a delivery conflict, and a content comparison for coverage (the last is a decision first).
