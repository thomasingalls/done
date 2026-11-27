# Phase 568 — the automatic service-history investigation's report (568i)

Filed by the coordinating session at review. This is the investigating agent's final report of 2026-11-27 as it was handed back, unchanged below the line. A subagent's write of a report file is refused here, so the coordinating session files the text as the reviewer's own record-keeping, as it did for phases 564 and 567.

The investigation ran in its own worktree at `60413e4c8`, on generated test accounts only, and changed no product code. Phase 568 builds the device side of its first step (H1). Three things have changed since it was written, by the operator's decisions of 2026-11-27 (recorded in `docs/decisions.md`): the automatic prune is to be conditioned on the snapshot, not on what each device has read (its question D6 and D8); the trigger is to be 1,024 uploads since the last verified snapshot, provisionally (D3); and its step H4, which stops a snapshot holding up the device's sync, is to come next, before the other steps (D9: nothing automatic is switched on before that). Phase 568's record lists where the report and the code differ. The scratch paths it names are on the Mac it ran on and are not kept.

---

# Automatic service-history maintenance: investigation 568i

Nothing was committed. My worktree is clean apart from `node_modules`, which git ignores. Labels used throughout: **[measured]** this session, **[code]** read at `60413e4c8`, **[record]** taken from a phase record or report, **[estimate]** my inference.

## Summary for the operator

**What is manual today, and why.** Two different things are called "history".
- *History on this device* is reduced automatically. Phases 564 and 565 repaired it.
- *Service history* is the encrypted record of every upload the service keeps, so that a device that was away can catch up. Trimming it is manual, and on a two-device account it takes about eleven presses on two devices:
  1. Device A: Check history, then Create history snapshot.
  2. Device B: Check history, then Verify history snapshot.
  3. Device A: Check history, then Resume history snapshot. This step is easy to miss. Until it is done, A keeps a saved step that stops A's own local reduction [code, measured].
  4. Do all of that a second time.
  5. Prune covered history.

On the lab's two-device seed (2,207 uploads, both devices reduced, desktop) [measured]:

| Network delay per request | Create | Verify | Resume | Second snapshot (8 new uploads) | Prune |
|---|---|---|---|---|---|
| none | 11.7–12.0 s | 11.7–12.0 s | 1.3 s | 1.7–1.9 s | 5.4–7.6 s |
| 50 ms | 21.6 s | 21.6 s | | | |
| 150 ms | 51–53 s | 51–53 s | | | |

**What already exists.** An automatic scheduler was built on 2026-10-27 (phase 126), behind the build flag `VITE_ACCOUNT_HISTORY_AUTO`. That flag is 0 in production. It is off for these reasons:

- **Sync pauses while it works [measured].** During Create or Verify, anything typed on that device shows at once and is saved locally, but it is not sent until the command ends. Nothing from the other device appears there either.
  - Typed during Create, it reached the other device 10.3–10.7 s later with no network delay, 20.5 s at 50 ms and 52 s at 150 ms. The normal figure is 0.45–1.3 s.
  - Prune pauses that device's sync the same way.
- **The producer blocks its own local reduction [code, measured].** The device that made a snapshot keeps a saved step that stops its own local reduction until the other device verifies and the producer resumes. With automation on in the lab this showed for about 60 s. In real use it would last until the phone next opened.
- **It gets stuck or halts [code].** It never discards. It halts for the rest of the session on ordinary races between devices.
- **It counts the wrong thing [code, measured].** It counts records on the device, not uploads since the last snapshot. In the lab, two devices that had not reduced both started a snapshot within 30 s of opening. Two reduced devices would never start one.
- **It repeats work [code, measured].**
  - It prunes on every open of every device.
  - Each prune downloads both kept snapshots again.
  - The producer re-uploads its whole waiting snapshot on every account notification.
- **Nobody can see it [code].** No screen shows its status.
- **Its only browser test fails [measured].** `test/packaged-account/automatic-history.spec.ts` fails at the tip and is not in CI.

**Why this matters more than the buttons.** Snapshots, not pruning, keep three things possible: making snapshots at all, recovering the account, and adding a device.
- Each of those replays the uploads since the latest verified snapshot, and each refuses past 4,096 uploads [code].
- An account that never makes a snapshot loses recovery and the ability to add a device after 4,096 uploads in total.
- Pruning only removes covered ciphertext from the service. It makes no device faster, smaller or quicker to open; local reduction does that [code].

So the first job of automation is regular snapshots. Automatic pruning comes second.

**Your condition ("every device is known to be recently, completely synced").** Today nothing records how far any device has read: not the service, and not the other devices [code]. What does exist: the service knows how far each device has *written*, and the snapshot record says which device made and which verified each kept snapshot. Three ways to establish the condition:

1. **Infer it from what already exists (no new data).**
   - Rule: a device that made or verified one of the two kept snapshots has, within the last two snapshot cycles, been online, run a current build with current keys, and read the whole history through that snapshot.
   - On a two-device account that is always both devices.
   - It does not prove that device's own copy holds everything. A device that is behind is designed to catch up by installing the latest snapshot, which was tested with three devices and two prune cycles in report 15 [record].
   - So the remaining risk is the cases that cannot install (HIST-CANNOT-CATCH-UP), and this inference covers those well.
2. **Each device signs how far it has received** into the snapshot it makes and into the verification it signs.
   - This is literally "completely synced", and every device can check it. It also shows when a device is stuck.
   - Cost: a change to two signed formats. No new store on the service.
3. **The service keeps a mark of how far each device has read.**
   - It would not be a log, but it is new retained data about each device, and it is unsigned.
   - Not recommended.

A device that never comes back blocks only pruning, never snapshots. After it misses two cycles it should be named, with Remove device and Trim anyway. In a two-device account, a lost phone already blocks *verification*, so the fix there is Remove device. Keep the two-snapshot rule and second-device verification: they protect recovery and new devices, which your condition does not cover.

**Decisions that are yours** (detail under Q5):
- D1 keep second-device verification;
- D2 let automation discard its own snapshots that can never be sent;
- D3 trigger on uploads since the last verified snapshot, and pick the threshold;
- D4 phone role;
- D5 a switch on the service;
- D6 which evidence counts as "synced";
- D7 how the producer stops blocking its own reduction;
- D8 what to do about a device that never returns;
- D9 whether to turn automation on before the sync pause is fixed.

**Recommended order:** H1 make the owner safe to leave running → H2 trigger on uploads → H5 automatic discard → H3 producer no longer blocks its own reduction → H6 status and progress → H4 stop pausing sync → H8 automatic prune with your condition → trial on your own build → H9 on by default.
- H1, H2, H5 and H3 stop the Create, Verify and Resume presses.
- H8 removes the last one, Prune.

## Q1. What exists today

**Gating [code].**
- Builds with `VITE_ACCOUNT_HISTORY_AUTO=1` only (`src/account/automaticHistoryMaintenance.ts:10-11`; `Dockerfile:18`).
- Only on a composed, scoped-access, non-detached owner with outbound sync (`src/crdt/accountReceive.ts:4272-4278`).
- "Ready" means all of these (`accountReceive.ts:4283-4295`): both sync lanes quiet; no manual history command running; local reduction not running; the device active, saved, without storage pressure and online; no passkey sign-in needed; no input waiting; the page visible.
- It also waits for 10 s of quiet after any key, input, pointer or visibility change (`automaticHistoryMaintenance.ts:229-233`, `accountReceive.ts:4305-4312`).

**What wakes it [code].** One inspect after open. Any non-content account notification (every publish, admit, discard or prune sends one to every device; `account-service/scoped-http.ts:350-361`). Coming online, a sign-in change, and the end of a manual command. There is no periodic poll.

**One turn [code]** (`:146-208`): inspect, then at most three commands.
- Resume or Verify if the status asks for it.
- Otherwise Prune, if the sequence is at least 2 and higher than the last pruned in this session.
- Otherwise Create, if at least 1,024 records have been added to this device's own store since the last create in this session, and at least one hour has passed since it (`:95-103`). Growth starts from the whole current local suffix at open (`:83-87`).
- Waiting or stale ends the turn.

**Which device [code].**
- Create: any device that meets the record growth.
- Verify: any device other than the producer (the producer itself only on a single-device account; `historyMaintenance.ts:401`).
- Resume: the producer, after admission.
- Prune: every device, once per session per sequence.

**What it never does [code].**
- Discard (excluded at `:21`).
- Admit its own proposal on a multi-device account.
- Create while a proposal is pending (the service refuses with `checkpoint-busy`).

**Failures [code]** (`:189-202`, `accountReceive.ts:4297-4298`).
- Every service refusal and transport failure: retry only after a new event, backing off 1, 2, 4, 8 then 16 minutes.
- Any refusal raised by the device itself halts the scheduler until reopen. That includes "history advanced while reading" and "pruning requires two unchanged snapshots".

**Status [code].**
- It publishes `{phase, reason, history:{sequence, pending, canDiscard, pruned}}` through `devices.automaticHistory` and `accountSessionBridge.ts:32,219`.
- No file in `src/ui` reads it.
- The scheduler drops `tooLarge`, `replay`, `saved`, `positions` and `raced` from what it keeps (`:128-145`).

**Tests [code, measured].**

| Test | What it covers | Runs where |
|---|---|---|
| `test/automaticServiceHistory.test.ts` (16 cases) | Scheduler with fake owner results | `pnpm test`; CI unit step (`ci.yml:66`) |
| `test/packaged-account/automatic-history.spec.ts` (2 cases) | Single device creates, self-admits and prunes; two devices with a hidden peer | Not in CI (`ci.yml:110-125`) |
| `test/account-history/*.test.mjs` (14 files, 96 cases) | Manual owner commands against the real service, not the scheduler | CI runs 2 of them (`source`, `multi-page-source`; `ci.yml:72`) |
| `vite/preparationBuildFlags.test.ts`, `test/accountSessionBridge.test.ts` | Flag plumbing and the status bridge | `pnpm test` |

I ran the packaged spec at the tip [measured]: **both cases fail**, with no snapshot within 45 s.
- Its diagnostics print `observation/answer/failure: undefined`, because they read page globals while the owner now runs in the Account Worker.
- The flag did compile to `1` in its build. The cause is not established.
- My lab build with the released flags plus the automatic flag did create automatically (auto1 below).

## Q2. Why it is off, and what stands between it and on by default

### Measurements

Method:
- Lab seed `565i/lab/snap-2000`: device A (original) and B (joined); 2,000 + 201 uploads, plus probes, gives 2,207. No prior snapshot.
- Released flags, `HISTORY_AUTO=0`. Packaged app through `startAccountGateway`. Headless Chromium.
- Both devices waited for their own local reduction to finish, then the History maintenance buttons were driven.
- A probe card was typed every 1.5 s, alternating between the busy device and the other device.
- Network delay came from a TCP relay that delays each reply by the stated amount.

| Run | Delay | Create | Verify | Resume | Create 2 | Verify 2 | Resume 2 | Prune | Check | Busy-device probe → other device, max | Other device's probe shown on busy device after the command, max | Idle probe → peer | Also running |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| r0a | 0 | 11.79 | 11.68 | – | – | – | – | – | – | 10.3 | 0.47 | 0.47–0.79 | none |
| r0b | 0 | 11.69 | 11.68 | 1.29 | 1.73 | 1.58 | 1.36 | 7.58 | 0.34 | 10.3 | 0.49 | 0.45–0.57 | none |
| r0c | 0 | 11.96 | 12.01 | 1.35 | 1.89 | 1.60 | 1.37 | 5.42 | 0.33 | 10.7 | 0.66 | 0.47–0.58 | my 5 s build and another agent's vitest, late steps only |
| r50a | 50 | 21.67 | 21.55 | 1.51 | 2.20 | 2.00 | 1.36 | 8.01 | 0.43 | 20.4 | 0.87 | 0.55–0.77 | another agent's vitest at start |
| r50b | 50 | 21.65 | 21.59 | 1.40 | 2.20 | 2.03 | 1.56 | 6.15 | 0.43 | 20.5 | 0.88 | 0.57–0.77 | another agent's vitest at end |
| r150a | 150 | 52.27 | 52.53 | 1.50 | 3.94 | 3.61 | 1.77 | 6.97 | 0.74 | 51.8 | 2.00 | 0.76–1.15 | another agent's vitest throughout |
| r150b | 150 | 51.33 | 52.67 | 1.45 | 3.91 | 3.57 | 1.67 | 11.35 | 0.75 | 51.9 | 2.08 | 0.78–1.26 | another agent's vitest at end |

All times are in seconds. r50a/b and r150a/b agree, so the overlaps did not move Create or Verify. Prune varies 5.4–11.4 s, partly under overlap.

**Edits typed meanwhile [measured, every run].**
- On the busy device a probe shows before the Enter action returns. The compose field accepts it at once. "Input is waiting to be saved." never appeared during a command (only blips of at most 132 ms just after it).
- It reaches the service only after the command ends: the first probe was accepted 10.6 s after typing at 0 ms and 20.5 s at 50 ms. The other device shows it 0.1–0.9 s after the command ends.
- The other device's probes are accepted in 0.41–0.61 s as usual, but the busy device shows them only after its command ends.
- During Prune on A: A's probes were accepted 6.0–6.6 s after typing. B's were accepted in 0.5–0.7 s, so the service kept answering, but A showed them 1.3–2.6 s after the prune ended.

**Cost shape [measured; extrapolations are estimates].**
- Create used 281 delivery reads (8 uploads per request, one at a time; `historySource.ts:447-498` [code]), totalling 4.2 s of request time at 0 ms.
- Publish and admit took 1.07–1.47 s each at the service.
- Per-upload slope: 4.6 ms (0 ms), 8.9 ms (50 ms), 22 ms (150 ms). Fixed cost 1.6–3.9 s.
- Estimated at 1,024 uploads: about 6.5, 11 and 26 s. At 4,096 uploads: about 21, 38 and 93 s.
- Phase 332 measured 7.9/5.8 s and 14.4/14.0 s at 1,024 uploads [record].
- History-route requests rose from a median of 14–15 ms with no snapshot to 60–75 ms once one or two snapshots of about 41 KB were kept.

**Automation on, nothing pressed (auto1)** [measured; another agent's Playwright run overlapped]:
- Both devices, not yet reduced, started a Create within about 30 s of opening.
- B published first. A's Create found B's proposal after preparing it (phase 547's re-read), sent nothing, and verified B's instead; admitted about 19 s later.
- B re-sent its waiting proposal 2.3 s after its first publish, on a notification [code: `historyMaintenance.ts:399-400` reports its own waiting proposal as "resume"].
- B's local reduction, paused by the Create, then showed "An unfinished account step saved on this device… has to finish before history here can be reduced" for about 60 s.
- Nothing further happened in the remaining 4 minutes: a second snapshot needs 1,024 more records and an hour in the same session.

**Slower-device proxy.**
- `rslow0a` [measured]: browsers moved to efficiency cores, service unthrottled. Neither device finished reducing in 240 s. Verify took 19.5 s (1.7 times the desktop). Create took 58.0 s, and the second Create 48.7 s with about 10 new uploads.
  - That excess fits Create also reading this device's whole saved history for its unsent writing (`historyOwner.ts:194`, `membershipSource.ts` `local()`), which is everything on a device that has not reduced [estimate from code].
  - This is a proxy, not a phone.
- `rbg0a` is an invalid apparatus: the throttle also slowed the in-process service. It shows only the timeout path: Create ended with "The account service did not answer in time" and left a saved snapshot that Resume later sent.

### Gaps

| Gap | Evidence | What closing it takes | What it amends |
|---|---|---|---|
| Create, Verify and Prune hold the serialized storage queue, so the device stops sending and receiving for their whole duration | Measured above; `accountReceive.ts:3472-3540` runs the command in the storage queue [code] | (a) Fetch-ahead in the replay: `readHistorySource` already accepts `readBatch` and `historyOwner` passes none. This cuts the network share (about 45% of the 21.6 s at 50 ms) [estimate]. (b) Run the replay's network and decoding outside the storage queue, as receive's catalog fetch already does (`accountReceive.ts:1757-1823`), signing requests in short storage tasks | Satisfies phase 126's blocker 1 (`docs/account-service-history-automatic.md:57-60`); security review of key lifetime |
| The producer's saved step parks its own reduction | `retentionAttempts.ts:18-31`; `accountReceive.ts:1105-1121` [code]; about 60 s in auto1; Resume is needed in the manual flow [measured] | Clear the saved attempt once the signed catalog shows it pending: the service holds the exact bytes and discarding needs only the hash. Or amend the pin | Phase 126's "no weakening the local retirement pin" / retained-attempt practice (D7) |
| Trigger counts local records, plus an hour per session | `:71-103` [code]; auto1 [measured] | Uploads since the latest verified snapshot (already computed as `positions.since`, `historyMaintenance.ts:384-391`) | Phase 126 (D3) |
| Prune on every open of every device; snapshots re-downloaded | Prune reads latest twice, previous once, pending once (`historyMaintenance.ts:510-511, 529-530`). The service has no no-op shortcut and retires the account's verified tips after every prune attempt (`account-service/historyCheckpoint.ts:533-601, 688-692`). Inspect downloads latest and pending bodies [code] | Once per snapshot, by the admitting device; a service shortcut for a no-op prune; inspect via a catalog-only read | None (service change needs security review) |
| Stuck states and halts | No discard (`:21`). Own proposals that are blocked, superseded or stale loop Resume with backoff. Device-raised races halt the session (`:189-202`) [code; report 13 P-race and P-sched] | Automatic discard of its own unsendable proposal; re-inspect on the next event instead of halting | Phase 126 "no automatic discard" (D2) |
| Too-large and replay-bound outcomes ignored | `capture` drops them (`:128-145`) [code] | Keep them in status and park until the catalog changes | None |
| Producer re-sends its waiting proposal on each notification | auto1 [measured], `historyMaintenance.ts:399-400` [code] | Report "waiting" to the scheduler | None |
| No visible status or progress | No `src/ui` reader [code]. The replay has a progress hook (`historySource.ts:69, 106-110, 395, 420, 494`) that `historyOwner` never wires | Status line plus "step N of M, time left" | Your progress rule; LONG-OPERATION-PROGRESS |
| No phone, metered or battery guard | `observe()` has none [code] | D4 | AUTO-HIST-DECISIONS |
| No service switch | [code] | Advertise `historyAutomation` in `/config` | D5 |
| Install bound of about 1.33 MiB | Phase 544 [record] | HIST-INSTALL-LIMIT; automation cannot help | Phase 544 |
| Browser test fails; node tests mostly outside CI | [measured, code] | Repair the spec (diagnostics read Worker state) as part of H1 | None |

## Q3. Your condition

### What is known today

| Who | Knows | How fresh |
|---|---|---|
| A device | Roster (certified or pending) | Each receive pass |
| A device | Every device's current accepted heads, i.e. how far each has *written* (in every signed history page) | Catalog read at most every 5 s while receiving (`accountReceive.ts:1823`) |
| A device | Its own receive cursors | Live |
| A device | Who produced and who admitted each kept snapshot (signed manifest `producer`, admission `admittingCredential`; `account-protocol/historyCheckpoint.ts:258-270`) | Catalog |
| A device | Other devices' read progress | Nothing [code] |
| The service | Each device's accepted rows and heads; the catalog | Durable |
| The service | Live notification subscriptions per device | Process memory, advisory (`account-service/notifications.ts`) |
| The service | `network_sessions` per passkey credential with issue and expiry times | Not per device (`account-service/sessions.ts:40-45`) |
| The service | Each read's reader, publisher and `after` while serving it | Not stored [code] |

### Options side by side

| | 1. Infer from existing data (participation) | 2. Signed receive frontier inside the snapshot and the verification | 3. Mark kept by the service |
|---|---|---|---|
| New data | None | Each device's received position and link per uploader, signed, as fields of the checkpoint manifest (producer) and the admission (verifier). The service stores them with the records it already keeps | One overwritten row per device per uploader (highest position served or claimed) |
| Data class / no-logging rule | No change | Read progress becomes plaintext the service can see beside the signed records. No timestamps, no per-request rows. Needs a note in the TRD §16.3 checkpoint row | New retained metadata about each device. Needs a TRD §16 row (PRD §7.11 constraint 6). Not a request log, but closest to what you declined |
| "Recently" | Within the two kept snapshots, measured in events, no clock | As of the latest snapshot's creation or verification (one cycle) | As fresh as the last read; time only if stored |
| "Completely" | Not literal: proves the device read through that snapshot's cut and runs current build and keys; does not prove its own copy holds everything up to the floor | Literal: every uploader's received position is at or past the prune floor (the *previous* snapshot's cut, `historyCheckpoint.ts:569`) | Positions served, not necessarily stored |
| Two-device account | Always satisfied after each verification | Satisfied when both frontiers pass the floor; also flags a device whose receive is stuck | Satisfied once both devices have read past the floor |
| Three or more devices | A device that never produces or verifies blocks pruning | Same unless it also signs a small acknowledgement (new message) | Works for all |
| Trust | Signed objects only | Signed by each device | Unsigned (the service is trusted for availability anyway) |
| Size | Small (client) | Medium (two signed formats, service parser) | Medium (service table, route, deletion scope) |

**A device that never comes back.** It never blocks snapshots or verification by another device. It blocks automatic pruning only. After it fails the condition at two successive verifications, show it by name with Remove device and Trim anyway. Never remove it automatically.

If trimmed past, on its return it installs the latest snapshot, which is cheaper than draining: 18.9 s became 2.4 s at 1,024 uploads (phase 332) [record]. It is stranded only in the HIST-CANNOT-CATCH-UP cases, which need their own named state.

On a two-device account a lost phone also stops verification, so the uploads-since count will rise towards 4,096. Surface Remove device as that count passes three quarters (phase 547 already warns there) [code].

**Two-snapshot rule and second-device verification once the condition holds: keep both.**
- Verification protects anyone who starts from a snapshot later, through recovery or a new device. P-8: "a fresh restorer's confidence in that baseline is exactly its confidence in the admitting credential" [record].
- The second snapshot is TRD §16.3's fallback when the newest is unavailable or faulty [record].
- Under automation each costs one cycle of lag, not presses.

## Q4. What depends on what

| Device cost | Service snapshots | Pruning | Local reduction |
|---|---|---|---|
| Sending cost per upload | No effect [code] | No effect [code] | Yes: local rows and the 32,768-row index bound [record] |
| Storage, memory, opening | A device whose cursors a snapshot moves installs it and keeps it in its baseline at about 4 times its plaintext (phase 544), replayed at every open. A caught-up device skips it [code, record] | None | Shrinks them |
| Catch-up after time away | Large gain [record] | Forces an install only for devices behind the floor | None |
| Recovery, adding a device, making snapshots | Resets the 4,096 count (`historyReplayBound.ts:6`; `recoverySource.ts:43, 306, 333-334`) | None | None |
| Service | Up to three kept snapshots, re-verified on each history exchange (history requests 15 ms → 60–75 ms [measured]) | Replaces covered submissions; rows stay, and per-request row walks remain (SVC-SNAPSHOT-HEX) | None |

**Does local reduction wait on a service snapshot? No. It never waits for one to exist [code].** Three couplings:
1. A saved history step on that device parks it as `durable-attempt` (about 60 s observed).
2. A snapshot whose cut lies inside reduced history needs the chain read from the service, and is installed only when a reduction can follow at once (phase 550 fold).
3. `history-required` (`localBaselineReplay.ts:893`) parks reduction when its replay meets retired evidence it cannot check, until new history arrives.

"Pruning the log does not shrink the document" holds: the document never discards deleted content.

**Bounds [code, record].** Automatic snapshots keep uploads-since below 4,096, which protects snapshotting, recovery and adding a device. They do nothing for the install bound. Above about 1.33 MiB of document state no snapshot can be made: automation would park every cycle, then uploads would cross 4,096. HIST-INSTALL-LIMIT, then DOC-COMPACTION, remain the real ceiling.

## Q5. Build plan

Every phase below is sized for one agent and one review. The time given with each test is how long it runs.

**H1. Make the automatic owner safe to leave running.** No decision needed; the flag stays off.
- Change:
  - keep and park on too-large and replay-bound outcomes;
  - device-raised "account moved" refusals re-inspect on the next event instead of halting (integrity and unknown failures still halt);
  - the producer's own waiting proposal reads as "waiting";
  - inspect via a catalog read, downloading snapshot bodies only when the catalog changed;
  - a service no-op prune writes nothing and retires no tips;
  - repair `automatic-history.spec.ts` so its diagnostics read Worker state.
- Amends nothing recorded. The service change needs security review.
- Test: node `test/account-history/automation.test.mjs`, two real devices against the real service:
  - B admits between A's reads: A must not halt (control: today it halts `owner-error`);
  - three notifications during waiting: no extra publish (control: today a re-upload each);
  - no-op prune: tips counter unchanged (control: retired).
  - About 1–2 min. Plus Vitest cases (seconds).

**H2. Trigger on uploads since the last verified snapshot** (D3).
- Change: create when `positions.since ≥ T`; a random 0–30 s delay before creating; drop the record growth and the per-session hour.
- Amends phase 126.
- Test: node, two cases:
  - a reduced device with no local growth and 1,100 uploads since the last snapshot must create;
  - 2,000 local records but 10 uploads must not.
  - Today's behaviour is the opposite (auto1). Bound edge on the 4,096-upload fixture (about 6 min under load, per phase 547).

**H5. Automation discards its own snapshot that can never be sent** (D2).
- Covers superseded, stale, blocked (keeping the cancellation, phase 547) and too large. Never another device's.
- Amends phase 126.
- Test: node, starting from the six `race.test.mjs` states with the scheduler driving. Each must end with nothing saved and creation possible (control: Resume loops). About 1 min.

**H3. The producer stops blocking its own reduction** (D7).
- Change: clear the saved attempt once the signed catalog shows it pending.
- Test: node: `retentionAttemptsSettled` true while the proposal waits; a lost publish reply still recovers. Lab browser run: the producer's reduction completes while its proposal waits (control: about 60 s park in auto1). About 5 min.

**H6. Say what it is doing.**
- Change:
  - a status line with the last verified snapshot, uploads since, and "waiting for <device> to verify";
  - named halts and size warnings;
  - progress from the replay hook: "reading uploads 1,200 of 2,207, about 6 s left".
- Test: Vitest DOM sentences (seconds), plus one lab read of the line during Create.

**H4. Stop pausing sync.** Step a: fetch-ahead. Step b: replay outside the storage queue.
- Satisfies phase 126 blocker 1. Step b needs security review.
- Test: this investigation's probe assertion at 2,207 uploads. During Create and Verify, a probe typed on the busy device must reach the other within twice the idle maximum (about 1.6 s), and the reverse likewise. Control: today 10.3–10.7 s at 0 ms and 20.4–20.5 s at 50 ms.
  - About 4 min per run; 3 runs is about 12 min. The seed is built once (about 19 min).
  - Lives in a separate Playwright config under `scripts/performance/`, never in `pnpm test` or CI.

**H8. Automatic prune with your condition** (D6, D8).
- Change:
  - only the admitting device prunes, once per snapshot, after its own admission;
  - conditions: sequence at least 2, latest installable, and every certified device made or verified one of the two kept snapshots;
  - a device failing at two successive admissions is named;
  - the prune runs outside the storage queue, like H4b.
- Records a new rule.
- Test: node, three devices:
  - a third device that never takes part blocks automatic prune and is named after two cycles;
  - when it takes part, exactly one prune per snapshot (control: every device prunes each session).
  - Real size: report 15's lost-phone run (three devices, two prune cycles, unsent writing), which needs HIST-TEST-HOOKS. About 5–10 min per run, run before merge only.

**H9. On by default** (D5).
- Build default 1; the service advertises the switch.
- Test: flag tests, plus the repaired packaged spec in the pre-release local run (about 2 min).

**H10 (optional). Signed receive frontiers** (option 2): the literal "completely synced". Medium size.

**When the presses stop.**
- After H1, H2, H5 and H3, with the flag on in your build, you stop pressing Create, Verify and Resume.
- After H8, Prune too.
- The earliest safe version of "automatic when every device is recently and completely synced" is H8 with participation on top of H1, H2, H5 and H3.
- Without H4, each Create or Verify pauses that device's sync for about 12 s at 2,200 uploads with no network delay, 22 s at 50 ms, and longer on a phone (D9).

### Decisions in plain English, with my recommendation

| | Question | Recommendation |
|---|---|---|
| D1 | Keep requiring a second device to verify each snapshot? | Keep: automation removes the presses, not the wait |
| D2 | Let automation throw away its own unfinished snapshot when it can never be sent? | Yes |
| D3 | Start a snapshot after T uploads since the last verified one, instead of local records plus an hour? | Yes, with T = 1,024 provisional (a quarter of the 4,096 bound; about 6.5 s desktop at no delay, 11 s at 50 ms [estimate]). Revisit after M2 |
| D4 | Should phones verify but never create when another device can? | The app has no reliable phone signal. Once H3 is built, let whichever device sees the threshold first create; until then, prefer the device with the faster measured replay |
| D5 | A service switch for automatic clients? | Yes |
| D6 | What counts as synced? | Participation first; signed frontiers if you want it literal; no service-kept mark |
| D7 | Producer pin? | Clear the saved attempt once the signed catalog shows it pending |
| D8 | A device that never returns? | It never blocks snapshots; it blocks pruning only; name it after two cycles with Remove device and Trim anyway; never remove automatically |
| D9 | Turn automation on before H4? | Only as a trial on your own devices |

## Q6. What would end the investigation

Two measurements, both on your devices, could still change the order:
- **M1. The real account's document-state size against the 1.33 MiB install bound** (ACCOUNT-UNCONFIRMED). If it is near the bound, HIST-INSTALL-LIMIT must come before automation. "Create history snapshot" refuses with sizes past the bound.
- **M2. One manual Create and one Verify on the phone, timed with a stopwatch, at your current uploads-since count.** This decides whether H4 must come before any trial, and the value of T.

No further lab measurement can change the order. I stopped there.

## Not measured, and why
- **A phone.** None was available. The efficiency-core proxy is not a phone.
- **Snapshots near the install bound, and installing one.** The lab cards are tiny; its snapshot JSON is about 41 KB.
- **4,096 uploads in the browser.** Growing the seed takes 1.5–3 hours. The node figure is 4,096 replays in 3.9 s (report 15) [record].
- **Three devices, and automatic prune.** auto1 never reached a second snapshot.
- **Memory, and service prune time at the real account's row count.** Linear estimate: 20–30 s at about 8,000 covered uploads.
- **The 2.5 s peer gate as a formal pass or fail.**
- **Why the packaged spec fails.**

## Files
All under `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/568i/`. The harness ran from `scripts/performance/lab568/` in my worktree and has been removed from there. Builds were deleted; 1.6 MB remains.
- `scripts/harness.ts.txt`
- `scripts/playwright.config.ts.txt`
- `scripts/run.sh`
- `scripts/batch1.sh`, `scripts/batch2.sh`, `scripts/batch3.sh`
- `scripts/foreign.sh`
- `scripts/summarize.py`
- `scripts/table.py`
- `runs/*.json` and `runs/*.log` (r0a–c, r50a–b, r150a–b, rslow0a, rbg0a, auto1, dbg*)
- `runs/packaged-auto.log`
- `runs/index.txt` (load and other processes at each run's start and end)
