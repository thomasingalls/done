# Phase 569 — the sync-pause investigation's report (569i)

Filed by the coordinating session at review. This is the investigating agent's final report of 2026-11-28 as it was handed back, unchanged below the line. A subagent's write of a report file is refused here, so the coordinating session files the text as the reviewer's own record-keeping, as it did for phases 564, 567 and 568.

The investigation ran in its own worktree on generated test accounts only and committed nothing. Its lab timings are from one desktop and were not run again by anyone. The coordinating session checked its statements about the code (the service's request allowance, the client's retry after a 429, the four-attempt loop, the two 10 s limits) and found them true.

Read it with what came after it:

- **The operator's decisions of 2026-11-28** on its questions and its order are in `docs/decisions.md`.
- **An outside review of its two safety claims** is filed beside this file: the request (`plan-review-brief.md`) and the answer (`plan-review-codex.md`, with its probes under `plan-review-evidence/`). That review keeps this report's order and approach and finds that both lab prototypes decide "safe to finish" too loosely: the service prototype ignores a missing witness, and the device prototype can start a command again after it took effect, misses some local changes, and can wait without bound. Steps S1 and S3 are to be built to that review, not to the prototypes described here.
- **Phase 569 builds S2 only.** It found that this report's storage figure (about 0.2 s a command) does not hold for S2 as built: every step reopens custody, about 20 to 35 ms each, 27 steps in a single-device Create.

The paths under "Files left in scratch" are session scratch and may no longer exist.

---

# 569i: fixing the sync pause during service-history maintenance

I committed nothing. My worktree is back at `60413e4c8` with no changes. I installed `node_modules` there with pnpm; git ignores it and most of it is hard links. The prototypes are saved as diffs in scratch. I deleted all lab builds (4 × 68 MB). Labels used below: **[measured]** this session, **[code]** read at `60413e4c8`, **[record]** taken from 568i's runs (I re-analysed those JSON files myself), **[estimate]** my inference.

## Summary for the operator

**What pauses today.** Create, Verify, Resume and Prune each run as one task in the device's serialized storage queue. Every send and every receive on that device needs the same queue, so they wait for the whole command.
- At 2,207 uploads with no network delay that is 11.8–12.3 s. At 1,107 uploads it is about 3 s [measured].
- The command spends that time almost entirely waiting, not computing. At 0 ms delay:
  - about 3.4–3.7 s waiting for round trips to the service;
  - about 6 s of client back-off, after the service refuses six replay reads with HTTP 429 because the device has used up its per-session request allowance;
  - about 1.1–1.2 s for the service to process the publish or admit.
- On the device it uses about 0.8 s of Worker CPU and about 0.2 s of storage [measured].

**The fix: run the command beside sync, not in front of it.**
- Only the parts that touch custody or saved records run in the storage queue, as short tasks of at most about 0.1–0.2 s each. These are: opening, saving progress, and reading this device's own writing.
- The service exchanges, the cold replay and the checkpoint work run outside the queue, the way receiving already fetches its catalog.
- History reads are paced so they never take the share of the service's request allowance that sync needs.
- One service change is also needed. It is described under "new finding" below.

**What you would notice afterwards [measured, lab prototype].**
- During Create and Verify, a card typed on the busy device reached the other device in 0.54–0.80 s at 0 and 50 ms delay. Before, it took 10.3–11.5 s and 20.4 s. At 150 ms it took 1.2–1.6 s, against about 52 s before.
- The other direction was the same, except for one probe per command typed while the service was processing the publish or admit. That probe took 1.5–2.2 s.
- During Prune, the busy device's own cards took 1.6–2.0 s. That time is spent at the service.
- The trade-off: at low delay, snapshots take longer in the background, about 21–22 s instead of 12 s at 2,207 uploads, because of the pacing. At 150 ms the time is unchanged; fetch-ahead halves it to 27 s.

**New finding: the service gives up on history work while anyone keeps typing [measured].**
- The service retries a publish, admit or prune from the start whenever any new upload reaches the account during its checks. It tries 4 times, then refuses.
- With a card typed every 0.4 s, publish and admit were refused after 4 restarts. This happens **today** too: in run b0type the busy device was paused for 15–16 s and the work still failed.
- Prune of 2,207 covered uploads takes 2.5 s on its own. With a card every 1.5 s it reached the client's 10 s limit in 6 of 6 runs.
- A lab-only narrower check fixed this: new uploads no longer count as a change. With it, all work finished on its first attempt under constant typing, including prune in 3.2 s.
- This service change is the only one needed. It is required for your rule that a limit may slow critical work but never block it for good.

**Still yours to decide:** see Q9. In short: the service change; slower background snapshots on fast connections; keys held outside the storage queue during the command; fetch-ahead now or after a phone measurement; and prune's 10 s limit at your account's size.

## Measurements

The lab seed is `565i/lab/snap-2000`: 2,207 uploads, device A (original) and device B (joined), both reduced, headless Chromium. Released flags with history automation off. The 568i harness was extended to record:
- Worker stage timers;
- a 5 ms heartbeat in the Account Worker;
- the start, end and wait of every storage-queue task;
- a per-request fetch log tagged as replay read, history exchange or other;
- an in-memory counter of service retries, with no logging.

A card was typed every 1.5 s during each command, alternating between the busy device and the other one.

Another agent's tests overlapped most runs:
- `node --test test/account-history/automation.test.mjs` and its source/replay-bound neighbours;
- `vitest automaticServiceHistory` and `accountSessionBridge`;
- the release-validation onboarding gates.

Load average was 3–12. My builds never overlapped a timed run.

### Table 1. Where the time goes, 0 ms delay [measured]

Stage times are sums from the Worker.

| | Create 2,207 (b0np / b0c) | Verify 2,207 (b0np) | Create 1,107 (b0k) | Resume (b0np) | Prune 2,207 (b0np, no typing) |
|---|---|---|---|---|---|
| Total; storage queue held all of it | 11.95 / 12.34 s | 11.76 s | 3.14 s | 1.35 s | 2.95 s |
| Replay reads, network wait | 9.37 / 9.71 s for 277 reads, including ≈6.0 s of 1 s back-offs after six 429s | 9.25 s (six 429s) | 1.61 s for 139 reads, no 429 | – | – |
| Service time per read (0 ms delay) | ≈12–13 ms | same | 11.6 ms | – | – |
| History exchanges (read, source) | 0.23 s | 0.20 s | 0.21 s | – | 0.27 s |
| Publish / admit / prune at the service | 1.13 s | 1.14 s | 0.56 s | 1.12 s | **2.46 s** |
| Worker CPU: page checks / Yjs apply / signing / timeline / checkpoint | 0.63 / 0.14 / 0.02 / 0.03 / 0.006 s | 0.65 / 0.14 / 0.02 / 0.03 / 0.012 s | 0.31 / 0.07 / 0.01 / 0.02 / 0.004 s | – | – |
| Storage: open source + custody / own-writing read / saves / refresh | 0.06 / 0.10 / 0.04 / 0.01 s | 0.06 / – / 0.06 / 0.01 s | 0.05 / 0.09 / 0.03 / 0.01 s | 0.06 / – / 0.03 / 0.01 s | 0.06 s |
| Longest Worker event-loop stall | 48–52 ms | 33–56 ms | 54 ms | 53 ms | 53 ms |

- **50 ms delay** [record r50a, measured oqp50a]: about 65–71 ms per read and no 429s. Requests are busy for 19.3 s of a 21.7 s Create. CPU is unchanged.
- **150 ms delay** [record r150a]: about 175 ms per read; requests are busy for 46.3 s of 52.3 s.
- **The longest stretch the Worker cannot serve other work** is about 50 ms of event-loop stall, about the same as an idle device (67–154 ms seen in 20 s). The stretch that blocks sync is the storage queue: the whole command.
- **The 429 mechanism [code]:**
  - The service allows each session a burst of 120 requests, then 16 per second, with at most 4 at once (`account-service/requestBudget.ts:4-12`). Each inner read of a batch counts (`scoped-http.ts:319`).
  - The client retries a "capacity" 429 after 1 s, then 2 s, and gives up on the third (`src/account/scopedTransport.ts:176-215`). A replay read that meets three 429s in a row fails the whole command.
  - Below about 1,100 uploads the replay fits inside the burst, which is why 1,107 uploads take 3 s, not 568i's estimated 6.5 s.
- **Whole-document Yjs calls on a document near the install bound** [measured, node, desktop, 1.33 MiB, 10,000 cards]:
  - apply into a fresh document: 41 ms median, 61 ms max;
  - encode: 9 ms;
  - merge onto an equal document: 30 ms.

  On a phone I would expect 3–5 times that [estimate]. Each call is one unbreakable stretch.

### Table 2. Probe delays before and after [measured]

"Busy→peer" is the longest delay for a card typed on the busy device to appear on the other one; "other→busy" is the reverse.

| Run | Build | Delay | Idle max | Create: time, busy→peer, other→busy | Verify: time, busy→peer, other→busy | Prune: time, busy→peer, other→busy | 429s during command | Also running |
|---|---|---|---|---|---|---|---|---|
| b0a | today | 0 | 0.60 | 12.2 s, 10.80, 9.33 | 11.8 s, 10.44, 9.15 | 8.1 s, 6.57, 7.91 | 6 / 6 | none |
| b0b | today | 0 | 0.61 | 12.7 s, 11.52, 9.85 | 12.3 s, 11.12, 9.63 | 10.5 s (timed out), 9.27, 9.09 | 6 / 6 | other agent at end |
| b0c | today | 0 | 0.68 | 12.3 s, 10.91, 9.46 | 12.5 s, 11.18, 9.97 | 10.5 s (timed out), 9.23, 9.15 | all on replay | other agent throughout |
| oq0a | outside queue, unpaced | 0 | 0.57 | 16.3 s, 0.54, 1.81 | 18.1 s, 0.96, 1.63 | 10.7 s (timed out), 2.04, 0.71 | 7 / 8 | other agent throughout |
| oq0b | outside queue, unpaced | 0 | 0.62 | 16.2 s, 0.63, **1.56**¹ | 14.9 s, 0.75, 0.57 | 10.7 s (timed out), 1.85, 0.65 | replay 7, **sync 1** | other agent throughout |
| oqp0a | outside queue, paced (60, then 12/s) | 0 | 0.62 | 22.3 s, 0.55, 1.57² | 21.3 s, 0.73, 0.64 | 10.6 s (timed out), 1.90, 0.64 | 0 | other agent throughout |
| oqp50a | paced | 50 | 0.78 | 27.1 s, 0.77, 0.76 | 27.2 s, 0.80, 0.80 | 10.9 s (timed out), 1.94, 0.97 | 0 | other agent throughout |
| oqp150a | paced | 150 | 1.17 | 53.9 s, 1.20, 2.16² | 52.9 s, 1.58, 1.25 | (2nd publish refused) | 0 | other agent at start |
| oqpfa150a | paced + fetch-ahead depth 2 | 150 | 1.25 | **27.3 s**, 1.16, 1.19 | 30.8 s, 1.24, 1.32 (admit refused) | – | 0 | none |
| b0k | today, 1,107 uploads | 0 | 0.74 | 3.1 s, 1.71 | 3.0 s, 1.62 | 1.7 s, –, 1.22 | 0 | other agent at end |

¹ Explained by the one HTTP 429 on a sync request: the replay had used the device's allowance.
² A card typed by the other device while the busy device's publish or admit was at the service. This happened in all such cases (1.54–2.16 s). Every request on both devices was fast, so the cause lies outside the device and is not established. The service's own commit work is the likely place [estimate].

### Table 3. Constant typing: a card every 0.4 s, alternating devices [measured]

| Run | Service check | Sync max (busy→peer / other→busy) | Outcome |
|---|---|---|---|
| b0type | today | 15.9 / 15.3 s | Publish restarted 4 times, then refused. Admit the same. |
| oqp0type | today | 0.63 / 0.62 s Create; 0.72 / 0.79 s Verify | Publish and admit each refused after 4 restarts, about 1.4 s apart. |
| oqp0typeN | narrowed (lab) | 0.70 / 0.66 Create; 0.69 / 2.09 Verify; 1.71 / 0.78 Prune | All succeeded on the first attempt: publish 1.5 s, admit 1.65 s, prune 3.17 s. |

### Storage queue in the prototype [measured]

- The longest storage task during Create or Verify was 140–209 ms (the read of this device's own writing).
- The open step took 80–103 ms; each save 25–120 ms.
- Sync tasks waited at most 64–148 ms, against 10.4–11.0 s today.
- Worker event-loop stalls were at most 74–85 ms, against 48–57 ms today.

## Answers

### 1. Where the time goes
See Table 1 [measured]. In short:
- At 0 ms the time is about 31% round trips, 50% back-off after the service refuses requests over the allowance, 10% publish or admit at the service, 7% Worker CPU and 2% storage.
- At 50 ms and 150 ms, network wait is 89–90% [record].
- Resume is almost entirely the publish at the service (1.12 s).
- Prune is the service's prune: 2.46 s on its own, or more than 10 s and refused when typing triggers restarts.
- The longest stretch blocking sync is the storage queue for the whole command. The longest CPU stretch is about 50 ms.

### 2. What holds the storage queue and why [code]
The path:
- Button or scheduler → `runHistory` (`accountReceive.ts:4036-4052`), via `afterReceivedHandoffs`.
- → `devices.history` (`:3475-3543`): one `runCaptureTask` covering everything, with `refreshCustody` in `finally`.
- → `runNativeHistoryMaintenance` (`historyOwner.ts:64-253`).
- → `withNativeHistorySource` (`membershipSource.ts:59-319`). This holds the unlock-derived root (`withPromotionRoot`) for the whole command.
- → `withHistoryCustody` → `withAccountProgressCustody`. This holds a second copy of the root for the whole command.
- → `runHistoryMaintenance` (`historyMaintenance.ts:192-642`).

| Part | Needs the queue? |
|---|---|
| `assertCurrent`, the pending-receipt check | Yes, short. It compares custody with receive's expected record. |
| Opening the source (custody rows, root via HKDF, keys, credential) and custody | Yes, short (about 60 ms) |
| Loading progress | Reads the record. Short, or in memory behind a fence. |
| Saving progress (two custody commits per save: seal reservation, then ciphertext) and the final write | Yes. Each save must re-check custody first and refresh receive's expected record afterwards, as `refreshCustody` does today. |
| Create's own-writing read (`source.local()`, `withRecoveryUnderPermit`) | Yes. 0.10–0.21 s reduced. 568i's slower-device proxy suggests much more on an unreduced device. |
| Exchanges, the 277 replay reads, page checks, decryption, Yjs apply, request signing, timeline checks, `createHistoryCheckpoint`, `admitHistoryCheckpoint` | No. They only sit in the queue. |

**Re-checks today:**
- latest and pending must agree ("History advanced while reading", `:510-519`);
- `previous()` re-reads latest ("advanced during preparation", `historyOwner.ts:137-146`);
- the source inventory must not change during the replay (`historySource.ts:343-348`);
- phase 547's re-read after preparing, which saves and sends nothing if raced (`historyMaintenance.ts:633-639`);
- catalog regression and fork (`:283-293`);
- `durable()` before every exchange and save;
- the service's own checks on publish, admit and prune.

**Is that enough with sync running?**
- For movement at the service, yes. The replay is pinned to the service's cuts and uses only service data.
- Own uploads sent during Create are harmless. The checkpoint already adds this device's own writing beyond the cut, and an admitting device only requires the checkpoint to contain everything it replayed (`historyCheckpoint.ts:181-201`).
- What is new is local: receive or local reduction can change custody, membership or generation mid-command. The design needs:
  - a fence: receive's `base` and `expectedRecord` identity and `handoff`, checked at every guard and every storage step, refusing with `history-authority-changed`;
  - write steps that wait, without failing, while a received update is still being handed to the editor (`pendingPromotions`);
  - one history command at a time;
  - no overlap with local reduction (reduction already waits for `historyFlights === 0`, `:4211`).

### 3. Options side by side

| Option | What the user would see | Build cost | Risk | Stored / wire / service change |
|---|---|---|---|---|
| (a) Fetch-ahead (`readBatch` is called with one request, `historySource.ts:479`; it needs speculative requests, so it is not one line) | Shorter commands only. The pause stays without (b). At ≤ 50 ms almost no gain, because the request allowance is the limit. At 150 ms, 53.9 → 27.3 s [measured]. | Small (about 60 lines, prototyped) | A short page must discard later speculative requests; uses allowance | None |
| **(b) Network, replay and checkpoint work outside the queue, with short storage steps** | Sync continues: 0.5–0.8 s at 0 and 50 ms [measured] | Medium (prototype about 300 lines) | Custody fence, key lifetime, single-flight, pending-receipt wait | None |
| (c) Cooperative CPU yielding | Nothing on its own: the queue stays held. Already yields every 8 ms (`cpuBudget.ts`). | Trivial | – | None |
| (d) Give way to typing and continue later | Pauses shortened to a slice, but starts over or needs memory or durable progress; can starve under constant typing | Large | Breaks the never-block rule without a minimum slice. Durable progress means storing plaintext replay state. | Durable progress would add a stored format |
| **(e) Request-allowance classes: sync first, history in the background** | No sync 429s [measured: 1 → 0] | Small to medium | History slower on fast connections | None |
| **(f) Service: new uploads do not restart history exchanges** | Work finishes under constant typing [measured] | Small (about 30 lines, prototyped) | Commit-time conflict logic; needs security review | Service logic only; no message or format |
| (g) Hold this device's sends during its own publish or admit | Up to about 1.5 s send hold; does not stop the other device's uploads; prune would need 3–10 s | Small | Partial | None |
| (h) A separate Worker for history | No more than (b) gives; copies keys into a second realm | Large | More key surface | None |

Recommended: (b) + (e) + (f), with (a) as an option later.

### 4. Security
- **What lives outside the queue in (b), and for how long:**
  - the copied generation keys (current and retained, as today) for the command's duration;
  - the non-extractable Ed25519 signing key;
  - the replayed plaintext document, as today.
- **Receive already holds the same classes for the whole session** [code: `accountReceive.ts:569-600, 616-640`]: `base.generationKey`, `retainedGenerationKeys` and the `signer` key. So (b) adds no new key class.
- **The root key is held for less time.** Today two root copies live for the whole command, 12–52 s (`membershipSource.ts:95`, `accountProgressCustody.ts:66`). In (b) the root lives only inside storage steps of tens of milliseconds.
- **What a reviewer must check:**
  1. Every custody read and write is inside a storage step that begins with `assertCurrent`; every write ends with the `refreshCustody` comparison. No storage task object escapes a step.
  2. Key copies are erased on success, refusal, abort and owner close. The network task's signal aborts the replay on lock or page hide.
  3. `readHistorySource` is unchanged, so the independent cold replay is intact; fetch-ahead verifies strictly in order.
  4. The fence trips on any authority, generation or handoff change; no save happens after a trip.
  5. One history command at a time.
  6. Request bytes are identical.
  7. `runHistoryMaintenance` is untouched, so the two-snapshot rule and second-device verification are unchanged.
  8. No service logging. My retry counter was in memory, lab only.
- **For (f):** the reviewer must establish that nothing a publish, admit or prune verified depends on rows beyond the tips it captured or on the witnesses those rows move, and that covered rows, catalog, records, sources, discards and authority must still match.

### 5. Prune
- **Device side** [measured]: today prune holds the queue for its whole exchange. In (b) the device's sync continued, with probes at 1.6–2.0 s.
- **Service side** [measured, code]:
  - Prune takes about 1.1 ms per covered upload: 1.19 s at 1,107 and 2.46 s at 2,207.
  - It restarts on any upload, up to 4 attempts (`account-service/historyCheckpoint.ts:222, 621, 694`).
  - It faces a 10 s client deadline (`historyHttp.ts:106`) and a 10 s service request timer (`scoped-http.ts:245`). With typing it timed out 6 of 6 times.
- **Is a service change unavoidable?** Not for keeping sync running. For prune to finish while anyone types, yes: this device cannot hold the other device's uploads. That is (f), and with it prune took 3.17 s under constant typing.
- **Separately:** without contention, the 10 s deadline is reached at roughly 9,000 covered uploads [estimate]. Measure on your account before automatic prune.

### 6. Prototypes
See Tables 2 and 3.
- Out-of-queue alone passes the target at 0, 50 and 150 ms for cards typed on the busy device. The reverse direction passes except at the moment the service is publishing or admitting.
- Unpaced, it caused one sync 429; pacing removed it.
- Fetch-ahead halves the 150 ms time.
- The narrowed service check makes all work finish under constant typing.
- **Against the target:**
  - against 2× the higher idle figure 568i saw (1.3 s → 2.6 s), every probe passed;
  - against 2× this run's own idle maximum (1.1–1.6 s), the probes at the publish, admit or prune moment (1.5–2.2 s) fail;
  - the fix removes 10–52 s pauses.

### 7. Tests the builder must write
1. **Vitest `historyCommandQueue.test.ts`** (under 1 s):
   - It uses a FIFO queue with the same semantics as `accountCapture` `run` and a fake transport whose replies are deferred.
   - While a replay read is pending, a send task and a receive task must complete. Control arm: today's composition, where they wait.
   - Further cases:
     - every custody write goes through a storage step followed by the fence refresh;
     - a fence trip mid-replay gives a refusal and no later write;
     - a write step waits for a pending received update, then proceeds;
     - two commands run single-flight.
   - Service (f): a node case using the existing `hook('after-verify')`. An upload appended during verification still commits; a changed covered row or catalog still restarts. Control: today an upload restarts it. Seconds.
2. **Lab probe assertion** at 2,207 uploads, in a separate Playwright config under `scripts/performance/`, never in `pnpm test` or CI.
   - Per Create, Verify and Prune, both directions within the agreed bound, and no 429 on non-history requests. Control: today 10–52 s.
   - Runtime 4.0 / 4.3 / 4.9 min at 0 / 50 / 150 ms, plus about 19 min once to build the seed.
3. **Constant typing**: the same harness with a card every 0.4 s (3.7 min). Every command must finish, and sync must stay within the bound. Control: today publish and admit are refused (b0type). Plus a vitest showing that a foreground task arriving every tick cannot starve the FIFO storage steps (under 1 s).

### 8. Build plan (one agent and one review each)
1. **S1, service (f):** narrow the commit-time conflict check for publish, admit, discard and prune. Test 7.1 (service case) and lab 7.3. Records a new decisions.md entry. Security review. Fixes today's starvation; independent of the device work.
2. **S2:** extract the history command runner with explicit storage steps, still run inside one task, so behaviour is unchanged. The test 7.1 harness with both arms; the new arm fails until S3. Amends nothing.
3. **S3:** run the command under `runNetworkTask` with storage steps, the fence, single-flight, the pending-receipt wait and erasure on every path. Prune, discard and resume go through the same runner. Test 7.1 flips to pass. Amends `docs/account-service-history-automatic.md` blocker 1: its assumption that cold preparation must run in the storage queue has expired. Records a decisions.md entry. Security review.
4. **S4:** a mirror of the request allowance in the Worker's transport, with sync first and history kept above a reserve and at most 2 requests at once. Capacity 429s on history wait and retry without a give-up count. Vitest with a fake clock; control: today history drains the burst. Lab: zero non-history 429s.
5. **S5:** steps and time left from the replay's progress hook ("Reading uploads 1,200 of 2,207, about 8 s left"), computed from the measured page rate. Vitest of the sentences.
6. **S6:** the scheduler starts after quiet, or after a bounded wait under continuous typing, and never cancels a running command. Amends phase 126's ten-second quiet rule. Vitest with fake timers; control: today it never starts.
7. **S7:** lab gate runs 7.2 and 7.3 at 0, 50 and 150 ms; evidence; default on.
8. **S8 (optional):** fetch-ahead depth 2 in the background class, after M2.

### 9. Decisions that are yours, and when this investigation ends
| | Question | My recommendation |
|---|---|---|
| D-a | Change the service so new uploads stop restarting history work? | Yes. It also fixes today's failure when the other device types steadily. |
| D-b | Let snapshots take longer on fast connections (about 12 → 21 s at 2,207 uploads, no delay) so they never use sync's share of the request allowance? | Yes. Do not raise the service allowance instead. |
| D-c | During a snapshot, keep content keys and the signing key in the Account Worker outside the storage queue? This is as today and as receiving does; the root key is held for less time. | Yes |
| D-d | Build fetch-ahead now? | Not until a phone timing (568i's M2) |
| D-e | Prune's 10 s deadline at your account's size | Measure your account's prune before automatic prune |
| D-f | Accept 1.5–2.2 s at the moment the service publishes, admits or prunes, or ask for service-side work on that? | Accept for now and note it |

**When this investigation ends:** when the lab shows sync within the bound during the commands at 0, 50 and 150 ms (done) and all work finishing under constant typing with the service change (done). No further lab run can change the design or the order. Only the thresholds remain, and they need your phone and your account. I stopped there.

## Not measured, and why
- **A phone, and documents near the install bound in the browser.** No phone was available, and the seed's snapshot is about 41 KB. I used a desktop Yjs timing instead.
- **Prune at the real row count**, and **4,096 uploads in the browser** (growing a seed takes 1.5–3 h).
- **The cause of the 1.5–2.2 s delay during publish, admit and prune**, which needs service timing.
- **A paced run without the narrowed service check at 50 and 150 ms under typing.**
- **Durations at 50 and 150 ms with today's code**: taken from 568i rather than re-run.

## Files left in scratch
All under `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/569i/` (5 MB in total):
- `patches/out-of-queue-and-pacing.diff`, `patches/fetch-ahead-and-replay-timers.diff`, `patches/service-narrowed-conflict-check.diff`, `patches/instrumentation-queue-and-heartbeat.diff`, `patches/prototype-tracked.diff` (all combined) and `patches/lab569.ts.txt`
- `scripts/harness.ts.txt`, `scripts/playwright.config.ts.txt`, `scripts/run.sh`, `scripts/batch.sh`, `scripts/build.sh`, `scripts/foreign.sh`, `scripts/summarize.py`, `scripts/assert_pause.py`, `scripts/make_harness.py`, `scripts/yjs-stretch.mjs`, `scripts/batch1.txt`, `scripts/batch2.txt`
- `runs/*.json` and `runs/*.log` (b0a, b0b, b0c, b0np, b0k, b0type, oq0a, oq0b, oqp0a, oqp50a, oqp150a, oqpfa150a, oqp0type, oqp0typeN), `runs/index.txt` (load and other processes at each start and end), `runs/yjs-stretch.txt`
- `builds/*.log`, plus copies of the four source files at HEAD (`ar-head.ts.txt`, `ho-head.ts.txt`, `hc-head.ts.txt`, `hs-head.ts.txt`)

The harness must use ports 54611, 54624 and 54625, because the seed pins its origin to them. The seeds under `565i/lab/` were not modified.
