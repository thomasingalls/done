# Phase 575 — A history command runs beside sync

**Security review: pending.** This step changes how a device coordinates writes to its own saved history, so it gets a security review before it is released (Codex reviewed the earlier steps at the operator's request). Nothing is released or deployed. `VITE_ACCOUNT_HISTORY_AUTO` stays off.

Create, Verify, Resume, Prune and Discard each used to run as one task in the storage queue that sending and receiving share, so a device synced nothing until the command ended: 10 to 52 s at 2,207 uploads in the lab. Now:

- **The command runs outside the storage queue,** in the owner's network task, as receiving's network work does. It enters the queue only for its short storage steps: opening the source, checking custody, the first progress load, and each save. Sending and receiving run between them. All five commands, manual and automatic, go through one runner and one coordination.
- **A save that meets a received update still being handed to the editor waits for its own turn,** outside both queues, and then runs once. Nothing runs a command again as a whole any more.
- **One history command or local baseline change at a time per owner,** and an owner-scoped lifetime for each command that every authority change and local reduction retires before it can yield. A retired command ends as "the account moved", which automatic maintenance treats as a race to look at again later.
- **Every new wait stops** when the owner closes or the command is retired, and a stopped request no longer waits out the login's access or another request's grant.
- **A progress load is answered from memory** while custody is unchanged, so a single-device Create has 9 storage steps where it had 26.
- **What a person can notice:** sync keeps going during a manual command. Nothing else in the manual flow changes; no product string is new.

**In the lab at 2,207 uploads,** a card typed on either device during Create or Verify reached the other in 0.5 to 0.6 s at 0 ms and 0.6 to 0.8 s at 50 ms, where the code before took up to 10.4 to 10.6 s. Two things remain at 0 ms: the admission moment the operator accepted for now (one card per Verify, 1.8 to 1.9 s), and one sync 429 per Create or Verify, which delays a card by a second, until reads are paced (S4). Each history storage step held the queue for 25 to 93 ms.

## Why this step, and who decided

The operator, 2026-11-27, in their words:

> "we need automatic history reduction for synced devices to be a priority"

> "it's important to me that we don't create an unskippable pause on user input if we're running maintenance tasks automatically"

Asked whether to fix the pause before any other automatic-history step, they answered:

> "Yes, pause fix next"

On 2026-11-28 the operator adopted the investigation's recommendations ("i'm happy to adopt these recommendations") and its order ("looks good to me"). Two bear on this step: hold the content keys and the signing key outside the shared queue during a snapshot, as receiving already does; and accept the remaining 1.5 to 2.2 s moment at publish, admit or prune for now, and note it. The operator also had Codex review the plan before coding. **This step is built to that review (`plan-review-codex.md` in the phase 569 record, its device part), not to the lab prototype.** That is the coordinating session's choice, recorded in `docs/decisions.md`.

The coordinating session set the scope (its brief): this is the plan's S3; pacing history reads (S4), progress text (S5), the scheduler starting under continuous typing (S6) and the lab gate (S7) are not. The review's five device findings are requirements, each with a design answer and a test that fails without it; no service, stored or wire format change; no new product string; no logging; no unbounded wait or fixed-count polling. Everything else here is this agent's choice, listed under "Decided without asking".

**Base:** `31b385e37c0f13b38e70e5010f19f839f035eab2` (phase 574; tree `f2974b18e7bbfaeea8d014dc452e4b6748c4f61d`), branch `claude/history-size-and-sending`, worktree `l2-onboarding-863db1`. Nothing was staged, committed or pushed.

## What changed

Six product files. Line numbers are at the tip as handed back.

| File | What |
|---|---|
| `src/crdt/historyBesideSync.ts` (new, BS) | the owner's coordination: the per-owner turn, the command lifetime, the write's turn, the steps |
| `src/crdt/accountReceive.ts` (AR) | wiring: the history entry, the custody refresh moved to owner scope, the retirement sites, the baseline entry points, the scheduler's retry rule |
| `src/crdt/historyCommand.ts` (HC) | progress loads answered from memory; a save returns what it read back |
| `src/crdt/historyOwner.ts` (HO) | the native save returns what it read back |
| `src/crdt/historyReceiveFence.ts` | `afterReceivedHandoffs` removed; the `HistoryReceivePending` class stays for its code and sentence |
| `src/account/scopedTransport.ts` (ST) | a stopped request stops waiting for login access and for another request's grant |

`runHistoryMaintenance`, `readHistorySource`, the checkpoint primitives, the verifier and the account service are not touched. No stored or wire format, message, route, schema or product string changes. No logging, environment switch, test hook or counter was added.

### How a command runs now

`devices.history(command)` (AR 3561–3576, with its comment) is `historyTurns.command(run)`. The coordination (BS 204–221):

1. starts a network task (`runNetworkTask`), which holds the owner's lifetime but not the storage queue;
2. waits for the owner's turn (`acquire`, BS 74–91): first come first served, the wait stopped by the network task's signal;
3. begins a lifetime for this command (`begin`, BS 93–121);
4. runs `runHistoryCommand` with steps (BS 153–201) that put each storage step in its own `runCaptureTask`;
5. on any failure, if the lifetime was retired, ends with the lifetime's refusal instead (BS 214);
6. ends the lifetime and gives up the turn.

A read step (BS 169–173) is one queued task: the owner's fresh authority check (`assertCurrent`), the lifetime check, then the step's storage work. A write step (BS 174–193) is described under finding 1. The liveness check between steps (`guard`, BS 165–168) checks the network task and the lifetime. The command's signal (BS 154) is the network task's signal and the lifetime's together.

Phase 569's `runHistoryCommand` is unchanged apart from loads and saves (HC 351–380). Its key handling is unchanged: the opening step's copies are erased in its `finally` (HC 452) on every exit.

### Finding 1 — a busy write waits for its own turn; the command never starts over

**The review:** the old retry (`afterReceivedHandoffs`) ran the whole command again when a receive was busy; in a split command that can start a fresh Create after an admission committed.

**The design.**
- `afterReceivedHandoffs` is gone (`historyReceiveFence.ts`), and `runHistory` (AR 4072–4088) runs the command once, after the durability barrier it always waited for. No history step throws `HistoryReceivePending` any more, so the scheduler no longer counts it as retryable (AR 4362).
- A read step never waits for received updates: it does not change the custody the receive owner expects, so a staged handoff stays valid. Only a write does, because its refresh replaces the expected custody record a staged handoff was checked against.
- **A write waits for its turn outside both queues** (`turn`, BS 123–151). If no handoff is pending it queues its storage task at once. Otherwise it waits until the receive owner applies the last pending one: `applied` (AR 2412–2420) calls `historyTurns.handoffSettled()` right after `pendingPromotions--`, and the waiting write queues its storage task synchronously in that call. So its task is ahead of any receive commit that is not yet queued: that is the reserved turn. Its place in the storage queue is the reservation; there is no fixed count, no timer and no polling.
- **Inside its task, the write checks again** (BS 180–182): after the authority and lifetime checks it yields one macrotask (`settle`, BS 51), so that whatever the task before it started has run (the Worker's empty read stages its handoff right after its `status` task; the fenced route stages right after its operation), then reads `pendingPromotions`. If one is pending the task does nothing and returns; the write waits for the next turn. Its work runs once, in the task that found none pending.
- **Its custody refresh** (`refreshHistoryCustody`, AR 1062–1102, moved unchanged from the old history entry to owner scope) runs in that task's `finally` (BS 185–188), after a save that succeeded or failed, as the review asked ("refresh expected custody even when a shared nonce reservation committed but the subsequent save failed"). A read step never refreshes.
- **Why the turn ends.** A receive is one flight at a time per lane, and a lane's next commit cannot be queued while its own handoff is pending; when the last pending handoff is applied the write is queued ahead of every commit not already queued. A retry happens only if a handoff was staged between that moment and the write's in-task check, by a commit already in the queue or by the continuation of the task just before it. Each lane can do that at most once per turn. A pending handoff that is never applied means its finish failed, and every failing finish closes the workspace or the carrier (`admissionQueue.ts` 1142–1156; the acknowledged route's failure callback, AR 2464–2467), which stops the wait. An authority change retires the command, which also stops it.
- **An uncertain admission is reconciled, never a new Create.** The command is never run again by the coordination. A lost admission or publish reply leaves the exact saved attempt, as before: Create then refuses ("Resume or cancel the retained checkpoint first", `history-finish-saved`) before it replays, publishes or admits anything; inspection says `resume`; Resume sends the saved bytes again and finishes. `runHistoryMaintenance` is unchanged; the tests below show it through the new composition.

### Finding 2 — one command per owner, and the command sees every change that matters

**The review:** a fence on `handoff`, `base` and `expectedRecord` does not see local reduction retiring the read era; manual commands are only counted; membership installation writes its marker before it replaces `base`.

**The design.**
- **One turn per owner** (BS 59–91, 222–238). Every history command takes it, manual or automatic, since both come through `runHistory` and `devices.history`. Every local baseline change takes it too: the composed owner's five entry points (`removeLocalHistory`'s commit, `dryRunLocalRetention`, `advanceLocalRetention`, `replaceLocalBaseline`, `installLocalBaseline`; AR 4159, 4204, 4222, 4236, 4249) wait for it with `historyExclusive(carrier.signal, …)` **outside** their admission fence, then call the inner install with `leased`. The inner `installLocalBaseline` (AR 1343–1362) is also reachable from the Worker's baseline route, which already holds a fence a waiting history write may need; there it takes the turn only if it is free (`tryExclusive`, BS 232–238) and otherwise yields with the existing `activity-or-journal` skip, so it cannot deadlock. Reduction's preparation stays outside the turn: it is read-only and already yields to any queued storage task.
- **An owner-scoped lifetime per command** (BS 93–121). `historyTurns.retire()` aborts it with the account-moved refusal. It is called synchronously, before the first await that could let the command's off-queue work run, at every site that changes authority, custody or the local baseline:
  - successor adoption, once it knows it will install (AR 2737);
  - membership installation that changes generation, before it suspends capture and sets `handoff` (AR 2902), and otherwise before it reads custody to write its marker (AR 2929), so before the marker is written and long before `base` is replaced;
  - device removal, before it sets `handoff` (AR 3586);
  - both local reduction sites, just before `retentionReads.begin()` (AR 1242, 1302);
  - a failed custody refresh, before it sets `handoff` and closes the carrier (AR 1097).
  Owner close needs no call: it aborts the network task's signal.
- **Every step checks the lifetime as it starts** (BS 158–162), so a step queued before a retirement does nothing once it runs; `guard()` checks it between steps; and the command's signal includes it, so its requests and waits stop at once.
- Ordinary received content advances without touching the lifetime: receive commits and handoffs never retire it.

### Finding 3 — an authority change ends with the scheduler's recoverable outcome

The lifetime's refusal is `new HistoryAccountMoved('history-authority-changed', 'History source authority changed')` (BS 46–47): a code and message history already had. Whatever stopped a retired command (an aborted request ends as `HistoryTransportUnavailable`, an aborted replay read as a `history-stopped` refusal), the command ends with that refusal (BS 214). The scheduler's `raced` predicate is unchanged (`cause instanceof HistoryAccountMoved`), so automatic maintenance looks again on a later event; a page-requested command keeps showing the code's existing sentence.

### Finding 4 — stopping reaches every wait, and nothing sent is assumed lost

- The new waits stop on the network task's signal (owner close) and on the lifetime (retirement): the turn (BS 76–90), the write's turn (BS 139–150), and a step queued behind other tasks (its task checks the session when it starts, and the step checks the lifetime).
- **Tokens:** a stopped request no longer waits for the login's access or for a grant another request is acquiring (`until`, ST 118–138, used at ST 343 and 368). Before, those two awaits ended only when the shared work settled, so stopping a history command could wait out another request's grant (up to its 10 s limit). The capacity backoff already stopped on the signal (ST `#post`).
- **Pacing** does not exist yet (S4).
- **A request already sent** is not assumed lost: a lost publish or admission reply leaves the exact saved attempt, which Resume reconciles (finding 1). Prune saves nothing first; the next inspection reads the authenticated catalog, as before.

### Finding 5 — key copies bound to the owner and the command, and erased on every exit

The command holds its key copies only in `runHistoryCommand`, which erases them in `finally` (HC 452) however it ends. The command runs in the owner's network task, so the owner's close waits for it (the session drains tracked work before it disposes) and aborts it first; a retirement aborts it too. The new waits come after the opening step's copies exist, so each test below that stops a command in one of them also checks every copy is zeroed and the signing key dropped. The opening step's handover is unchanged from phase 569 (`keptFrom`).

### Progress loads from memory, and what each step costs

The coordinating session's review of phase 569 asked that this step not reopen custody for a progress load. `runHistoryCommand` (HC 351–380) remembers the progress it last read in a load step, or read back inside its last write step, with the custody that step saw. While the owner's custody is still that very object, a load is answered from memory after `guard()`. The coordination's `custody()` (BS 196–199) returns the custody the command's latest step saw, at its start or after a write's refresh, and a value equal to nothing once the owner's custody is anything else, so a change made after a step ended forces the next load into a step. The native save now returns what it read back in the same step (HO 47–52).

Why it is sound: only this command writes its progress (one history command per owner); once the owner is open only history's own refresh replaces the expected record, and every other change to custody in the owner retires the command first, so the next memory load's `guard()` throws; each save still compares with custody and reads it back inside its own step.

What each step costs now is under Measurements: 25 to 93 ms of queue time a step on this desktop, from the Worker's own records.

## Where the review, the brief and the code differ

- **The review's reservation "against subsequent handoffs, including empty handoffs"** is met by queue order, not by refusing or delaying a receive. A receive's handoff is staged synchronously after its storage work (inside its commit task, or right after its task on two Worker routes), so a reservation could not refuse it without closing the carrier, and a gate that made receive commits wait would hold admission fences a waiting write may need. Instead the write queues its task at the moment the last pending handoff is applied and checks again inside it.
- **The brief's "local reduction retiring the read era mid-command"** cannot happen while the turn holds: every reduction entry waits for it. The retirement at `retentionReads.begin()` is kept as a second line, and the test drives it directly.
- **A dry run of local retention** also retires the read era (AR 1302 covers it), so it takes the turn like an install.
- **The investigation's "every step starts with `assertCurrent` and the fence; every write ends with `refreshCustody`"** holds; the fence is the lifetime, not a comparison of three fields.

## Tests

The operator's standard: a test is "designed to trip the condition we're looking to guard against, and to use histories of large enough size if that's a factor". Size is a factor here, since the pause grew with history. Each case below names what it trips and the variants that fail it (section Variants).

### `test/historyCommandSteps.test.ts` (38 cases, was 19; about 15 s, 4.7 s of it the 2,207-position case)

The phase 569 harness is unchanged at its core: the real runner with its real timeline check, transports, cold replay, checkpoint work and `runHistoryMaintenance`, on a real single-device account with signed service pages and signed delivery pages. Only storage is fake, and each storage operation refuses to run outside a live step. Phase 575 adds:

- **The production composition** (`besideSync`): the coordination accountReceive.ts uses (`createHistoryCoordination`), given a FIFO queue with the semantics of accountCapture's `run` as its storage port, a network task, an authority-check port, a refresh port that replaces the "expected custody" token as `refreshHistoryCustody` replaces `expectedRecord`, and a `pendingPromotions` counter with `stage` and `apply` (apply calls `handoffSettled`, as the owner does). Only the queue, the tasks and the owner's checks are fakes.
- **Fixture hooks:** a request observer, a hook after the service applied an action, a reply lost after the service applied it, a held history exchange, and saved progress changed behind the command. The fake service now answers a retried publish or admission it already committed with that admission, as the real service does.

The 17 phase 569 and 571 cases that drive the runner with direct steps (no `custody()`, so every load is a step) pass unchanged. Two are changed: the old arm B is now named the control ("production until phase 575"), and the old source-text check of the one-task wiring is replaced by the new one (case 1 below).

| # | Case | What it trips | Variants that fail it |
|---|---|---|---|
| 1 | the live owner runs each history command through the one coordination, and every transition and baseline change retires it (source text) | the history entry is `historyTurns.command`, with no storage task, `pendingPromotions` or refresh of its own; the coordination's ports are `runNetworkTask`, `runCaptureTask`, `assertCurrent`, `refreshHistoryCustody`, `pendingPromotions` and `expectedRecord`; `applied` wakes a waiting write; nothing names `afterReceivedHandoffs` or `HistoryReceivePending`; manual and automatic both reach `devices.history` once; each of the seven `retire()` sites by its surrounding code; five `historyExclusive` entries and four `leased` calls; the Worker-route install takes the turn only if free | S1–S7 |
| 2 | production: each storage step is its own queued task, so a send and a receive run while a replay read is pending | the composition: with a replay read held, a send and a receive queued on the same FIFO finish within 2 s; one Create, every save in a step that refreshed after it, 9 steps: open, custody, load, 6 saves | W1, R2, M2 |
| 3 | at 2,207 positions, sync waits for one short step at most beside the command; as one queued task it waited for all of it (both arms) | a send queued every 10 ms during a real Create of 2,207 positions: the longest wait beside sync must be under a quarter of the command and under 500 ms; with the whole command one task (the composition before this phase) the longest wait must exceed 80% of the command. Measured: beside, 205 sends, longest wait 0.6 ms, command 2.05 s, 9 steps; one task, longest wait 1.93 s of a 1.94 s command, 26 steps. Also checks the admitted snapshot equals the accepted replay (phase 571) | W1, R2, M2 |
| 4 | a write that meets a staged handoff after an admission committed waits for its turn and saves once; the command is never started again | the reviewer's injection: a handoff staged the moment the service admits; 100 ms later the admission is still the saved attempt and a send runs; after `apply` the command finishes with sequence 1; exactly one Create's requests and one opening | W1, F1a, F1b, R2 |
| 5 | an admission whose reply was lost is reconciled by Resume and never becomes a new Create | the service commits, the reply is lost: the command fails with `HistoryTransportUnavailable`, the attempt keeps its admission; Create again refuses `history-finish-saved` after two catalog reads, before any replay or publish; inspect says `resume`; Resume sends one publish and finishes; one record at the service | F1g |
| 6 | a publish whose reply was lost is resumed with its exact saved bytes | the service holds the saved bytes as pending; Resume admits exactly those | F1g |
| 7 | a handoff staged just after the storage task before a write, outside any task, makes that write wait | a status-like task is queued as the publish reaches the service; the write after the reply queues behind it; its caller stages a handoff three microtasks after it ends, as the Worker's empty read does after `status`. No save may run, and no handoff may be staged during a save, while one is pending | F1a, F1b, F1c, F1d, W1, R2, M2 |
| 8 | neither a foreground task every tick nor a receive that stages and applies back to back can starve a waiting write | a send every macrotask, and a receive lane that stages in its commit, is applied a macrotask later, and queues its next commit at once (a range receive with the next page fetched), so no handoff is pending only between its final task and its next commit; the Create must finish within 20 s | F1a, F1b, F1e, F1f, W1, R2 |
| 9 | the command never holds the queue across a request | every exchange and replay read is sent while no history step holds the queue | W1 |
| 10 | two history commands at once, manual or automatic, run one after the other | a Create with a replay read held, then an inspect: no storage operation of the second before the first ends | F2a |
| 11 | a local baseline change waits for a running command, and a command waits for a running baseline change | `exclusive` during a Create starts only after the final save; a command during `exclusive` opens nothing; `tryExclusive` is refused meanwhile and granted after | F2a |
| 12 | local reduction retiring the read era mid-command ends it as an account move | `retire()` (what the begin sites call) with a replay read held: `HistoryAccountMoved`, `history-authority-changed`, within 2 s; no request, step or save after it; keys erased | F1g, F2b, F2d, F3b |
| 13 | membership installation writing its marker before it replaces the base | a queued task that retires, then awaits a held "marker write", then replaces the custody token: no request or step in that window or after; `HistoryAccountMoved` | F1g, F2b, F3b, W1 |
| 14 | a write queued behind a transition that retires the command does not save | the transition is queued as the publish reaches the service; the write after the reply queues behind it; the transition retires: no save after the publish | F2b, F2e, F3b, W1 |
| 15 | a retired command ends with the outcome that makes automatic maintenance look again later | that command's error, given to the real scheduler (`createAutomaticServiceHistory`, wired as accountReceive.ts wires it, fake timers): status `raced`, not halted | F2b, F2d, F3b |
| 16 | a command retired while a history exchange is in flight ends as an account move, not as a stopped connection | the publish held at the service, then `retire()`: `HistoryAccountMoved`, the saved attempt kept for Resume. Without the conversion it ends `HistoryTransportUnavailable`, which the scheduler counts as a connection failure | F2b, F2d, F3a, F3b |
| 17 | stopping reaches a wait for the turn | a baseline change waiting behind a command stops within 500 ms of its signal; a write waiting for a staged handoff stops within 500 ms of the owner's close, and of a retirement; nothing saved; keys erased each time | F1a, F1b, F2a, F2b, F2d, F3b, F4a, F4b, W1 |
| 18 | stopping reaches a request in flight that would never answer | a replay read held and never released; `retire()` ends the command within 1 s | F2b, F2d, F3b |
| 19 | progress loads come from memory while custody is unchanged; once it changes the next load is read and a changed progress refuses before any request | one real load in a Create; after the first save's step ends, progress and the custody token change behind the command: the save's own cold read is read in a step and refuses `history-local-progress` ("History progress did not persist"); the only request sent is the first `read:latest` | F1g, M1, M2, M3, R2, W1 |
| 20 | a write step refreshes custody even when its save fails, and no read step refreshes | the first save fails after "reserving a seal": one refresh, in that step only | F1g, R1, R2, W1 |

Cases 2 to 20 each also check erasure (phase 569's `erased`: every key array zero, every map empty, the signing key dropped), so E1 (nothing erased) fails every one of them; it is not repeated in the column.

### `test/account-sessions/scoped-client.test.mjs` (17 cases, was 16; one added)

**A request stopped while it waits for login access or for a grant another request is acquiring stops at once; the shared work goes on.** On the real scoped transport and service fixture: a first request begins the grant and its begin is held at the service; a second request joins that acquisition and its own signal stops; it must reject within 500 ms with its own reason, and the first must then finish. Then login access that never answers: a request stopped meanwhile must reject within 500 ms, and a later request succeeds. Fails under T1 and BASE.

### Changed and removed

- `test/automaticServiceHistory.test.ts` (27 cases, unchanged count): the phase 568 source-text check now reads the scheduler's retry rule as `cause instanceof HistoryTransportUnavailable` and checks that `accountReceive.ts` no longer names `HistoryReceivePending`. Fails under S7.
- `test/historyReceiveFence.test.ts` (5 cases) is removed with the helper it tested (`afterReceivedHandoffs`). Its cases pinned the whole-command retry this phase removes: retry after a pre-effect refusal, and a bound of three attempts. Cases 4, 5, 7, 8 and 17 above cover what replaces it.
- `test/local-baseline/history-handoff.ts`, the test-bundle probe that `test/local-baseline/removal-checkpoint.spec.ts` builds in, anchored on the removed helper and on the old pending check, so its build would fail. Its anchors move to `runHistory`'s durability barrier and the write's in-task check, and its expectations to the new behaviour: one start per command where the old retry made two, and no write's own check ever sees a handoff pending. **Not run:** that suite needs the local-baseline browser config, which fails on main for another reason (TEST-BROWSER-BASELINE).

### Other unit files that reach the changed modules

`pnpm exec vitest run` on the 16 unit files that import or read a changed module, with `test/accountSessionBridge.test.ts` and `test/automaticLocalRetention.test.ts` (18 files, listed in `evidence.json`): **268 passed** at the tip as handed back (`unit-related.log.gz`). They were not run at the base as a set: of them only `historyCommandSteps.test.ts` and `automaticServiceHistory.test.ts` changed, and BASE under Variants runs those two against the base's code.

### Node files that reach the changed modules

`node --test` on 155 files (`node-files.txt`): every `*.test.mjs` whose imports or bundled entries reach `accountReceive.ts`, `scopedTransport.ts`, `historyCommand.ts`, `historyOwner.ts`, `historyBesideSync.ts` or `historyReceiveFence.ts` (found by a scratch walk of the import graph and of the paths test fixtures bundle), together with all of `test/account-history`, `test/account-sessions` and `test/account-membership`; the release-validation files are run with the bookkeeping instead.

**Tip: 1,069 tests, 1,041 passed, 20 failed, 1 cancelled, 7 skipped** (16.5 min, 23:56:51 to 00:13:19, `node-tip.log.gz`). Each failure was then looked at:

- **The cancelled one** is the checkpoint contract's shrinking case (`account-checkpoint-contract/native.test.mjs:246`), which hit its 120 s limit while the run had many browser-backed files going at once (five-minute load average 13.5 at the end). Run alone at the tip it **passed in 66 s** (`node-isolated.log.gz`).
- **The 20 failures all fail the same way at the base.** The five product files were put back to `31b385e37` and the new module removed for 80 s (00:17:32 to 00:18:52; `node-base.sh.txt`, `node-base.log.gz`), then restored and checked (`restore-check-node.txt`). The same tests failed with the same messages:
  - six account-liveness cases: the liveness instrument finds an unsupported function anchor in `accountReceive.ts` (TEST-LIVENESS-ANCHOR, on the brief's list);
  - seven account-residue cases and one in `account-failures/http.test.mjs`: the residue-write-leak plugin's anchor in `admissionQueue.ts` is missing (that file is unchanged since phase 196);
  - `account-ledger-contract/source-census.test.mjs`, as a whole file: `nextSpoolPosition` is not exported by `src/crdt/spoolRecord.ts`;
  - `account-receive-editor/prepared.test.mjs`, as a whole file: "Select the prepared product path explicitly", a precondition of the test's environment;
  - three `account-receive/batch-transport.test.mjs` cases (also three when run alone at the tip): a receipt list `[1, 2, 3, 4]` where `[1, 2, 3]` is expected;
  - `account-decision-composition/native.test.mjs:135` (a real conflict delivery decision): `'conflict'` where `'operation-failed'` is expected.

Apart from liveness, none of these is on the brief's list of known base failures; they are under "Found and left". Of the other files on that list, `account-recovery/native.test.mjs` was in this run and passed. The account-recovery read and schema files and `incremental-ledger/controls` do not reach the changed modules by the walk, so they were not run.

### Browser

`pnpm build` (default flags: local reduction and range receive off, unlike the released build; TEST-PACKAGED-FLAGS), then `pnpm exec playwright test --config playwright.packaged-account.config.ts` on the five files. At the base, the five product files were put back to `31b385e37` and the new module removed for 11 s: `pnpm exec vite build` (the base's `tsc -b` step would read this phase's tests, which import the new module; a first attempt with `pnpm build` failed there, was stopped before it reported, and is not counted), then the run started and the files were restored as soon as `automatic-history.spec.ts` had built its own bundle from source (it does, in `beforeAll`). Both bundles were checked to hold the base's code.

| Case | Base | Tip |
|---|---|---|
| automatic-history.spec.ts:117 experimental scoped owner creates once, coordinates manual work, prunes two snapshots and reopens offline | passed 25.4s | passed 25.9s |
| automatic-history.spec.ts:159 a multi-device proposal waits, then the independent native peer admits it automatically | passed 39.9s | passed 38.2s |
| history.spec.ts:24 sole device creates repeated native snapshots, retries lost publication and keeps editing | passed 7.2s | passed 6.7s |
| history.spec.ts:65 two native device owners independently admit snapshots and keep two-way delivery | passed 32.8s | passed 31.2s |
| history.spec.ts:203 a returning editor installs admitted cuts after service pruning and keeps its local writing | passed 29.1s | passed 25.7s |
| membership-connection.spec.ts:16 joined device invites a third through packaged UI; all three retain and exchange writing | passed 45.9s | passed 44.7s |
| membership-connection.spec.ts:252 pending connection cancellation recovers after losing its reply and reopening native custody | passed 30.4s | passed 30.4s |
| membership-connection.spec.ts:321 first joining device opens an admitted sole-device history baseline and reopens offline | passed 16.3s | passed 15.9s |
| receiver-compatibility.spec.ts:6 a legacy session host receives both ways across restart without requesting unsupported history | passed 19.4s | passed 19.9s |
| receiver-compatibility.spec.ts:71 a false capability hint and history outage cannot bypass cold retained history before ordinary receive | passed 20.4s | passed 20.5s |
| recovery.spec.ts:20 packaged recovery resumes, detaches old devices and supports enrollment, rotation and recovery again | passed 1.1m | passed 1.1m |
| recovery.spec.ts:352 a never-paired account recovers and admits its next device without an original handoff checkpoint | passed 20.4s | passed 20.3s |

**Base: 12 passed, 6.0 min; tip: 12 passed, 5.9 min** (`packaged-base.log.gz`, `packaged-tip.log.gz`, which carry every case's time). These drive history at a few uploads with no concurrent typing. `recovered-baseline-rollback.spec.ts` was not run: this phase does not touch what it covers (a recovered device's reduced baseline across a reader swap), and it skips without its two extra builds.

**Packaged control for N1** (the native save returns nothing instead of what it read back, the one variant no unit test can reach): built with N1 applied (the file was swapped for the 5 s of `pnpm exec vite build`, then restored and its sha256 checked), `history.spec.ts:24` **failed** at its first Check with the history view's "could not save its history progress" sentence, where "No verified history snapshot yet." was expected (`packaged-n1.log.gz`). `dist` was then rebuilt from the tip.

## Variants

Driver `variants.py.txt`, results `variants.json`, console `variants.log`. Each variant edits one product file (every edit must match exactly once), runs `test/historyCommandSteps.test.ts` and `test/automaticServiceHistory.test.ts` (and, for the scoped transport, `test/account-sessions/scoped-client.test.mjs`), records the failing cases, restores the file and checks its sha256. BASE puts all five changed product files back to `31b385e37` and removes the new module for the length of its run. As built (NONE), every case passes. The table is the final run, on the code as handed back; an earlier run on the first version of the tests is `variants-first.json` (see the note under the table).

Cases are numbered as in the table of `test/historyCommandSteps.test.ts` above; "scoped" is the new scoped-transport case; "568 text" is the changed check in `test/automaticServiceHistory.test.ts`; "old" names a phase 569 or 571 case.

| Variant | File | What | Fails |
|---|---|---|---|
| BASE | historyBesideSync.ts removed | the code before this phase | 568 text, the unit file cannot load (it imports the new module), scoped |
| W1 | historyBesideSync.ts | the whole command runs in one storage task, every step on it (the composition before phase 575) | 2, 3, 4, 7, 8, 9, 13, 14, 17, 19, 20 |
| F1a | historyBesideSync.ts | a write that finds a handoff pending refuses instead of waiting for its turn | 4, 7, 8, 17 |
| F1b | historyBesideSync.ts | the naive retry: a write refuses, and the command is run again as a whole, three attempts (afterReceivedHandoffs) | 4, 7, 8, 17 |
| F1c | historyBesideSync.ts | no re-check for a pending handoff inside the write step | 7 |
| F1d | historyBesideSync.ts | no macrotask before the in-step re-check | 7 |
| F1e | historyBesideSync.ts | the waiting write queues a moment after the last handoff is applied, not at that moment | 8 |
| F1f | historyBesideSync.ts | the waiting write polls every 25 ms for no pending handoff, as the lab prototype did, instead of being woken when the last one is applied | 8 |
| F1g | historyBesideSync.ts | a command that fails is run again as a whole, once (a general retry) | 5, 6, 12, 13, 19, 20 |
| F2a | historyBesideSync.ts | no per-owner exclusion: every wait for the turn is granted at once | 10, 11, 17 |
| F2b | historyBesideSync.ts | retiring does nothing | 12, 13, 14, 15, 16, 17, 18 |
| F2c | historyBesideSync.ts | the liveness check between steps does not look at the lifetime | **nothing** |
| F2d | historyBesideSync.ts | retiring marks the lifetime but stops no wait or request (no abort) | 12, 15, 16, 17, 18 |
| F2e | historyBesideSync.ts | a step does not check the lifetime when it starts | 14 |
| F3a | historyBesideSync.ts | a retired command ends with whatever stopped it | 16 |
| F3b | historyBesideSync.ts | a retired command ends with a plain refusal of the same code | 12, 13, 14, 15, 16, 17, 18 |
| F4a | historyBesideSync.ts | a wait for the turn ignores its signal | 17 |
| F4b | historyBesideSync.ts | a write waiting for a handoff ignores its signal | 17 |
| R1 | historyBesideSync.ts | custody is refreshed after a successful save only | 20 |
| R2 | historyBesideSync.ts | a read step refreshes custody as well | 2, 3, 4, 7, 8, 19, 20 |
| M1 | historyCommand.ts | a progress load is answered from memory whatever the custody | 19 |
| M2 | historyCommand.ts | no progress load is answered from memory | 2, 3, 7, 19 |
| M3 | historyBesideSync.ts | the custody a load is matched against is the owner's latest, not what the step saw | 19 |
| E1 | historyCommand.ts | nothing is erased when the command ends | every phase 575 case from 2 to 20, and 16 phase 569 and 571 cases |
| T1 | scopedTransport.ts | a stopped request still waits for login access and for another request's grant | scoped |
| S1 | accountReceive.ts | the history entry runs as one storage task again (source text) | 1 |
| S2 | accountReceive.ts | membership installation writes its marker without retiring the command (source text) | 1 |
| S3 | accountReceive.ts | reduction's commit does not take the turn (source text) | 1 |
| S4 | accountReceive.ts | the install reachable from inside a fence does not take the turn (source text) | 1 |
| S5 | accountReceive.ts | applying a handoff does not wake a waiting write (source text) | 1 |
| S6 | accountReceive.ts | device removal does not retire the command (source text) | 1 |
| S7 | accountReceive.ts | the scheduler still treats a pending receive as a connection failure (source text) | 1, 568 text |
| N1 | historyOwner.ts | the native save returns nothing instead of what it read back (native binding; no unit test reaches it) | **nothing** |

33 variants including BASE: **31 caught by the unit and node files; N1 caught by the packaged control** (above). Not caught:

- **F2c**, by design. The liveness check between steps also checks the lifetime, but a retirement already aborts the command's signal, so its requests and waits stop and the command ends as an account move anyway; the check only makes a CPU-only stretch stop at its next checkpoint instead of at its next request. No observable outcome differs.
- **N1** (the native save returning nothing) is in the native binding, which no unit test reaches; the packaged control catches it.

E1 also fails 16 of the phase 569 and 571 cases; BASE fails the unit file (which cannot load without the new module), the changed 568 text check and the new scoped-transport case.

## Measurements

### Without a browser, at 2,207 positions (unit case 3)

On the real composition, during a real single-device Create of 2,207 positions, a send queued every 10 ms on the same FIFO waited at most **0.6 ms** (205 sends, command 2.05 s, 9 storage steps). With the whole command one queued task, the composition before this phase, a send waited **1.93 s** of a 1.94 s command (26 steps). The fake queue's tasks are instant, so this measures what the composition holds, not storage cost.

### In the lab, at 2,207 uploads

The 569i harness and seed (`565i/lab/snap-2000`: 2,207 uploads; device A original, B joined, both reduced; headless Chromium; the service in process on the harness's ports 54611, 54624, 54625), copied to `scripts/performance/lab575/` for the runs and removed afterwards (`lab-harness.ts.txt`, `lab-playwright.config.ts.txt`, `lab-vite.config.ts.txt`, `lab-instrument.ts.txt` here). The seed was there; it was not rebuilt. Builds: the released flags (`VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000 VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1 VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=0`, with baseline read, install and retention on by default), with a test-bundle transform that records each storage task and history step in the Worker that hosts the owner; no product file was changed for it. The base build was made during the base window above. The first tip build put the recorder only in the Account Worker's bundle; in the lab the owner runs in the first-device Worker (Playwright listed only that one, and it had no recorder), so the first four runs have probes and requests but no storage records. A fifth run (`tipi0`) on a build with the recorder in every Worker bundle gives the step costs. The harness gained, between runs, a log of each read's cursor and size (from `base0` on), the Worker listing (`tip0b`) and reading the Worker directly (`tipi0`); `lab-harness.ts.txt` is the last version. Each run: inspect on B, then Create (A), Verify (B), Resume (A), a second Create, Verify and Resume, Prune (A), inspect on A; a probe card typed every 1.5 s during each command, alternating between the busy device and the other one. The bound is the investigation's: twice the largest of six idle probes in the same run, at least 1 s (`assert_pause.py` in 569i).

Five runs: the base at 0 ms (`base0`), the tip at 0 ms three times (`tip0`, `tip0b`, `tipi0`), the tip at 50 ms (`tip50`). "Busy → peer" is the longest time for a card typed on the device running the command to appear on the other one; "other → busy" the reverse. "Over the bound" lists every probe that took longer than the run's bound, with when it was typed. 429s are those the busy device received during the command; a read of one 8-position page is a history replay read, anything else a sync read (`tip0` predates that log).

| Run | Delay | Bound (ms) | Command | Time (ms) | Busy → peer / other → busy (ms) | Probes | Over the bound | 429s on the busy device |
|---|---|---|---|---|---|---|---|---|
| base0 | 0 | 1424 | create A | 11850 | 10426 / 8917 | 4 / 3 | A 10426 ms at +1595, B 8917 ms at +3205, A 7308 ms at +4713, B 5949 ms at +6248, A 4274 ms at +7747, B 2952 ms at +9245 | 6 (replay 6, sync 0) |
| base0 | 0 | 1424 | verify B | 12045 | 10623 / 9312 | 4 / 3 | B 10623 ms at +1593, A 9312 ms at +3198, B 7508 ms at +4708, A 6340 ms at +6229, B 4485 ms at +7731, A 3334 ms at +9235 | 6 (replay 6, sync 0) |
| base0 | 0 | 1424 | resume A | 1356 | – / – | 0 / 0 | none | 0 |
| base0 | 0 | 1424 | create2 A | 1931 | 575 / – | 1 / 0 | none | 0 |
| base0 | 0 | 1424 | verify2 B | 2033 | 930 / – | 1 / 0 | none | 0 |
| base0 | 0 | 1424 | resume2 A | 1462 | – / – | 0 / 0 | none | 0 |
| base0 | 0 | 1424 | prune A | 2959 | – / 2655 | 0 / 1 | B 2655 ms at +1578 | 0 |
| tip0 | 0 | 1302 | create A | 13148 | 572 / 559 | 4 / 4 | none | 8 (not split) |
| tip0 | 0 | 1302 | verify B | 13037 | 583 / 1784 | 4 / 4 | A 1784 ms at +12524 | 7 (not split) |
| tip0 | 0 | 1302 | resume A | 1360 | – / – | 0 / 0 | none | 0 |
| tip0 | 0 | 1302 | create2 A | 1690 | 475 / – | 1 / 0 | none | 0 |
| tip0 | 0 | 1302 | verify2 B | 1826 | 490 / – | 1 / 0 | none | 0 |
| tip0 | 0 | 1302 | resume2 A | 1364 | – / – | 0 / 0 | none | 0 |
| tip0 | 0 | 1302 | prune A | 2878 | – / 501 | 0 / 1 | none | 0 |
| tip0b | 0 | 1412 | create A | 13049 | 575 / 1546 | 4 / 4 | B 1546 ms at +6243 | 8 (replay 7, sync 1) |
| tip0b | 0 | 1412 | verify B | 13031 | 582 / 1897 | 4 / 4 | A 1493 ms at +6221, A 1897 ms at +12416 | 8 (replay 7, sync 1) |
| tip0b | 0 | 1412 | resume A | 1360 | – / – | 0 / 0 | none | 0 |
| tip0b | 0 | 1412 | create2 A | 1695 | 488 / – | 1 / 0 | none | 0 |
| tip0b | 0 | 1412 | verify2 B | 1789 | 483 / – | 1 / 0 | none | 0 |
| tip0b | 0 | 1412 | resume2 A | 1362 | – / – | 0 / 0 | none | 0 |
| tip0b | 0 | 1412 | prune A | 2917 | – / 486 | 0 / 1 | none | 0 |
| tip50 | 50 | 1904 | create A | 21924 | 737 / 736 | 7 / 6 | none | 0 |
| tip50 | 50 | 1904 | verify B | 21951 | 769 / 773 | 7 / 6 | none | 0 |
| tip50 | 50 | 1904 | resume A | 1353 | – / – | 0 / 0 | none | 0 |
| tip50 | 50 | 1904 | create2 A | 2321 | 680 / – | 1 / 0 | none | 0 |
| tip50 | 50 | 1904 | verify2 B | 2340 | 1233 / – | 1 / 0 | none | 0 |
| tip50 | 50 | 1904 | resume2 A | 1371 | – / – | 0 / 0 | none | 0 |
| tip50 | 50 | 1904 | prune A | 3159 | – / 615 | 0 / 1 | none | 0 |
| tipi0 | 0 | 1290 | create A | 13151 | 568 / 1547 | 4 / 4 | B 1547 ms at +6232 | 8 (replay 7, sync 1) |
| tipi0 | 0 | 1290 | verify B | 13027 | 590 / 1773 | 4 / 4 | A 1773 ms at +12513 | 8 (replay 7, sync 1) |
| tipi0 | 0 | 1290 | resume A | 1357 | – / – | 0 / 0 | none | 0 |
| tipi0 | 0 | 1290 | create2 A | 1715 | 485 / – | 1 / 0 | none | 0 |
| tipi0 | 0 | 1290 | verify2 B | 1833 | 485 / – | 1 / 0 | none | 0 |
| tipi0 | 0 | 1290 | resume2 A | 1362 | – / – | 0 / 0 | none | 0 |
| tipi0 | 0 | 1290 | prune A | 3095 | – / 525 | 0 / 1 | none | 0 |

**What it shows.**
- **Create and Verify no longer pause sync.** At the base, a card typed during Create or Verify took up to 10.4 to 10.6 s to reach the other device (and 8.9 to 9.3 s the other way): it waited for the whole command. At the tip, at 0 ms, every probe typed during Create and Verify took 0.48 to 0.58 s in `tip0` except one at the very end of Verify; in `tip0b` and `tipi0` the same held for all but one or two probes a command, listed in the table and explained in the next two points. At 50 ms every probe in every command was within the bound (longest 0.77 s; bound 1.9 s), Create and Verify taking 21.9 and 22.0 s.
- **Prune** at the base kept a card from the other device waiting 2.66 s; at the tip 0.49 to 0.62 s.
- **The 1.5 to 2.2 s moment the operator accepted for now is still there.** In each 0 ms tip run one probe per Verify, typed by the other device while the busy device's admission was at the service (about 1.1 s of service time), took **1.77 to 1.90 s**, over the run's bound of 1.29 to 1.41 s. At 50 ms the equivalent probe took 1.23 s, within its bound. Nothing in this step addresses it.
- **One sync 429 per Create and Verify at 0 ms, without pacing.** Each of those commands drew 7 or 8 HTTP 429s on the busy device. Where they can be told apart (`tip0b`, `tipi0`), 7 were on history replay reads (backed off and retried, as before) and **1 on a sync request**; the Worker's own fetch log in `tipi0` agrees (one receive catalog poll during Create, one other sync request during Verify). The card typed just then reached the busy device 1.0 s late (1.49 to 1.55 s, over the bound), which matches the transport's 1 s backoff. The investigation's unpaced prototype drew the same. Pacing (S4) is what removes it. At 50 ms there were no 429s; at the base, 6 per command, all on replay reads (sync was paused anyway).
- **The command takes longer at 0 ms:** Create 13.0 to 13.2 s and Verify 13.0 s at the tip, against 11.9 and 12.0 s at the base, mostly the replay's 429 backoffs sharing the allowance with sync. At 50 ms 21.9 s, close to 569i's record of 21.7 s.

**What each storage step costs now** (`tipi0`, the Worker's own records). A two-device Create has 5 history steps (open, custody, the first progress load, two saves); Verify 6 (three saves); Resume 4; Prune and inspect 3. Each held the storage queue for **25 to 93 ms** (median 30 to 50 ms): the opening step 29 to 48 ms, custody and the first load 25 to 34 ms, a save 47 to 93 ms (it opens custody, compares, saves with two commits, reads back, and refreshes the receive owner's custody). In all, history held the queue for 197 ms of a 13.2 s Create and 306 ms of a 13.0 s Verify. No history step waited more than 8 ms for the queue, and the longest wait of any storage task queued during a command was 26 ms (Create), 57 ms (Verify) and 66 to 67 ms (the second Create and Verify). Before this phase the command held the queue for all of it (11.9 and 12.0 s at the base); in phase 569 each step reopened custody inside that hold, 20 to 35 ms a reopen, 26 steps a single-device Create.

## Runs

All on this Mac, from 22:54 on 2026-11-28 to 00:22 on 2026-11-29. Before each heavy run `ps` was checked for Playwright, Chromium, vitest and `node --test`: **no other agent's test run was seen at any point** (the coordinating session said Codex might run tests in this worktree; none was running when looked for). This agent's heavy runs ran one at a time. Load averages were 1.8 to 4.3 for the timed browser and lab runs. During the node files run, which runs many browser-backed files at once, the five- and fifteen-minute averages had reached 13.5 and 14.3 by its end. `runs-summary.txt` has every start, end and exit.

| Command | Result | Time |
|---|---|---|
| `test/historyCommandSteps.test.ts`, during development (seven runs) | the design slips are under "What went wrong"; final 38 passed | about 15 s each, 22:54 to 23:10 |
| the 18 unit files that reach the changed modules, with two neighbours | 267 passed | 25 s, 22:57 |
| `test/account-sessions/scoped-client.test.mjs` | 17 passed | 15 s, 22:59 |
| variants, first run (30 and NONE) | `variants-first.json` | about 9 min, 23:01 to 23:10 |
| three variants again on the revised tests (F1e, F1f, F3a) | each caught | 1 min, 23:11 |
| `pnpm build`; the instrumented lab build (its first attempt applied the transform to the page bundle and failed at build; it was moved to the Worker bundles) | exit 0; exit 0 | 23:12 |
| the five packaged files at the tip | 12 passed | 5.9 min, 23:13 to 23:19 |
| base window: `pnpm build` (failed at `tsc`, see "What went wrong"); the base lab build (kept: it holds the base's code, checked); the packaged run started and stopped | the run not counted | 13 s window, 23:19:30 to 23:19:43 |
| base window: `pnpm exec vite build`; the five packaged files at the base | 12 passed | 11 s window; 6.0 min, 23:20 to 23:26 |
| packaged control N1 | caught | 5 s window; 23:26:44 to 23:27:02 |
| lab, tip at 0 ms, tip at 50 ms, base at 0 ms | in the table above | 3.3, 3.6 and 3.5 min, 23:27:11 to 23:37:35 |
| lab, tip at 0 ms with the Worker listing (`tip0b`) | in the table above | 3.5 min, 23:37:58 to 23:41:27 |
| the lab bundle rebuilt with the recorder in every Worker; lab, tip at 0 ms (`tipi0`) | in the tables above | 23:42; 3.1 min, 23:42:32 to 23:45:39 |
| variants, final run (32, BASE and NONE) | `variants.json` | about 10 min, 23:46 to 23:56 |
| the 18 unit files, final | 268 passed | 25 s, 23:56:18 |
| the node files that reach the changed modules, at the tip | 1,041 passed, 20 failed, 1 cancelled, 7 skipped of 1,069 | 16.5 min, 23:56:51 to 00:13:19 |
| bookkeeping: census, crypto-prep, inventory, manifest, authority check, registry | as under Bookkeeping; every step exit 0 | 23:57 to 23:58 |
| CI contract checks (vectors, retention, status, limit, authority, recipient, admission, remediation, debts, `wasm:verify`) | all exit 0 | 23:59 to 00:00:51 (`contract-checks.txt`) |
| the failing node files alone at the tip: batch-transport, receive-editor/prepared, the checkpoint shrinking case | 3 failed; 1 failed; 1 passed in 66 s | 00:14:40 to about 00:16:30 |
| base window: the 19 failing node tests' files and the decision-composition case at the base | the same 20 failed, same messages | 80 s window, 00:17:32 to 00:18:52 |
| `test/historyCommandSteps.test.ts` again, after its header comment was added | 38 passed | 15 s, 00:19:19 |
| bookkeeping again for that comment: inventory and manifest re-recorded, every check | every step exit 0 | 00:19:37 to 00:19:56 |
| CI release-validation and registry node tests (`test/release-validation/*` as CI lists them, `registry.test.mjs`) | 178 passed | 62 s, 00:20:07 to 00:21:08 (`release-validation.log.gz`) |
| `pnpm typecheck`; `oxfmt --check` and `oxlint --react-plugin` on the ten changed source and test files | exit 0; exit 0; exit 0 | 00:21:15 to 00:22 |

## Bookkeeping

- **Runtime census** (`node scripts/account-crypto-prep/run.mjs --record`): reviewed first with a scratch diff of the computed census against the recorded one (`census-diff.mjs.txt`): one source added (`src/crdt/historyBesideSync.ts`, which signs nothing and draws no randomness), and the hashes of the five changed product files moved; no label, template, group or entrypoint changed. Recorded: 528 to 529 sources, 201 labels or templates, 36 groups, 15 manual entrypoints; `pnpm account:crypto-prep`: 6 passed.
- **Construction registry** (`docs/account-crypto/constructions.json`): its one line-numbered site in a changed file (`src/crdt/accountReceive.ts` 976, `done/account-ledger-reference-mismatch`) is above every change and did not move; nothing to update. `pnpm authority:check` passes after the census was recorded; `test/account-first-authority/registry.test.mjs`: 12 passed.
- **Planning inventory** (`node scripts/release-validation/check.mjs --record`): test files 783 to 782 and required 777 to 776 (`test/historyReceiveFence.test.ts` removed; no test file added), and the hashes of the three changed test files. `pnpm validation:inventory`: 10 passed.
- **Manifest** (`node scripts/release-validation/plan.mjs --record`): obligations 1,147 to 1,146 and unresolved 570 to 569, the removed file's obligation; no other row changed. `node scripts/release-validation/plan.mjs` matches the record.
- `docs/decisions.md`: a 2026-11-28 entry for phase 575. It amends `docs/account-service-history-automatic.md` activation blocker 1.
- `docs/product-backlog.md`: AUTO-HIST-STAGES (S3 built), AUTO-HIST-GAPS (the pause), AUTO-HIST-PLAN-REVIEW (the device findings built), AUTO-HIST-LOCAL-PIN and AUTO-HIST-REFUSED-PARK-IDENTITY (nothing changes for them), TEST-BROWSER-BASELINE (the re-anchored probe); one new entry, HIST-BESIDE-SYNC-STAGING.
- `docs/account-service-history-automatic.md`: activation blocker 1 amended.
- `docs/progress.md`, this README's "At review" and `coordinatorReview` in `evidence.json` are left to the coordinating session.

## What went wrong, and what was done about it

- **Test design, during development.** The first starvation case let its receive lane loop on microtasks alone, which starved the event loop (the run ended in "Invalid array length"); the lane now yields a macrotask as a real receive does. One case asserted a "queued again" step that the design does not produce (the write waits before it queues). The first memory-load case changed custody inside the save's own step, which the design cannot see by construction; it now changes custody after the step ends, as another storage task would.
- **The first variant run left three variants uncaught** (`variants-first.json`): F1e (the waiting write queued a moment late) because the starvation case's receive lane gave every timer a chance to win; F3a (no conversion to an account move) because the lifetime's abort reason already is the account-moved refusal, so only an exchange in flight shows the difference; and F2c (below, by design). The starvation case now applies its handoff a macrotask after staging it and queues the next commit at once, which catches F1e and the prototype's 25 ms polling (F1f); case 16 (an exchange held at the service) catches F3a. F1g and BASE were added for cases 5 and 6, which nothing caught.
- **The first packaged tip run was started with a file filter that also matched `history-clock.spec.ts`;** it was stopped within seconds and run again with the five exact paths.
- **The first base window ran `pnpm build`, which failed at `tsc -b`** (the base's sources with this phase's tests). The packaged run it had started would have used the tip's `dist` for four files, so it was stopped and not counted; the window was rerun with `pnpm exec vite build`. Every file was restored and checked both times (`restore-check.txt`).
- **The lab's recorder was in the wrong Worker bundle for four runs** (the owner runs in the first-device Worker there). Their probe and request numbers stand; the step costs come from a fifth run with the recorder in every Worker bundle.
- **Two comments in `historyBesideSync.ts` were corrected after the browser and lab runs** (`comment-diff.txt`): one named the refresh by its old name, the other said an authority transition replaces the expected custody record, which it does not (it retires the command). The code is byte-identical apart from those comment lines; the variant, unit and node runs below are on the final file.
- **A header comment was added to `test/historyCommandSteps.test.ts` at 00:07, after the variant run, the final unit run and the first bookkeeping.** It is a comment only. The file was run again afterwards (38 passed), and the inventory and manifest were recorded again with its new hash.
- **The record's JSON files are not in `oxfmt`'s format** (`evidence.json`, `variants.json`, `variants-first.json`), the same as phase 572's record. They were left as written.

## Decided without asking

- **A new module for the coordination** (`historyBesideSync.ts`), with no storage of its own, so the unit file drives the same composition the owner uses. The owner lends it its own network task, storage queue, authority check, custody refresh, `pendingPromotions` and `expectedRecord`.
- **The reservation is the write's place in the queue,** taken synchronously when the last pending handoff is applied, plus a re-check inside the task after one macrotask. Not a gate on receive: a staged handoff cannot be refused without closing the carrier, and a gate on receive commits would wait inside admission fences a waiting write may need.
- **Read steps never wait for handoffs and never refresh custody.** Only a write replaces the expected record a staged handoff was checked against.
- **Refresh after every write step,** on success or failure; the refresh itself is the one phase 569 ran once at the end, moved unchanged to owner scope (one `historyTurns.retire()` added before it closes the carrier).
- **The lifetime's refusal reuses a code and message history already had** (`history-authority-changed`, "History source authority changed"), so the history view's existing sentence covers a page-requested command. No product string.
- **Progress loads from memory,** guarded by the identity of the custody the command's latest step saw. The coordinating session's review of phase 569 asked for it; the brief allowed it. Each save still compares and reads back inside its step.
- **The native save returns what it read back** with one extra in-memory decrypt in the same step (`owner.load()` after `owner.replace`), rather than changing `historyCustody.ts`.
- **Local baseline changes wait for the turn outside their fence;** the install reachable from inside the Worker's fence yields with the existing `activity-or-journal` skip instead of waiting. Reduction's preparation stays outside the turn.
- **`HistoryReceivePending` stays as a class** (its code and sentence are in the closed failure list) though nothing throws it now; the scheduler's retry rule no longer names it.
- **`runHistory` keeps its one durability barrier** before the command (the old retry waited for it before each attempt).
- **The scoped transport's two shared waits stop on the request's own signal** (`until`). It is a change to a module sync also uses; a stopped sync request rejects with the same reason, earlier.
- **`test/historyReceiveFence.test.ts` removed** with its helper; **`test/local-baseline/history-handoff.ts` re-anchored** and its expectations changed, not run.
- **The lab used a test-bundle transform** (`scripts/performance/lab575/`, removed after the runs, filed here as `.txt`) instead of product instrumentation, and the released flags without `VITE_ACCOUNT_LEDGER_PROFILE`, which would change the retention preparation identity of the seed's devices.
- **The lab's bound, probe interval and command sequence are the investigation's** (twice the run's idle maximum, at least 1 s; a card every 1.5 s; its nine steps). Two runs beyond the two the brief asked for (`tip0b`, `tipi0`) were made to split the 429s and to measure the steps. Constant typing at 0.4 s was not run.
- **Base controls by swapping the five product files** to `31b385e37` (and removing the new module) for as short a time as each build or run needed, restoring and checking every sha256.

## Found and left

- **The argument that no handoff is staged during a save rests on the known staging routes.** Inside a receive commit the queue excludes it. Two Worker routes stage right after a storage task, outside any task (the empty read after `status`, `accountWorkerReceive.ts` 113–115; the fenced queue after its operation, `workerWorkspaceQueues.ts` 147–150), and the baseline route after its operation (`accountWorkerOwner.ts` 145–148). Each stages in the same microtask chain as the task it follows, so the write's one-macrotask yield sees it. A future route that awaits something else (a timer, a message, the network) between a storage task and its staging would break that; nothing detects it at run time. If it happened, the staged handoff's final check would fail and the workspace would close, as any stale handoff does today: content stays durable and cold replay resumes on reopening. (HIST-BESIDE-SYNC-STAGING, new.)
- **A local baseline change from the Worker's own route yields while a history command runs** (`activity-or-journal`), where before it queued behind the command inside its fence. Nothing in the product calls that route today (`maintainLocalHistory` and `compositionLocalHistory` have no caller in `src/`); the composed owner's entry points, which automatic reduction uses, wait instead.
- **Each save now refreshes custody,** so the receive owner's authority cache is invalidated after each of a Create's six saves rather than once at the end, and the next storage task re-authenticates custody once. The lab numbers above include that cost.
- **`test/local-baseline/history-handoff.ts` re-anchored, not run** (TEST-BROWSER-BASELINE).
- **N1 (the native save returning nothing) is caught by no unit test,** as expected for the native binding. It fails every command at its first save in a browser (case 19's refusal); the packaged control with N1 applied showed exactly that.
- **20 node test failures that are there at the base too** (under "Node files that reach the changed modules"). Only the liveness six are on the brief's list. The rest are the residue-write-leak anchor in `admissionQueue.ts` (eight cases), the frozen `spoolRecord.ts` export in the source census, the prepared-path precondition, three batch-transport receipt-list cases and the decision-composition conflict case. This phase changes none of them, and their causes were not looked into.
- **The checkpoint contract's shrinking case is near its 120 s limit when the machine is busy:** 66 s alone, over 120 s with the node files running at once.
- **One sync 429 per Create and Verify at 0 ms** in the lab, and the card typed then a second late: the replay's reads and sync share the session's request allowance. That is S4 (pacing), as planned.
- **The admission moment** (a card typed by the other device while the busy device's admission is at the service took 1.77 to 1.90 s at 0 ms): accepted by the operator for now; its cause is still not established.
- **The `HistoryReceivePending` class and its failure code** stay, unused by the device; removing them would change the closed list of failure codes the history view maps to sentences.

## Not established

- **A phone.** Every timing is from this desktop.
- **An unreduced device at the operator's size** (AUTO-HIST-LOCAL-UNREDUCED): the lab seed's devices are reduced. The remaining storage steps are custody steps, which do not read the content store, so they should not grow with history; not measured.
- **The live owner's wiring is pinned by source text** in the unit file; its behaviour is shown by the packaged files (a few uploads, no concurrent typing) and the lab (2,207 uploads, typing). No browser case retires a command mid-way, stops one in the write's wait, or stages a handoff out of task during a save.
- **The cause of the admission moment** (1.77 to 1.90 s at 0 ms, accepted by the operator for now) is not established. The sync 429 at 0 ms is measured above; pacing (S4) is the next step.
- **The 50 ms delay only.** 150 ms (the investigation's third delay, about 52 s a command before) was not run.
- **Constant typing at a card every 0.4 s** (the investigation's 7.3) was not run; this step's lab used the card every 1.5 s of 7.2.

## For the security review: look here first

1. **The write's turn and the claim that no receive handoff is staged during a save** (BS 123–193; AR 2412–2420). A save replaces the custody record a staged handoff was checked against; if one were staged between the write's in-task check and its refresh, that handoff's final check would fail and the workspace would close. The argument is queue order plus one macrotask, against the staging routes listed under "Found and left". Check that list is complete, and that waking the write synchronously from inside `applied` (which runs inside a finish task's step, or inside an immediate final apply) has no re-entrancy effect on the admission queue or the final-apply gate.
2. **Progress loads from memory** (HC 351–380, BS 157–199). The claim: while the owner's custody record is the very object the command's latest step saw, nothing but this command has written its progress, because one history command runs at a time and every other custody writer in the owner replaces the expected record or retires the command first. Check for a custody writer that changes stored custody without doing either (the slot permit excludes other tabs), and that a save still compares with custody and reads back inside its own step.
3. **Retirement sites and their timing** (AR 1097, 1242, 1302, 2737, 2902, 2929, 3586). Each must run before the first await that lets the command's off-queue work sign or send under the old authority, and every authority, custody or baseline change in the owner must be covered. Owner close is covered by the network task's signal and the session's drain before dispose. Check also that `HistoryAccountMoved` from a retirement cannot be mistaken for a lost reply that needs reconciling: a publish or admission already on the wire when retired leaves its saved attempt, and Resume reconciles it.

## At review

By the coordinating session, 2026-11-29, on the files as the builder handed them back (base `31b385e37`). **This is not the security review; that is still pending.** No finding here asks for a change to the design. The operator was away and asked for patch files to sign later ("go ahead and keep going with what you can by creating a series of sequential patch files that I'll sign and commit when I'm back at the keyboard"), so this phase is not committed by the coordinating session.

**Read.** The six product files against the base.

- **The command holds no queue between steps.** `devices.history` is `historyTurns.command` and nothing else; each step is its own `runCaptureTask` (AR 1105 to 1112, BS 169 to 193).
- **A retirement cannot land in the middle of a save.** All seven `retire()` calls run inside storage tasks, and a save runs inside one too, so the queue keeps them apart. Each place the owner replaces `base` (AR 2824, 3034) or sets `handoff` (AR 1098, 2904, 3588) comes after its retirement. A step queued before a retirement checks the lifetime as it starts.
- **The count of staged handoffs goes down in one place** (`applied`, AR 2412 to 2420), and that place wakes a waiting save. Every route read that stages a handoff either applies it or closes the workspace or the carrier when its finish fails (`admissionQueue.ts` 1127 to 1156; the acknowledged finish's failure callback, AR 2464 to 2467).
- **A handoff staged in the middle of a save,** which the design rules out by queue order and one macrotask and not by a check, would fail its own final check after the refresh and close the workspace; writing stays saved. Before this phase the same exposure lasted the whole command, so this phase narrows it.
- **`expectedRecord` is replaced only at open and by history's own refresh** (AR 564, 611, 1091). So the identity a memory load is matched against moves only when history itself refreshes. What protects a memory load from any other custody change is the retirement, and each save's compare and read-back in its own step.
- **A failed custody refresh now ends the command as an account move,** because it retires the command before it closes the carrier (AR 1097). Before, the command ended with "Account custody changed during history maintenance". The carrier closes either way.

**Own variants,** none of them the builder's 33 (`review-controls.py.txt`; `review-controls-first.json` and `review-controls-first.log` against the delivered tests, `review-controls.json` after the cases below were added). Each ran `test/historyCommandSteps.test.ts` and `test/automaticServiceHistory.test.ts`.

| Variant | What | Delivered tests | After the added cases |
|---|---|---|---|
| A1 | a waiter for the owner's turn whose signal stops stays in the line, so the turn is later granted to nobody and kept | **not caught** | caught |
| A2 | a command that fails keeps the turn | caught (cases 5 and 6) | |
| A3 | a local baseline change that throws keeps the turn | **not caught** | caught |
| A4 | the install that takes the turn without waiting does not hold it, so a command can start during it | **not caught** | caught |
| A5 | a write step that finds a handoff pending still refreshes custody before it goes round again | caught (case 7) | |
| A6 | a waiting write is woken when any handoff is applied, not only the last | not caught, and changes nothing: the step checks again inside its task | |
| A7 | a storage step skips the owner's authority check | **not caught** | caught |
| A8 | the command's signal leaves out the owner's close | caught (case 17) | |
| B1 | a save remembers what it meant to write, not what its step read back | **not caught** | caught |
| B2 | a progress load answered from memory skips the liveness check | not caught, and changes nothing that can be observed: a retirement or a close stops the command's signal, and signing, sending and saving each check again | |
| B3 | a save does not forget the remembered progress before it writes | not caught, and changes nothing: a failed save refreshes custody, so the memory no longer matches | |
| C1 | one of the five baseline entries (advance) waits for the turn inside its admission fence, not outside | **not caught** | caught |

**Added** to `test/historyCommandSteps.test.ts`, which holds 41 cases as reviewed:

- **The owner's turn is given up by a waiter that stops and by a baseline change that throws, and is held by the install that takes it without waiting** (A1, A3, A4). Two baseline changes wait behind a command and the first one's signal stops: the second must still run. A change that throws must leave the turn free. While the Worker-route install holds the turn, a command opens nothing.
- **Every storage step starts with the owner's own authority check** (A7). Once that check fails, the step reads and writes nothing and the command ends with that failure. The builder's harness had the hook for this (`failEnter`) and no case used it.
- **A save that did not persist is refused by what its own step read back,** before any further request or step (B1). The builder's N1 covers the native binding in a browser only; this pins that the command uses the read-back and not the value it meant to write.
- **The source-text check now pins all five baseline entries:** what each `historyExclusive` wraps is the fenced queue itself (C1). It pinned that for one of the five.

**Run again on these files.**

- The two unit files: 68 passed (41 and 27).
- The 18 unit files the builder lists: 271 passed (the builder's 268 and the three added cases).
- `test/account-sessions/scoped-client.test.mjs`: 17 passed.
- `pnpm build` (default flags, so local reduction and range receive off; TEST-PACKAGED-FLAGS), then the five packaged browser files: 12 passed in 6.0 min.
- The lab table, recomputed from the five raw run files with a script of the coordinating session's own: every command time, probe time and bound matches the builder's table.

Not run again: the 155 node files, the lab itself, the N1 packaged control, the variants of the builder.

**Findings.**

1. **Six of twelve wrong variants passed every delivered test.** Four cases were added and all six are now caught. The largest is the owner's turn: three ways to lose it or to fail to hold it went unseen, and with the turn lost no later history command or local reduction would run until the app was reopened.
2. **The live owner's wiring is pinned by source text, not by behaviour,** as the builder says. C1 shows what that costs: the text check pinned where one of five entries waits. That one is fixed; a wrong order that keeps the text would still pass. The packaged files and the lab are the behavioural evidence, and none of them retires a command, stops one in a wait, or stages a handoff during a save.
3. **A save waiting for a staged handoff holds the owner's turn, and the wait has no limit of its own** (HIST-TURN-HELD, new). No route was found that leaves a handoff pending with the owner open. If one did, the command and local reduction behind it would wait without end, where before the command failed after three tries.
4. **Each save interrupts a local-reduction preparation running beside it** (HIST-SAVE-INTERRUPTS-REDUCTION, new): six times a Create, where before it was once at the end. Read, not measured.
5. **The brief's lab bound is met at 50 ms and not at 0 ms.** At 0 ms one or two cards per Create or Verify took 1.5 to 1.9 s against a bound of 1.3 to 1.4 s. The builder records both causes. One is the sync 429 that pacing (S4) is for; the other is the admission moment the operator accepted for now.
6. **Thirteen node cases fail before this phase and are on no list** (TEST-NODE-OLD-FAILURES, new). None of those test files has changed since the release merge. Whether four of them (batch transport and decision composition) fail at the release is not established.
7. **The control named BASE is weak:** the unit file cannot load without the new module, so it shows nothing about behaviour. W1 (the whole command as one storage task) is the behavioural control for the pause, and fails eleven cases.

**Limits.** One Mac, desktop headless Chromium, generated accounts in throwaway profiles. No phone. The lab numbers are the builder's runs. Nothing ran against a real account or against production.

## Files

| File | What |
|---|---|
| `README.md`, `evidence.json`, `make_evidence.py.txt` | this record, and the script that builds `evidence.json` from the run outputs |
| `variants.py.txt`, `variants.json`, `variants.log` | the variant driver, its final results and console |
| `variants-first.json`, `variants-first.log` | the first variant run, before the tests were revised |
| `variant-table.py.txt` | prints the variant table from `variants.json` |
| `packaged-tip.log.gz`, `packaged-base.log.gz`, `packaged-n1.log.gz` | the five packaged files at the tip and the base, and the N1 control |
| `at-base.sh.txt`, `n1-packaged.sh.txt`, `restore-check.txt`, `comment-diff.txt` | the base window and N1 control scripts, the restore check, the comment-only change after the browser runs |
| `unit-related.log.gz`, `node-tip.log.gz`, `node-files.txt` | the unit files and the node files that reach the changed modules, at the tip |
| `node-isolated.log.gz`, `node-base.log.gz`, `node-base.sh.txt`, `restore-check-node.txt` | the failing node files alone at the tip; at the base, with the script and the restore check |
| `release-validation.log.gz` | the CI release-validation and registry node tests |
| `census-diff.mjs.txt`, `contract-checks.txt` | the scratch comparison of the runtime census reviewed before recording; the contract checks' exits |
| `lab-harness.ts.txt`, `lab-playwright.config.ts.txt`, `lab-vite.config.ts.txt`, `lab-instrument.ts.txt` | the lab harness (from 569i), its config, the lab build's test-bundle transform and recorder |
| `lab-run.sh.txt`, `lab-batch.sh.txt`, `lab-summarize.py.txt`, `lab-table.py.txt`, `lab-steps.py.txt`, `lab-index.txt` | how the lab runs were started, summarized and tabulated; their start and end times |
| `lab-base0.json.gz`, `lab-tip0.json.gz`, `lab-tip0b.json.gz`, `lab-tip50.json.gz`, `lab-tipi0.json.gz` | the five lab runs' raw output |
| `runs-summary.txt` | every run's start, end and exit |
| `review-controls.py.txt`, `review-controls-first.json`, `review-controls-first.log`, `review-controls.json`, `review-controls.log` | at review: the coordinating session's variants, their results against the delivered tests and after the added cases |
| `review-rerun.log`, `review-packaged.log.gz`, `review-lab-recompute.py.txt` | at review: the tests run again, the packaged run's output, the script that recomputed the lab table |
