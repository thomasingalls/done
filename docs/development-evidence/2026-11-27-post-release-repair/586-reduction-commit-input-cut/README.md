# Phase 586 — typing ends a reduction commit attempt before its era switch

Base: `06e26af1d` plus the four phases since signed (main `b67fa9565`, same tree), plus phase 585's
record (unchanged). Worktree `/Users/thomasingalls/Code/done/.claude/worktrees/agent-a322bca7a41e99212`.
The operator chose phase 585's option D on 2026-11-29 ("small fix now, record your design for the
format change and call it out loudly for codex, and remind me about it before i pass work for review
to codex"). **Option C, the format change that would also free the part from the switch on, is not
built; another agent is writing it up. The operator asked to be reminded of it before Codex review.**
**A security review is owed before release** (the operator's bulk Codex review).

## The cut as built

- `src/crdt/reductionInputCut.ts` (new). `watchReductionInput` listens for the input kinds the page
  already forwards (`keydown`, `beforeinput`, `pointerdown`) on the Worker's activity target. `check()`
  throws its own `MaintenanceInterrupted` once input has been reported; `last()` is the final check and
  then disarms; `owns()` is true only for an error it raised. `reductionFailureCloses` keeps today's
  rule (after the first write, a failure closes the session) except for an owned cut.
  `fencedReductionCommit` is the commit's fenced flight, moved here from `accountReceive.ts` unchanged
  except that it starts the watcher before requesting the fence and stops it at the end.
- Cut points, all between completed steps and none inside a transaction: `accountReceive.ts:1248`
  and `:1252` (start of the commit's storage task, after the durable-attempts check);
  `contentStore.ts:1081`, `:1087`, `:1094`, `:1104` (start, after fresh authority, after the preflight
  read, after the plan check, before the first-write marker); `localRetentionStorage.ts:237` (before
  the reserve), `:241` (after it), `:286` (after sealing), and **`:292`, `last()`, the last point**,
  immediately before the replace exchange that switches the era.
- `accountReceive.ts:1278`: an owned cut does not close the session; `:4196` uses the moved flight.

## Requirements

1. **Before the switch.** At every point up to `:292` storage holds the old era (the only write so
   far is the reserve, in the old representation), the page's journal is still bound to that era and
   empty, and the page has not switched. Giving up leaves both sides on the old era; the flight ends
   as every interrupted commit does today (empty handoff, same-key rebind, `windowAccountMirror.ts:256`),
   the fence ends, and the waiting key is journalled under the era storage holds.
2. **From the switch on, nothing changes.** `last()` removes the watcher's listeners and nothing after
   `:292` consults it; a later report is ignored.
3. **Cost.** Before the reserve: nothing stored (census identical). After it: one cut consumes the new
   baseline's chunk count of the generation's 2^32 content invocations (`contentRecord.ts:71`, `:279`)
   and as many sequence numbers (2^53). That is at most 16 for a baseline up to 4 MiB, a few more for
   the large carrier, and 1 in the tests. The counter row is rewritten in place; no row is added;
   sealed chunks exist only in memory and are erased. Saved preparation progress still matches
   (`retentionPreparationBinding.ts:177-180` allows counter progress). At most one burned range per
   attempt and an attempt after a cut no sooner than 60 s: at 16 per minute, 2^32 lasts about 500
   years. Nothing that matters can be exhausted, so cuts are honoured up to the last point.
4. **Reduction still finishes.** An attempt starts only after 10 s without input and, after a cut, no
   sooner than 60 s (the existing clock for input interruptions; a cut is not priority-only). The key
   that cuts also wakes the scheduler: it listens for the same kinds on the same target
   (`accountReceive.ts:4342-4345`), so a retry is always scheduled. `activity-or-journal` never parks
   or halts (`automaticLocalRetention.ts:592-623`); no count of cuts stops it. To complete, the person
   must pause for 10 s plus the preparation (about 10 s at 2,000 positions here, resumable) plus the
   commit's part before the switch (about 230 ms). Preparation already yields to input, so the cut adds
   about 1% to the pause needed.
5. **The signal** uses an existing route and no new message: the page's document listeners
   (`accountWorkerClient.ts:483-491`) forward through the one-in-flight forwarder (`workerActivity.ts`)
   to `runtime.update`, which dispatches on the Worker's `events` (`accountWorkerRuntime.ts:101-111`).
   Nothing stored. A lost report means no cut; a report after `:292` is ignored. Either way the commit
   runs as today. A report can only make the commit give up.
6. **Crashes.** A cut before the reserve leaves the state a crash there leaves today; after the reserve,
   the state today's crash after the reserve leaves ("reopens unreduced"). Both reopen and reduce
   (tests). The switch path is unchanged: a failure in it, input reported or not, still closes.
7. **Progress saves** are unchanged. The same cut could end a save before its writes without leaving
   the admission head. It would discard that slice's work, possibly over and over on a device typed
   on often, so trading saved progress for typing is the operator's call (REDUCE-SAVE-FENCE).
8. **No product string.** "Input is waiting to be saved." now shows only until a cut attempt unwinds.

## Gate (browser, 2,000 positions; phase 585's lab and snapshot, the released flags plus profile timers)

One run (`gate-summary.txt`). After ten idle keys, the first key of each attempt is pressed at a chosen
offset into the commit's fence, then every 100 ms until the fence ends. Times run from each keydown to
the key in its field (painted 2 to 3 ms later).

| | Phase 586 | Phase 585, base (control) |
|---|---|---|
| Idle keys | 1.7 to 3.8 ms | 1.6 to 4.5 ms |
| Attempt 1: key at +4 ms, cut before the reserve | 14 ms; fence 17 ms | — |
| Attempt 2: key at +151 ms, during the reserve, cut after it | 55 ms; fence 205 ms | — |
| Attempt 3: keys at +332 and +437 ms, from the switch on, not cut | 149 and 44 ms; fence 478 ms | — |
| Keys inside the fence (base, never cut) | — | 73 to 600 ms; fence 598 ms |
| Typed / in the card / errors | 17 / 17 / none | 18 / 18 / none |
| Retries | attempt 2 about 70 s after 1, attempt 3 about 65 s after 2, untouched | — |
| Outcome | attempt 3 completed: rows 14,435 to 11 | completed |

- **Before the switch.** The worst case is a key that arrives just as the reserve exchange starts. It
  waits for that exchange (86 to 111 ms at 2,000 positions, phases 585 and 586) plus the unwind
  (cleanup, context copy and same-key rebind, 10 to 25 ms), so about 100 to 135 ms. That is above
  the 100 ms aim, and it grows with history. Every other step before the switch is 61 ms or less.
- **From the switch on.** The longest wait measured was 149 ms. A key pressed just as the switch begins
  would wait for the rest of the fence, about 300 ms in this run (Worker timers: exchange 130,
  readback 50, reload 84, replay 8, then the key switch). Phase 585 estimated about 370 ms.
- **Packaged spec.** `recovered-reduction.spec.ts` (both cases) passed once, on a send-cost build of
  this code.

## Tests (new) and the variant that each catches

`test/reductionInputCut.test.ts` (34 cases; real content owner and commit, fake IndexedDB, real
WebCrypto, real scheduler) and `test/reductionInputCutQueue.test.ts` (6 cases; real Window admission,
journal fence and Worker/Window queues over a real channel, the real commit inside the flight).
Input is reported at each step through the step timers the commit already calls.

| Test (cases) | What it trips | Variants that it catches (`variants.json`) |
|---|---|---|
| Input at each of 8 steps before the reserve | cut, nothing stored, no first-write mark before the plan check, retry completes | V3, V3b, V7 |
| Input at each of 7 steps from the reserve to the last point | cut, range burned, old era, session not closed, retry takes a fresh range | V1, V2 |
| Input at each of 12 steps from the switch on | no cut; the commit completes | V1 |
| Lost report | the commit completes | (control) |
| The watcher: kinds, ownership, the last point | three kinds cut, others not; only its own error; late input ignored | V6, V8, V9, V12 |
| Failure inside the switch with a late report | not a cut, still closes; a cold owner reduces | none (guards today's path) |
| 12 cuts after the reserve on one open owner | the same burn each time, nothing stored, then completes | none (guards the cost claim) |
| Crash right after a cut (2 points) | a cold owner reopens unreduced and reduces | none (as today) |
| Scheduler: 25 cuts then completion | each retried after 60 s, never halted or parked | V4, V5, V11 |
| Queue: key at 3 points before the switch | the key shows, nothing switched, fence released, queue free | V2, V4, V5 |
| Queue: key at 3 points from the switch on | the key shows only after the switch | V1 |

Variants: V1 the last point after the switch; V2 no last point; V3 the check before the reserve
removed (pre-reserve input burns a range); V3b no check before the first-write mark; V4 no empty
handoff on a cut; V5 the cut rethrown (the scheduler halts); V6 any interruption counted as a cut;
V7 a cut after the first write closes the session; V8 `last()` does not disarm; V9 `pointerdown`
not heard; V11 the watcher never stopped; V12 (run once after the pass) everything counted as a cut
once input is reported. **12 caught. V10 was not caught:** dropping `clearView()`
after a cut. By reading, that removal is harmless: a view is reused only when its counter equals the
stored one (`contentStore.ts:419-424`, `:623`), and a burned range changes the counter, so the call
is defence in depth.

## What I ran

- `vitest run` of the two new files plus `test/workerWorkspaceQueues.test.ts`,
  `test/windowAccountMirrorRebind.test.ts`, `test/retentionFenceCollision.test.ts`,
  `test/windowJoinedMirror.test.ts` and `test/localRetentionStorage.test.ts`. It tests the changed
  `localRetentionStorage.ts` directly. Result: 96 passed at the final code.
- `tsc -b --noEmit`, `oxfmt --check` and `oxlint` on the changed files: clean.
- Under the shared lock, once, in one session (`session.sh.txt`): the gate (`lab586.mjs.txt`); the
  packaged `recovered-reduction.spec.ts` on port 53221; then the variant pass (`variants.py.txt`), each
  variant against the two new files.
- Not run: the node suite; any other test file.

## What a security reviewer should check first

1. That no cut can be raised once the replace exchange begins: `last()` at `localRetentionStorage.ts:292`
   disarms, nothing later calls the watcher, and `owns` accepts only instances the watcher raised.
2. The close exemption at `accountReceive.ts:1278`. After the first write marker, an owned cut leaves
   the session open. Confirm that nothing between the reserve and `:292` changes the era, the binding,
   the metadata or the page journal. Also confirm that the commit's `clearView()` (in its `finally`)
   leaves no cache tied to the pre-reserve counter. Progress saves already reserve with the owner open.
3. That the report can only cause giving up: the watcher has no other output.
4. That the unwinding flight's same-key rebind is the path today's interrupted commits take.

## Not established

- One gate run, one machine, other builders' runs beside it; no phone; no larger history in a browser.
- The size of the burned range for the large carrier; how often steady typing cuts a commit in use.
- The `accountReceive.ts` wiring (two call sites) is covered by the gate, not by a unit test.
- No new product sentence.

## At review

By the coordinating session, 2026-11-29. This is not a security review; the phase joins the operator's bulk Codex review ("i'll do codex reviews in bulk before release").

**Read.** The new module and the three changed files against the base. As the record says: the watcher can only make an attempt end early; it is consulted only between steps that have completed, the last time immediately before the replace exchange, and never again after; a cut raises the same interruption the commit already knows, and the fenced flight settles with an empty handoff as interrupted commits always have.

**The one new state.** Before this phase any failure after the commit's first durable write closed the session, as uncertain. A cut after the reserve now leaves the session open, with the stored counter moved past a range that is never used. The builder's cases show the counter after such a cut, a later attempt by the same owner, and a cold reopen. None saved new writing in between, which is what happens next in use: the key that cut the attempt is saved in that open session. A case was added for it (below). It passed as written.

**Own wrong variants.** Four (C1 to C4), written from the code before reading the builder's script (`review-controls.py.txt`, `review-controls-first.json`). The delivered tests caught one. Three passed every test, all in the owner's wiring, which no unit test reached (the builder said so: its two call sites were covered by the one browser run only):

| | Variant |
|---|---|
| C2 | The owner runs the commit without the watcher: input never ends an attempt |
| C3 | The owner closes the session on any failure after the first write, the watcher's cut included |
| C4 | The owner does not hand the watcher to the commit's storage steps: input ends an attempt only before its first read |

C3 is the one that matters: with it, every key pressed during a commit after its reserve would close the person's session.

**Cases added,** two, in `test/reductionInputCut.test.ts`, titled "phase 586, at review":

- writing saved by the same open owner after a cut past the reserve takes sequence numbers above the burned range, the same owner then reduces, and a cold owner opens the result. It has no wrong variant of its own: it guards the new state against a later change;
- the owner gives the fenced commit the watcher, passes it to the storage steps, and keeps the session open only for the watcher's own cut (source text, as earlier phases pin the owner's wiring). C2, C3 and C4 fail it (`review-controls-second.json`).

No product code was changed at review.

**Merged** into the main working copy on top of phase 584, which was not in the builder's copy. Three files are the hand-back's byte for byte; `accountReceive.ts` is the builder's change applied to the main copy's file, and differs from the builder's only by the one line phase 584 removed (`review-sha.txt`). The construction registry's line for the label in `accountReceive.ts` moved from 978 to 983 with the new import.

**Run again,** on the merged code: the two unit files of this phase, 40 passed as handed back and 42 with the added cases; with the five other files the builder ran, 98 passed; typecheck and lint clean. A fresh `pnpm build`, a released-flags send-cost build, and the packaged `recovered-reduction` file once under the shared lock: 2 passed in 52 s (`review-browser.log.gz`). It reduces a store through the changed commit in a browser, with no key pressed during the commit.

**Bookkeeping at review.** The runtime census was recorded again: 533 sources, the new one `src/crdt/reductionInputCut.ts` (no domain label, no cryptographic call), with the registry line above. The inventory has 789 test files, 783 required; the plan 1,153 obligations, 576 unresolved (two more of each, for the two new test files); the reviewed general-test case count stays 3,152. The nine checks passed on the tree as saved.

**Not run again:** the browser gate with keys pressed during a commit (the builder's one run stands: `gate-summary.txt`), and the builder's 13 variants. The full unit suite runs once before merge, by the operator's decision.

**Missed at review, and repaired.** This phase moved the commit's fenced flight out of `accountReceive.ts` into `fencedReductionCommit`. A source-text case of phase 575 in `test/historyCommandSteps.test.ts` pins that text ("the live owner runs each history command beside sync…"), and it failed on the new wiring. The builder had not run that file, and neither had the coordinating session at review: it ran the seven files around reduction and not the files that pin the owner's text. The builder of phase 590, working on top of this phase, reported the failure. The expectation now names `fencedReductionCommit(enqueue, …)` and also pins, in `reductionInputCut.ts`, that it calls the queue as before; the property it guards (the turn is taken outside the fence) is unchanged. The patch for this phase was cut again with that change before the operator had signed it. Every test file that reads product source text (`historyCommandSteps`, `automaticServiceHistory`, `reductionInputCut`, `sendPathWalks`, `seam`) was then run: 148 passed.

**For the operator.**

1. A key pressed once the switch has begun still waits, about 150 ms in the gate run and about 300 ms at worst by the Worker's timers at 2,000 positions, and that part grows with history. Only the format change (phase 587's design) removes it.
2. The worst case before the switch is about 100 to 135 ms, just over the 100 ms aimed at.
3. After a cut the reduction is tried again no sooner than 60 s later and only after ten quiet seconds. Someone who never pauses that long never reduces; that was already true before this phase (LOCAL-REDUCTION-NO-BOUNDED-START).
4. One browser run, on a desktop, at one size.

**Files added at review:** `review-sha.txt`, `review-controls.py.txt`, `review-controls-first.json`, `review-controls-first.log`, `review-controls-second.json`, `review-controls-second.log`, `review-browser.log.gz`. `for-decisions.md` and `for-backlog.md` are kept as the builder wrote them; their text is merged into `docs/decisions.md` and `docs/product-backlog.md`.

## After Codex's review (2026-11-29)

Codex keeps this phase and corrects one phrase. A cut does not always leave "nothing written": once the reservation transaction has committed, its sequence range stays used, and the retry takes a new reservation. The old pointer, rows and journal era stay usable. See [phase 595](../595-codex-review-2026-11-29/README.md).
