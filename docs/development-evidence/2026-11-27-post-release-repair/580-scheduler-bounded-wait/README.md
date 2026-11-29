# Phase 580: the automatic history scheduler starts after a bounded wait under continuous typing

Step S6 of investigation 569i. Built on `06e26af1d` (phase 578). The worktree was made at
`60413e4c8` (main) by mistake and switched to `06e26af1d` on the coordinating session's
instruction before any work. `VITE_ACCOUNT_HISTORY_AUTO` stays off. No product sentence, view,
stored format, wire message or service change.

## The rule as built

A due automatic command starts at the first moment when, on top of the scheduler's own clocks
(the retry backoff, waiting for an event after a failure, halted, closed):

- it is at least ten seconds since the owner opened (`SERVICE_HISTORY_OPENING_MS`), and
- **either** ten seconds have passed since the last input and every condition holds (the rule
  before this phase), **or** it has been due for `SERVICE_HISTORY_BUSY_WAIT_MS` (one minute) and
  every *kept* condition holds.

"Due since" is the first scheduling look that found work due; for each later command of a
sequence, the end of the one before; after a retry backoff, the backoff's end. Input never moves
it; a hint does not either. Input or busy sync between two commands now pauses the sequence (it
keeps its next command) instead of ending it; a hint still ends it and asks for a fresh
inspection, as before. Nothing in the scheduler can stop a command once started: it holds no
handle to it, and `running` is cleared only when the command's promise settles.

**The bound, one minute: the builder's proposal, for the operator to confirm.** It is not a
measurement. Ten to twenty seconds would start most automatic work in the middle of typing that
was about to pause anyway, and so give up the preference for quiet. Five minutes or more would
mean a short session of steady typing (a phone opened for two minutes) never gets its history work
done. One minute still lets the usual ten-second pause win, delays work that is due at most once
an hour by at most a minute, and matches the scheduler's other clock (the 60 s retry). Starting
under input costs the command speed, not the input: since phase 575 it runs beside sync, and since
phase 578 its requests take only what sync leaves. The same minute applies between commands, so a
full Inspect, Create, Prune under steady typing takes about three minutes plus the commands. An
alternative the operator may prefer: no wait between commands once a sequence has started.

## Readiness, condition by condition

Moved from `accountReceive.ts` into `automaticHistoryUnmet` (`automaticHistoryMaintenance.ts:39`),
same meaning; the owner now passes its raw terms (`accountReceive.ts:4370`).

| Condition (owner term) | Rule | Reason | Event that wakes the scheduler | Test, variant |
|---|---|---|---|---|
| `sync`: both lanes idle, offline, blocked or closed | **relaxed** once the bound is over | the queue-holding reason expired (575); pacing keeps sync's share (578) | sync status (`:4554`), before the bound only | T4; V6, V7 |
| `visible`: page not hidden | kept | brief default; a hidden page can be suspended | `visibilitychange`, wired as input | T5, T8; V4, K1, W1 |
| `gate`: `gate() === 'ready'` | kept | offline, closed or under storage pressure no command can run | workspace status; `online` (a hint) | T5, T8; K2 |
| `login`: no passkey needed | kept | the owner never prompts | network-login change (a hint) | T5, T8; K3 |
| `durable`: durable workspace and `pendingItems === 0` | kept | brief default. `pendingItems === 0` is implied by `durable` (`admissionQueue.ts:330`, `:344-346`), so it is no separate gate; kept as composed | workspace status (a durability barrier publishes it) | T5, T8; K4, V12 |
| `history`: no history command in flight | kept | one history command at a time | the command's end (`:4103`) | T5, T8; K5 |
| `removal`: no local-history removal | kept | one storage-heavy owner action at a time | **new**: the removal's end (`:4217`) | T5, T9; K6, W2 |
| `retention`: automatic local reduction not running | kept | no overlap with reduction | its status | T5, T8; K7 |

Nothing was removed. While a kept condition fails no timer is set (no polling, T5 and V11); once
the bound has passed, the event that restores it starts the work at once.

## What changed

- `src/account/automaticHistoryMaintenance.ts`: the two constants (`:17`, `:22`); the condition
  names and `RELAXED` (`:25`, `:36`); `automaticHistoryUnmet` (`:39`); `observe()` now returns
  `unmet` instead of `ready`; `openedUntil`, `dueSince`, `turn` (`:131`, `:136`, `:139`);
  `due` and `startAt` (`:239`, `:248`) replace `eligible`; `schedule` (`:257`) sets no timer while a
  kept condition fails; `attempt` (`:341`) resumes a paused turn and pauses between commands
  (`:399`); a hint drops a paused turn (`:480`).
- `src/crdt/accountReceive.ts`: the observation (`:4370`) and one wake at the end of a removal
  (`:4217`). Nothing near phase 579's lines.
- `docs/account-service-history-automatic.md`: amended under "Owner and policy" and blocker 1.
- Tests: `test/automaticServiceHistory.test.ts` (fixture plus nine cases, `:704` to `:860`). One
  line each in `test/accountSessionBridge.test.ts` (`:646`, `:701`), `test/historyCommandSteps.test.ts`
  (`:1746`) and `test/account-history/automation.test.mjs` (`:40`): `ready: true` becomes
  `unmet: []`, the new shape of the same answer.

The 27 existing cases of `test/automaticServiceHistory.test.ts` pass unchanged; only the fixture
changed (`unmet` instead of `ready`, and a log of when each command ran). One case's name, "input
and newer control evidence stop the action chain", is now half true: input pauses the chain, the
hint in that case is what ends it, so it still passes as written.

## Tests and the variants they catch

| Test (`test/automaticServiceHistory.test.ts`) | Trips | Caught |
|---|---|---|
| T1 `:704` a card every 0.4 s (sync busy 300 ms of each 400, not durable 50 ms), then keystrokes alone, ten minutes, work due | each command starts within 60.0 to 60.4 s of becoming due; Inspect, Create, Prune all run; one at a time; each lasts its full time | C0, V1, V2, V5, V7 |
| T2 `:737` 20 s of typing, then quiet | starts 10 s after the last input, the next two at once | V8 |
| T3 `:753` the first ten seconds, with a hint and a refresh at 1 s | nothing before 10 s | V3 (also two old cases) |
| T4 `:765` sync busy throughout, no input | nothing before 60 s; then Inspect; Create 60 s after it | V6, V7 |
| T5 `:779` each kept condition failing for three minutes | no command, no timer; its event starts it at once | K1 to K7, V11 |
| T6 `:798` a three-minute command under typing, a hint, the bound passing | runs alone to its end; its answer is used; the hint's fresh Inspect follows within the bound | V5 |
| T7 `:817` a hint while a sequence is paused | a fresh Inspect within the bound from the last command's end, not from the hint | V9, V10 |
| T8 `:831` the composition | each owner term names exactly its condition | V4, V12 |
| T9 `:860` the owner's source text | the same terms are passed; each kept condition's event calls the scheduler | W1, W2 |

Variants (`variants.mjs`, results in `evidence.json`): C0 no bounded wait (the rule before this
phase; control: nothing ever starts), V1 bound from the last input, V2 bound for the first command
only, V3 start in the first ten seconds, V4 hidden page passed at composition, V5 input declares a
running command idle, V6 sync waived before the bound, V7 sync kept after it, V8 no quiet start,
V9 a hint leaves a paused turn going, V10 a hint pushes the bound, V11 a timer while a kept
condition fails, V12 durable without the empty queue, K1 to K7 each kept condition waived after the
bound, W1 the owner passes a fixed visibility, W2 the removal's end wakes nothing. **22 of 22
caught**, each against `test/automaticServiceHistory.test.ts` only.

## What ran

`vitest run test/automaticServiceHistory.test.ts`: 36 passed (27 old, 9 new), 0.2 s.
`vitest run test/accountSessionBridge.test.ts test/historyCommandSteps.test.ts`: 70 passed.
`node --test test/account-history/automation.test.mjs`: 9 passed. `tsc -b --noEmit`, `oxfmt
--check` and `oxlint` on the changed files: clean. `pnpm build`: passed. Nothing else.

## Browser

Once, at the final code, after `pnpm build`, under the shared lock (taken 11:35:58 after phase 581
released it, released 11:38:27 by the script's `trap`): `playwright test --config
playwright.packaged-account.config.ts` with `automatic-history.spec.ts` and `history.spec.ts`.
**5 passed in 2.5 min** (`packaged.log.gz`): automatic-history `:117` 25.9 s and `:159` 37.7 s,
history `:24` 15.6 s, `:65` 34.8 s, `:203` 29.0 s. The automatic-history spec patches the
scheduler's source by six anchors, each required exactly once; all six are unchanged. These cases
run in quiet, so they exercise the quiet start only, not the bounded one.

## Decided without asking

- One bound for the first command and each next one, counted from the previous command's end.
- A paused sequence keeps its next command while a kept condition fails, a hidden page included;
  only a hint or a failure ends it. The command checks the catalog itself; a hint arrives when
  another device changes it.
- `pendingItems === 0` stays inside `durable` rather than being relaxed: relaxing it alone would
  change nothing, since `durable` implies it.
- No status field. Every status change of this scheduler wakes local reduction
  (`accountReceive.ts:4393`), and local reduction treats a wake during its attempt as a new event
  and tries a transient refusal again (`automaticLocalRetention.ts:623`). A field naming the
  conditions that hold a start would change while reduction runs and turn those into retries. The
  lab can still time starts from `phase`; it cannot tell "idle, nothing due" from "idle, held by a
  kept condition".
- The end of a local-history removal now calls the scheduler (the only kept condition without an
  event of its own). While automatic reduction runs, its own condition still holds the start, so
  the call changes no status and wakes nothing else.

## Found and left

- **HIST-TURN-HELD says S6 has to settle** whether a command gives up the owner's turn while it
  waits for the allowance. This step's brief moved that to S7 and forbids changing how a command
  runs, so it is not settled here. The new rule makes it newly reachable: automatic commands now
  start under steady typing, where staged handoffs from two lanes and sync's use of the allowance
  are highest, so a command is likelier to hold the turn longer, and local reduction (which starts
  in the next quiet) waits behind it.
- A paused turn shows `waiting`, not `running`, so automatic local reduction may now run between
  two commands of one turn. Each still waits for the other to finish before it starts.
- `durable` holds only between writes. Under typing, its change publishes workspace status, which
  wakes the scheduler, so the bounded start lands in the next gap (T1 models gaps of 350 ms in each
  400). Whether a browser under a card every 0.4 s gives such gaps is not established.

## For S7

- Whether cards typed during an automatic Create, Verify and Prune arrive in time in a browser, at
  0, 50 and 150 ms, with the commands started by the bound (about 60 s into typing).
- How long a command holds the owner's turn under typing, and how many local-reduction
  preparations its saves interrupt (HIST-TURN-HELD, HIST-SAVE-INTERRUPTS-REDUCTION).
- The long holds under heavy sync (one request a second, or one in ten seconds, at the floors).

## Not established

That one minute is right (no measurement of how often people pause for ten seconds), and any
browser timing of the bounded start (the packaged cases run in quiet, at a few uploads).

## At review

By the coordinating session, 2026-11-29. The flag stays off. The one-minute bound is the builder's proposal and awaits the operator.

**Read.** The scheduler's diff and the owner's two changes, first in the builder's copy while it was finishing and again as merged. As the record says:

- A command already running is never touched: the loop only decides whether the next one starts.
- A close during a command still ends the sequence at once (the check after each command's answer is unchanged).
- The readiness check moved into `automaticHistoryUnmet` with each term as the owner had it; only quiet sync is waived, and only once the bound is over.
- While a kept condition fails no timer is set; the owner's existing status listeners, and the one new call at the end of a local-history removal, bring the scheduler back.

**Own wrong variants.** Six (A1 to A6), written from the code before reading the builder's script (`review-controls.py.txt`, `review-controls.json`): the delivered tests caught four. Two passed every test:

| | Variant | What was missing |
|---|---|---|
| A1 | After a retry backoff under busy sync the command starts as the backoff ends, not a bounded wait after it | The record says the wait counts from the backoff's end; no case had a failure under busy sync |
| A4 | A sequence runs five commands, not one inspection and at most three actions | The limit of four commands a sequence had no case of its own, before this phase or after, and the count now has to survive a pause |

**Cases added,** two, in `test/automaticServiceHistory.test.ts`, titled "phase 580, at review": after a retry backoff under busy sync the retry starts one bound after the backoff ends (fails under A1); a sequence that pauses before every command still stops after its fourth, and what is due next starts with a fresh inspection (fails under A4). Both variants fail them (`review-controls-second.json`). No product code was changed at review.

**Merged** into the main working copy on top of phases 579, 582 and 581, which were not in the builder's copy. The diff applied unchanged and the files' hashes are the hand-back's where no other phase touched the file (`review-sha.txt`); `accountReceive.ts`, `accountSessionBridge.test.ts` and `historyCommandSteps.test.ts` also carry phase 579's changes. The construction registry's line for the label in `accountReceive.ts` moved from 977 to 978 with the new import line.

**Run again,** on the merged code: `test/automaticServiceHistory.test.ts`, 36 passed as handed back and 38 with the added cases; with `test/accountSessionBridge.test.ts` and `test/historyCommandSteps.test.ts` (which now also hold phase 579's cases), 114 passed; the node file `test/account-history/automation.test.mjs`, 9 passed. A fresh `pnpm build` of the merged code and the packaged `automatic-history` file once under the shared lock: 2 passed in 1.2 min (`review-packaged.log.gz`). Both cases run in quiet.

**Bookkeeping at review.** The runtime census was recorded again (532 sources; the scheduler has no domain label and no cryptographic call), with the registry line above. The inventory still has 787 test files, 781 required; the plan 1,151 obligations, 574 unresolved; the reviewed general-test case count stays 3,152 (the scheduler's test file is not in that selection). The nine checks passed on the tree as saved.

**Not run again:** the packaged `history` file (phase 579's review ran it; this phase does not change it), the builder's 22 variants. The full unit suite runs once before merge, by the operator's decision.

**For the operator.**

1. **One minute.** A due automatic command now waits at most one minute for a ten-second pause in typing, then starts anyway. The builder proposes it and says it is not a measurement. The same minute applies between the commands of one sequence, so Inspect, Create and Prune under steady typing take about three minutes plus the commands. The alternative it offers is no wait between commands once a sequence has started.
2. **What this does not show.** No browser has run the one-minute start: the packaged cases run in quiet. Whether typing is held, whether cards arrive in time, and how long a command holds the owner's turn under typing are for the lab gate that follows (S7). The builder notes the new rule makes the long holds of HIST-TURN-HELD easier to reach, since commands now start while sync is busiest.
3. **Local reduction can now run between two commands of one sequence,** because a paused sequence shows as waiting. Neither starts while the other runs.

**Files added at review:** `review-sha.txt`, `review-controls.py.txt`, `review-controls-first.json`, `review-controls-first.log`, `review-controls-second.json`, `review-controls-second.log`, `review-packaged.log.gz`. `for-decisions.md` and `for-backlog.md` are kept as the builder wrote them; their text is merged into `docs/decisions.md` and `docs/product-backlog.md`.
