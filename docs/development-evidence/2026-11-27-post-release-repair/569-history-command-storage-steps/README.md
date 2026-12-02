# Phase 569 — A history command's storage work is a few short steps; production still runs them all on one task

Create, Verify, Resume and Prune each run as one long task in the device's storage queue, so the device sends and receives nothing until the command ends. This phase prepares the fix without making it. **Nothing the operator sees changes, except that each command takes a little longer (below).**

- **The command is split.** Everything that needs no storage (checking the account's history, talking to the service, the cold replay of accepted writing, signing, building and verifying snapshots) now runs between a few short storage steps. Each step opens what it needs and closes it again.
- **Production still runs every step inside the one storage task the command holds,** as before. The next step of the plan runs each step as its own queued task, so that sync can run between them. That is not done here.
- **The unlock-derived root key is held for less time.** Before, two copies of it lived for the whole command. Now each storage step derives it and erases it when the step ends.
- **The price:** every step reopens custody, which costs about 20 to 35 ms on this Mac. A command now takes about 0.15 to 0.4 s longer here (for example Create about 0.49 s before and 0.83 to 0.89 s now, at a few uploads). That time is spent inside the storage queue, so in this phase the pause sync sees grows by the same amount. It does not grow with history size: the number of steps is the same at 3 and at 2,207 uploads.

## Why this step, and who decided

The operator, 2026-11-27, in their words:

> "we need automatic history reduction for synced devices to be a priority"

> "it's important to me that we don't create an unskippable pause on user input if we're running maintenance tasks automatically"

Asked "Fix the sync pause right after step 1, before any other automatic-history step?", they answered:

> "Yes, pause fix next"

Investigation 569i (2026-11-27) recommended running the command beside sync, with only short storage steps in the storage queue, and planned it as steps S1 to S8. Its report is filed here as `investigation.md` by the coordinating session at review. This phase is its step **S2**: restructure the command into explicit storage steps while production still runs the whole command inside one task, so behaviour is unchanged.

**The coordinating session started this step before the operator had answered the design's open questions,** because it is needed whichever way the service question goes, it changes no behaviour, and it holds the root key for less time than before. It set the scope: the runner and its steps, the native binding, the production wiring on one task, the key lifetimes, the two signers, the tests asked for below; and no fence, single-flight, pacing, fetch-ahead, progress text, scheduler change, product string, stored or wire format change or service change.

**Afterwards, on 2026-11-28,** the coordinating session put five questions to the operator with its recommendations: change the service so new uploads stop restarting this work (yes; it needs a security review and a service rollout); hold content keys and the signing key outside the shared queue during a snapshot, as receiving already does, with the root key held for less time than today (yes); accept slower background snapshots on fast connections so sync keeps its allowance (yes); accept the remaining 1.5 to 2.2 s moment for now (yes, and note it); read several pages ahead (not until a phone timing). The operator answered: "i'm happy to adopt these recommendations". About the proposed order (the service change; this restructuring; running it beside sync; pacing the reads; progress text; letting the scheduler start under continuous typing; a lab gate before anything is switched on) they answered: "looks good to me". The coordinating session records those decisions in their own entry. Not asked, and so still open: prune's 10 s deadline at the operator's account size.

Every other choice here is this agent's, listed under "Decided without asking".

**Base:** `5dcce8a60155622e93270145ddb448ea3c8770bc` (phase 568; tree `93ad608efc457e3ccac484cb1b724c611a769e43`), branch `claude/history-size-and-sending`, worktree `l2-onboarding-863db1`. Nothing was staged, committed or pushed.

## What changed

Four product files: `src/crdt/historyCommand.ts` (new: the runner), `src/crdt/historyOwner.ts` (now only the native binding), `src/crdt/membershipSource.ts` (two narrow entry points for history) and `src/crdt/accountReceive.ts` (wiring). `src/account/historyMaintenance.ts` and `src/crdt/historySource.ts` are not touched.

### 1. The runner and its steps

`runHistoryCommand(steps, storage, command, access)` in `historyCommand.ts` is the whole command apart from storage. It imports no browser storage, so tests drive it directly.

- `steps` says how the command reaches storage: an abort `signal`; a liveness `guard()`; `read(work)` for a short step that reads storage; `write(work)` for a step that saves history progress. A step's task is valid only inside that step.
- `storage` is the five storage operations, each run inside one step on that step's task: `open` (open the source and copy out what the command holds), `custody` (open custody and check it agrees with the source), `load` and `replace` (history progress), and `local` (this device's own saved writing).
- Every custody operation opens custody afresh and calls back with its owner before it reads or writes, and the runner refuses unless the owner is still this source's (the refusal it always had, "History custody and source differ").
- Three small helpers sit beside it and are used by the native binding and by the tests' fakes alike: `copyHistorySource` (the command's copy of an open source, keys copied last), `eraseHistorySource` (zero the keys, clear the map, drop the signing key) and `keptFrom(scope, discard)`, which takes what a storage scope makes as soon as it exists and erases or destroys it if the scope fails after that.

What is in a storage step, and what is not:

| In a storage step | Between steps (signal and `guard()` only) |
|---|---|
| Opening the source: the slot's records, the root, the generation keys, the signing key, the route; copied out, then closed | Verifying the checkpoint timeline; the source-authority check |
| Opening custody and checking it agrees with the source | Every exchange with the history service, and reading the latest snapshot for preparation |
| Loading progress (18 times in a single-device Create) | Every replay read, its page checks and decryption, and the Yjs apply (`readHistorySource`, unchanged) |
| Saving progress, as one write step (custody's own load, save and load) | Signing: requests, replay reads, snapshots |
| Reading this device's own saved writing (`source.local()`), opening the source again | `createHistoryCheckpoint`, `admitHistoryCheckpoint`, `runHistoryMaintenance` (unchanged) |

### 2. The native binding

`historyOwner.ts` builds the five operations from the real ones and passes them to the same runner. `runNativeHistoryMaintenance(steps, slot, command, access)` is what `accountReceive.ts` calls; tests call `runHistoryCommand` with fakes. There is one runner, not a copy.

- `open` uses `openNativeHistorySource`, a new export in `membershipSource.ts` that only this step uses. Besides the source it hands over the non-extractable signing key and the slot's marker and record as read (the "pin"). Inside it, `copyHistorySource` clones base, proofs, binding, current authority, producer, snapshot and replacement admission, then copies each generation key (`slice()`), and passes the copy to `keptFrom` at once.
- `custody`, `load` and `replace` each open `withHistoryCustody` and close it again.
- `local` uses `readNativeHistoryLocal`, also new: it opens the source again in its own step, reads this device's saved writing and passes the document to `keptFrom` as soon as it exists. A local baseline is checked against the pin from the opening step, exactly as before, when the read used the source opened at the start.
- `withNativeHistorySource`'s other callers (`prepareNativeReplacement`, `wrapMembershipGeneration`) see the same source object as before. No field was added to it. The shared body is now a private `openNativeSource`; the diff is the new entry points, one comparison that reads the pin, and the source object assigned to a constant before it is handed over.

### 3. Key lifetimes

| | Before | After |
|---|---|---|
| Unlock-derived root | two copies for the whole command (the source's and custody's root scopes, `withPromotionRoot`); custody's signer opened the credential from it on every exchange | derived inside each storage step and erased when that step ends |
| Generation keys | the source's own arrays for the whole command | the opening step's arrays are erased when it ends; the command holds copies until it ends; the own-writing step's arrays are erased when that step ends |
| Signing key (Ed25519, non-extractable) | the source's for the whole command, plus a fresh one per exchange from custody | one, from the opening step, held until the command ends; the own-writing step opens and drops its own, as the source open always did |

The runner erases the copies in `finally` (`eraseHistorySource`): every key array is zeroed (`fill(0)`) and the map cleared, and the signing key reference is set to `null`. That runs on success, on a refusal, on any thrown error and on abort. The closures that sign read the key through the held object, so after the command they hold no secret. No new error text names anything secret.

**No window between making the copies and erasing them.** An outside reviewer of the lab prototype pointed out (relayed by the coordinating session) that there the copies were made inside the opening step and only the code after that step's `await` could erase them: if the step's enclosing task failed after the copies existed but before they were handed back, nothing erased them. Here two things close it, from both sides:

- *Inside the storage operation.* In the native source, enclosing scopes still run after the copy is made: the root scope's `task.wait` checks the task once its work settles, and `openNativeSource` erases its own keys. `copyHistorySource` hands the copy to `keptFrom` the moment it exists, and if anything in the scope then fails, `keptFrom` erases it before the failure leaves. The copy's keys are made after every clone that could throw, so a copy that fails part-way leaves none.
- *Between the storage operation and the runner.* The runner takes the opened source inside the step (`held = await storage.open(task)` in the step's own work), not from the step's result, so a step that fails after its work returned still leaves the copies in `held`, which `finally` erases.

The document of this device's own writing gets the same two guards: `keptFrom` destroys it if the native scope fails after making it, and the runner takes it inside the step and destroys it in `finally` on every exit. The opening step makes no document.

### 4. One signing key

Exchanges were signed by custody's signer (`vault.sign`), and previous-snapshot reads, the replay and the snapshots by the source's. They are the same key:

- Both open `credentials[1]` of the same slot with `openCredential` under the same claim scope, with a root derived from the same claim, seal and code. The source reads `marker.credentials ?? record.credentials` and custody reads `marker.credentials` (original) or `record.credentials` (joined); custody's vault cannot even be built when an original marker has none, so whenever custody signs it signs with the same stored credential.
- Both reads happen in the same storage task with nothing written between them (custody's saves change seal counters, the progress field and MACs, not credentials).
- `openCredential` checks the private key against the credential's public key, and the command already refuses unless custody's credential id is the source's producer and both certificates are equal.
- Ed25519 signatures are deterministic, so either signer gives the same bytes.

The runner therefore holds one key. The exchanges' signer keeps its old liveness checks: one before signing, none after. The replay's signer keeps both. (Variant K1 below makes them one shape; no test catches it, as expected.)

### 5. Production wiring

`devices.history` in `accountReceive.ts` is unchanged except for what it passes: `signal: task.signal`, `guard: () => task.step(() => {})`, and `read` and `write` that call their work with the one task the command already holds. The storage queue is held for the whole command, the pending-receipt check stays where it was, `refreshCustody` still runs once in `finally`, `runNetworkTask` is not used, and the import of `historyOwner` is still lazy.

### 6. The same checks at the same points

- Every refusal keeps its class, code and message, in the same order: source opening, timeline, source authority, history service identity, custody opening and agreement, then `runHistoryMaintenance`. Phase 568's `HistoryAccountMoved` at `page.catalog.latest !== hash` and the plain `HistoryRefusal` on the checkpoint-null branch moved with `previous` into `historyCommand.ts` unchanged.
- Every `guard()` call is where it was: before and after each replay signature, after each replay read and previous-snapshot reply, before `createHistoryCheckpoint` and `admitHistoryCheckpoint`, and the replay's lifetime check. Custody's `load` and `replace` keep their own `task.step` checks.
- The two root scopes that used to enclose the work checked the task when it settled. That is kept as one `guard()` after `runHistoryMaintenance` returns.
- Reopening adds checks: each step's own root scope and custody open check the task again. They are on the same task, so they can only end the command a little earlier when it would end anyway.

## Tests

### Everyday suite (`pnpm test`)

`test/historyCommandSteps.test.ts`, new, 11 cases, about 4 s (2.5 to 2.9 s of it the 2,207-upload case). It drives `runHistoryCommand` with its real timeline check, history and delivery transports (`createHistoryTransport`, `privateDeliveryPost`), cold replay, checkpoint work and `runHistoryMaintenance`, on a real single-device account (the `replacement-source-fixture` used by the account-history source tests) with a signed history service and signed delivery pages behind a fake `ScopedAccess`. Only storage is fake: each operation refuses to run unless the task it is given belongs to a live step of the right kind. The fakes make their values with the product's own `copyHistorySource` and `keptFrom`, and, as the native source does, the fake open source erases its own key array when its scope ends.

| Case | What it trips |
|---|---|
| runs Create and Check with every storage operation inside a step of its own, and saves only in write steps | any storage operation outside a step, or with a task kept from an earlier step; a save in a read step; a step doing more than one operation; also pins the request order of a single-device Create |
| keeps the number of storage steps the same however many pages the replay reads (2,207 positions) | 27 steps at 3 positions (2 replay reads) and at 2,207 (552 reads); a replay read moved into a step makes the count grow |
| erases every key copy and drops the signing key after success, a refusal, a thrown error and an abort mid-replay | holds the key arrays the fake opening step handed out; after each path they are zero, the map empty and the signing key `null`; also the two windows: the opening step's storage scope failing after it made the copies (as the native root scope's check on settling would), and the opening step failing after its storage returned them |
| destroys the document of this device's own writing on every exit: success, a failing scope or step, and a later failure | every document the fake own-writing read made is destroyed: after success; when its scope fails after making it; when its step fails after returning it; when the command fails at the next liveness check |
| a refused custody step ends the command with the same refusal, and nothing is saved after it | custody owned by another credential: `history-authority-changed`, "History custody and source differ"; only `open` and `custody` ran |
| every custody step opens custody again: one that finds another owner mid-command refuses the same way, and nothing is saved after it | custody changes owner after the first save; the next load refuses; nothing published |
| a liveness failure once the last save is done still ends the command, as the scopes that enclosed it checked on settling | the guard fails after the final save; the command rejects |
| a liveness failure between steps ends the command, and no storage step runs after it | the guard fails from the first replay read on; no storage operation or request after it |
| queue arm A: with each step its own queued task, a send and a receive run while a replay read is pending | FIFO queue with `accountCapture` `run` semantics; a held replay read; send and receive finish within 2 s, before the read is released |
| queue arm B (production in phase 569): with the whole command one queued task, a send and a receive wait for it to end | the same, the command one queued task: after 100 ms neither has run; both run after the command, in order |
| the live owner runs every history step on the one task it holds: arm B (source text) | the history block in `accountReceive.ts` is a `runCaptureTask`, has no `runNetworkTask`, passes `read: (work) => work(task)` and `write: (work) => work(task)`, keeps one pending-receipt check and one `refreshCustody` in `finally` |

Both queue arms pass in this phase; arm B is the one the next phase flips. The wiring is pinned by source text only, because nothing outside an Account Worker runs it.

`test/automaticServiceHistory.test.ts`, one check changed (still 24 cases): phase 568's source-text check of the preparation race now reads `historyCommand.ts`, where `previous` moved, with the same three patterns, and also checks that `historyOwner.ts` names neither `HistoryAccountMoved` nor `HistoryRefusal`. It pins the same thing.

### Browser, at the base and at the tip

The only tests that reach `runNativeHistoryMaintenance`. `pnpm exec playwright test --config playwright.packaged-account.config.ts` on the five files, after `pnpm build`.

| Case | Base | Tip, first | Tip, final |
|---|---|---|---|
| automatic-history: experimental scoped owner creates once, … reopens offline | passed 26.1 s | passed 25.9 s | passed 25.7 s |
| automatic-history: a multi-device proposal waits, then the independent native peer admits it automatically | passed 37.5 s | passed 38.8 s | passed 38.8 s |
| history: sole device creates repeated native snapshots, retries lost publication and keeps editing | passed 6.4 s | passed 7.2 s | passed 7.3 s |
| history: two native device owners independently admit snapshots and keep two-way delivery | **failed 36.7 s** (line 136) | **failed 37.3 s** (the same) | **failed 38.6 s** (the same) |
| history: a returning editor installs admitted cuts after service pruning and keeps its local writing | passed 26.5 s | passed 30.6 s | passed 30.6 s |
| membership-connection: joined device invites a third … | passed 39.7 s | passed 41.1 s | passed 41.7 s |
| membership-connection: pending connection cancellation recovers … | passed 30.4 s | passed 30.8 s | passed 30.8 s |
| membership-connection: first joining device opens an admitted sole-device history baseline … | passed 15.6 s | passed 17.1 s | passed 16.4 s |
| receiver-compatibility: a legacy session host receives both ways … | passed 18.9 s | passed 19.7 s | passed 19.0 s |
| receiver-compatibility: a false capability hint and history outage … | passed 18.3 s | passed 21.6 s | passed 20.2 s |
| recovery: packaged recovery resumes, detaches old devices … | passed 60.1 s | passed 61.2 s | passed 61.0 s |
| recovery: a never-paired account recovers … | passed 14.2 s | passed 15.8 s | passed 16.4 s |
| **Total** | 11 passed, 1 failed, 5.6 min | 11 passed, 1 failed, 5.9 min | 11 passed, 1 failed, 5.9 min |

"Tip, first" is the code before `keptFrom`; "Tip, final" the code as handed back. The failure is already present at the base (see "Found and left"): the case's page-side IndexedDB fault never fires. Logs: `packaged-base.log.gz`, `packaged-tip.log.gz`, `packaged-tip-final.log.gz`.

### Same requests

A scratch Playwright spec (`requests.spec.ts.txt`, config `requests.config.ts.txt`) follows the third `history.spec.ts` case: on a paired account, Create on device A, Verify on B, Resume on A, twice, then Prune on A. It records every `/account/` request each page issues, including the Account Worker's, with the history action and selector, the sender's credential, and for delivery reads the cursor, count and publisher; credentials are named A and B by the device that sent them. It ran four times against the base build, four times against the first tip build and twice against the final one.

`compare.py.txt` takes each command's own requests, from its first history exchange to its last, without the receive owner's catalog reads, and compares them. Within a run of consecutive replay reads the order follows the account's credential ids, which differ per generated account, so such a run is compared as a sorted list. **All seven commands are equal in all ten runs** (`requests-compare.txt`):

| Command | Requests, in order |
|---|---|
| Create (A) | read latest; read pending; read latest; source; replay reads (A after 0 limit 5, B after 0 limit 1); read pending; publish |
| Verify (B) | read latest; read pending; read latest; source; replay reads (the same two); admit |
| Resume (A) | publish |
| Create, second (A) | read latest; read pending; read latest; replay read (A after 5 limit 1); read pending; publish |
| Verify, second (B) | read latest; read pending; read latest; replay read (A after 5 limit 1); admit |
| Resume, second (A) | publish |
| Prune (A) | read latest; read pending; read latest; read previous; prune |

Without that normalisation, two base runs differ from each other only in the order of the two first replay reads, and the frame-timed base runs also catch receiving's own reads at the edge of a window; both are the same at the tip. The unit file pins the single-device Create sequence (prepare, publish, verify its own and admit) at the tip; it cannot run at the base. Each replay here is one page per publisher; multi-page order comes from `readHistorySource`, which is unchanged.

### Size and time

- **Steps.** A single-device Create takes 27 storage steps (1 open, 1 custody, 18 loads, 6 saves, 1 own-writing read) at 3 positions and at 2,207, with 2 and 552 replay reads. The count does not grow with history size; it depends on which saves the command's path makes.
- **Time.** The four frame-timed recorder runs (the end of each command is watched every animation frame in the page) give, in ms at the base and the tip: Create 490, 488 and 894, 865; Verify 465, 478 and 838, 838; Resume 180, 179 and 332, 339; second Create 459, 437 and 823, 796; second Verify 428, 408 and 761, 842; second Resume 189, 184 and 370, 342; Prune 402, 394 and 585, 553 (`gaps.py.txt`). The final tip build gives Create 835, 834; Verify 797, 821; Resume 341, 333; second Create 778, 754; second Verify 741, 743; second Resume 339, 324; Prune 529, 537. The gaps between requests show where: every gap that contains a progress load grew by about 20 to 35 ms (the gaps before Prune's last four requests: 48 to 59 ms at the base, 76 to 94 ms at the tip). That is one custody reopen: reading and authenticating the slot, deriving the root twice, the vault key and the membership chain.
- **At 2,207 uploads,** with the same number of steps, a Create should take the same 0.3 to 0.4 s longer on this Mac, against about 12 s (an estimate from the two results above, not a run). On a phone it may be several times that.
- **The 569i lab harness could not be run.** It ran from `scripts/performance/lab569/` inside another worktree, and this phase keeps temporary files out of the repo. A scratch copy with absolute imports loaded the account service's TypeScript as CommonJS ("Cannot use 'import.meta' outside a module"); marked as a module, its config could not find `@playwright/test`. Two attempts; then stopped, as asked, rather than rebuild the harness. The two lab builds were deleted.

### Other files run

- `node --test test/account-history/*.test.mjs` at the first tip (before `keptFrom`; not run again, since none of these files reaches the changed modules): 15 files, 123 cases and 2 subcases, **all passed**, 195 s. None imports a changed module (`client-entry.ts` bundles neither `historyOwner.ts`, `historyCommand.ts` nor `membershipSource.ts`).
- `pnpm exec vitest run test/historyCommandSteps.test.ts test/automaticServiceHistory.test.ts test/accountSessionBridge.test.ts`: 3 files, **52 passed** (11, 24, 17).

## Variants

Driver `variants.py.txt`, results `variants.json`, log `variants.log`. Each variant is applied to the named product file (BASE: every product file as at `5dcce8a60`, so `historyCommand.ts` is removed), the three unit files run, then every product file is restored and its sha256 checked. As built (NONE), 52 passed. This is the second full run, on the final code; the first (before `keptFrom`, 21 variants) is `variants-first.json`.

Cases: U1 to U11 the new file's cases in table order; "568 text" the changed check in `automaticServiceHistory.test.ts`.

| Variant | File | What | Fails |
|---|---|---|---|
| BASE | all four | the code before this phase | the new file cannot load; 568 text |
| S1 | `historyCommand.ts` | a progress load outside a step, on the opening step's task | U1 to U4, U6 to U10 |
| S2 | same | a progress save outside a step | U1 to U4, U6 to U10 |
| S3 | same | a progress save in a read step | U1 to U4, U6 to U10 |
| S4 | same | the own-writing read outside a step | U1 to U4, U7, U9, U10 |
| E1 | same | nothing erased when the command ends | U1, U3 to U10 |
| E2 | same | erased on success only | U3 to U8 |
| E3 | same | the signing key kept | U1, U3 to U10 |
| E4 | same | the opened source taken only from the step's result (reopens the window after the storage returned) | U3 |
| X1 | same | `keptFrom` does not discard: a scope failing after making its value leaves it (reopens the window inside the storage scope) | U3, U4 |
| X2 | same | the own-writing document taken only from the step's result | U4 |
| C1 | same | the keys are not copied: the command holds the open source's own arrays | U1 to U4, U7 to U10 |
| L1 | same | the command never calls `steps.guard()` | U4, U7, U8 |
| L2 | same | no check once the maintenance work settled | U7 |
| A1 | same | the custody step does not check its owner | U5 |
| A2 | same | later custody steps do not check their owner | U6 |
| Q1 | same | each replay read made inside a storage step | U1, U2, U9 |
| K1 | same | the exchanges' signer also checks liveness after signing | **nothing** (expected: see below) |
| R1 | same | the moved-latest race is a plain refusal again | 568 text |
| W1 | `accountReceive.ts` | each step its own queued storage task (arm A) | U11 |
| W2 | same | the command runs as a network task | U11 |
| N1 | `membershipSource.ts` | the own-writing step ignores the opening step's pin | **nothing** |
| N2 | `historyOwner.ts` | native custody steps do not check their owner | **nothing** |
| N3 | same | the native opening step returns its copy through the source's result instead of `keptFrom` | **nothing** |
| N4 | `membershipSource.ts` | the own-writing document returned through the source's result instead of `keptFrom` | **nothing** |

25 variants: **20 caught.** Not caught:

- **K1** changes which error object a command dying during an exchange's signature ends with, nothing else: today the next check after that signature is the progress load's own task check, on the same task. Kept as two signer shapes so that the checks stay exactly where they were.
- **N1 to N4** are in the native binding and `membershipSource.ts`, which only a browser reaches, and no browser case makes custody change owner, makes a reduced device save progress before reading its own writing, or makes a native scope fail just after its work returned. N3 and N4 reopen, in the native code only, the two windows X1 guards in the shared helper; the unit fakes use the same helper, so they catch X1 but cannot see the binding stop using it.
- **Packaged control, first run** (`variants-packaged.py.txt`, `variants-packaged-N3.log.gz`): on the earlier code, where the binding itself copied the keys, the variant "the command is handed the source's own key arrays" was built and run on the history spec's sole-device case and failed in 7.9 s with "History maintenance could not finish" where "Verified snapshot 1 is saved." was expected; the file was restored, its sha256 checked and the tip rebuilt. That copy now lives in `copyHistorySource`, and the unit file catches the same mistake as C1.

## Where the investigation's report and the code differ

Read at `5dcce8a60` (the report read `60413e4c8`).

- **Line numbers.** `devices.history` is at `accountReceive.ts` 3472 to 3540 at the base, not 3475 to 3543 (the report read an older commit); `withNativeHistorySource` is at `membershipSource.ts` 59 to 319 as reported.
- **"Opening the source … and custody" as one short step.** They cannot be one step without moving custody's refusals ahead of the timeline's, because the custody check compares with the verified timeline. They are two steps here, with the timeline check between them, so every refusal keeps its order.
- **The prototype's single signer** was right, but the report does not show why; see "One signing key" above.
- **The prototype's `local` hop** opened the source again without the pin, which would change when a reduced device's own-writing read is refused (see "Found and left"). This phase carries the pin.
- **The prototype's later custody steps did not check whose custody they opened** (it relied on its fence). Here each custody step checks its owner again.
- **In the prototype nothing checked the task where the two enclosing root scopes used to,** when the work settled. Here one `guard()` does.
- **The prototype could leave key copies unerased** if the opening step's task failed after the copies were made and before the code that erases them began (raised by an outside reviewer and relayed by the coordinating session). Closed here from both sides; see "No window between making the copies and erasing them".

## Runs

All on this Mac on 2026-11-28, between 10:56 and 12:05. Before each browser or timed run `ps` was checked for Playwright, Chromium, vitest and `node --test`: **no other agent's test run was seen at any point**; the only Chrome processes were the operator's own browser. This agent's own runs ran one at a time. Load averages 1.9 to 6.2.

| Command | Result | Time |
|---|---|---|
| `pnpm build` at the base | exit 0 | 6.8 s |
| the five packaged files at the base | 11 passed, 1 failed (pre-existing) | 5.6 min, 10:57 to 11:02 |
| recorder at the base: a first pair before credentials were recorded (overwritten), then twice (expect-polled) and twice more (frame-timed) | 6 passed | about 22 s each |
| `pnpm build` at the tip | exit 0 | 5.8 s |
| the five packaged files at the tip | 11 passed, 1 failed (the same) | 5.9 min, 11:07 to 11:13 |
| recorder at the tip, twice and twice | 4 passed | about 25 s each |
| after `keptFrom`: `pnpm build`, the five packaged files, the recorder twice (frame-timed) | 11 passed, 1 failed (the same); 2 passed | 5.9 min, 11:46 to 11:52; 25 s each |
| `node --test test/account-history/*.test.mjs` | 123 passed (125 with subcases) | 195 s |
| variants and NONE, first run (21) | `variants-first.json` | 2.3 min |
| variants and NONE, on the final code (25) | as tabled | about 3 min |
| packaged control N3, with build and rebuild | caught | about 40 s |
| lab harness, base and tip | did not start (above) | |
| the three unit files, final | 52 passed | 4.6 s |
| `pnpm exec oxfmt --check`, `pnpm exec oxlint --react-plugin` on the six changed or added files | pass | |
| `pnpm typecheck` | exit 0 | |

Not run: the full unit suite (the operator's rule since 2026-11-27).

## Bookkeeping

- **Runtime census** (`node scripts/account-crypto-prep/run.mjs --record`, then `pnpm account:crypto-prep`: 6 passed): `historyCommand.ts` is a new source (it signs with the held key and draws nonces, as `historyOwner.ts` did), and the hashes of `historyOwner.ts`, `membershipSource.ts` and `accountReceive.ts` moved; no domain-site line moved and no label, group or entrypoint was added: 527 to 528 sources, 201 labels or templates, 36 groups, 15 manual entrypoints. Reviewed before recording: the moved code makes the same calls it made in `historyOwner.ts`.
- **Construction registry:** unchanged; `test/account-first-authority/registry.test.mjs` 12 passed.
- **Planning inventory** (`node scripts/release-validation/check.mjs --record`): test files 776 to 777 and required 770 to 771 (the new `test/historyCommandSteps.test.ts`, 11 declarations); the hash of `test/automaticServiceHistory.test.ts` (declarations unchanged at 24). `pnpm validation:inventory`: 10 passed.
- **Manifest** (`node scripts/release-validation/plan.mjs --record`): obligations 1,140 to 1,141 and unresolved 563 to 564, the new file's obligation, blocked until its review as every new file is.
- **Denominator:** results of the adapters step are in the hand-back.
- `docs/decisions.md`: a 2026-11-28 entry for phase 569. Amends nothing.
- `docs/product-backlog.md`: AUTO-HIST-STAGES gains the 569i step plan, S2 done; AUTO-HIST-GAPS says what this phase did and did not change about the pause, and its cost; two new entries for what was found and left, AUTO-HIST-LOCAL-PIN and TEST-HISTORY-SPEC-FAULT.
- `docs/progress.md`, this README's "At review", and `coordinatorReview` in `evidence.json` are left to the coordinating session.

## Decided without asking

- **Two files, not one.** The runner is a new module so that tests import it without browser storage; `historyOwner.ts` keeps its name and is the binding. Phase 568's source-text check moved with the code it pins.
- **Two opening steps.** Source, then custody, with the timeline check between them (above).
- **Every custody step checks its owner,** with the existing refusal. It cannot fire in this phase.
- **One settle check** stands for the two the enclosing root scopes made.
- **Two signer shapes over one key**, keeping each signer's checks where they were.
- **The pin,** the slot's marker and record as the opening step read them, carried in the binding to the own-writing step. Records and markers only; no key material.
- **The opened source and the own-writing document are taken from inside their steps,** so a step that fails after its work returned still leaves them to be erased or destroyed.
- **`keptFrom`, `copyHistorySource` and `eraseHistorySource` as shared helpers** in `historyCommand.ts`, used by the native binding and by the tests' fakes, so that the window inside a storage scope is closed by code a unit test runs. `readNativeHistoryLocal` therefore takes a `keep` callback.
- **`openNativeHistorySource` and `readNativeHistoryLocal`** as the narrow routes, rather than a field on the source every caller sees or a parameter on `withNativeHistorySource`.
- **The source object is assigned to a constant before it is handed over,** to keep the diff of `membershipSource.ts` to the lines that change.
- **Two new internal errors,** "History source is not open" if the own-writing step ever ran before the opening step, and "History storage step returned nothing" if a storage scope ever settled without making its value. Both unreachable; no product string.
- **Unit test at 2,207 positions** (the lab seed's size), about 2.5 s of the everyday suite.
- **Request comparison by device and cursor,** with replay runs sorted (above).
- **No attempt to reduce the reopen cost.** Each step reopening what it needs is the design; whether to cache anything across steps belongs to the next phase.

## Found and left

- **TEST-HISTORY-SPEC-FAULT. The history spec's second case fails at the base and at the tip** (`test/packaged-account/history.spec.ts:56`, at line 136): it patches `IDBObjectStore.prototype.add` in the page to interrupt the second device's snapshot installation, and the poll for `historyFault.aborted` times out after 20 s. The likely cause, not investigated further: the installation runs in the Account Worker, which the page's patch does not reach. Not in CI. Not repaired.
- **AUTO-HIST-LOCAL-PIN. A reduced device's Create can be refused when it saves progress before preparing** (code reading; not run). `withNativeHistorySource`'s own-writing read checks a local baseline against the slot's marker and record as they were when the source was opened. Create saves progress whenever the first reads bring a catalog that differs from the saved one (the first Create, or after another device published or admitted since this device last checked), and that save changes the record's seal counter, progress field and MAC (and the marker's MAC copy). The read then throws "Baseline history authority changed". In the lab and the specs a Check ran just before each Create, so the catalog was already saved. This phase keeps the behaviour exactly (the pin); the prototype's hop would have removed it.
- **Every history command is slower by the reopen cost** while the queue is still held (above).

## Limits

- Nothing runs beside sync yet. The pause is the same as before plus the reopen cost.
- No test makes a reduced device's own-writing read refuse, or custody change in a browser; N1 and N2 are not caught.
- The request comparison covers one page per publisher; it compares order, kind and count, not bytes (nonces and times differ by design).
- The lab timing at 2,207 uploads was not run; the cost at that size is an estimate from the step count and the small-size timings.
- Desktop only; no phone.

## At review

By the coordinating session, on 2026-11-28, on the delivered tree and then on the final tree. `ps` before the browser run showed no other agent's test run on this Mac. The reviewer's own variants were held until the browser run had ended, so that no changed source could reach it.

**The change.** Read line by line against `5dcce8a60`: the new runner (`src/crdt/historyCommand.ts`, 420 lines), `historyOwner.ts` reduced to the native binding (77 lines), `membershipSource.ts` (two narrow ways in and the pin), and nine lines of wiring in `accountReceive.ts`. `runHistoryMaintenance`, `readHistorySource` and the account service are untouched. Two of the delivered statements were checked in the code and hold: the two signers open the same stored credential (`approvalVault.ts` signs with `openCredential(…, credentials[1], …)`, as the source does), and custody's old signer checked liveness before each crypto operation and not after, through `guardedSubtle`, which the exchanges' signer keeps.

**The delivered tests, run again.** The three unit files: 52 cases pass. The five packaged browser files after `pnpm build`: 11 passed and 1 failed in 5.9 min (`review-packaged.log.gz`). The failure is `history.spec.ts:56` at line 136, the same case and line as in the building agent's base log (`packaged-base.log.gz`), which the reviewer read and did not run again. Not run again at review: the account-history node files (they do not import the changed modules), the request recorder and its comparison.

**Twelve variants of the reviewer's own** (`review-controls.py.txt`, `review-controls.json`), each applied to one product file, the three unit files run, the file restored and its sha256 checked:

| Variant | What | Delivered tests | Final tests |
|---|---|---|---|
| V1 | a save does not check whose custody it opened (loads still do) | **not caught** | caught |
| V2 | the exchanges' signer makes no liveness check | **not caught** | caught |
| V3 | the replay's signer does not check liveness after signing | **not caught** | caught |
| V4 | the source's own authority is not compared with the verified timeline | **not caught** | caught |
| V7 | a replay read does not check liveness when its page arrives | **not caught** | caught |
| V11 | custody agreement compares the credential only, not the membership | **not caught** | caught |
| V13 | replay reads run under a signal the command cannot stop | caught | caught |
| N1r | native: the own-writing read is not given the opening step's authority | **not caught** | caught (text) |
| N2r | native: custody steps do not check their owner | **not caught** | caught (text) |
| N3r | native: the opening step's copies are not erased if its scope fails | **not caught** | caught (text) |
| N4r | native: the own-writing document is not destroyed if its scope fails | **not caught** | caught (text) |
| N5r | native: a local baseline is checked against the reopened state, not the pin | **not caught** | caught (text) |

Seven cases added to `test/historyCommandSteps.test.ts` (11 to 18 cases), each named "(phase 569, at review)":

- **A save checks whose custody it opened even when every load before it agreed.** The delivered case changes the owner after the first save, so the next load refuses and no save is ever reached with another owner. Once steps are separate queued tasks, custody can change between a load and the save after it. V1 fails it.
- **Custody that names this device's credential under another membership of the account is refused.** The delivered cases change only the credential. This one uses a later verified membership of the same account from the fixture. The first attempt used a second fixture account, and its own precondition showed the two are identical, so it would have proved nothing. V11 fails it.
- **A source whose own authority differs from the verified timeline is refused before custody is opened,** with no request sent. The check moved with the code and nothing pinned it. V4 fails it.
- **An exchange is not signed or sent once the command may no longer continue.** V2 fails it.
- **A request signed for the replay is not sent if the command could no longer continue once it was signed.** V3 fails it.
- **A replay read that returns nothing once the command may no longer continue ends with that failure, not with a refusal.** Without the check a stopped command would report "Accepted writing is unavailable" where it should end as stopped. V7 fails it.
- **The native binding, as source text:** the opening step keeps its copy through `keptFrom` with `eraseHistorySource` as the discard; the own-writing step keeps its document the same way and destroys it; the one way into custody calls `agree(owner)` before the work; the own-writing read passes the pin on and a local baseline is compared with it. N1r to N5r each fail it. **It is text, not behaviour:** nothing outside a native owner runs the binding, and no browser case makes these paths fail. The building agent's N1 to N4 were not caught for the same reason.

**The cost, in the reviewer's words.** The brief called this step "behaviour unchanged". That holds for every request, refusal and stored byte; it does not hold for time. Twenty-five of the 27 steps in a single-device Create open custody, and 18 of those are progress loads that used to read a custody already open. On this desktop a command is 0.15 to 0.4 s longer (the building agent's frame-timed runs; not measured again at review), and all of it is inside the storage queue this phase still holds, so the pause sync sees is that much longer than in the release. A phone will pay more per step and was not measured. The reviewer accepts that on this branch and records the condition: **if this phase is released before the step that runs the command beside sync, every manual history command pauses sync a little longer than it does today.** That next step should not reopen custody for a progress load (the investigation already proposed answering loads from memory behind the fence); if it cannot, the reopen itself should be made cheaper first.

**Found by the building agent and read at review:** AUTO-HIST-LOCAL-PIN. The reviewer read the comparison in `membershipSource.ts` and agrees with the reading: on a reduced device, a Create that saves progress before preparing fails its own-writing read with "Baseline history authority changed", in the released code too. Nobody has run it. This phase keeps the behaviour exactly.

**Record edits at review:** the investigation's report filed as `investigation.md`; the request for a review of the plan and the outside reviewer's answer filed as `plan-review-brief.md` and `plan-review-codex.md`, with the reviewer's probes and the two lab prototypes under `plan-review-evidence/`; the operator's decisions of 2026-11-28 and what the plan review changes recorded in `docs/decisions.md`; AUTO-HIST-PLAN-REVIEW, HIST-SNAPSHOT-CONTRACT and AUTO-HIST-LOCAL-UNREDUCED filed in the backlog; `docs/progress.md`. No gendered pronoun for the operator found in the delivered records.

**Limits, in the reviewer's words.** The native binding is pinned by text only. The request comparison and every timing are the building agent's runs. Nothing ran at 2,207 uploads in a browser, on a phone or on the operator's devices. The second case of `history.spec.ts` fails before and after, so what it would cover past line 136 (a retried installation and two-way delivery afterwards) is covered by neither.

**After review:** `test/historyCommandSteps.test.ts` 18 cases; the three unit files pass 59 cases in about 6 s. The planning inventory was recorded again for that file. The checks run on the final tree are in `evidence.json` under `coordinatorReview`.

## Files

| File | What |
|---|---|
| `README.md`, `evidence.json` | this record |
| `variants.py.txt`, `variants.json`, `variants.log` | the variant driver, its results on the final code and its console output |
| `variants-first.json` | the first variant run, on the code before `keptFrom` |
| `variants-packaged.py.txt`, `variants-packaged-N3.log.gz` | the packaged control for N3 |
| `requests.spec.ts.txt`, `requests.config.ts.txt` | the scratch request recorder and its config |
| `compare.py.txt`, `gaps.py.txt` | the request comparison and the timing gaps |
| `requests-base-1.json.gz` to `requests-base-4.json.gz`, `requests-tip-1.json.gz` to `requests-tip-4.json.gz`, `requests-tip-final-1.json.gz`, `requests-tip-final-2.json.gz` | the recorder's output (runs 1 and 2 expect-polled, the others frame-timed) |
| `requests-compare.txt` | the comparison's output |
| `packaged-base.log.gz`, `packaged-tip.log.gz`, `packaged-tip-final.log.gz` | the five packaged files at the base, the first tip and the final tip |
| `node-account-history-tip.log.gz` | the account-history node files at the tip |
| `lab-attempt.txt` | the two lab attempts and why they did not start |
| `investigation.md` | investigation 569i's report, filed at review |
| `plan-review-brief.md`, `plan-review-codex.md`, `plan-review-evidence/` | the request for a review of the plan, the outside reviewer's answer, its probes and logs, and the two lab prototypes it read |
| `review-controls.py.txt`, `review-controls.json`, `review-packaged.log.gz` | the reviewer's variants, their results on the final tests, and the reviewer's run of the five packaged files |
