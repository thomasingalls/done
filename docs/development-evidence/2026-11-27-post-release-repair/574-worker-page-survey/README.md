# Phase 574 — survey: what crosses between the page and the Workers, and where opening time goes

An investigation. **No product code, test or service file changed.** This record holds the survey's report, two follow-up measurements, and what the coordinating session checked and concluded from them.

- **The boundary between the page and the Workers is cheap.** A key press, card move, send or receive is 28 to 40 small messages each way (3 to 7 KB) and under 5 ms of page time, the same at 0 and at 2,000 positions. The page works about 115 ms of a 6.0 s open.
- **Opening is slow only on a device that has not reduced its history.** At 2,000 positions an unreduced device opens in 6.1 s, almost all of it the Worker verifying saved history twice. After local reduction completes, the same device opens in 0.43 s.
- **Typing does not appear while a local-reduction commit runs.** Keys pressed in that window showed nothing for 0.4 to 0.6 s at 2,000 positions on a desktop, then appeared together, under the notice "Input is waiting to be saved." Nothing was lost. This is in the released app.
- **Small redundant traffic:** two empty journal flushes on every send, an empty handoff at every routine receive check, repeated status messages.
- **The page's own copy of the document is still justified:** the save journal lives in storage only the page can reach.

## Why, and who decided

The operator, 2026-11-13, wondered whether the code "has been adequately disentangled from when everything was on the main thread", and asked for that as a later investigation (backlog WORKER-PAGE-SURVEY). On 2026-11-28, while Codex was reviewing phases 572 and 573, they wrote:

> "while codex is spinning on this, we could probably get started on the groundwork for "5 - the survey, then opening" from our backlog, right?"

The coordinating session answered yes and started the survey the same day as a read-only investigation by a delegated agent, because Codex was reading the same worktree. Its scope, its rules and the two follow-ups were the coordinating session's choices. Nothing else here was decided by the operator.

## What was done

- **A map, by reading** (at `f6142f6b1`): every channel between the page and a Worker, each message type, its direction and payload, and what causes it.
- **Counts, by running:** a probe put into the page and each Worker of the packaged app wraps `Worker`, `MessagePort`, `BroadcastChannel`, the service worker, `localStorage`, IndexedDB transactions, Web Locks and `fetch`, and records each message's size and the page's handler time. The runner is plain Node with a virtual passkey and the in-process service, on ports of its own. No repository file was edited; the client was built into scratch with the released flags and the profile flag.
- **Fixtures:** the phase 565 lab snapshots, two devices of one Account: 0 positions, 1,000 (7,202 rows) and 2,000 (14,402 rows on the original device, 5,407 on the joined one). Desktop headless Chromium, sync on.
- **Two follow-ups, at `aa2ff4e5b`** (after phase 573 landed): opens after reduction has completed, and typing during the reduction commit.

## What the coordinating session checked

- **Recomputed the opening table** of the first report from its raw runs with the agent's `opening.py`: every row matches.
- **Read the code behind the typing finding:** the Worker runs the whole fenced operation inside `withFence` (`src/crdt/workerWorkspaceQueues.ts` 138 to 177), which the page enters by taking the head of its input queue; later local input waits behind that job (`src/crdt/admissionQueue.ts` 971 to 995).
- **Did not check:** the message counts, the byte sizes, the CPU profiles and the follow-up timings are the agent's runs. The raw runs (7.4 MB) and the three scratch builds are not filed; the probe, the runner and the summarising scripts are.

## What it means

**For the operator's question.** The suspicion is not borne out for cost. It is borne out for structure in one place that a person can feel (the reduction commit runs while it holds the page's input queue) and in a few that cost almost nothing (empty flushes, empty handoffs, status messages, and code with no caller in the product).

**For opening.** The lever is reduction completing, not a change to start-up verification. START-ONE-OWNER would save about 2.8 s of a 6.1 s open at 2,000 positions, but only on a device that has not reduced; the released build reduces by itself, and a reduced device already opens in 0.43 s. That choice is still the operator's, and this lowers what it is worth. It matters most for devices whose reduction does not complete: the affected account as last reported, and a freshly recovered device, whose reducer returned `durable-attempt` in phase 573's runs ("Recovered-device local reduction" in the backlog).

**For the operator's rule that automatic work must not hold up input** ("it's important to me that we don't create an unskippable pause on user input if we're running maintenance tasks automatically", 2026-11-27). The reduction commit breaks it for about half a second at 2,000 positions on a desktop. Longer histories and phones were not measured; by reading, the work inside the fence grows with history. Filed as REDUCE-COMMIT-FENCE.

**Filed in the backlog from this survey:** REDUCE-COMMIT-FENCE, SEND-EMPTY-FLUSH, SESSION-UNUSED-METHODS, TEST-PACKAGED-FLAGS; notes on WORKER-PAGE-SURVEY, START-ONE-OWNER and BANNER-NOT-INPUT.

## Limits

- One Mac, desktop headless Chromium, a virtual passkey, no network delay. No phone, no WebKit or Firefox.
- Lab devices of at most 2,000 positions. The affected account's devices hold about 35,000 saved records.
- The reduced opens are of devices with no writing since their reduction. A device that has written since replays that writing too; not measured.
- The typing result is two attempts; the first fence length (694 ms) was one untyped sample on the earlier commit.
- Time inside a Worker per message, and time the Worker spends waiting for the page, cannot be seen from the page. The first report lists the exact places a later instrumented phase would add timers.
- One overlap with another run: a Codex browser test started during the idle tail of one survey run (different ports; the survey's timed parts had finished).
- The agent could not write its report file (the harness refused it and it did not retry); both reports below were taken by the coordinating session from the agent's hand-backs, unchanged.

## Files

| File | What |
|---|---|
| `README.md` | this record: the summary above, then the survey's report and the follow-up report, unchanged |
| `probe-init.js.txt`, `run.mjs.txt` | the probe and the runner |
| `summarise.py.txt`, `table.py.txt`, `timeline.py.txt`, `opening.py.txt`, `opening2.py.txt`, `typing.py.txt`, `flights.py.txt`, `winline.py.txt`, `attribute.mjs.txt` | the scripts that turn raw runs into the tables |
| `runs2.sh.txt`, `tree-state.sh.txt`, `check-overlap.sh.txt`, `overlap-log.txt`, `runs-index.txt` | the guards against other runs and against a changing tree, and their logs |

---

# The survey's report (at `f6142f6b1`)

This was an investigation only. I read and measured the code at `f6142f6b1` and changed no tracked file. The probe, runner, raw results and logs are in `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/wps/`. **`report.md` does not exist:** the harness refused the write ("Subagents should return findings as text"), so I did not retry and the full report is below.

### Answer in brief

- **The boundary is mostly fine by cost.**
- At 2,000 positions, the page does about 115 ms of main-thread work in a 6.0 s open.
- For each user action, the page handles 28 to 40 small messages each way (3 to 7 KB) in under 5 ms of handler time.
- These counts are the same at 0 and at 2,000 positions.
- No page long task (50 ms or more) appeared in any window.
- **Opening time is spent in the Worker.**
- The two verification passes take 2.85 s and 2.83 s of a 6.04 s open (median of 3; original device, 2,000 positions, release flags). That is 94% of the open.
- Both passes run in the same Worker realm after the handoff. This is duplicated Worker work, not a boundary cost.
- **The operator's suspicion holds only in a narrow sense.**
- Some traffic is redundant but cheap:
  - two empty journal flushes on every send;
  - an empty receive handoff on every routine receive pass (about every 18 s);
  - repeated status hints.
- One leftover of the old structure costs time a person can feel: the local-reduction commit runs while it holds the page's input queue. That was 694 ms at 2,000 positions in the one reduction measured.
- **The page's full replica still has a reason.**
- The synchronous journal lives in `localStorage`, which only the page can use (TRD §6.1).
- The replica costs about 140 ms per open at 2,000 positions, with 188 KB streamed to the page.
- After that it costs about 1 ms of Yjs work per key press or receive.

### How it was measured

- **Probe.** `probe-init.js` goes into the page with `addInitScript` and into each Worker with `worker.evaluate`.
- It wraps `Worker`, `MessageChannel`/`MessagePort`, `BroadcastChannel`, the service worker, `localStorage`, IndexedDB transactions, Web Locks and `fetch`.
- For each message it records the channel, direction, `kind` and `method`.
- It records the bytes a structured clone copies (whole ArrayBuffers) and the string characters.
- On the page's receiving side it records the product's handler time, plus the microtasks the handler settles.
- The Worker probe installs after boot, so it sees the Worker's sends, transactions and locks, not its receives.
- **Runner.** `run.mjs` is plain Node, not the Playwright test runner, so nothing goes into `test-results/`.
- It copies a snapshot and starts the in-process development service and the packaged gateway.
- It uses ports 54611 and 54614, the snapshots' pinned origin, which no repository config uses.
- It opens each device through the real UI: root page, setup Worker, unlock form, virtual-authenticator passkey, handoff, editor.
- CDP `Performance.getMetrics` gives the page's main-thread time per window.
- One extra run took page CPU profiles, attributed through the build's source maps.
- **Fixtures.** I used the phase 565 lab snapshots: two devices of one Account, from the send-cost harness lineage.
- `seed`: 0 positions.
- `snap-1000`: device A 1,000 positions, 7,202 rows.
- `snap-2000`: device A 2,000 positions, 14,402 rows; device B 5,407 rows. This is the realistic size here.
- No 3,000 snapshot survives on disk, and growing one takes about 30 minutes.
- **Builds.**
- `dist/` was built from `8e17c2dbe`. Its client source equals `f6142f6b1`: there is no diff in `src/`, `account-protocol/`, `vite.config.ts`, `index.html` or `public/`.
- But `dist/` has retention and range receive off and no profile flag. That is not the released configuration (`docs/account-release-repair-publication.md:44-55`).
- I therefore built two bundles into scratch with `vite build --outDir <scratch>`, and left `dist/` untouched:
  - **release:** the released flags plus `VITE_ACCOUNT_LEDGER_PROFILE=1`;
  - **no automatic reduction:** the same, but with `RETENTION_AUTO=0` and the other retention flags still on, so reduction would not start in the middle of the action windows.
- I opened `dist/` once as a control. Its open had the same 76 messages each way and 197 KB to the page.
- **Path.** Desktop headless Chromium, an Account with sync on (composed Worker session), online.
- **Windows.** Each action window runs from the input until 2 s pass with no crossing, so it includes the send and its acceptance. A routine receive pass sometimes fell inside a window. It is easy to spot (11 messages each way) and is noted where it happened.

### 1. The map

#### Who owns what

- **One Worker realm per device does the Account work.**
- The page boots a setup Worker: `firstDeviceOwner.worker` on the original device, `enrollmentOwner.worker` on a joined device.
- At unlock, the same Worker becomes the Account owner through a same-Worker handoff (`windowAccountHandoff.ts`, `accountOwner.worker.ts`).
- It owns custody, every verification, IndexedDB storage, sync (fetch, submit, notifications), local reduction and history.
- The joined device also runs a `localStartup.worker` for one `inspect` call at page load.
- **The page owns** the UI, the WebAuthn prompts and the synchronous `localStorage` journal. It also owns the admission queue, the only editable Yjs document with its accepted projection and Undo, and text admission (`windowAccountMirror.ts`, `admissionQueue.ts`, `admittedWorkspace.ts`).
- **Duplicated between the two:**
- The page replays the whole document at every open, and compares its projection with its canonical copy on every received page.
- The Worker keeps the verified records and its own replays for verification.
- **There are no Worker-to-Worker channels** on this path.

#### Channels

All MessagePort traffic uses one framing (`src/crdt/workerChannel.ts`):
- The message shape is `{v, kind: call|reply|closed, owner, id, method, value}`.
- It is copied by structured clone, with no transfer list.
- A message is at most 1 MiB, with at most 8 calls in flight each way.
- Both sides walk every message (`workerMessageBytes`) and zero-fill its byte arrays afterwards (`eraseWorkerMessage`).

Sizes below are measured at 2,000 positions.

**A. Worker global messages** (copied; ports transferred)
- **Page to Worker:**
- `firstDeviceBootstrap` or `enrollmentBootstrap`: ticket, config, activity and two ports (`windowCeremonyUi.ts:420-437`, handled at `firstDeviceOwner.worker.ts:6-27`). 412 to 508 B, once per page load.
- `accountBootstrap`: one port (`accountWorkerClient.ts:436-446`). 237 to 240 B, once per open.
- **Worker to page:** `setupBooted`, `setupPreparationClosed`, `setupClosed` (`workerCeremonyUi.ts`), `accountBooted` (`accountWorkerOwner.ts:523`), and `accountWorkerClosed` with transition notices (`workerTerminal.ts`). 53 to 66 B each.
- **Joined device only:** `localStartupBootstrap`, one `inspect` call and `closed` (`localStartupClient.ts:44-58`).

**B. Setup root port** (`windowCeremonyUi.ts:240,243` ↔ `workerCeremonyUi.ts:213`)
- **Page to Worker:** `prepareHandoff` (110 B, reply 113 B), once at unlock, then `closed`.
- **Worker to page** (page handlers in `windowCeremonyJournal.ts:12-48`): `journalBegin`, `journalObservationBegin`, `journalPage`, `journalFinish`, `journalCount`, `legacyJournalCount`, `retireProtectedJournal`. These are setup's reads of the page's `localStorage` journal. None ran on these fixtures.

**C. Setup control port** (`windowCeremonyUi.ts:241,261` ↔ `workerCeremonyUi.ts:257`). It stays open after the handoff.
- **Worker to page:**
- `setupState`: UI state, 236 to 375 B.
- `credential`: the passkey prompt, 188 B. The page runs WebAuthn and replies with 445 to 554 B.
- `credentialCancel`.
- `recoveryRoute`: the page saves it to `localStorage`.
- `setupOpen`: 466 to 487 B. The page then opens the Account session and does the handoff.
- **Page to Worker:** `setupCommand` (85 to 118 B), `activity`, `configuration`, `setupClose`.

**D. Account port** (`accountWorkerClient.ts:258,276` ↔ `accountWorkerOwner.ts:176`). This is the main channel.

*Page to Worker calls:*

- **`open`**
- Payload: slot, code, pin, identity, flags (490 to 505 B); reply 432 B.
- Cause: unlock. The Worker opens the owner.
- **`configuration`**
- Payload: 102 B.
- Cause: open, or a setting change.
- **`ready`**
- Payload: 64 B.
- Cause: open. It ends the opening phase.
- **`activity`**
- Payload: 101 to 105 B.
- Cause: keydown, beforeinput, pointerdown and visibility or lifecycle events. One call is in flight at a time, and only the latest of each kind is kept.
- In the Worker it dispatches runtime events: input cuts reduction attempts and resets the retention quiet timer.
- **`workspaceHint`**
- Payload: admission status, 169 B.
- Cause: every change in the page's admission status (`workspaceBridge.ts:91-175`). The Worker updates its view; a local change can start a send.
- **`beginRecovery`, `recoveryPage`, `finishRecovery`**
- Payload: pages of at most 128 KiB.
- Cause: the page builds its mirror at open. The Worker loads all content records and streams them; the page replays them.
- **`flushJournal`**
- Payload: 71 B; reply 104 to 162 B.
- Cause: the page's 300 ms batch window, barriers, and `whenDurable()`.
- The Worker reads the page journal back, commits it to IndexedDB, then asks the page to remove the entries.
- **`workspaceFrames`, `workspaceFinish`, `workspaceCommit`**
- Payload: 76 B each; frames are at most 64 KiB.
- Cause: these run inside flights the Worker starts. They pull frames, acknowledge staging, or run the fenced operation.
- **`appendBatch`**: oversized local input only. Not seen in any run.
- **`sessionCommand`**: UI actions such as connect, sign out, roster, remove device and history. Not part of the six actions.

These page-to-Worker methods are unused on the operator's path:
- `receiveFetch`, `receiveRequest`, `receiveBegin`, `receiveInput`, `receiveVerify`, `receiveOutput`, `receiveFinish`, and `receiveApply` in the other direction.
- `baselineStart`, `authorityStart`, `baselineFinish`, `status`, `baselineStatus`.
- `compositionStatus`, `compositionRoster`, `compositionLocalHistory`, `compositionRemoveLocalHistory`.
- The product opens the session only in composed mode (`windowCeremonyUi.ts:330-341`). These non-composed methods are called only by tests and `scripts/performance/send-cost/driver.ts`. The Worker still registers their handlers.

*Worker to page calls:*

- **`workspaceOpen`**
- Payload: opening material, including the journal key; 616 to 619 B.
- Cause: once at open. The page builds the mirror.
- **`workspaceObserve`**: 75 B, once. The page starts sending hints.
- **`sessionStatus`**
- Payload: login, sync, device, history and reduction status; 305 to 560 B.
- Cause: every status change. The page updates React state.
- **`setupActorName` and `setupActorRename`**: 112 B, at the end of setup.
- **`workspaceDurable`**
- Payload: 75 B.
- Cause: before preparing an envelope (`accountReceive.ts:3896,4051`). The page calls `whenDurable()`, which calls `flushJournal` back into the Worker.
- **`journalBegin`, `journalPage`, `journalFinish`**
- Payload: 72 to 135 B. A page of the journal is 94 B when empty and 640 to 1,808 B with recent edits.
- Cause: opening, every fence and every flush. The page reads `localStorage`.
- **`journalRemove`**
- Payload: 689 to 1,857 B.
- Cause: a committed flush. The page deletes the committed entries.
- **`workspacePrepare`, then `workspaceApply`**
- Payload: 94 B and 75 B.
- Cause: the Worker has verified received updates, or has made an empty receive pass.
- The page stages the updates, then applies them, compares the projection and renders.
- **`workspaceFence`**
- Payload: 75 B.
- Cause: a reduction commit or save, or an authority change. The page takes the head of its input queue, flushes, then calls `workspaceCommit`.
- **`workspaceContext`**
- Payload: new journal key material, 950 B.
- Cause: the end of a fenced operation. The page rebinds its journal.
- **`passkey`, `passkeyCancel`**: a passkey needed after open. Not seen in these actions.

**E. BroadcastChannels**
- `done/slot-lifecycle` (`runtimePorts.ts:79-104`) posts only when a slot is retired. It carried 0 messages in every run.
- The `done/accepted-workspace/…` channel (`workspaceChannel.ts`) and the `done/accepted-text/…` channel (`textChannel.ts`) have no importer and are not in the production bundle.

**F. Web Locks** (`accountWorkerCohort.ts:55-70`, `windowWorkerLifetime.ts:31-47`)
- The page holds supervisor, window and slot locks. The Worker holds member locks.
- The page learns of Worker death by acquiring the member lock.
- There were 10 page and 8 Worker lock requests per run, all at open and none per action.

**G. `localStorage`** (page only)
- It holds the journal, config pins, recovery routes and pending device ids.
- A key press does one `setItem` (546 to 1,486 characters) and about 29 `getItem`.
- The Worker reaches the journal only through channel D.

**H. IndexedDB**
- The Worker owns the content stores: 99 to 182 transactions per action, 12 to 22 of them read-write.
- The page reads `slots` and `entries` at open (2 to 5 transactions) and nothing per action.

**I. Service worker:** 0 messages.

React's own scheduler MessageChannel is page-internal and is left out.

### 2. Counts

Messages each way and bytes, page to Worker / Worker to page. "Handler" is the page's handler time. "Task" is CDP page main-thread time.

| Action | Positions | Msgs to Worker | Bytes to Worker | Msgs to page | Bytes to page | Handler ms | Task ms |
|---|---|---:|---:|---:|---:|---:|---:|
| Page load to unlock form, original | any | 7 | 890 | 7 | 911 | 2 | n/a |
| Page load to unlock form, joined | any | 3 | 318 | 3 | 236 | 1 | n/a |
| Open, click to first frame, original | 0 | 58 | 5,885 | 58 | 9,940 | 52 | 72–78 |
| Open, click to first frame, original | 1,000 | 67 | 6,653 | 67 | 102,851 | 65 | 96 |
| Open, click to first frame, original | 2,000 | 76 | 7,201 | 76 | 196,956 | 67–78 | 106–119 |
| Open, click to first frame, joined | 2,000 | 63–65 | 6.6–6.8 K | 63–65 | 195–196 K | 32–41 | 107–123 |
| One key press in a card, with its send | 0 | 29 | 3,411 | 29 | 4,484 | 2.3 | 17 |
| One key press in a card, with its send | 2,000 | 29 | 3,411 | 29 | 4,484 | 2.8 | 41 |
| Ten keys in 1.2 s, with the send | 2,000 | 65 | 12,375 | 65 | 14,078 | 5.0 | 103–110 |
| Card added, sent and accepted (first in a session) | any | 28 (38) | 4,242 (5,429) | 28 (38) | 5,350 (7,116) | 2–5 | 22–40 |
| Card move, with its send | any | 28 | 3,430 | 28 | 4,534 | 2.5–3 | 34–41 |
| One card received from the other device | 0 | 23 | 2,583 | 23 | 3,581 | 3.3 | 12 |
| One card received from the other device | 2,000 | 22–23 | 2.5–2.6 K | 22–23 | 3.3–3.6 K | 4.8–7.5 | 31–58 |
| Idle, per routine receive pass (~18 s) | any | 11 | 1,207 | 11 | 1,566 | 1–2 | 1–15 |
| Local reduction, one attempt (~11 s) | 2,000 | ~104 | ~9 K | ~104 | ~26 K | ~30 | — |

I ran the actions three times at 2,000 positions. The counts were identical each time, except where a routine receive pass added 11 messages each way to a window.

#### One key press, step by step

Each count is per direction (a call and its reply).
- **At once:** `activity` ×2 (keydown, beforeinput), `workspaceHint` ×1, `sessionStatus` ×1.
- **At 318 ms, the batched flush:**
- `flushJournal` ×1.
- The Worker reads the journal back: `journalBegin`, `journalPage`, `journalFinish`.
- It commits, then calls `journalRemove`.
- **The send:** `workspaceDurable` ×2. Each one causes an empty `flushJournal` with its own three-call journal read.
- **Status:** `sessionStatus` ×5 more and `workspaceHint` ×5 more.
- **Page counters agree:** 3 flushes per key press, one of them with content. Ten keys typed in 1.2 s still caused only 3 flushes. A card add or move adds one projection check.

#### Receive

- The joined device runs one prepare flight carrying a 473 B frame, then an empty second flight.
- The page's `workspaceApply` handler takes 5.4 ms at 2,000 positions and 1.3 ms at 0, so it grows with the document.

#### Open at 2,000, by method

- `recoveryPage`: 18 calls, 188,065 B of replies. At 1,000 positions it was 94 KB in 9 calls.
- Journal reads: 8. `setupState`: 7. `sessionStatus`: 5. `workspaceHint`: 3. `flushJournal`: 2.
- One each of: `open`, `credential`, `setupOpen`, `prepareHandoff`, `workspaceOpen`, `workspaceObserve`, `workspaceDurable`, `beginRecovery` and `finishRecovery`.

#### Local reduction

This was the release build: automatic reduction on the original device at 2,000 positions.
- It started about 10 s after the device went quiet and finished in one attempt, so no separate progress save happened.
- Over 11 s it sent 80 `sessionStatus` messages (23 KB, 28 ms of page time) and 5 journal reads.
- It made one fenced commit:
- `workspaceFence` at 13.81 s, then `workspaceCommit`, then a journal read.
- Then 691 ms of Worker work.
- Then `workspaceContext` (950 B), the frames, and the reply at 14.50 s.
- **The page's input queue was held for 694 ms.** Local input waits behind it: in `admissionQueue.ts:971-995`, a job at the head of the queue holds back later input.

#### Page CPU, profiled at 2,000

- **One key press:** 19 ms busy in a 4.8 s window. React 3.8 ms, CodeMirror 1.9, postMessage 1.0, Yjs 0.8; the rest is native rendering.
- **Ten keys:** 61 ms busy. Yjs and lib0 together 4.0 ms.
- **One received card:** 17 ms busy. Yjs and lib0 1.6 ms.
- **The open:** 115 ms busy.
- Yjs and lib0: 17 ms (the replay).
- React 11.6, CodeMirror 7.9, Markdown 7.2, garbage collection 7.4.
- The probe's own message sizing: about 7 ms.

#### Handoff slot use

- **Idle:** two empty flights of 2.5 and 4.9 ms in 40 s (0.02% of the time).
- **Reduction watch:** one 694 ms fence and 10 empty flights in 180 s (0.41%).

### 3. Opening

Times are milliseconds from the true click to the second frame after the shell appears. The segment boundaries are the Worker's milestones, converted to the page's clock.

| Device, positions, build | Click to authorized | Pass A | Pass B | Owner to editor | Editor to frame | Total | Page task |
|---|---:|---:|---:|---:|---:|---:|---:|
| Original, 0, release | 105 | 126 | 22 | 17 | 48 | 317 | 71 |
| Original, 1,000, release | 127 | 1,477 | 1,329 | 100 | 62 | 3,095 | 96 |
| Original, 2,000, release (3 runs) | 121–132 | 2,825–2,860 | 2,745–2,836 | 140–147 | 84–91 | 5,926–6,056 | 106–117 |
| Original, 2,000, no automatic reduction | 120 | 2,991 | 2,811 | 138 | 89 | 6,149 | 119 |
| Original, 2,000, `dist/` (no milestones) | | | | | | 6,580 | 122 |
| Joined, 2,000 (2 runs) | 256–267 | 2,443–2,485 | 1,860–1,926 | 69–80 | 46–55 | 4,716–4,772 | 107–123 |

The medians for the original device at 2,000 positions are 130 / 2,852 / 2,830 / 140 / 86 ms, total 6,036 ms. Pass A and pass B are each 47% of the open.

**Who does what during the open:**
- **The page works for about 115 ms (1.9%).** That includes about 21 ms of replay and projection check, and about 27 ms of React, CodeMirror and Markdown.
- **The Worker works for about 5.8 s:** the two passes, plus 87 ms loading the recovery data.
- **The page waits on the Worker** for almost the whole open.
- **The Worker waits on the page for about 30 ms:**
- the passkey: 7 ms with a virtual authenticator; a real prompt adds human time;
- 8 journal reads, each under 1 ms;
- the mirror build.
- **"Owner to editor" (140 ms) breaks down as:** Worker recovery load 87 ms, the 18-page stream about 20 ms, and page replay, fork and compare about 21 ms.
- **Order:** the handoff happens at about 55 ms, before the passkey at 115 to 122 ms. Both passes then run in the one Worker.

**Compared with phase 555** (3,000 positions): 135 / 5,478 / 5,129 / 210 / 115 ms, total 11,085 ms.
- **Scaling.** The passes look linear here: pass A 1.48 s at 1,000 and 2.85 s at 2,000; pass B 1.33 s and 2.83 s. A straight line gives about 4.2 s and 4.3 s at 3,000, roughly 20% under phase 555.
- **Possible cause.** Phase 559 made hex encoding about eleven times cheaper, and phase 555 had found hex conversion the largest single cost in pass A (0.86 s).
- **Not established.** The fixtures come from different lineages, though both have 7.2 rows per position, and I did not open a 3,000-position device.
- **What changed on the opening path since phase 555:**
- phase 559 (hex encoding);
- phases 557 and 558 (`inboundLedger.ts`);
- phase 565 (progress counters in `localBaselineReplay.ts`);
- phase 563 (setup closing notice);
- phase 567 (index bounds; no effect below 32,768 rows).
- **What did not change:** the two passes, the recovery stream and the page replay.

#### START-ONE-OWNER: the options open to the operator

I have not chosen among these.

1. **Build one owner and amend the coverage control.**
 - Saves about 2.8 s of 6.0 s at 2,000 positions (phase 555: 5.4 s of 11.1 s at 3,000).
 - Risk: the required Q-01 control "cold replay refuses missing or changed content" (2026-09-12) loses its startup half.
 - The background audit uses the same branch as the live owner, so a fault in that branch would never be caught.
2. **Build one owner and keep the fallback coverage check, run once at open on the live owner's verified census.**
 - Saves nearly as much. Phase 555's profile puts the check's own work at about 0.1 s, and at most a few hundred ms at 3,000. This is unmeasured.
 - It keeps the control.
 - Risk: one new hook into the live verified census, in a security path. The estimate comes from a profile, not from a build.
3. **Keep pass A.**
 - It costs about 2.8 s per open on a device that has not reduced, at 2,000 positions.
 - On a reduced device phase 555 measured it at 160 ms.

Whichever option is chosen, the joined device's pre-verification has the same shape and needs its own change (START-JOINED). On that device pass A is 2.44 to 2.49 s of 4.7 s.

### 4. Findings, ranked by measured cost

1. **Start-up double verification.**
 - *Status:* measured. It happens inside the Worker; it is not a boundary crossing.
 - *Cost:* pass A takes 2.85 s of 6.04 s on the original device, and 2.44 to 2.49 s of 4.7 s on the joined device.
 - *Still needed:* only for the coverage control (see the options above).
 - *Would touch:* `accountStartup.ts`, `joinedAccount.ts`, the Q-01 control in `test/account-receive/native.test.mjs`, and `account-receive-wrapper.mjs`.
2. **The reduction commit holds the page's input queue.**
 - *Status:* measured once.
 - *Cost:* 694 ms at 2,000 positions, with local input waiting the whole time. Also 80 status messages in 11 s.
 - *Why (from reading the code):* a fenced operation must switch the page journal to new key material (`windowWorkspaceQueues.ts:122-146`) with no input in between. Today the Worker's whole commit runs inside the fence (`workerWorkspaceQueues.ts:138-177`).
 - *Still needed:* the fence is needed for the key switch. Whether the heavy work must also run inside it is a design question.
 - *Guessed, not measured:* it grows with history, and progress saves hold the queue the same way. No progress save happened at this size.
3. **The page's replica at open.**
 - *Status:* measured.
 - *Cost at open:* 140 ms, 2.3% of the open. It grows with document size: 94 KB at 1,000 positions, 188 KB at 2,000.
 - *Cost per receive:* 5.4 ms against 1.3 ms at 0 positions; about 1 ms of Yjs work per key press or receive.
 - *Why:* the journal is in `localStorage`, so input must be admitted against a document on the page. The page's comparison checks its own projection; it is not a second cryptographic check.
 - *Still needed:* yes, as long as the journal design stands.
4. **Journal round trips on every flush.**
 - *Status:* measured.
 - *Cost:* about 20 of the 29 messages per key press, each under 1 ms of page time.
 - *Redundant part:* two of the three flushes per send are empty. They come from `workspaceDurable`.
 - *Why:* only the page can read `localStorage`.
 - *Removable (read in the code, not tried):* the empty flushes, since the page already tracks `journalDirty` (`admissionQueue.ts:573-597`). The saving is small.
5. **Empty receive handoffs while idle.**
 - *Status:* measured.
 - *What happens:* every routine receive pass (about every 18 s) makes an empty prepare flight, 11 messages each way, holding the slot for 2 to 10 ms.
 - *Cost:* negligible in time. But it is what shows "Input is waiting to be saved." when nobody is typing (BANNER-NOT-INPUT).
6. **Status chatter.**
 - *Status:* measured, small.
 - `sessionStatus` 6 to 9 times per send and 80 times per reduction; `workspaceHint` 6 to 10 times per action.
7. **The single handoff slot.**
 - *Status:* only its use was measured: 0.02% idle, 0.41% across a reduction.
 - Refusals happen inside the Worker, so the page probe cannot see them.
 - This is a scheduling issue (REDUCE-HOLD-RESIDUAL), not a traffic cost.
8. **Passkey prompts.**
 - *Status:* measured; a fixed constraint.
 - One round trip per open: 188 B out, 445 to 554 B back.
9. **Whole-view copies on the send path.**
 - *Status:* read in the code; not a crossing.
 - They happen inside the Worker. A send crosses the boundary only as about 20 small messages. Phase 554's timers still apply: 120 ms per sent position at 3,000 for the proposal clone.
10. **Dead code.**
  - *Status:* read in the code.
  - Two BroadcastChannel modules are not in the bundle, and about 16 non-composed session methods have no product caller.
  - There is no runtime cost.

**Where the operator's suspicion is borne out and where it is not.**
- *Not borne out for cost:* crossings are few, small, flat in history size, and under 2% of page time.
- *Borne out for structure in three places:*
- the reduction commit running inside the page's input fence;
- the empty durability flushes and idle receive handoffs;
- the status chatter.
- *A leftover that is still justified:* the replica and the journal round trips come from putting the journal on the page, and that reason still holds.

### 5. What a page-side probe cannot see, and what a later phase would add

- **Worker time per incoming message, by method.** Add timers around the dispatch in `workerChannel.ts:176-226`, behind the profile flag.
- **Worker time spent waiting on the page.** Measure request-to-reply time for calls the Worker starts (`workerChannel.ts:237-261`), especially:
- journal reads (`workerJournalRead.ts:8-46`);
- `workspaceDurable` (`workspaceBridge.ts:209-213`);
- `workspaceOpen` (`workerAccountComposition.ts:38`);
- fence and context (`workerWorkspaceQueues.ts:145-169`), to split the 694 ms into work and waiting.
- **How long input waits behind a fence.** The page already has `waitLocal` and `admissionLocal` timers under the profile flag (`admissionQueue.ts:939-965`). A run that types during a reduction commit would measure it with no code change. I did not run it.
- **Structured-clone time.** Only sizes are estimated here; time needs CDP tracing or timers.
- **Progress saves.** None happened at 2,000 positions. A larger or interrupted reduction is needed to see them.
- **Worker-to-Worker traffic.** There is none on this path.
- **Not measured at all:** phone speed, WebKit, Firefox, a real passkey, network round-trip time, larger documents.
- **Messages the six actions never use:** `sessionCommand`, `passkey`, `passkeyCancel`, `credentialCancel`, `recoveryRoute`, `setupClose`, `appendBatch`, `journalObservationBegin`, `journalCount`, `legacyJournalCount`, `retireProtectedJournal`, an authority-change fence, and the non-composed methods.

### Overlap, rules and refusals

- **Overlap.** I checked `ps` before every run (`overlap-log.txt`), and later runs also waited for any foreign run (`runs2.sh`). One overlap could not be avoided:
- A Playwright packaged-account run (`recovered-baseline-rollback.spec.ts`, from `/private/tmp/done-573.irm5qE/candidate`, port 53221) started about 21:40:21, after my check, while my reduction watch was running (21:39:09–21:42:24). It ended about 21:43:40.
- My open and the whole reduction (21:39:23–21:39:38) finished before it started. Only the later idle part of the watch overlapped.
- My next run waited 76 s for it to finish. There was no other overlap.
- **Tree.** I fingerprinted `git rev-parse HEAD`, `git status --short` and the `dist/` hashes (`tree-state-ref.txt`).
- I checked them before every run after the coordinator's message, and at the end. They never changed.
- Nothing was written into the repository.
- Every browser and server I started has exited. Nothing is listening on 54611 or 54614.
- **Refused tool calls:**
- One Bash call that chained `sleep 60` before a check was blocked. Later waits were `until` loops with deadlines.
- Writing `report.md` to scratch was refused. I did not retry, which is why the report is here instead.
- **Provenance.** All numbers come from my two scratch builds of `f6142f6b1`, or from `dist/` (identical client source). None was lost.

### Files

All in `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/wps/`:
- **Probe and runner:** `probe-init.js`, `run.mjs`.
- **Summarisers:** `summarise.py`, `table.py`, `timeline.py`, `opening.py`, `flights.py`, `winline.py`, `attribute.mjs`.
- **Guards:** `runs2.sh`, `tree-state.sh`, `check-overlap.sh`.
- **Raw results:** `runs/<run>/` (page and Worker dumps, metrics, network, CPU profiles, `summary.txt`).
- **Logs and builds:** `logs/`, `runs-index.txt`, `overlap-log.txt`, `build-release-profile/`, `build-noauto-profile/`.

---

# The follow-up measurements (at `aa2ff4e5b`)

Both follow-up measurements are done. All numbers belong to `aa2ff4e5b`.

**What was run**
- **Build.** I rebuilt the release-flags bundle with the profile flag from `aa2ff4e5b` into `wps/build-release-profile-573`, using `vite build --outDir <scratch>`. `dist/` was not touched.
- **Fixture.** A fresh copy of the phase 565 lab `snap-2000` for each run. The original device has 2,000 positions and 14,402 rows; the joined device has 5,407 rows.
- **Path.** The same packaged-app path as before: the real UI, a virtual passkey, the in-process service on my ports 54611 and 54614, desktop headless Chromium, sync on.
- **Runs.** Three runs, one at a time: `r573-reduced`, `r573-type1`, `r573-type2`.
- **Guards.** Before each run, `HEAD` was `aa2ff4e5b`, `git status --short` was empty and the `dist/` hash was unchanged, and they still were at the end.
- **Raw data.** Everything is under `wps/runs/r573-*`, with the scripts `opening2.py` and `typing.py`.

### 1. Opens after reduction

**Method**
- I opened the device once while unreduced, on the new build.
- Then I let automatic reduction run and checked that it completed:
- **Original device:** finished 15 s after the open settled. The `content`, `heads` and `outbound` rows fell from 14,402 to 0. The fenced commit's reply arrived, and the Worker began reporting baseline reuses.
- **Joined device:** also finished within 15 s, well inside the ten-minute limit. Its rows fell from 5,407 to 0.
- I waited 20 s more, closed the device, and reopened the same profile three times. I carried the passkey's credentials over between launches.

**Original device, 2,000 positions** (all times in ms):

| Open | Click to authorized | Pass A | Pass B | Owner to editor | Editor to frame | Click to frame | Page task |
|---|---:|---:|---:|---:|---:|---:|---:|
| Unreduced | 138 | 2,927 | 2,763 | 144 | 102 | 6,075 | 138 |
| Reduced 1 | 117 | 152 | 41 | 23 | 55 | 388 | 102 |
| Reduced 2 | 136 | 173 | 43 | 25 | 57 | 434 | 110 |
| Reduced 3 | 126 | 169 | 43 | 29 | 58 | 426 | 110 |
| **Reduced median** | **126** | **169** | **43** | **25** | **57** | **426** | **110** |

**Joined device, 2,000 positions** (all times in ms):

| Open | Click to authorized | Pass A | Pass B | Owner to editor | Editor to frame | Click to frame | Page task |
|---|---:|---:|---:|---:|---:|---:|---:|
| Unreduced | 267 | 2,563 | 2,045 | 136 | 51 | 5,062 | 120 |
| Reduced 1 | 256 | 86 | 38 | 22 | 46 | 448 | 96 |
| Reduced 2 | 286 | 124 | 44 | 25 | 50 | 528 | 105 |
| Reduced 3 | 249 | 88 | 34 | 21 | 46 | 437 | 96 |
| **Reduced median** | **256** | **88** | **38** | **22** | **46** | **448** | **96** |

**What changes on a reduced open**
- **Time.** The open falls from 6.1 s to 0.43 s on the original device, and from 5.1 s to 0.45 s on the joined device.
- Pass A drops from 2.9 s to 0.17 s, in line with phase 555's 160 ms on a reduced device.
- Pass B drops from 2.8 s to 0.04 s.
- **What remains.** On the original device, about 126 ms is unlock and passkey, and 57 ms is rendering. The page's main-thread time stays about 100 ms.
- **What reaches the page.**
- The recovery stream shrinks from 18 pages and 188,065 B to one page of 16,621 B.
- Total bytes to the page fall from 197,031 to 29,132 on the original device, and from 196,307 to 27,178 on the joined device.
- The message count rises slightly: 76 to 80 each way on the original device, 67 to 69 on the joined device. A reduced open also includes one empty receive flight, one more journal read with its flush, and more status hints during the open.
- Bytes to the Worker are 7,201 → 8,122 (original) and 6,877 → 7,648 (joined).

**Limits**
- This is one fixture and one machine, with three reduced opens per device.
- These reduced devices hold no new writing since their reduction. A reduced device that has written since would replay that suffix too; I did not measure that case.
- At `aa2ff4e5b` the unreduced open (6,075 ms) is in the range I measured at `f6142f6b1` (5,926 to 6,149 ms).

### 2. Typing during the reduction commit

**What a person sees**
- When the commit's fence starts, "Input is waiting to be saved." appears at once, before any key is pressed. It stays up for the whole fence: 599 ms and 501 ms in the two attempts.
- Characters typed inside that window do not appear. When the fence ends, they all appear together in one update. That is about 0.4 to 0.6 s after each key press.
- Nothing is lost, and no other notice appears.
- The input does not cut the commit, which runs to its end.

**Method**
- I added a card, opened it for editing, and typed three baseline keys well before the reduction.
- I then waited for the `workspaceFence` call to reach the page and typed `x`, `y`, `z` about 100 ms apart.
- Two attempts, each on a fresh copy, used 2 of the 5 allowed. Both landed all three keys inside the window.

**Per key, measured from the key's own keydown:**

| Key | Attempt 1: pressed after fence start | Attempt 1: painted | Attempt 1: admitted (journal write) | Attempt 2: pressed after fence start | Attempt 2: painted | Attempt 2: admitted |
|---|---:|---:|---:|---:|---:|---:|
| x | +7 ms | +595 ms | +589 ms | +7 ms | +496 ms | +490 ms |
| y | +110 ms | +492 ms | +487 ms | +112 ms | +391 ms | +387 ms |
| z | +215 ms | +387 ms | +384 ms | +216 ms | +287 ms | +284 ms |
| Baseline keys, outside reduction | — | 3.6 to 12 ms | 1.2 to 6.7 ms | — | 3.8 to 9.9 ms | 1.4 to 4.4 ms |

**How it unfolded**
- **Fence length.** 595 ms in attempt 1 and 497 ms in attempt 2, from `workspaceFence` to its reply.
- **Admission wait.** The page's `waitLocal` timer agrees with the journal writes: 3 calls per attempt, 1,456 ms total with a 588 ms maximum in attempt 1, and 1,157 ms total with a 488 ms maximum in attempt 2. Outside the fence, three keys waited 0.0 to 0.2 ms in total.
- **When characters appeared.** In both attempts, all three characters entered the editor in one DOM change, 4 to 5 ms after the fence ended, and were painted 2 to 3 ms after that.
- **The notice.** It showed on both editors' status lines from the fence's start to 4 ms after its end. "Input is waiting for storage." never appeared, and no error was reported.
- Separately, the same notice flickered for 2.3 to 2.7 ms at routine receive passes, with nobody typing (BANNER-NOT-INPUT).
- **Commit not cut.** The page sent its `activity` messages for these keys during the fence, and each got its reply within 2 to 24 ms, so the Worker had the signal. The commit still ran to completion:
- `workspaceContext` and the fence's reply came at the end;
- the rows fell from 14,431 to 11 (the 11 left are the writing typed after the cut);
- the Worker reported baseline reuses.

**Limits**
- Two attempts, one fixture, an M1 desktop. On a phone the window would be longer.
- Only keys landing inside the fence were tested. Input during the earlier part of an attempt, before the fence, is designed to cut the attempt; I did not exercise that.
- The earlier 694 ms fence at `f6142f6b1` was a single untyped sample. The 595 ms and 497 ms here are on a different build and are also small samples.

### Overlap and refusals

- **Overlap.** The `ps` check before and after each run found no Playwright, Chromium, Vitest or `node --test` run that was not mine, so no run overlapped and none had to wait.
- **Cleanup.** Every run's browsers and servers exited, and nothing is listening on 54611 or 54614.
- **Refusals.** No tool call was refused.
