# Phase 592: a hint asks automatic history for a recheck instead of ending its paused sequence

AUTO-HIST-HINT-RESTARTS, the lab gate's third finding (phase 583). Built on `b67fa9565`, the three
waiting patches and phase 590, with main's repaired `test/historyCommandSteps.test.ts` copied in.
`VITE_ACCOUNT_HISTORY_AUTO` stays off. No product sentence, service change, new request, stored or
wire format change. `src/crdt/accountReceive.ts` is not touched.

## What was established first (read, not run)

**The four callers of `hint()`** (`accountReceive.ts`): `:4120` a history command the page ran has
ended (it may have changed the catalog, or only looked); `:4436` the browser came online; `:4569` the
network sign-in changed (the session renewal, about every 4.8 min); `:4603` a notification other than
content: `ready` (every new stream, so also every re-subscription, and it may hide changes missed
while disconnected), `hint` (any control change, membership or snapshot, this device's own included;
the frame carries nothing else, `account-service/notifications.ts:138-152`), `resume` (visible
again). None knows what changed; only a look can tell.

**Why a hint ended a paused sequence.** Phase 126 (2026-10-27): a turn "rechecking readiness,
activity and newer control evidence before each" action, so that no action is chosen from a catalog
older than the newest notification. Phase 580 kept it: input pauses a turn, "newer control evidence
still ends it and asks for a fresh inspection". Phase 590 relies on it: a hint while a discard waits
ends it, so a snapshot that became sendable is resumed, not discarded.

**What "the catalog changed" can be decided from without a new request.** Only the inspection the
hint already causes: two signed reads, answered as `HistoryMaintenanceStatus`. The catalog is four
fields (`sequence`, `latest`, `previous`, `pending`); the answer shows the sequence, the pending
state, `saved` (this device's own saved snapshot against the pending and latest hashes) and sizes.

## What changed

`src/account/automaticHistoryMaintenance.ts` only:

- `:347-362` `capture` returns `basis`, the catalog as the answer shows it (below).
- `:150-167` a paused sequence keeps `basis` (the answer its next command was chosen from) and, after a
  hint, a `recheck`: an inspection to run first. `recheckFirst` puts one there, once.
- `:570-579` `hint()` no longer ends a paused sequence: it still asks for an inspection
  (`needsInspect`), and puts the recheck first. The event counter is gone (fixed at review, below).
- `:480-486` after a command, a hint that came while it ran puts a recheck before the next command (it
  used to end the sequence).
- `:440-453` a recheck with the same basis: the paused command follows at once, steps unchanged,
  `dueSince` unchanged (only the kept conditions are asked again). A different basis: the recheck is
  the first inspection of a new sequence (steps from zero), and the next command waits as after any.
- `:421-422` `needsInspect` is cleared when an inspection starts, not when any command starts.
- `:514-527` a failure waits for an event only if no hint is still waiting for its look (as fixed at
  review, below).
- `:535-537` a paused sequence keeps the moment its next command became due.

`docs/account-service-history-automatic.md`: amended under "Owner and policy".
`test/packaged-account/automatic-history.spec.ts`: one anchor follows the changed destructuring.

## What "differs" compares, and why a change that matters cannot be missed

`basis` = the latest verified snapshot's sequence (latest and previous follow from it: the owner
refuses a catalog that forks at one sequence), the raw pending state, `saved`, and a pending or saved
snapshot too large to install with its two counts. Left out: uploads since (at one sequence they
only grow, and a Create due at a count stays due at a larger one), the latest snapshot's size (fixed
by its sequence), `canDiscard` (never read), and a command's own outcomes (`new` too large, replay,
raced, pruned). Every other field the next command is chosen from is in the basis, so two answers
with the same basis lead to the same command: what runs after a same recheck is exactly what the old
code would run after its fresh inspection of the same answer, only without the extra bound.

A change the inspection cannot show was never seen before either: a prune by another device (no
catalog field changes) and a membership change while nothing is pending or saved (each command takes
fresh authority; a pending or saved snapshot it affects shows as `stale`). Phase 571's limit stands:
one pending snapshot cannot be told from the next at the same sequence, so a snapshot discarded and
made again between two looks continues a paused Verify, which verifies the new one.

Phase 590's cases: the other device discards its snapshot (`saved` blocked to sendable) or has it
verified (sequence moves, blocked to superseded): both differ, so the paused discard is ended and a
new sequence chooses Resume, or Discard after the bound.

A device's own change: its command's answer already shows it (Verify's answer `{2, none}`, a cancel's
`{s, none}`, a prune's `{s, none, pruned}`), and its notification arrives while that command runs
(the service queues it in the commit's microtask), so the recheck matches and the next command goes
on. When a hint arrives during the recheck itself, the paused command still follows; the next
recheck comes before the command after it, or as a fresh inspection once the sequence ends. So one
recheck per command, however many hints, and a command never starts before it was due.

## Tests and the variants they catch

C0 is the control, the base scheduler (phase 590, checksum checked by `variants.mjs`). W1 to W12 are
run against `test/automaticServiceHistory.test.ts` only (`variants.log`): **12 of 12 caught**; C0 by
eight unit cases and three node cases. Unit cases run under busy sync, so each command waits exactly
the bound B; without hints the chain's three actions run at 2B, 3B, 4B.

| Test | Trips | Caught by |
|---|---|---|
| unit `:1487` a renewal, then a re-subscription 10 s later, while Discard waits | recheck at 2B, Discard at 2B; same times as with no hint | C0, W1, W7, W8 |
| unit `:1508` at each of the three actions: nothing changed; another device verified, discarded, created, created and verified; membership changed | same: the action at the recheck's end; changed: nothing at its end, the next at least B later | C0, W1 to W6, W8 |
| unit `:1545` own admission (Verify, then Prune); a sole device's own Resume, then Prune; each notified while running | recheck B after, the next action at its end | C0, W6, W8, W10 |
| unit `:1576` a hint every 5 s through three bounds, and one during every recheck | one recheck per action; actions at 2B, 3B, 4B; the last hint still gets its look | C0, W1, W6 to W10 |
| unit `:1605` a hint during Verify while another device publishes | recheck differs; Verify again after B | W2, W4 |
| unit `:1622` phase 590's paused discard: the other device's snapshot discarded or verified | Resume, or Discard, after B | W2, W3 |
| unit `:1649` the page hidden during the recheck, visible 30 s later | Discard at once on return, the earlier wait kept | C0, W1, W8, W11 |
| unit `:1671` Discard fails after a same recheck | no retry without a new event | C0, W1, W8, W12 |
| node `:659` B's own admission notified during its Verify (real owner and service) | inspect, verify, inspect, prune, the Prune at once | C0 |
| node `:684` two hints while B's Verify waits | the Verify at the recheck | C0 |
| node `:702` A discards while B waits; A discards and makes again | nothing verified; the new one verified | C0 (second only) |

Variants: W1 a hint ends a paused sequence (the rule before); W2 a recheck never ends it; W3, W4,
W5 the basis leaves out `saved`, the pending state, the sequence; W6 the basis counts uploads since;
W7 a recheck counts as an action; W8 the command waits a whole bound again after a same recheck; W9
a hint during a recheck asks for another before the command; W10 a hint during a command ends the
sequence (the rule before); W11 a paused sequence forgets the wait it had done; W12 a failure
re-arms itself. W2, W3, W5 and W12 are also caught by existing cases (the old `:244` case on newer
control evidence, phase 590's paused discard, the backoff cases).

Existing cases changed (they encoded the rule this phase changes): unit `:827` (a running command,
then a hint) and `:851` (a hint during a paused sequence): the command after the recheck now follows
it at once instead of a bound later; `:827`'s Prune now answers as pruned. Node helper `automate`
takes `unmet`, `ran` takes a deadline.

## What ran

All at the final product code (`4b59d344…`), the node files and the last steps under the lock.

- `vitest run test/automaticServiceHistory.test.ts`: 61 passed (53 before, 8 new); with
  `test/accountSessionBridge.test.ts` before the last case was added: 79 passed.
- `node --test test/account-history/automation.test.mjs test/account-history/race.test.mjs`
  (15:11:57 to 15:13:18): 27 passed, 1 failed, my test's count (`admits` includes B's Verify by
  hand). Fixed in the test; that case alone (15:15:16 to 15:15:18): passed.
- 15:15:48 to 15:18:52: the variant pass with the node control; `vitest run` of
  `automaticServiceHistory`, `accountSessionBridge`, `historyCommandSteps`, `reductionInputCut`,
  `sendPathWalks`, `seam`: 183 passed; `pnpm build`: passed; the packaged `automatic-history` spec
  once: **2 passed in 1.6 min** (42.0 s, 47.5 s). Logs in `runs.log.gz`.
- `tsc -b --noEmit`, `oxfmt --check`, `oxlint` on the changed files: clean.

## Decided without asking

- What the recheck compares (above), and that a hint during a running command is answered by the
  same recheck before the next command. The brief asked both that a hint while a command runs behave
  as today and that a device's own change not restart its sequence; the service writes the own
  notification in the commit's microtask, so it arrives while the command runs, and only a recheck
  meets both. What stays as today: the command is never cancelled, its answer is used, and the hint
  gets its look.
- One recheck per command: a hint during a recheck does not ask for a second before the command.
- A recheck is not one of the three actions; each was caused by a hint, which caused an inspection
  before too.

## Found and left

- A recheck is still a full inspection (two signed reads with snapshot bodies); a catalog-only read
  (AUTO-HIST-H1's open item) would make every hint cheaper.
- A Resume answer of "too large to send" has no `saved`, so if a hint comes before the discard that
  follows it, the recheck differs and costs a bound (rare; phase 590's path).
- The 22-command spread phase 583 measured was not re-measured; no lab run.

## Not established

How often the recheck matches in real sessions; whether the renewal and re-subscription now cost
nothing measurable on a device. No lab or real-device run.

## Fixed at review (found by the coordinating session)

**What was wrong.** A hint that arrived during a recheck was still waiting for its look when the
action after that recheck failed, yet the failure waited for another event (`waitForEvent = event
=== asked`, `asked` taken after that hint). If that hint was another device's change and the action
failed on it, nothing was due until some later, unrelated hint: a real change could be missed.

**The fix** (`automaticHistoryMaintenance.ts:514-527`): a failed command waits for an event only when
no hint is still waiting for its look: `waitForEvent = !unanswered`, with `unanswered` the value of
`needsInspect` read before the catch sets it. An inspection clears it as it starts and a hint sets
it, so it is false exactly when every hint so far has been answered by an inspection. It agrees with
`event === asked` in every other case: a failing inspection with or without a hint during it, an
action failing with no hint since its sequence's inspection, a hint during the failing action, and a
recheck that answered a hint with nothing since. The event counter, now unread, is removed (`:183`,
`:570`).

**Ran at review:** the coordinating session's file (five added cases, sha256 c5155454…, copied in
unchanged): 66 passed. The twelve variants and the control once against it (`variants-review.log`):
12 of 12 caught, W12's anchor moved to the new line. oxfmt, oxlint, `tsc -b --noEmit`: clean. No node
file, browser or lock, as asked.

## At review

By the coordinating session, 2026-11-29. The flag stays off. No product sentence.

**Read.** The scheduler's whole change against phase 590's file, with the run loop around it. The rule is the brief's; what a recheck compares, one recheck per command and treating a hint during a running command the same way are the builder's choices, and they hold up by reading: a command never trusts the look that chose it (Create, Verify, Resume, Discard and Prune each read and check the catalog themselves), so the recheck only decides timing.

**One defect, found by reading and confirmed by a failing case, fixed by the builder in this phase.** A hint that arrived while a recheck ran was still waiting for its look when the action after that recheck failed. The failed action then waited for another event, because the code asked only whether a hint had come since the action began. So: another device changes the catalog while this device rechecks; the recheck still shows the old catalog; the paused action follows, meets the change and fails; and the scheduler does nothing until some later, unrelated hint. Before this phase that hint ended the sequence before the action ran. The fix: a failed command waits for an event only when no hint is still waiting for its look (`waitForEvent = !unanswered`, where `unanswered` is `needsInspect` read before the failure sets it; `src/account/automaticHistoryMaintenance.ts:516-527`). The builder checked it against every earlier case, agreed, and removed the event counter, which nothing read any more.

**Own wrong variants.** Seven (R1 to R8, no R5), written from the code before reading the builder's script (`review-controls.py.txt`; after the fix R1's edit was moved to the fixed line, the variant being the same). The delivered tests caught three. Four passed them (`review-controls-first.json`):

| Variant | What it does wrong | Now caught by |
|---|---|---|
| R1 | A failed command always waits for a new event, also when a hint came while it ran | "a hint while an action runs that then fails re-arms it" |
| R2 | A hint during a recheck whose action then has to wait gets no look before that action | "a hint during a recheck whose action then has to wait gets its own look" |
| R3 | The comparison leaves out a pending or saved snapshot that became too large to install | "a pending snapshot replaced by one too large to install … is a changed catalog" |
| R8 | A hint while a command runs also puts a recheck on the running sequence | "a hint while each action runs, the prune included, runs no action twice" |

R8 is the serious one: a prune's answer shows the catalog it was chosen from, so the recheck matched and the prune ran again, without end while hints kept coming. **Five cases added** to `test/automaticServiceHistory.test.ts`, titled "phase 592, at review": the four above and the defect's. On the final code all seven variants are caught (`review-controls-final.json`). The first run of the new cases on the code as first handed back is `review-first-run-of-new-cases.log`: the defect's case failed, the other four passed.

**Merged** into the main working copy. The builder's five files replaced the main copy's, which were the builder's base byte for byte; after the fix, the product file and the record again (`review-sha.txt`).

**Run again,** on the merged and fixed code: The scheduler's unit file, 66 passed; with the session bridge's file, the history command's and the three other files that read product source text, 188 passed. The two node files that drive the scheduler against the real service (`test/account-history/automation.test.mjs`, `race.test.mjs`): 28 passed, none failed, the three phase 592 cases among them. After a fresh build, the packaged automatic-history file: 2 passed (1.5 minutes).

**Not run again:** the builder's twelve variants (it ran them again after the fix). No lab run: the lab gate's spread of start times is not re-measured. The full unit suite runs once before merge, by the operator's decision.

**For the operator.**

1. **This amends two recorded rules** (phase 126 and phase 580: a hint was "newer control evidence" that ended a sequence). Now only a look that shows a different catalog does. The coordinating session set that rule in the brief, on your instruction to continue through the automatic-history work; it is yours to overrule.
2. **A hint during a recheck does not get a second look before the action when the action can start at once.** It gets it before the next action, or after a failure. That is the builder's choice, so that hints cannot hold an action off; the action checks the catalog itself.
3. **Each recheck is a full inspection** (two signed reads). A cheaper catalog-only read is in the backlog.
4. **Not measured:** how much sooner sequences finish in the lab. The lab gate has to run again in any case (phase 588's finding).

**Files added at review:** `review-sha.txt`, `review-controls.py.txt`, `review-controls-first.json`, `review-controls-first.log`, `review-controls-final.json`, `review-controls-final.log`, `review-first-run-of-new-cases.log`, `review-runs.log.gz`. `for-decisions.md` and `for-backlog.md` are kept as the builder wrote them; their text is merged into `docs/decisions.md` and `docs/product-backlog.md`.
