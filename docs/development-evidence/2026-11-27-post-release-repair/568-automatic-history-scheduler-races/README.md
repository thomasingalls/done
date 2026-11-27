# Phase 568 — The automatic history scheduler looks again after a race, parks a refused command, and does not resend its own waiting snapshot

Service-history maintenance has had an automatic scheduler since phase 126, behind the build flag `VITE_ACCOUNT_HISTORY_AUTO`, which is 0 in production. It could not be left running. This phase makes three things it did wrong on a device right, and repairs its only browser test. **The flag stays off: nothing the operator's released devices do changes.**

- **Another device moving the account no longer stops it for the session.** When another device verified a snapshot, or the account's carried sources changed, between two of this device's own reads, the scheduler stopped until the app was reopened. Now it looks again on a later event, waiting as it already did after a connection failure (1, then 2, 4, 8 and 16 minutes). Real faults still stop it.
- **A snapshot it cannot make is not attempted again and again.** When Create, Verify or Resume is refused because the snapshot would be too large for devices to install, or because it would replay more than 4,096 uploads, the scheduler remembers that, keeps it in its status, and does not run the same command again until the snapshot list on the service has changed.
- **Its own snapshot waiting for the other device is not sent again on every notification.** The device that made a snapshot used to send the whole snapshot again each time the account changed while it waited for the other device to verify it. Now it waits. It still sends again a snapshot the service never received, and it still finishes once the other device has verified.
- **The browser test of the scheduler works again.** It had failed since the scheduler moved into the Account Worker, because the test's small-threshold change was applied to the page and never reached the Worker. It now also checks that the waiting device sends nothing more.

None of this removes a press yet. Snapshots are still triggered by local records and an hour, pruning is unchanged, and nothing is discarded automatically; those are later steps.

## Why this step, and who decided

The operator's priority, verbatim:

> "I keep saying - maybe not here, but i feel like i've been saying this for months now - that we need automatic history reduction for synced devices to be a priority. right now you have to take two snapshots and then click a button to confirm. this feels like it could be done automatically at least when each device in the device list is known to be recently, completely synced"

And on that condition:

> "to be clear, i made this statement on a hunch, not a rigorous analysis of technical requirements. if there's another condition with better properties that would accomplish the goal, we should at least consider it"

Investigation 568i (2026-11-27) found why the scheduler cannot be left running and proposed a staged plan, H1 to H9. Its report is filed here as [investigation.md](investigation.md), by the coordinating session at review. The investigation's run `auto1` is the one lab source this record relies on, as an extract ([lab-auto1-history-actions.txt](lab-auto1-history-actions.txt)).

The operator was asked "Start building automatic service history with its first step?" and did not answer that question. **The coordinating session started this step on the operator's stated priority**, because it needs none of the open decisions and leaves the flag off. It narrowed the plan's H1 to the device side, set the four changes and the tests asked for below, and ruled out any service change, catalog-only inspect, trigger changes, automatic discard, clearing the producer's saved attempt, UI or product strings, pruning conditions and turning the flag on outside tests and lab builds. The operator answered one more question, "Condition automatic pruning on the snapshot instead of on what each device has read?", with "Yes, snapshot-based"; that concerns a later step (H8), not this one, and the coordinating session records it. Every other choice here is this agent's, listed under "Decided without asking".

**Base:** `e74b9ce2f01d467415f13475b5063ef9c4adc136` (phase 567; tree `de4cbb73874d3235d92e017967b69540efad67e8`), branch `claude/history-size-and-sending`, worktree `l2-onboarding-863db1`. Nothing was staged, committed or pushed.

## What changed

Seven product files: `src/account/automaticHistoryMaintenance.ts` (the scheduler), `src/account/historyFailure.ts` (one error type), `src/account/historyMaintenance.ts`, `src/crdt/historyOwner.ts` and `src/crdt/historySource.ts` (which refusals carry it), `src/crdt/accountReceive.ts` (wiring) and `src/crdt/accountSessionBridge.ts` (the new status reason).

### 1. A race between devices does not halt the scheduler

**At `e74b9ce2f`.** The scheduler halted (`owner-error`, until reopen) on any failure `retryable` did not accept, and `retryable` (in `accountReceive.ts`) accepted only `HistoryTransportUnavailable` (every service refusal and every missing reply on the history route) and `HistoryReceivePending`. Every refusal the device raised itself halted. Those refusals already carried codes since phase 551, but the codes could not tell a race from a fault: `history-prune-unchanged` named both a catalog that moved between two reads and a missing admitted snapshot, `history-advanced` named both a race and a read page whose snapshot disagrees with its own signed catalog, and the moved source list was a plain `Error`.

**Every refusal the device raises on these paths, and how it is classified now:**

| Where | Refusal | Race? | Why |
|---|---|---|---|
| `historyMaintenance.ts`, after reading latest and pending | "History advanced while reading" (`history-advanced`) | **yes** | two signed catalogs from consecutive reads differ in latest or sequence: another device admitted |
| `historyMaintenance.ts`, prune, latest and previous reads | "Pruning requires two unchanged admitted snapshots", catalogs differ | **yes** (new branch) | the same, between the two prune reads |
| same | the same refusal, catalogs equal but a snapshot or admission missing | no | the service keeps both admitted snapshots (`account-service/historyCheckpoint.ts`); a missing one at sequence 2 or more is a fault; below 2 it is the manual flow's "not yet" |
| `historyOwner.ts`, `previous()` during Create or Verify | "History advanced during preparation", latest moved | **yes** (new branch) | the latest snapshot named by the catalog is no longer the one this command started from |
| same | the same refusal, checkpoint presence disagrees with the expected hash | no | unreachable after the transport's page verification; kept as it was |
| `historySource.ts`, each carried source read in the replay | "History source inventory changed during replay", the service's source list differs from the one the replay was given | **yes** (new branch) | the list given came from an earlier signed page (Create's pending read, or the checkpoint Verify admits, which `describe` already required to equal the page's) |
| same | the same message, the source does not match its reference | no | an integrity failure (the page verifier already refuses it first) |
| `historyMaintenance.ts`, `exchange` | "History catalog sequence changed" (`history-advanced`) | no | the snapshot is bound to that catalog by hash inside one signed page, so a mismatch is the service contradicting itself, not a race |
| `historyMaintenance.ts` | `history-local-progress`, `history-reply-unverified`, `history-finish-saved`, "Prepared history source changed", "History admitting actor changed", "Retained history attempt belongs to another actor" | no | local storage, integrity or an owner-scheduler disagreement |
| `historyOwner.ts`, `historySource.ts` | "Unknown history checkpoint authority", "History source has unknown membership" | no | a checkpoint under a membership this device has not received yet looks exactly like one under no real membership |
| `historyOwner.ts`, delivery reads inside the replay | `HistoryRefusal` with `history-timeout`, `history-unreachable`, `history-refused` and others | no | not races; they still halt (see "Found and left") |
| scheduler | "Invalid history scheduling result", "History prune was not confirmed" | no | invalid results |

Service refusals (`checkpoint-busy`, `state-changed`, `sources-changed`, `checkpoint-conflict` and the rest) were already retried: the HTTP transport throws `HistoryTransportUnavailable` for each.

**Changed.** A new class, `HistoryAccountMoved extends HistoryRefusal` (`historyFailure.ts`), is thrown on the four race branches with the code and message each had. The scheduler takes a second classifier, `raced(cause)`, wired as `cause instanceof HistoryAccountMoved`; a race takes the connection path (`needsInspect`, the shared failure counter and its backoff, waiting for an event unless one arrived during the attempt) with the new status reason `raced`. The session bridge's closed reason list accepts `raced`; without that the bridge would refuse the whole session state whenever the flag is on.

**The manual flow says the same.** A page-requested command wraps any failure with `historyCommandFailure`, which takes the code from the error's own `code` and its message. For the three coded races both are unchanged. For the source list, a plain `Error` used to become `history-failed`; the new error carries `history-failed`, so the page shows the same sentence. A node case checks the code, message and sentence for "advanced while reading", and that an early prune is still a plain refusal.

### 2. A refused command is parked, and its refusal kept

**At `e74b9ce2f`.** `capture()` kept `sequence`, `pending`, `canDiscard` and `pruned` and dropped everything else. How a too-large or replay-bound outcome reaches the scheduler: **only as a status field.** `runHistoryMaintenance` catches `HistoryReplayLimit` from both `prepare` and `admit` and returns `replay`, and no other path in the history commands throws it (it is raised only inside `readHistorySource`, called from those two and from the replacement path, which is not a history command). `tooLarge` is always a field. What then repeated:

- Create refused (`tooLarge` or `replay` with role `new`, pending `none`): run again after the next 1,024 records and hour. A too-large Create runs the whole replay each time (12 s at 2,207 uploads on the desktop, sync paused meanwhile, per the investigation).
- Verify refused (role `pending`): pending stays `verify`, so the scheduler ran Verify again up to three times in the same turn and again on every account notification, downloading the pending snapshot each time.
- Resume refused (`tooLarge` role `saved`): the same, three times per turn.

**Changed.** `capture()` also keeps `tooLarge` and `replay` (each as its role and two counts, validated; anything else halts as an invalid result). After any command other than Inspect whose own answer carries one, the scheduler parks that command with the catalog sequence and pending state it met, and does not run it again while answers show the same two. `canCreate()` honours a parked Create, so the schedule does not even arm a timer for it. Any answer with a different sequence or pending state ends the park. While parked, the refusal stays in `status.history` beside later Inspect answers. Prune is not parked: a prune that is not confirmed halts, as phase 126 decided and its unit case requires.

### 3. The producer's own waiting proposal reads as waiting

**At `e74b9ce2f`.** `describe()` (`historyMaintenance.ts`, line 420 at the base; the report's "399-400" is the `moot` computation just above) reports `resume` whenever this device has a saved attempt and a proposal is pending, unless it is the one being cancelled. That covers two different situations:
- **Finish or recover.** The saved proposal is not pending on the service: another device verified it (it is now latest, `saved` undefined), or its publish never arrived (`saved: 'sendable'`). Resume must run.
- **Wait.** The saved proposal is the one the service holds as pending (`saved: 'waiting'`). On a multi-device account Resume re-sends it, the service answers with the same pending page, and the owner answers `waiting`. On a **single-device account** Resume admits it (the producer is the only device that can), which the manual flow needs after a publish whose admission did not complete; the history view says so ("resuming it admits it on a single-device account").

The scheduler cannot see how many devices the account has, so `resume` with `saved: 'waiting'` alone does not say which. Every account notification other than content (its own publish's notification included: the service notifies the initiating device of control changes) started an Inspect, which said `resume`, so the scheduler re-sent the whole proposal. The re-send itself causes no further notification: the service notifies only when the catalog row changed. Investigation run `auto1`: B published at 32.3 s and again at 34.7 s, then finished at 72.8 s after A's admission.

**Changed (scheduler only).** The owner's own `waiting` answer is the evidence the scheduler lacked: the owner says `waiting` only for this device's proposal on a multi-device account (`describe` and `finish` both). The scheduler keeps the sequence at which it got that answer, and a later `resume` at the same sequence with `saved: 'waiting'` is treated as waiting (reason `peer`, the turn ends). Any other answer clears it. So:
- a proposal the service does not hold (`sendable`) is resumed and re-sent;
- one another device verified (sequence moved, `saved` undefined) is resumed and finished;
- on a single-device account the owner never answers `waiting`, so a found proposal is resumed and admitted;
- a newly opened scheduler finds `resume` with `saved: 'waiting'` before any `waiting` answer, so it resumes once (one re-send), learns, and then waits. The same after a publish whose reply was lost.

`saved` is used for this one comparison and not kept in the status. The manual buttons and their sentences are unchanged; no manual-flow test showed a defect.

### 4. The packaged browser test

**Why it failed at `e74b9ce2f`.** Its build lowers `SERVICE_HISTORY_MIN_RECORDS` from 1,024 to 1 through a Vite transform plugin, so that one card makes Create due, and installs probes. The plugin was in the build's top-level `plugins`, which a Vite build applies to the page bundle only; worker bundles take `worker.plugins`. Since the history owner and its scheduler moved into the Account Worker, the Worker's copy kept 1,024, so one card never made Create due. The scheduler did run and inspect (the flag reaches the Worker through `define`), which is why the page saw history reads and no publish. The probes were in the page's copy, which never runs, so the diagnostics printed nothing. Not a product defect.

Shown: at `e74b9ce2f` with diagnostics that read the Worker, the first case failed in 48.1 s with no probe set in the one Worker (`[{}]`). With only the plugin added to `worker.plugins` and no product change, both cases passed (26.3 s and 37.3 s).

**Repaired.** The plugin is applied to the Worker bundle (5 Worker entries import the module) and to the page. Every probe anchor must occur exactly once, so a moved anchor fails the build instead of silently doing nothing; the page's copy, which the React compiler's Babel pass has already re-printed, gets only the threshold change. The diagnostics read the Worker's globals through `page.workers()`. The second case now also waits until the producer's scheduler has run an Inspect after its Create on its own notification, and requires that it ran no Resume and sent one publish, and at most two by the end (the proposal and the finish).

## Tests

### Everyday suite (`pnpm test`)

| Case | File | What it trips |
|---|---|---|
| looks again on a later event after the account moved, under the same backoff, and never halts | `test/automaticServiceHistory.test.ts` | two races in a row: idle with reason `raced`, waits for an event, backoff 1 then 2 minutes; then an unclassified failure still halts |
| keeps a create refused past the replay bound or as too large, and does not repeat it until the catalog changes | same | each outcome; three hourly events with growth: Inspect only, outcome kept; then a new sequence: Create again |
| does not repeat a verify or resume refused for the same catalog | same | Verify too large, Verify past the bound, Resume of a saved snapshot too large: one command per turn, none on the next event, again after the sequence changes |
| reads its own pending proposal as waiting once the owner said so, and still resumes a lost or verified one | same | three notifications after Create's `waiting`: Inspect only; `sendable`: Resume; verified: Resume and done |
| resumes its own pending proposal found by a first check: one device admits it, two devices then wait | same | first check finds `resume` with `saved: 'waiting'`: Resume once; single device ends `none`, two devices then wait |
| halts on a saved, too-large or replay field outside its closed list | same | invalid results halt |
| carries the automatic scheduler’s own status: a race reason and a parked refusal cross, an unknown reason refuses | `test/accountSessionBridge.test.ts` | the real scheduler's status, raced and then parked, through `captureAccountSessionState` |

`test/automaticServiceHistory.test.ts` 16 to 22 cases and `test/accountSessionBridge.test.ts` 16 to 17. Measured cost is under `Runs`.

### By hand, against the real service

`test/account-history/automation.test.mjs` (new; `node --test test/account-history/automation.test.mjs`). The scheduler itself (`createAutomaticServiceHistory`, from the test client bundle) drives each device's real `runHistoryMaintenance` against the real in-process service with a real credential per device, the fixtures of `race.test.mjs`. Its `retryable` mirrors the product's: the HTTP transport throws `HistoryTransportUnavailable` for every service refusal, and the in-process fixture throws its own refusal class instead, so both are accepted. The scheduler's clock is real time plus a skew the file moves past the quiet window, the backoff and the hour (`Date.now` mocked); its timers are real. An account notification is the scheduler's `hint()`, which is what the notification stream calls. Every wait for a turn is bounded at 30 s.

| Case | Shows | At `e74b9ce2f` |
|---|---|---|
| B verifies between two of A’s reads | A's turn ends `raced`, nothing cleared; after the backoff step and B's notification A resumes and finishes (sequence 1, nothing saved) | halted, `owner-error` |
| C’s snapshot is admitted between two of A’s prune reads (three devices) | A's prune ends `raced`; its next turn prunes the new pair at sequence 3 | halted, `owner-error` |
| a page-requested command that meets the same races ends with the same code, sentence and message | early prune: a plain refusal, not a race; "advanced while reading": `history-advanced`, the same message and sentence | (the class did not exist) |
| three account notifications while A’s proposal waits for B | Inspect only, one publish in all; reopened: one Resume, then Inspect only (two publishes); after B verifies, A finishes | a Resume and a publish on each notification |
| a lost publish (request lost; reply lost) | the proposal reaches the service (catalog pending is its hash) on the next event, then three notifications send nothing; after B verifies A finishes | passes the recovery; fails "nothing more" |
| a Create refused past the replay bound is not started again until the catalog changes | 4,097 uploads: refused, then three hours with 1,024 new records each: Inspect only, the refusal kept, no preparation; B (replay starting one position later) publishes: A verifies once, refused, then three more hours: Inspect only; B discards: A tries Create once more and parks again | Create every hour; Verify three times per turn |

About 31 s on this Mac (the replay-bound case is 23 s of it, mostly the 4,097 uploads).

`test/account-history/source.test.mjs`, one new case: carried sources that change on the service during a replay are a `HistoryAccountMoved` with code `history-failed` and the same message; a source whose checkpoint no longer matches its reference is not. This file runs in CI.

### Browser

`test/packaged-account/automatic-history.spec.ts`, repaired as above. Not in CI; run by hand: `pnpm exec playwright test --config playwright.packaged-account.config.ts test/packaged-account/automatic-history.spec.ts`.

### Variants

Driver `variants.py.txt`, results `variants.json`. Each variant is applied to the named product file (TIP: all seven product files taken from `e74b9ce2f`), the four changed test files run (`test/automaticServiceHistory.test.ts`, `test/accountSessionBridge.test.ts`, `test/account-history/automation.test.mjs`, `test/account-history/source.test.mjs`), then every product file is restored and its sha256 checked against the built tree. The first full run found P3 not caught; the Create case was strengthened (a catalog that changes and changes back) and the unit files run again under every variant (`--unit-only`; the node files had not changed). With the as-built tree (NONE) nothing fails.

Cases: U1 to U6 the new scheduler cases in table order, U7 the bridge case; N1 to N4 and N6 the automation cases in table order (N5a and N5b the lost request and lost reply), N7 the source case.

| Variant | File | What | Fails |
|---|---|---|---|
| TIP | all seven | the code before this phase | every new case (N3 because the class does not exist) |
| R1 | scheduler | a race is not consulted, so it halts | U1, U7, N1, N2 |
| R2 | scheduler | a race is retried at once, outside the backoff | U1 |
| M1 | `historyMaintenance.ts` | "advanced while reading" is not named a race | N1, N3 |
| M2 | same | a catalog that moved between the prune reads is not named a race | N2 |
| M3 | same | a missing snapshot at prune is named a race too | N3 |
| M4 | same | the race keeps its type but gets another code (the page would say another sentence) | N3 |
| S1 | `historySource.ts` | changed carried sources are not named a race | N7 |
| O1 | `historyOwner.ts` | a latest snapshot that moved during preparation is not named a race | **nothing** (no test runs a native owner) |
| P1 | scheduler | refused outcomes are dropped from what it keeps | U2, U3, U7, N6 |
| P2 | scheduler | a park ends at the next answer, whatever the catalog | U2, U3, U7, N6 |
| P3 | scheduler | a park never ends when the catalog changes | U2 (after strengthening) |
| P4 | scheduler | only Create parks; Verify and Resume repeat | U3, N6 |
| P5 | scheduler | the parked outcome is not kept beside later answers | U2, U3, U7, N6 |
| W1 | scheduler | its own pending proposal is resumed again | U4, U5, N4, N5a, N5b; the packaged case 2 |
| W2 | scheduler | its own pending proposal reads as waiting even before the owner said so (would strand a single-device account) | U5, N4, N5b |
| W3 | scheduler | any saved own proposal counts as pending on the service (would strand a lost request) | U4 |
| B1 | `accountSessionBridge.ts` | the race reason does not cross the bridge | U7 |

Every new case is failed by TIP and, except U6 (an invalid field halts; TIP only), by at least one targeted variant.

**How the node cases fail at `e74b9ce2f`** (`variants-base-node.log.gz`, driver `variants-base-node.py.txt`): N1 and N2 end `{ phase: 'halted', reason: 'owner-error' }`; N4, N5a and N5b run `['inspect', 'resume', 'inspect', 'resume', 'inspect', 'resume']` for three notifications (one resend each); N6 first fails on the dropped refusal (no `replay` in the status); N3 throws because `HistoryAccountMoved` does not exist. The behaviour N6 guards is shown by single variants (`variants-P2-P4-replay-case.log.gz`, driver `variants-one-case.py.txt`): with P2 the three hourly events run `['inspect', 'create', 'inspect', 'create', 'inspect', 'create']`, and with P4 Verify runs `['inspect', 'verify', 'verify', 'verify']` in one turn.

**Packaged control** (driver `variants-packaged.py.txt`, `packaged-control-W1.log.gz`): case 2 with W1 fails in 25.1 s, "Expected value: not \"resume\", Received array: [\"inspect\", \"resume\"]". The base spec itself is the control for the repair (`packaged-base-runs.txt`).

## Where the investigation's report and the code differ

Read at `e74b9ce2f` (the report read `60413e4c8`; phases 566 and 567 did not touch these files except for line drift).

- **Classification by code.** The report's plan implies the race refusals are not distinguishable; they had codes (phase 551) but the codes were shared with non-race branches, so a type was still needed (above).
- **Line references.** The producer's own waiting proposal is reported as `resume` at `historyMaintenance.ts` line 420; lines 399-400 are the `moot` test just above it.
- **"Can try again and again".** For Create the existing hour and 1,024-record gate meant once per hour of growth, not immediately. For Verify and Resume it was worse than the report says: up to three times in one turn and again on every notification.
- **`HistoryReplayLimit`** never reaches the scheduler as a thrown error; only the `replay` field does.
- **The packaged spec.** Reading page globals explains only the empty diagnostics. The failure was the transform missing the Worker bundle, so the Worker's scheduler waited for 1,024 records. "The flag did compile to 1" holds: the scheduler existed in the Worker and inspected.
- **Re-sends.** One per non-content account notification, as the report says; the re-send itself does not notify, because the service notifies only when the catalog row changed.
- **"History catalog sequence changed"** is coded `history-advanced` like the race, but is not one (above).

## Runs

All on this Mac, 2026-11-27 between 22:52 and 23:50. Before each timed run `ps` was checked: another agent's Playwright run (worktree `agent-ad3c923b7947a0156`, 8 to 13 headless Chromium processes) was running from about 23:12 to the end, so every run from the as-built packaged spec on overlapped it; load averages 3.1 to 7.4. Results are pass or fail; the times may be high.

| Command | Result | Time |
|---|---|---|
| packaged spec at the base, diagnostics reading the Worker, case 1 | failed: no admitted snapshot, no probe set in the Worker | 48.1 s (54.1 s with the build); nothing else running |
| packaged spec, transform also in `worker.plugins`, product at the base | case 1 passed; case 2 passed | 26.3 s; 37.3 s |
| `pnpm exec playwright test --config playwright.packaged-account.config.ts test/packaged-account/automatic-history.spec.ts` (as built) | **2 passed** | 26.5 s and 37.3 s; 1 min 10.6 s with the build |
| the same, case 2, variant W1 | failed as intended | 25.1 s (31.2 s) |
| `pnpm exec vitest run` on the 10 unit files that import a changed module: `automaticServiceHistory`, `accountSessionBridge`, `accountHistory` (tsx), `historyInstallBound`, `historyReplayBound`, `retentionSliceBudget`, `firstDeviceBrowserPort`, `firstDeviceOpeningProgress`, `accountWorkerReceive`, `firstDeviceWorkspacePort` | **10 files, 89 passed** | 1 min 42 s wall, of which `retentionSliceBudget.test.ts` 100.2 s (it imports the bridge; unchanged); `automaticServiceHistory.test.ts` 22 cases 0.02 s; the 7 new unit cases **8 ms** together |
| `node --test test/account-history/automation.test.mjs` (new) | **8 passed** (6 cases, 2 subcases) | 31 to 36 s over five runs |
| `node --test` on `test/account-history/` `source`, `multi-page-source`, `client`, `race`, `refusals`, `delivery-refusals`, `replay-bound`, `cache-scope` (the files that drive `historyMaintenance` or bundle the changed sources) | 10, 7, 17, 6, 13, 7, 6 and 6 passed | 3, 2, 28, 9, 17, 8, 186 and 102 s |
| `node --test` on `test/account-recovery/` `source`, `history`, `detachment`, `install-native`, `coordinator-native` (they bundle `historySource.ts`) | 4, 5, 1, 1 and 2 passed | 1 to 5 s each |
| `node --test test/account-recovery/commit.test.mjs test/account-recovery/login.test.mjs` | 21 passed, **2 failed, the same 2 with every product file at the base**: "schema 22 requires an explicit upgrade…" and "schema 23 upgrade is explicit…" expect schema 25 and read 26 (account service; not touched here) | 3 s |
| the 18 variants and NONE (`variants.py.txt`), then the unit files again under every variant | as tabled | about 1 min per variant |
| `pnpm exec tsc -b --noEmit --force` | exit 0 | 2.2 s |
| `pnpm exec oxfmt --check` and `pnpm exec oxlint --react-plugin` on the 13 changed or added source and test files | pass | |
| the ten contract checks, `pnpm validation:inventory` with `plan.mjs` and the adapters, `pnpm build`, `pnpm trace:check` | run last, after these records; results in the hand-back | |

Not run: the full unit suite (the operator's rule since 2026-11-27).

## Bookkeeping

- **Runtime census** (`node scripts/account-crypto-prep/run.mjs --record`, then `pnpm account:crypto-prep`: 6 passed): the seven changed sources' hashes moved, and one domain-site line, `historySource.ts`'s `done/checkpoint/v1` literal from 282 to 283 (the added import). No source, label, group or entrypoint added or removed: 527 sources, 201 labels or templates, 36 groups, 15 manual entrypoints.
- **Construction registry** (`docs/account-crypto/constructions.json`): that one source-site line moved to 283 in `genesis-checkpoint-key` (path, label and kind unchanged). `test/account-first-authority/registry.test.mjs`: 11 passed and 1 failed on the stale line before, 12 passed after.
- **Planning inventory** (`node scripts/release-validation/check.mjs --record`): test files 775 to 776 and required 769 to 770 (the new `test/account-history/automation.test.mjs`, 6 declarations); declarations `test/automaticServiceHistory.test.ts` 16 to 22, `test/accountSessionBridge.test.ts` 16 to 17, `test/account-history/source.test.mjs` 9 to 10; file hashes for the changed tests, the client entry, the census and the registry. (Recorded twice: a stray Playwright output folder this agent's control run had left in the worktree was deleted first; it held no test file.)
- **Manifest** (`node scripts/release-validation/plan.mjs --record`): obligations 1,139 to 1,140 and unresolved 562 to 563, the new automation obligation, blocked until its review as every new file is; it joins the release selection.
- **Denominator:** unchanged at 3,137; no reviewed selection file changed (checked by the adapters step, run last).
- `docs/decisions.md`: a 2026-11-27 entry for phase 568, amending phase 126 and phase 547 (quoted).
- `docs/product-backlog.md`: the automatic service-history section gains the H-plan, AUTO-HIST-H1 (done and open) and AUTO-HIST-H1-LEFT; the sync-pause gap carries the investigation's measurement; HIST-OTHER names the repaired spec.
- `docs/progress.md` and `docs/completed.md` are left to the coordinating session.

## Decided without asking

- **A type, not a code.** `HistoryAccountMoved` subclasses `HistoryRefusal` and keeps each refusal's code and message. New codes would each need a new sentence in the history view, which is a product string.
- **The source-list race keeps `history-failed`,** the code a plain failure there always got, so the page sentence is unchanged. The same error type now also reaches the device-admission replacement path, which reads the replay too; nothing there reads the type or code, and its message is unchanged.
- **Split branches.** The prune refusal and the preparation check each became two branches with the same code and message; only the moved-catalog branch is a race.
- **Not classified as races:** an unknown membership or checkpoint authority (a membership race cannot be told from a forged one), the in-page catalog mismatch, local progress failures, and the delivery-read failures inside the replay.
- **A new status reason, `raced`,** rather than reusing `connection` or `stale`, which would misdescribe it to the status line that H6 will show. The session bridge's closed list gained it. That list checks a message between the Account Worker and the page of the same build; the coordinating session's reading recorded for phase 563 is that the "no wire format change" rule covers stored data and anything sent to the service, not such messages.
- **Races share the backoff counter** with connection failures, so mixed failures escalate together, and a success resets both.
- **Parking covers Verify and Resume too,** not only Create: one rule ("a command whose own answer was refused is not repeated for the same catalog state"), since both repeated three times per turn.
- **What is kept:** the refusal as `HistoryMaintenanceStatus` already shapes it, its role word and two counts. The coordinating session asked for plain numbers and booleans. The role is a word from a closed list, not an identifier, writing or message, and the session bridge refuses a `tooLarge` or `replay` without it, so dropping it would break the bridge whenever the flag is on.
- **The catalog state that ends a park** is the sequence and the owner's pending state, as the coordinating session allowed. A different proposal at the same sequence and state (discarded and remade without the scheduler seeing the gap) stays parked; for size and replay refusals the same outcome would recur anyway, and reopening clears it.
- **Item 3 learns from the owner's answer** instead of asking for the device count, because the count lives outside the owner and could disagree with the membership the owner verified. The cost is one confirming re-send per opening, and one after a lost reply.
- **The packaged spec's probes:** anchors must match exactly once; only the threshold changes on the page; the second case gained a browser-level check of change 3.
- **The node test's clock** is a mocked `Date.now` skew with real timers, since the scheduler takes no clock and the in-process service and fixture use their own fixed clock (1000).
- **Real size for the replay bound, units for too large.** 4,097 uploads take about 20 s in the node fixture; a real too-large snapshot needs more than 1.33 MiB of document state, so too large is covered by unit cases with the owner's exact answer shapes.

## Found and left

Each is so at `e74b9ce2f` and after this phase; filed as AUTO-HIST-H1-LEFT in the backlog.

- **A delivery read that fails inside Create's or Verify's replay halts the scheduler for the session.** `historyOwner.ts` wraps a missing read page as a `HistoryRefusal` with `history-timeout`, `history-unreachable`, `history-refused` and similar codes, which `retryable` does not accept. A timeout during a 12-second replay ends automation until reopen. Not a race, so not changed here.
- **A Create that threw never counts as made.** After a lost publish reply, the proposal is resumed and finished, and then another Create starts at once with the same growth (the node lost-publish case asserts this and says so).
- **A latest snapshot too large for this build halts the scheduler** through the unconfirmed-prune check (prune returns `tooLarge` without `pruned`). Only reachable if a build with a larger install limit admitted it.
- **A membership race halts it:** a checkpoint signed under a membership this device has not received yet.
- **One confirming re-send per opening** while waiting (above).
- **Inspect downloads the latest and pending snapshots** on every non-content notification (out of scope here: catalog-only inspect).
- **A reopened scheduler counts the whole local suffix as growth** (phase 126 by design; H2 replaces the trigger).

## Limits

- The flag is off in production; nothing here has run on the operator's devices or on a phone.
- `historyOwner.ts`'s preparation race (O1) is not caught by any test: nothing outside a native owner runs `runNativeHistoryMaintenance`. The change is one branch split, read against the page verifier.
- The full unit suite was not run (the operator's rule since 2026-11-27); the files run are listed under `Runs`.
- The races are made with a hook between two requests in Node; no browser run made one.

## At review

By the coordinating session, on 2026-11-28, on the delivered tree and then on the final tree. Another agent of this session ran browser measurements in a different worktree throughout (about 13 browser or test processes; load averages 3 to 5), so times may be high; results are pass or fail.

**The change.** Read line by line against `e74b9ce2f`. Seven product files, about 190 lines. One new error type that keeps each refusal's code and message; four places throw it, each where two of this device's own signed reads disagree; the scheduler gains one path (a race takes the connection backoff), one memory of a refused command and the catalog it met, and one memory of where the owner said "waiting". The account service, the manual buttons and every sentence are untouched. The flag is still 0 in the Dockerfile.

**The delivered tests, run again:** the two unit files, 39 cases, pass (1 s). Five `test/account-history` node files (automation, source, race, refusals, client), 54 cases, pass in 87 s (`review-node.log.gz`); the automation file's replay-bound case is 23 s of that. The repaired packaged browser spec passes, 2 cases in 26.0 and 37.8 s, 70 s with its build (`review-packaged.log.gz`); the port it uses was free.

**Five variants of the reviewer's own** (`review-controls.py.txt`, `review-controls.json`), each applied to one product file, the two unit files and four node files run, the file restored and its sha256 checked:

| Variant | What | Delivered tests | Final tests |
|---|---|---|---|
| C1 | the live owner's wiring calls every error a race, so integrity refusals would retry instead of halting | **not caught** | caught |
| C2 | the replay no longer compares the service's carried sources with the ones it was given | caught (node, `source`) | caught |
| C3 | prune no longer refuses when an admitted snapshot is missing with an unchanged catalog | caught (node, `automation`) | caught |
| C9 | the session bridge lets any status reason cross from the Worker | caught (unit) | caught |
| C10 | a Create that raced is parked as if it had been refused, so it is not tried again at the same catalog | **not caught** | caught |

For the two that were not caught, two cases added to `test/automaticServiceHistory.test.ts` (22 to 24 cases, a few milliseconds):

- **"a race during Create leaves creation due…"** The delivered race case races an inspection. Some races leave the catalog exactly as it was (the carried sources changing), so a Create that raced must be tried again at the same catalog on a later event, after the backoff. C10 fails it.
- **"the live owner names only its own account-moved refusals a race…"** A check of source text: the owner's `raced` is exactly `cause instanceof HistoryAccountMoved`, its `retryable` is exactly the two transport types, and preparation in `historyOwner.ts` throws the race type only where the latest snapshot moved. C1 fails it. It also pins the one branch the building agent could not test (its variant O1). **It is text, not behaviour:** nothing outside a native owner runs that wiring or `runNativeHistoryMaintenance`, and the packaged spec, which does, makes no race.

**What this step does not do, in the reviewer's words.** It does not yet make the scheduler safe to leave running. "Found and left" above lists what still halts or repeats; the one that matters most is that a delivery read timing out inside Create's or Verify's replay still halts the scheduler for the session, so ordinary network trouble ends automation until the app is reopened. The brief asked only for races to be reclassified, and the building agent followed it. The replay's network reads are what the next step (the sync pause) restructures, so the reviewer leaves that failure path to that step and does not widen this one.

**Two tests that were already failing at the base,** found by the building agent and confirmed here (`review-recovery-base-failures.log.gz`): `test/account-recovery/commit.test.mjs` and `login.test.mjs` each fail one case that expects service schema 25 and reads 26. This phase does not touch the service. Filed as TEST-RECOVERY-SCHEMA.

**Record edits at review:** the investigation's report filed as `investigation.md`; the operator's three decisions of 2026-11-27 on the plan recorded in `docs/decisions.md` and the backlog; TEST-RECOVERY-SCHEMA filed; `docs/progress.md`. No gendered pronoun for the operator found in the delivered records.

**After review:** `test/automaticServiceHistory.test.ts` 24 cases; the two unit files pass 41 cases. The planning inventory was recorded again for that file. The checks run on the final tree are in `evidence.json` under `coordinatorReview`.

## Files

- `README.md`, `evidence.json`: this record.
- `variants.py.txt`: the variant driver; `variants.json`: what each variant failed and the restored hashes.
- `variants-base-node.py.txt`, `variants-base-node.log.gz`: the automation file run with every product file at the base.
- `variants-one-case.py.txt`, `variants-P2-P4-replay-case.log.gz`: the replay case under P2 and P4.
- `variants-packaged.py.txt`, `packaged-control-W1.log.gz`: the packaged control.
- `packaged-base-runs.txt`: the three packaged runs on the base product, transcribed.
- `packaged-built.log.gz`: the packaged spec as built.
- `lab-auto1-history-actions.txt`: the history actions of investigation run `auto1`, extracted.
- `investigation.md`: investigation 568i's report, filed by the coordinating session at review.
- `review-controls.py.txt`, `review-controls.json`, `review-node.log.gz`, `review-packaged.log.gz`, `review-recovery-base-failures.log.gz`: the reviewer's variants and runs (see "At review").
