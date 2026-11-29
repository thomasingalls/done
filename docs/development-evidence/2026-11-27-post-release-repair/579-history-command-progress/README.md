# Phase 579 — A history command says which step it is on and about how long it has left

**Presentation only.** Nothing about what a history command does, sends, saves or waits for changed. No account-service change, no stored or wire format change, no service logging, no environment switch or test hook in product code. `VITE_ACCOUNT_HISTORY_AUTO` stays off. Nothing is released or deployed. **Every new or changed sentence below awaits the operator's approval.**

A history command (Create, Verify, Resume, Prune, Discard, and Check history) used to show one sentence while it ran: "Checking and saving history…". At 2,207 uploads in the lab a Create or a Verify takes about 17 s at 0 ms and 22 s at 50 ms. By phase 578's design it goes at about one request a second under sync at the allowance's full rate (ten minutes), and at one in ten seconds under sync that keeps three request places busy (over an hour). Now, while a command runs, the History maintenance section says:

- which step of how many it is on, in a person's words ("Step 2 of 5: reading uploads to make a snapshot.");
- during a replay, how many uploads of how many are checked ("1,200 of 2,207 uploads checked."), with a bar;
- about how long is left in the step and in the whole command, at the pace this command has itself measured ("At the current pace, about 20 seconds left in this step and about 50 seconds in all."), and nothing before there is a measurement ("Estimating the time left…");
- while most of the measured time went to waiting for the session's request allowance, that it is going slower and why, in words that are true whenever they show.

And the notice that a saved snapshot is waiting for another device now says how to verify it there and what the waiting snapshot does not do until then.

## Who decided what

- **The operator** asked for this kind of progress on 2026-11-27, about local reduction, after a day of watching a panel that could not tell progress from a loop: "it would be extremely useful to give the user an indication of the amount of time any one of these particular steps is left. and if it's a multi-step thing, it'd be really nice to be able to give an estimate of the whole thing in addition to an estimate for the active phase, and an indicator of progress through phases". Applying it to history commands is the plan's step S5, which the operator adopted on 2026-11-28 with the rest of the investigation's plan ("i'm happy to adopt these recommendations"; "looks good to me"). On 2026-11-29, about verifying from a second device: "i think we currently don't tell users clearly enough that they need to do this, but yes, keep so long as it's doing meaningful security work". At phase 565 the operator chose the weaker claim when a sentence promised more than the app can keep ("Yes, shorten").
- **The coordinating session** set the scope, the eight requirements, the hard limits and the tests in its brief, and the rule this step is held to: never word progress as a promise the app can break.
- **This agent (the builder)** chose everything else, listed under "Decided without asking". The steps of each command are a proposal for the operator to confirm. Every sentence is the operator's to approve.

**Base:** the working tree as found, tree `7447b14793fe0601f485a1e7d2acf732b44cf3c3`: `HEAD` `30c2b4ad7` (phase 577) with phase 578 uncommitted in the working tree. While this step was built the operator signed phase 578 as `06e26af1d`, whose tree is the same. Branch `claude/history-size-and-sending`, worktree `l2-onboarding-863db1`. Nothing was staged, committed or pushed. No file of phase 578 was changed back; the files of phase 578 this step also changes (`historyCommand.ts`, `accountReceive.ts`, `historyCommandSteps.test.ts`) were changed forward only, and the rest of phase 578's files have their base hashes (checked).

## The steps of each command (a proposal, for the operator to confirm)

A step is what a person can tell apart: talking to the service, reading uploads, saving and sending. "One device" and "several" are the account's membership as the command opened it, which also decides there whether a snapshot this device made is verified here or waits for another device.

| Command | One device | Several devices |
|---|---|---|
| Create | 1 checking history on the service · 2 reading uploads to make a snapshot · 3 saving and sending the snapshot · 4 reading uploads to verify the snapshot · 5 saving and sending the verification | 1 checking history on the service · 2 reading uploads to make a snapshot · 3 saving and sending the snapshot |
| Verify | 1 checking history on the service · 2 reading uploads to verify the snapshot · 3 saving and sending the verification | the same |
| Resume | 1 sending the saved snapshot · 2 reading uploads to verify the snapshot · 3 saving and sending the verification | sending the saved snapshot (one step, not numbered) |
| Prune | 1 checking history on the service · 2 removing covered history from the service | the same |
| Discard | 1 checking history on the service · 2 discarding the unfinished snapshot | the same |
| Check history | checking history on the service (one step, not numbered) | the same |

A sole device's Create replays twice: once to make the snapshot, once to verify its own snapshot. A command can end before its last step (a refusal, a snapshot already pending, the service already holding the admission); its result then replaces the progress. A command that takes a path its plan does not have (a cancellation saved earlier finished first, a reply lost after the service applied it) stops numbering from then on and names each step; for example a Discard that reconciles a lost publication says "Sending the saved snapshot." with no number. A Resume whose verification was saved earlier goes from step 1 to step 3.

How a step is known, without touching `historyMaintenance.ts`: before the command prepares or verifies anything, by the action of the exchange it sends (a read is checking; publish is sending the saved snapshot; discard, prune and admit are theirs); while `prepare` or `admit` (the two callbacks `historyCommand.ts` gives `runHistoryMaintenance`) runs, making or verifying; after `prepare` ends, at its next exchange or save, sending; after `admit` ends, at its next exchange or save, recording.

## What the section says — every new or changed sentence (awaiting the operator)

### While a command runs (new)

Shown in the History maintenance section in place of "Checking and saving history…" once the running command's facts reach the page (at most a quarter second after it opens its source). Until then, and whenever no facts of the page's own command are there, the earlier sentence shows, unchanged.

**The status line** (the section's `role="status"` paragraph, so a screen reader announces it when the step changes), one of:

- `Step {k} of {n}: {step}.` for a command whose plan has two or more steps;
- `{Step}.` (the step alone, capitalised) for a one-step plan (Check history; Resume on an account with more than one device) and for every step after a command left its plan.

`{step}` is one of:

| `{step}` | Shown in |
|---|---|
| `checking history on the service` | Create, Verify, Prune and Discard step 1; Check history |
| `reading uploads to make a snapshot` | Create step 2 |
| `saving and sending the snapshot` | Create step 3 |
| `reading uploads to verify the snapshot` | Create step 4 (one device); Verify step 2; Resume step 2 (one device) |
| `saving and sending the verification` | Create step 5 (one device); Verify step 3; Resume step 3 (one device) |
| `sending the saved snapshot` | Resume step 1 |
| `discarding the unfinished snapshot` | Discard step 2 |
| `removing covered history from the service` | Prune step 2 |

**The line under it** (a plain note, not announced): `{count}{time}`.

- `{count}`, during a replay only: `{c} of {t} uploads checked. ` (thousands with commas, as the section's other counts).
- `{time}`, one of:
  - `Estimating the time left…` (phase 565's sentence, now one shared constant): before three requests have been answered, or during a replay before its first page.
  - `At the current pace, {T} left.` when the step is the plan's last, or when the step's figure and the whole command's read alike.
  - `At the current pace, {t} left in this step and {T} in all.`
  - `At the current pace, {t} left in this step; estimating the rest…` when the whole is not known (a command that left its plan).
- `{t}` and `{T}`: `about N seconds` (N = 10 to 50, in tens, rounded up; never below ten), `about 1 minute`, `about N minutes` (2 to 60, rounded up), `more than an hour` (from one hour). The seconds and minutes come from phase 565's `aboutTime`, shared.

**A line under that, only while it holds:** `Going slower to stay within the service’s limits and leave room for syncing.` Shown while, over the pace window up to now, the command's requests spent at least half the time waiting for the session's allowance.

**A bar** during a replay: `<progress aria-label="Uploads checked" value={c} max={t}>`.

### Changed

| Where, and when | Before | Now |
|---|---|---|
| The section's opening note, always | Save a verified encrypted snapshot of your account’s writing. If another approved device exists, use this action there too to verify it. | Save a verified encrypted snapshot of your account’s writing. If this account has another approved device, a snapshot made here is verified there: on that device, choose Check history, then Verify history snapshot. |
| The status after Create or Resume on an account with more than one device (`pending: 'waiting'`) | Snapshot saved. Verify it from another approved device. | Snapshot saved. Verify it from another approved device. On that device, choose History maintenance under Data in the menu, then Check history, then Verify history snapshot. Until it is verified, no device installs it, and it does not count toward the two verified snapshots that removing older history needs. |
| The status after Check history on the device whose saved snapshot is the one waiting on the service (`pending: 'resume'`, `saved: 'waiting'`) | Saved snapshot progress is ready to resume. | This device’s snapshot is on the service, waiting for verification. Verify it from another approved device. On that device, choose History maintenance under Data in the menu, then Check history, then Verify history snapshot. If this is the account’s only device, choose Resume history snapshot to verify it here. Until it is verified, no device installs it, and it does not count toward the two verified snapshots that removing older history needs. |
| The positions sentence past three quarters of the bound, in either waiting state above | The service has accepted {n} positions (uploads from your devices) since the last verified snapshot. A snapshot can cover at most {a}, so make one soon: past that, no snapshot can be made and older service history can never be removed. | The service has accepted {n} positions (uploads from your devices) since the last verified snapshot. A snapshot can cover at most {a}. Once the waiting snapshot is verified, only uploads after it count toward that. |
| The positions sentence past the bound, in either waiting state above | The service has accepted {n} positions (uploads from your devices) since the last verified snapshot, more than the {a} a snapshot can cover. No snapshot can be made, so older service history cannot be removed. Your writing is unchanged. | The service has accepted {n} positions (uploads from your devices) since the last verified snapshot, more than the {a} a new snapshot can cover. Once the waiting snapshot is verified, only uploads after it count toward that. |

("since this account began" stands in for "since the last verified snapshot" when no snapshot is verified yet, as before.) Every other sentence of the section, every refusal and every failure reads as before (tested word for word).

## The design, requirement by requirement

Line numbers are at the tip as handed back. `HCP` is `src/crdt/historyCommandProgress.ts` (new), `HC` `src/crdt/historyCommand.ts`, `AR` `src/crdt/accountReceive.ts`, `SB` `src/crdt/accountSessionBridge.ts`, `AH` `src/ui/AccountHistory.tsx`, `LHM` `src/ui/LocalHistoryMaintenance.tsx`.

### 1. Where it is

- The command tells an optional observer what it does (`HistoryCommandEvent`, HCP 116): `begin` with the opened membership's device count once its source is open (HC 272); `exchange` with its action before each exchange goes to the transport (HC 300); `answered` when an exchange (HC 302) or a replay read (HC 327) has its reply; `replay` for each report of the replay's own progress hook, which a history command now passes (HC 403; the hook existed and enrolment already used it); `prepare`/`prepared` and `admit`/`admitted` around making and verifying a snapshot (HC 453, 469, 473, 491); `save` as a save begins (HC 438); `waiting` and `sending` around each paced wait (HC 242); `end` in the command's `finally` (HC 520).
- The Worker folds the events into facts (`trackHistoryCommand`, HCP 191): the activity, its place in the plan (`historyCommandPlan`, HCP 55) or none once off the plan, and, during a replay, uploads checked of the total. The page names the step (`HISTORY_STEP_NAMES`, AH 177) and writes "Step k of n" only for a plan of two or more steps (AH 195).
- Uploads checked are the replay's own count of accepted positions it has verified (`historySource.ts`, its `history` stage), so they only go up within a replay and end at the total (tested at 2,207 through the real runner).

### 2. About how long

- **Unit of work: requests.** Each step's requests on the plan (`requestsOf`, HCP 80: two catalog reads, four for Prune; the baseline read before a replay; the pending read and the publish; one admit, publish, discard or prune), plus a replay's pages, from the uploads it has left and the uploads each page has carried in this command, plus one for each step's work that sends nothing (verifying replies, building or signing a snapshot, saving progress), counted as one request's time. A later replay of the same command (a sole device verifying its own snapshot) is counted as large as the first, which it is: the same start and the same cuts.
- **The pace** is the time between this command's own replies over a window: the replies of the last five seconds, and at least the last three (`HISTORY_PACE_WINDOW_MS`, `HISTORY_PACE_MIN_REQUESTS`, HCP 139; the window is kept in `trackHistoryCommand`'s `answered` branch, HCP 270). **Why five seconds:** it averages a run at the allowance's refill (about 80 requests) or at the one-a-second floor (five), so a steady pace that comes in bursts does not swing the figure (tested: within a fifth either way where three replies alone swing it threefold); and a slowdown shows within five seconds. **Why three:** at the one-in-ten-seconds floor, three replies (thirty seconds) is the fewest that measures a pace rather than one gap. No figure before three replies, or for a replay before its first page: "Estimating the time left…".
- **Never faster than the allowance refills** (`HISTORY_FASTEST_REQUEST_MS`, HCP 144: 1000 / `SESSION_ALLOWANCE.perSecond`, 62.5 ms). A paced command cannot keep up more than 16 requests a second; while the allowance is full at its start it goes faster for up to 60 requests. The first lab round showed the figure promising that burst for the rest: at 0 ms, "about 10 seconds" for the first six seconds of the replay while 11 to 16 s were left. The floor was added for the second round (see "What went wrong").
- **While no reply comes** (`estimateHistoryCommand`, HCP 429, lines 478 to 483): if the request in progress has already taken longer than the measured pace, it counts as if answered now, so the pace slows at once; the request in progress counts as what the pace leaves of it, or half the time it has already taken, whichever is more. So the figure falls by at most two thirds of one request's time and then rises, and never sits at its smallest figure while work goes on (tested: a minute after the last reply it says at least half a minute).
- **What it never shows,** stated, and tested on a fake clock with phase 578's request pattern (a burst, the refill's pace, the one-a-second floor, the one-in-ten-seconds floor, a burst and 80 ms a request), at 2,207 uploads: once the window holds only the current pace (five seconds of it and three replies), the figure is never below the time left at that pace, and above it by no more than one request at that pace for each step left; during a burst it never counts a request as quicker than the refill. After the pace slows it can be below the time left at the new pace until the window has filled with it: at most five seconds at the refill or the one-a-second floor, and at most three replies (about 30 to 40 s) at the one-in-ten-seconds floor, during which it rises with each late reply. It can also be below by the local work that sends nothing beyond one request's time a step (building and signing a snapshot): in the lab 1.5 to 1.7 s from the last replay read to the end of each Create and Verify, of which the estimate counts about 0.2 to 0.3 s, so near the end a figure can be about 1.5 s low.
- **Words.** `At the current pace, …`: an estimate under a stated condition, never a promise. Rounded by phase 565's `aboutTime` (shared, LHM 85): seconds in tens rounded up and never below ten, then minutes rounded up. From one hour, "more than an hour" (`HISTORY_LONG_MS`, HCP 149) and no figure: at one request in ten seconds a sole device's Create at 2,207 uploads has about 93 minutes left, and an hour of steady pace is more than a window of thirty seconds can stand behind. One figure when the step is the plan's last or both read alike, as phase 565 does.
- **Where it is computed.** The Worker sends facts, not figures; the page computes the estimate at its own clock (the same wall clock), once a second while a command runs (phase 565's `useDisplayClock`, now exported, LHM 186), so the figure moves between publications and nothing polls the Worker.

### 3. Said when it is slow for a reason

- `Going slower to stay within the service’s limits and leave room for syncing.` shows while, over the pace window up to now, the command's requests spent at least half the time waiting for the session's allowance (HCP 493; the waits are the command's own, from `waiting` to `sending`, HC 242). It is true every time it shows: every such wait is phase 578's pacing, whose rules exist to stay within the service's allowance (the device's estimate of it, emptied by any refusal) and to leave sync its reserve and three of the four places.
- **Not said: that sync is the cause.** The device does not know it. At 0 ms in the lab the command waits for the allowance with no sync at all (it spends the burst itself); in the first seconds after the app opens the estimate starts empty; after a refusal from another client of the same session the wait is for the service. A sentence naming sync would be false in each of those.
- **Not said: a save waiting its turn.** The storage queue serves the whole owner; the command does not know whose work is ahead of its save. The estimate follows it (the reply after the save is late) and nothing more is said.

### 4. Presentation only

- The observer is optional, on the command's steps (`HistoryCommandSteps.observe`, HC 73), as `custody` already is. With none, nothing below calls anything more than before: every wrapper is chosen only when an observer is given (HC 238, 242, 296).
- `observing` (HC 78) calls the observer synchronously, freezes each event, drops a throw, and catches a returned promise's rejection; nothing awaits it. A listener that throws or whose promise never settles cannot hold the command or end it (tested at 100 positions against the same command with no observer: the same requests in the same order, the same storage work in the same steps, the same result, no unhandled rejection, no added time).
- The wrappers call the same functions with the same arguments in the same order: the exchange wrapper calls the transport once with the request it was given; the paced wrapper calls phase 578's `pacedHistoryRequests` with an attempt that runs the same attempt; `prepare` and `admit` keep their bodies and tell their end in their `finally`, after `accepted.destroy()`. Tested at 2,207 positions through the real runner: the same requests in the same order and the same storage steps as with no observer.
- Nothing of it is stored or sent to the service. Nothing reads the facts to decide anything: the store (`createHistoryCommandProgress`, HCP 508) only publishes them, and the page only words them.

### 5. Cheap to carry

- **Route:** the session snapshot that already carries the sync, local-retention and automatic statuses (`publishAccountSession`, SB 378, at most one message in flight and the latest coalesced). A new optional field, `historyCommand`, admitted by `copyHistoryCommandFacts` (HCP 353; malformed facts are dropped, as phase 565 drops malformed reduction facts, SB 261). The owner's store is created once (AR 1116), handed to every command through its steps (AR 3588) and shown on the devices (AR 3643).
- **Rate:** at most four publications a second (`HISTORY_COMMAND_PUBLISH_MS`, HCP 147: 250 ms, as local reduction's progress), always from the store's own timer, never inside the command; the last facts are always the ones published. Why 250 ms: it keeps the count moving visibly and matches phase 565, whose 80 snapshots in 11 s cost the page 28 ms (phase 574). Tested: 10,000 events in a second tell the listeners at most five times; 20,000 replies in two seconds send at most eleven session snapshots.
- **Size:** about 18 numbers and three short strings a snapshot, cleared when the command ends.
- **Typing:** see the lab, below.

### 6. The second device

- The two sentences browser specs read stay word for word ("Snapshot saved. Verify it from another approved device."), and the notice adds where to do it and what the waiting snapshot does not do until then (`HISTORY_WAITING_MESSAGE`, AH 121). After Check history on the device that made it, the status used to say "Saved snapshot progress is ready to resume.", which reads as if this device had something to do; it now says the snapshot is waiting for verification (`HISTORY_SAVED_WAITING_MESSAGE`, AH 124). The page cannot tell a sole device from one of several there (the status does not carry it, and on a sole device resuming verifies it), so the sentence says to choose Resume if this is the account's only device.
- What the waiting snapshot does not do, as said, checked against the code: no device installs it (devices install only the catalog's latest, an admitted snapshot); it does not count toward the two verified snapshots pruning needs (`prune` reads the latest and previous admitted ones). Not said, though true: that no other snapshot can be made meanwhile (the section offers none), and that this device's own saved attempt holds its local reduction (the local history panel already says so).
- **The replay bound.** Past three quarters of the bound, beside a waiting snapshot, the positions sentence no longer says "make one soon" or "no snapshot can be made", which would contradict a snapshot already made; it says what verifying the waiting one does to the count (`historyPositionsMessage`'s `waiting`, AH 55; chosen at AH 160). It does not claim the waiting one can still be verified: a verifying device's replay can start earlier than the maker's.
- The opening note now says where a snapshot made here is verified. "use this action there too" read as making another snapshot there.

### 7. Every sentence is the operator's to approve

Listed above, with where and when each shows. Every refusal and failure sentence renders exactly as before: tested word for word, rendered after a command whose progress was shown (fourteen refusal and status cases and all 34 failure codes).

### 8. The automatic scheduler's status (H6)

The facts are the running command's, whoever started it: the page's commands and the automatic scheduler's go through the same owner entry, which gives each command the same observer (AR 3588), so the same store holds the scheduler's command's facts while it runs. They reach the page by the same field. The History section shows only its own command's: the facts of a command of the kind it asked for that began once it asked (`ownFacts`, AH 229). A view of the scheduler's status (H6) can show the same facts with the same estimate and sentences while `automatic.phase` is `running`, matching its own command the same way (kind and start time), with no second mechanism. The facts do not say who started a command: the owner's entry does not know, and passing it would change the two lines of `runHistory` that a local-baseline browser helper (`test/local-baseline/history-handoff.ts`) and phase 575's source-text case anchor on; H6 can add it there.

## Tests

The operator's standard: tests are "designed to trip the condition we're looking to guard against, and to use histories of large enough size if that's a factor". Each case below names what it trips and the wrong variants that fail it (driver `variants.py.txt`, results `variants.json`; table under Variants).

### `test/historyCommandProgress.test.ts` (new, 9 cases; the tracker, the estimate and the store as pure functions)

| # | Case | What it trips | Variants that fail it |
|---|---|---|---|
| U1 | names the steps of each command, for an account with one device and with several | requirement 1: the proposed steps, as a table | T4 |
| U2 | follows a sole device's Create through its five steps (2,207 uploads, events as the real command reports them): each step entered once, in order; counts only go up within a replay; the second replay starts again and is sized by the first; pages and uploads per page counted | requirement 1 at size | T2 |
| U3 | leaves the plan and stops numbering when the command takes another path (a Create that finishes a saved cancellation first; a Discard that reconciles a lost publication), never numbers again, and a Resume whose verification was saved goes from step 1 to 3; a refused replay does not move on to sending | requirement 1: a number shown is always true | T1, T3 |
| U4 | **phase 578's pattern on a fake clock:** a burst, the refill (40 of 62.5 ms waiting), the one-a-second floor, the one-in-ten-seconds floor, a burst and 80 ms a request, for a sole device's Create at 2,207 uploads (559 requests, over four minutes), sampled every quarter second against the time left at the current pace: once the window holds only that pace the figure is never below it and above it by at most a request a step; within two seconds of the floor it is above what the refill would leave; at the last-place floor it is at that pace within 45 s; during a burst no request left counts as quicker than the refill; while no reply comes it falls by at most two thirds of the measured pace and rises across a ten-second gap; "going slower" at the floors and not at 80 ms with nothing waiting | requirement 2: the estimate under a changing pace; requirement 3 | E1 (an average since the start), E2 (a countdown from the first estimate), E3, E4, E5, F1, E7, E8, T2 |
| U5 | a steady pace that comes in bursts (nine replies 50 ms apart, then one a second later) keeps the figure within a fifth of the time left at its average pace | requirement 2: why five seconds | E2, E6, E7, T2 |
| U6 | no figure before three replies, nor for a replay before its first page; one page, and both figures | requirement 2: nothing before a measurement | E2, E5 |
| U7 | with every request answered and the last save waiting, the figure rises with the wait (half a minute after a minute), never zero | requirement 2: never sitting at zero | E2, E3, E4 |
| U8 | copies only well-formed facts across the Worker boundary (20 malformed shapes, a missing field, an accessor) | requirement 5: the boundary | K1, K2 |
| U9 | **the rate:** 10,000 events in one second tell listeners at most five times, never inside the command's own call; the last facts catch up; a throwing listener harms nothing; facts cleared at the end; another command's events ignored; nothing after the owner stops, no timer left | requirements 4 and 5 | S1, S2, S3, S4 |

### `test/accountHistoryProgress.test.tsx` (new, 8 cases; the page's sentences and the section rendered)

| # | Case | What it trips | Variants that fail it |
|---|---|---|---|
| P1 | the headline for every step of every plan, one-step plans unnumbered, off-plan unnumbered | requirement 7: the sentences, as a table | P8 |
| P2 | the time sentences, exact: estimating with no measurement and for a page-less replay; 100 ms, 1 s and 10 s a request; more than an hour; seconds in tens rounded up and never below ten; a minute; minutes rounded up; 60 minutes; one figure when alike and in the last step; "estimating the rest" off the plan; never faster than the refill | requirements 2 and 7: units and rounding, every state that shows no estimate | E2, F1, E7, E11, P9, L1 |
| P3 | the slowed line at half the window waiting, not below, counting a wait in progress, never without a measurement | requirement 3 | E8, E9, P10 |
| P4 | 28 states at seven paces: every line is a step, a count, an estimate or the slowed line, and none is a promise ("will", "done in", "less than", "at most", zero) | the rule: never word progress as a promise | E7 |
| P5 | the section rendered: the earlier sentence before facts; another kind of command's facts, or older ones, not shown; the step, count, estimate and bar; five minutes with no new facts move the figure up by the clock alone; the slowed line; after the command, the status exactly as before, no bar | requirements 1 to 3 on the page; requirement 7 | E2, E3, E7, E8, P1, P2, P7, P10, L1 |
| P6 | with no progress view the section says what it said before | the fallback | P12 |
| P7 | every refusal and status (14) reads word for word as before, and every failure code's sentence (34), each after a command whose progress was shown; the status stays as it was after a failure | requirement 7: existing sentences unchanged | P1, P6, P8 |
| P8 | the waiting notices, exact; beside them near and past the bound, no "make one soon" or "no snapshot can be made"; without a waiting snapshot the earlier bound sentences; another device's snapshot and a reconciling resume keep theirs | requirement 6 | P4, P5, P11 |

### `test/accountHistory.test.tsx` (phase 544's; two expectations changed)

"says where this device's saved snapshot stands and what discarding affects" (H544): its two expectations for a waiting snapshot now expect the new sentences (marked awaiting the operator in a comment). Every other expectation in the file is unchanged. Failed by P4.

### `test/accountSessionBridge.test.ts` (one case added)

| # | Case | What it trips | Variants that fail it |
|---|---|---|---|
| B1 | **the rate across the Worker boundary:** the real store, the real publisher and window session: 20,000 replies in two seconds send at most eleven snapshots; the page holds the latest facts, frozen; malformed facts are dropped and the rest of the status still arrives; the facts cleared when the command ends and when the session closes | requirement 5 | S1, S3, B1, B2, B3, B4 |

### `test/historyCommandSteps.test.ts` (three cases added; the real runner, phase 569's harness)

| # | Case | What it trips | Variants that fail it |
|---|---|---|---|
| R1 | **a Create at 2,207 positions** through the real runner, paced: the observer sees the five steps in order, a reply for every one of the 559 requests, a wait and a start for each, two replays counting from 0 to 2,207 by pages of 8, the last reply after the last request, the end last; and a second account with **no observer** sends the same requests in the same order, does the same storage work in the same steps and returns the same result | requirement 1 at size; requirement 4: same requests | T2, C4, C5, C6, C7, C8, C10 |
| R2 | **an observer that throws, one whose promise never settles, one whose promise rejects** (100 positions, paced): requests, storage steps, saved progress and result identical to no observer; none takes 5 s longer; no unhandled rejection; a failing command tells its end once, last | requirement 4 | C1 (progress awaited), C2, C3, C9, C10 |
| R3 | the owner's entry gives each command an observer on its steps, the store is made once with the owner's signal, its view is on the devices, and the bridge watches it (source text: no unit test drives the native owner) | requirement 8; the wiring | W1, W2, B3 |

### `test/packaged-account/history.spec.ts` (one case added)

"a sole device's Create says which of its five steps it is on while it runs, then the status as before": the packaged application, a new account with one card; every text the status line and the line under it show is recorded as it changes; at least one "Step k of 5" line, each with its plan's name and a well-formed count and time line, in order; then exactly "Verified snapshot 1 is saved.". Failed by M1 (the menu does not pass the progress view), built into the bundle and run alone.

Phase 575's and 578's source-text cases in `historyCommandSteps.test.ts` pass unchanged: the observer goes on the command's steps, so the entry's text they pin did not change.

## Measurements

### Without a browser: phase 578's pattern on a fake clock (U4)

A sole device's Create at 2,207 uploads (559 requests): requests 0 to 59 at 20 ms (the allowance's burst), 60 to 199 at 62.5 ms with 40 ms of each waiting (the refill), 200 to 239 at one a second (the floor), 240 to 259 at one in ten seconds (the last-place floor), 260 to 319 at 20 ms (a burst again), then 80 ms with nothing waiting. Printed by the case (`unit-numbers.txt`); seconds, rounded:

| t (s) | request | step | in all | in this step | left at the current pace | actually left | slower line |
|---:|---:|---:|---:|---:|---:|---:|---|
| 2 | 72 | 2 | 31 | 13 | 30 | 268 | no |
| 5 | 120 | 2 | 28 | 10 | 27 | 265 | no |
| 9 | 184 | 2 | 24 | 6 | 23 | 261 | yes |
| 12 | 202 | 2 | 36 | 8 | 357 | 258 | yes |
| 30 | 220 | 2 | 343 | 60 | 339 | 240 | yes |
| 50 | 240 | 2 | 323 | 40 | 3190 | 220 | yes |
| 60 | 241 | 2 | 1288 | 156 | 3180 | 210 | yes |
| 100 | 245 | 2 | 3180 | 350 | 3140 | 170 | yes |
| 150 | 250 | 2 | 3130 | 300 | 3090 | 120 | yes |
| 200 | 255 | 2 | 3080 | 250 | 3040 | 70 | yes |
| 240 | 259 | 2 | 3040 | 210 | 3000 | 30 | yes |
| 252 | 330 | 4 | 39 | 39 | 18 | 18 | yes |
| 256 | 380 | 4 | 13 | 13 | 14 | 14 | no |

"Left at the current pace" is what is left if every request still to come took the current interval; "actually left" includes the slower stretches still to come, which nothing could know. The figure follows the current pace: two seconds into the one-a-second floor it is far above what the refill would leave; at the one-in-ten-seconds floor it reaches that pace within three replies (between 50 s and 100 s here, rising at each late reply); once fast again it comes down within the window.

### In the lab, at 2,207 uploads

Phase 578's harness and seed (`565i/lab/snap-2000`: 2,207 uploads, device A original and B joined, both reduced; headless Chromium; the service in process on ports 54611, 54624 and 54625), copied to `scripts/performance/lab579/` for each round and removed after it (filed here as `lab-*.txt`). The seed was there; it was not rebuilt. The builds use the released flags (`VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000 VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1 VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=0`) and phase 578's test-bundle transform unchanged (only its import path moved to `lab579`). The one change to phase 578's harness: during each command it reads the History maintenance section's status line, the lines under it and the bar about once a second, and takes one screenshot of the section once a replay has checked 1,000 uploads. Each run: Check history on B, then Create (A), Verify (B), Resume (A), a second Create, Verify and Resume, Prune (A), Check history on A; a card typed every 1.5 s during each command, alternating between the busy device and the other one. The bound is the investigation's: twice the largest of six idle probes in the run, at least 1 s.

**What the section said, about once a second, with the true time left beside it** (the command's end as the harness saw Check history enabled again, less the sample's time). Every sample of every run is in `lab-progress.txt`; two, condensed:

Run `f0`, Create on A (16.9 s):

| t (s) | True left (s) | Status line | The line under it | Slower line |
|---:|---:|---|---|---|
| 0.0 | 16.9 | Checking and saving history… |  |  |
| 1.1 | 15.8 | Step 2 of 3: reading uploads to make a snapshot. | 212 of 2,208 uploads checked. At the current pace, about 20 seconds left. |  |
| 2.1 | 14.8 | Step 2 of 3: reading uploads to make a snapshot. | 684 of 2,208 uploads checked. At the current pace, about 20 seconds left. |  |
| 3.2 | 13.7 | Step 2 of 3: reading uploads to make a snapshot. | 812 of 2,208 uploads checked. At the current pace, about 20 seconds left. |  |
| 4.2 | 12.7 | Step 2 of 3: reading uploads to make a snapshot. | 916 of 2,208 uploads checked. At the current pace, about 20 seconds left. |  |
| 5.3 | 11.6 | Step 2 of 3: reading uploads to make a snapshot. | 1,044 of 2,208 uploads checked. At the current pace, about 10 seconds left. | yes |
| 6.4 | 10.5 | Step 2 of 3: reading uploads to make a snapshot. | 1,164 of 2,208 uploads checked. At the current pace, about 10 seconds left. | yes |
| 7.4 | 9.5 | Step 2 of 3: reading uploads to make a snapshot. | 1,284 of 2,208 uploads checked. At the current pace, about 10 seconds left. | yes |
| 8.5 | 8.4 | Step 2 of 3: reading uploads to make a snapshot. | 1,412 of 2,208 uploads checked. At the current pace, about 10 seconds left. | yes |
| 9.6 | 7.4 | Step 2 of 3: reading uploads to make a snapshot. | 1,540 of 2,208 uploads checked. At the current pace, about 10 seconds left. | yes |
| 10.6 | 6.3 | Step 2 of 3: reading uploads to make a snapshot. | 1,644 of 2,208 uploads checked. At the current pace, about 10 seconds left. | yes |
| 11.6 | 5.3 | Step 2 of 3: reading uploads to make a snapshot. | 1,772 of 2,208 uploads checked. At the current pace, about 10 seconds left. | yes |
| 12.7 | 4.2 | Step 2 of 3: reading uploads to make a snapshot. | 1,892 of 2,208 uploads checked. At the current pace, about 10 seconds left. | yes |
| 13.8 | 3.2 | Step 2 of 3: reading uploads to make a snapshot. | 2,012 of 2,208 uploads checked. At the current pace, about 10 seconds left. | yes |
| 14.8 | 2.1 | Step 2 of 3: reading uploads to make a snapshot. | 2,140 of 2,208 uploads checked. At the current pace, about 10 seconds left. | yes |
| 15.9 | 1.0 | Step 3 of 3: saving and sending the snapshot. | At the current pace, about 10 seconds left. | yes |

Run `f50`, Verify on B (21.7 s):

| t (s) | True left (s) | Status line | The line under it | Slower line |
|---:|---:|---|---|---|
| 0.0 | 21.7 | Checking and saving history… |  |  |
| 1.1 | 20.7 | Step 2 of 3: reading uploads to verify the snapshot. | 24 of 2,208 uploads checked. At the current pace, about 30 seconds left. |  |
| 2.1 | 19.6 | Step 2 of 3: reading uploads to verify the snapshot. | 160 of 2,208 uploads checked. At the current pace, about 30 seconds left. |  |
| 3.2 | 18.5 | Step 2 of 3: reading uploads to verify the snapshot. | 276 of 2,208 uploads checked. At the current pace, about 20 seconds left. |  |
| 4.3 | 17.5 | Step 2 of 3: reading uploads to verify the snapshot. | 396 of 2,208 uploads checked. At the current pace, about 20 seconds left. |  |
| 5.3 | 16.4 | Step 2 of 3: reading uploads to verify the snapshot. | 508 of 2,208 uploads checked. At the current pace, about 20 seconds left. |  |
| 6.4 | 15.4 | Step 2 of 3: reading uploads to verify the snapshot. | 628 of 2,208 uploads checked. At the current pace, about 20 seconds left. |  |
| 7.4 | 14.3 | Step 2 of 3: reading uploads to verify the snapshot. | 740 of 2,208 uploads checked. At the current pace, about 20 seconds left. |  |
| 8.5 | 13.3 | Step 2 of 3: reading uploads to verify the snapshot. | 884 of 2,208 uploads checked. At the current pace, about 20 seconds left. |  |
| 9.5 | 12.2 | Step 2 of 3: reading uploads to verify the snapshot. | 996 of 2,208 uploads checked. At the current pace, about 20 seconds left. |  |
| 10.6 | 11.2 | Step 2 of 3: reading uploads to verify the snapshot. | 1,116 of 2,208 uploads checked. At the current pace, about 10 seconds left. |  |
| 11.6 | 10.2 | Step 2 of 3: reading uploads to verify the snapshot. | 1,228 of 2,208 uploads checked. At the current pace, about 10 seconds left. |  |
| 12.6 | 9.1 | Step 2 of 3: reading uploads to verify the snapshot. | 1,348 of 2,208 uploads checked. At the current pace, about 10 seconds left. |  |
| 13.7 | 8.1 | Step 2 of 3: reading uploads to verify the snapshot. | 1,452 of 2,208 uploads checked. At the current pace, about 10 seconds left. |  |
| 14.7 | 7.0 | Step 2 of 3: reading uploads to verify the snapshot. | 1,572 of 2,208 uploads checked. At the current pace, about 10 seconds left. |  |
| 15.8 | 6.0 | Step 2 of 3: reading uploads to verify the snapshot. | 1,684 of 2,208 uploads checked. At the current pace, about 10 seconds left. |  |
| 16.8 | 4.9 | Step 2 of 3: reading uploads to verify the snapshot. | 1,836 of 2,208 uploads checked. At the current pace, about 10 seconds left. |  |
| 17.9 | 3.9 | Step 2 of 3: reading uploads to verify the snapshot. | 1,948 of 2,208 uploads checked. At the current pace, about 10 seconds left. |  |
| 18.9 | 2.8 | Step 2 of 3: reading uploads to verify the snapshot. | 2,068 of 2,208 uploads checked. At the current pace, about 10 seconds left. |  |
| 20.0 | 1.8 | Step 2 of 3: reading uploads to verify the snapshot. | 2,180 of 2,208 uploads checked. At the current pace, about 10 seconds left. |  |
| 21.0 | 0.7 | Step 3 of 3: saving and sending the verification. | At the current pace, about 10 seconds left. |  |

Over all five final runs:

- **Estimating:** never in a one-second sample of Create or Verify (three replies come within 0.4 s).
- **Below the truth:** at 0 ms, in each of the six Creates and Verifies, at 5.3 and 6.4 s into the command ("about 10 seconds" while 11.5 to 11.7 and 10.4 to 10.6 s were left; the lowest ratio of what the figure can stand for to the truth, 0.86); at 50 ms, once or twice a command, at 10.5 to 11.6 s ("about 10 seconds" while 10.2 to 11.2 s were left; lowest ratio 0.89). Each is the window's lag behind the refill's pace together with the closing work the estimate counts short (requirement 2). Never below by more than 1.7 s.
- **Above the truth** by the rounding (tens of seconds, rounded up) and by the floor at the start: up to "about 20 seconds" with 12.7 s left at 0 ms, "about 30 seconds" with 19.6 s left at 50 ms.
- **The steps:** Create showed step 2 then step 3 of 3, Verify step 2 then 3 of 3; step 1 (about 0.4 s) fell between samples. "Going slower…" showed at 0 ms from about five seconds into every Create and Verify (the command spends the burst, then waits for the refill: 10.0 to 10.5 s of waiting in each) and never at 50 ms, where nothing waited.
- **After each command** the status was the earlier sentence, or the new waiting notice after Create.

**A screenshot of the section mid-command:** `lab-section-mid-create-0ms.png` (run `f0`, Create on A at 5.3 s, 1,044 of 2,208 uploads checked, with the slowed line and the bar). The others were read and are not filed.

**Typing during Create and Verify,** and everything phase 578's summary counts:

| Run | Delay | Idle max / bound (ms) | Command | Time (ms) | Busy → peer / other → busy (ms) | Probes | Over the bound | 429s history / other | Paced: count, waited | Rules | Held |
|---|---|---|---|---|---|---|---|---|---|---|---|
| final f0 | 0 | 683 / 1366 | create A | 16918 | 609 / 581 | 5 / 5 | none | 0 / 0 | 283, 10.2 s | normal 283 | 0 |
| final f0 | 0 | 683 / 1366 | verify B | 16940 | 621 / 590 | 5 / 5 | none | 0 / 0 | 282, 10.1 s | normal 282 | 0 |
| final f0 | 0 | 683 / 1366 | prune A | 3470 | 1730 / 507 | 1 / 1 | A 1730 ms at +3196 | 0 / 0 | 5, 0.0 s | normal 5 | 0 |
| final f0b | 0 | 658 / 1316 | create A | 16862 | 543 / 557 | 5 / 5 | none | 0 / 0 | 283, 10.5 s | normal 283 | 0 |
| final f0b | 0 | 658 / 1316 | verify B | 16817 | 554 / 571 | 5 / 5 | none | 0 / 0 | 282, 10.3 s | normal 282 | 0 |
| final f0b | 0 | 658 / 1316 | prune A | 3162 | – / 527 | 0 / 1 | none | 0 / 0 | 5, 0.0 s | normal 5 | 0 |
| final f0c | 0 | 624 / 1248 | create A | 16825 | 572 / 607 | 5 / 5 | none | 0 / 0 | 283, 10.2 s | normal 283 | 0 |
| final f0c | 0 | 624 / 1248 | verify B | 16966 | 673 / 652 | 5 / 5 | none | 0 / 0 | 282, 10.0 s | normal 282 | 0 |
| final f0c | 0 | 624 / 1248 | prune A | 3403 | 1847 / 539 | 1 / 1 | A 1847 ms at +3161 | 0 / 0 | 5, 0.0 s | normal 5 | 0 |
| final f50 | 50 | 933 / 1866 | create A | 21473 | 728 / 736 | 7 / 6 | none | 0 / 0 | 283, 0.0 s | normal 283 | 0 |
| final f50 | 50 | 933 / 1866 | verify B | 21746 | 808 / 780 | 7 / 6 | none | 0 / 0 | 282, 0.0 s | normal 282 | 0 |
| final f50 | 50 | 933 / 1866 | prune A | 3424 | 1961 / 664 | 1 / 1 | A 1961 ms at +3156 | 0 / 0 | 5, 0.0 s | normal 5 | 0 |
| final f50b | 50 | 942 / 1884 | create A | 21450 | 802 / 778 | 7 / 6 | none | 0 / 0 | 283, 0.0 s | normal 283 | 0 |
| final f50b | 50 | 942 / 1884 | verify B | 21306 | 1016 / 767 | 7 / 6 | none | 0 / 0 | 282, 0.0 s | normal 282 | 0 |
| final f50b | 50 | 942 / 1884 | prune A | 3419 | 1813 / 1028 | 1 / 1 | none | 0 / 0 | 5, 0.0 s | normal 5 | 0 |
| round1 tip0 | 0 | 649 / 1298 | create A | 16961 | 537 / 512 | 5 / 5 | none | 0 / 0 | 283, 10.5 s | normal 283 | 0 |
| round1 tip0 | 0 | 649 / 1298 | verify B | 16846 | 547 / 551 | 5 / 5 | none | 0 / 0 | 282, 10.3 s | normal 282 | 0 |
| round1 tip0 | 0 | 649 / 1298 | prune A | 3027 | – / 584 | 0 / 1 | none | 0 / 0 | 5, 0.0 s | normal 5 | 0 |
| round1 tip0b | 0 | 643 / 1286 | create A | 16870 | 533 / 533 | 5 / 5 | none | 0 / 0 | 283, 10.4 s | normal 283 | 0 |
| round1 tip0b | 0 | 643 / 1286 | verify B | 16813 | 553 / 558 | 5 / 5 | none | 0 / 0 | 282, 10.3 s | normal 282 | 0 |
| round1 tip0b | 0 | 643 / 1286 | prune A | 2949 | – / 586 | 0 / 1 | none | 0 / 0 | 5, 0.0 s | normal 5 | 0 |
| round1 tip50 | 50 | 944 / 1888 | create A | 21878 | 733 / 733 | 7 / 6 | none | 0 / 0 | 283, 0.0 s | normal 283 | 0 |
| round1 tip50 | 50 | 944 / 1888 | verify B | 21799 | 768 / 773 | 7 / 6 | none | 0 / 0 | 282, 0.0 s | normal 282 | 0 |
| round1 tip50 | 50 | 944 / 1888 | prune A | 3189 | – / 613 | 0 / 1 | none | 0 / 0 | 5, 0.0 s | normal 5 | 0 |

**Typing, against phase 578 (thin).** In round 1 (the same Worker-side code; only the page's arithmetic differs from the final code) the busy device's cards arrived within 0.558 s at 0 ms and 0.773 s at 50 ms, within phase 578's 0.56 s and 0.77 s. In the five final runs they arrived within 0.543 to 0.673 s at 0 ms and 0.728 to 1.016 s at 50 ms, at a machine load of 4 to 6 against round 1's 2 to 3, every one under its run's bound (twice the largest idle probe; the idle maxima were 624 to 683 ms and 933 to 942 ms). A base-against-tip comparison in the same conditions was prepared and not run, at the coordinating session's instruction. **So it is not established that this step costs typing nothing;** what the runs show is that no card was over its run's bound, and that the spread between this step's own runs (0.53 to 0.67 s at 0 ms) is as wide as the difference from phase 578.

- **No 429 of any kind** on the busy device during any command, in any run; every history request granted by the normal rule; no hold-back. As phase 578.
- **Command times** unchanged: 16.8 to 17.0 s at 0 ms, 21.3 to 21.9 s at 50 ms (phase 578: 16.7 to 16.9 s and 21.8 s).
- **The card typed at the end of a Prune** (HIST-PRUNE-END-SEND) was over its run's bound three times (1.73 to 1.96 s); phase 578 saw 1.79 s and the base 2.82 s; no paced wait or 429 near it. Not this step's.

## Variants

| Variant | File | What | Fails |
|---|---|---|---|
| E1 | `src/crdt/historyCommandProgress.ts` | an average since the start: the window is never trimmed | U4 |
| E2 | `src/crdt/historyCommandProgress.ts` | a countdown from the first estimate: the first whole figure, less the time since | P2, P5, U4, U5, U6, U7 |
| E3 | `src/crdt/historyCommandProgress.ts` | a plain countdown between replies: no late reply slows the pace, nothing rises | P5, U4, U7 |
| E4 | `src/crdt/historyCommandProgress.ts` | no half-the-elapsed floor for the request in progress | U4, U7 |
| E5 | `src/crdt/historyCommandProgress.ts` | one reply is enough to show a figure | U4, U6 |
| E6 | `src/crdt/historyCommandProgress.ts` | the window by count only (the last three replies), no five seconds | U5 |
| F1 | `src/crdt/historyCommandProgress.ts` | no floor at the allowance's refill: a burst at the start is promised for the rest | P2, U4 |
| E7 | `src/crdt/historyCommandProgress.ts` | a later replay is not sized by the first: the whole is never known before it | P2, P4, P5, U4, U5 |
| E8 | `src/crdt/historyCommandProgress.ts` | never says it is going slower | P3, P5, U4 |
| E9 | `src/crdt/historyCommandProgress.ts` | a request waiting now does not count toward going slower | P3 |
| E11 | `src/crdt/historyCommandProgress.ts` | "more than an hour" only from two hours | P2 |
| T1 | `src/crdt/historyCommandProgress.ts` | leaving the plan is not kept: numbering resumes on a planned step | U3 |
| T2 | `src/crdt/historyCommandProgress.ts` | the first report of a replay counts as a page | R1, U2, U4, U5 |
| T3 | `src/crdt/historyCommandProgress.ts` | an admit sent before any replay does not start the recording step | U3 |
| S1 | `src/crdt/historyCommandProgress.ts` | no bound on the rate: every event is published | B1, U9 |
| S2 | `src/crdt/historyCommandProgress.ts` | published inside the command when due | U9 |
| S3 | `src/crdt/historyCommandProgress.ts` | a command's facts are not cleared when it ends | B1, U9 |
| S4 | `src/crdt/historyCommandProgress.ts` | a listener's error is not caught | U9 |
| K1 | `src/crdt/historyCommandProgress.ts` | a step number is not checked against the plan | U8 |
| K2 | `src/crdt/historyCommandProgress.ts` | unknown keys and accessors are accepted | U8 |
| C1 | `src/crdt/historyCommand.ts` | progress awaited: the exchange waits for the observer | R2 |
| C2 | `src/crdt/historyCommand.ts` | the observer's throw is not caught | R2 |
| C3 | `src/crdt/historyCommand.ts` | a rejected promise from the observer is left unhandled | R2 |
| C4 | `src/crdt/historyCommand.ts` | replay reads are not told as replies | R1 |
| C5 | `src/crdt/historyCommand.ts` | the replay's own progress is not passed on | R1 |
| C6 | `src/crdt/historyCommand.ts` | the end of making a snapshot is not told | R1 |
| C7 | `src/crdt/historyCommand.ts` | the device count is not the membership's | R1 |
| C8 | `src/crdt/historyCommand.ts` | with an observer the replay is not paced | R1 |
| C9 | `src/crdt/historyCommand.ts` | the end is told only when the command succeeds | R2 |
| C10 | `src/crdt/historyCommand.ts` | the observer's wrapper sends each exchange twice | R1, R2 |
| W1 | `src/crdt/accountReceive.ts` | the history entry gives the command no observer | R3 |
| W2 | `src/crdt/accountReceive.ts` | the progress view is not on the devices | R3 |
| B1 | `src/crdt/accountSessionBridge.ts` | the snapshot does not carry the facts | B1 |
| B2 | `src/crdt/accountSessionBridge.ts` | malformed facts refuse the whole status | B1 |
| B3 | `src/crdt/accountSessionBridge.ts` | the bridge does not watch the progress view | B1, R3 |
| B4 | `src/crdt/accountSessionBridge.ts` | the page keeps facts after the session closes | B1 |
| P1 | `src/ui/AccountHistory.tsx` | the progress is ignored: the earlier sentence throughout | P5, P7 |
| P2 | `src/ui/AccountHistory.tsx` | any command's facts are shown | P5 |
| P4 | `src/ui/AccountHistory.tsx` | the earlier waiting notice | H544, P8 |
| P5 | `src/ui/AccountHistory.tsx` | the bound sentence ignores a waiting snapshot | P8 |
| P6 | `src/ui/AccountHistory.tsx` | the waiting bound sentence for every status | P7 |
| P7 | `src/ui/AccountHistory.tsx` | no display clock | P5 |
| P8 | `src/ui/AccountHistory.tsx` | "Step 1 of 1" for a one-step plan | P1, P7 |
| P9 | `src/ui/AccountHistory.tsx` | two figures even when they read alike | P2 |
| P10 | `src/ui/AccountHistory.tsx` | always says it is going slower | P3, P5 |
| P11 | `src/ui/AccountHistory.tsx` | the saved-waiting sentence for every saved snapshot that can be resumed | P8 |
| L1 | `src/ui/LocalHistoryMaintenance.tsx` | the shared estimating sentence changed | P2, P5, localHistoryMaintenance.test.tsx > running before anything is measured: says it is estimating and shows no number |
| T4 | `src/crdt/historyCommandProgress.ts` | Create on an account with several devices is given a sole device's five steps | P1, U1, U3, U8 |
| P12 | `src/ui/AccountHistory.tsx` | with no facts of its own the section says nothing while a command runs | P5, P6 |

48 variants and NONE, each run against the four quick files and the three real-runner cases: **all caught.** M1 (the menu does not pass the progress view) no unit test can reach; it was built into the bundle and failed the new packaged case. No variant touches phase 578's or 575's files.

## Runs

All on this Mac on 2026-11-29, one heavy run at a time; `ps` was checked before each and no other agent's Playwright, Chromium, vitest or `node --test` run was seen. `runs-summary.txt` and `lab-index.txt` have every start and end.

| What | Result | Time |
|---|---|---|
| typecheck (`tsc -b --noEmit`), `oxfmt` and `oxlint --react-plugin` on the changed files | exit 0 | after the last change |
| variants, first run (46 and NONE) | all but E6 caught (`variants-first.json`) | 09:41 to 09:52 |
| the 54 unit files (`unit-files.txt`: the 40 that reach this step's changed modules at run time, and phase 578's 23) | 54 files, 563 passed | 09:53 to 09:55 |
| `pnpm build`; the five packaged files (default flags) | 13 passed, 6.5 min (`packaged-tip-first.log.gz`) | 09:55 to 10:02 |
| M1 built into the bundle; the new packaged case alone | failed, as it should (`packaged-m1.log`); `dist` rebuilt at the tip after | 10:02 to 10:03 |
| lab round 1 (`tip0`, `tip50`, `tip0b`), before the floor | in Measurements; round 1 files | 10:03 to 10:13 |
| variants, final run (48 and NONE, on the final code) | all caught (`variants.json`) | 10:13 to 10:24 |
| the 54 unit files at the final code | 54 files, 563 passed (`unit-related.log.gz`) | 10:24 to 10:26 |
| `pnpm build`; the five packaged files at the final code | 13 passed, 6.6 min (`packaged-tip.log.gz`) | 10:26 to 10:33 |
| T4 and P12 | both caught (`variants-T4-P12.json`) | 10:33 |
| lab at the final code (`f0`, `f50`, `f0b`, then `f0c`, `f50b`) | in Measurements | 10:33 to 10:51 |
| **the 163 node files of phase 578's list** | **started by mistake at the final code, stopped after five minutes at the coordinating session's instruction; no result from it is counted** | 10:51 to 10:56 |

**Node files: none ran to completion.** The brief asked for the unit and node files that reach the changed modules, not the suite. By the import graph no node test file reaches this step's changed modules (`reach.py.txt`; node tests bundle `accountReceive.ts` and `historyCommand.ts` from entries the graph does not follow, which is why phase 578's list was made another way). Not run: the full unit suite (the operator's decision), any node file, the release bookkeeping scripts (left to the coordinating session).

## Bookkeeping

Not run, at the coordinating session's instruction: it runs them at review. What they will find, from reading:

- **Runtime census:** the hashes of the seven changed product sources, and `src/crdt/historyCommandProgress.ts` as a new source (no domain label, no cryptographic call).
- **Construction registry** (`docs/account-crypto/constructions.json`): the label `done/account-ledger-reference-mismatch` in `src/crdt/accountReceive.ts` moved from line 976 to 977 (the new import). Nothing else registered moved.
- **Planning inventory and manifest:** two new test files (`test/historyCommandProgress.test.ts`, 9 cases; `test/accountHistoryProgress.test.tsx`, 8), and new declarations and hashes for `accountHistory.test.tsx`, `accountSessionBridge.test.ts`, `historyCommandSteps.test.ts` and `packaged-account/history.spec.ts`. Neither new file is in the reviewed general-test selection; `accountHistory.test.tsx`, which is, kept its case count, so its 3,137-case denominator does not move.
- `docs/decisions.md`: a 2026-11-29 entry for this phase. `docs/product-backlog.md`: AUTO-HIST-STAGES (S5 built), HIST-SECOND-DEVICE-NOTICE (built, what remains), AUTO-HIST-GAPS (the progress reaches the page; the scheduler's still no view) and LONG-OPERATION-PROGRESS (started). `docs/progress.md`, "At review" and `coordinatorReview` are left to the coordinating session.

## Decided without asking

- **The steps of each command** (the table above), and how a step is known: from the action of each exchange and the two callbacks `historyCommand.ts` gives `runHistoryMaintenance`, so that `historyMaintenance.ts` (phase 578's, under security review) is not touched. A step outside the plan stops the numbering for the rest of the command rather than guessing a number.
- **Check history gets its own one-step text** ("Checking history on the service."), though the brief named five commands: it is the same section and the same busy state, and at one request in ten seconds it takes twenty seconds.
- **Requests are the unit of work,** with one more per step for its work that sends nothing. Pages per request are measured, not assumed (a byte-limited page carries fewer than eight).
- **The window: five seconds and at least three replies;** the reasons are under requirement 2.
- **The floor at the allowance's refill** (62.5 ms a request), added after the first lab round. It takes `SESSION_ALLOWANCE` from phase 578's `requestPacing.ts` by import; that file is not changed.
- **While no reply comes,** the request in progress counts as answered now once it is late, and as at least half the time it has taken.
- **"At the current pace," before every figure;** "more than an hour" from one hour, rather than phase 565's "about N minutes" up to 119 and "about N hours" from two hours. `aboutTime` itself is unchanged and shared.
- **The slowed line and its threshold** (half the window's time waiting), and no sentence naming sync as the cause.
- **Only the step is announced.** The status paragraph (`role="status"`) holds the step, which changes up to five times a command; the count and the time go in a plain paragraph, since they change several times a second and a screen reader would read each change.
- **A bar labelled "Uploads checked"** during a replay; none in the other steps.
- **The page shows only its own command's facts:** a command of the kind it asked for that began at or after the moment it asked, by the shared wall clock, with no tolerance; if the two clocks ever disagreed it would fall back to the earlier sentence rather than show another command's progress.
- **The observer travels on the command's steps,** not as a new parameter of `runHistoryCommand` or `runNativeHistoryMaintenance`: phase 575's and 578's source-text cases pin the owner entry's text and `runNativeHistoryMaintenance`'s signature, and a local-baseline browser helper (`test/local-baseline/history-handoff.ts`) anchors on `runHistory`'s lines; the steps object already carries the command's other optional port (`custody`). The entry reassigns its `steps` parameter with the observer added.
- **The facts do not say who started a command** (requirement 8 explains why).
- **At most four publications a second, from the store's own timer,** never inside the command.
- **The waiting notice keeps its two sentences word for word** (nine places in five packaged and local-baseline browser specs read them with `toContainText`) and adds two. **The saved-waiting sentence covers a sole device and several,** since the page cannot tell them apart there.
- **The positions sentence beside a waiting snapshot** (requirement 6), and the opening note reworded.
- **Phase 565's helpers are shared, not copied:** `capital`, `useDisplayClock` and the estimating sentence (now the constant `ESTIMATING_TIME_LEFT`) are exported from `LocalHistoryMaintenance.tsx`; its own text is unchanged.
- **The page's new cases are in a new file** (`test/accountHistoryProgress.test.tsx`): `test/accountHistory.test.tsx` is in the reviewed general-test selection, and a new case there would move the 3,137-case denominator. Its two expectations that had to change were changed in place. **The browser check is a case in `history.spec.ts`,** not a sixth packaged file.

## Found and left

- **"A snapshot is ready for this device to verify." still sits beside "make one soon"** near the replay bound, on the device that should verify: there the advice should be to verify, not to make one. Not the waiting notice, and left; listed under HIST-SECOND-DEVICE-NOTICE.
- **At 0 ms the slowed line shows for most of a Create or Verify with no sync running** (from about five seconds in): the command spends the allowance's burst itself and then waits for the refill. The sentence is true then, but a person may not expect it with nothing else going on. If the operator prefers, the threshold or the wording can change; nothing else depends on it.
- **A step shorter than a quarter second may never be shown,** since the facts are published at most four times a second. In the lab, step 1 (checking history on the service) never appeared in a one-second sample of Create or Verify: it took about 0.4 s.
- **The work that sends nothing after a replay** (building or signing the snapshot, the saves, the last exchange) took 1.5 to 1.7 s from the last replay read to the end of each Create and Verify in the lab; the estimate counts about 0.2 to 0.3 s of it. Near the end a figure can be about 1.5 s low. Measuring it would need a first replay to have finished, which only a sole device's Create has before its second.
- **Every session snapshot re-renders every view that reads the session** (sync status, local history, this section), since each snapshot is a fresh copy. That is how the bridge has always worked; a running command adds up to four snapshots a second. The lab's typing probes are below.
- **A screen reader announces each step,** up to five times a command; phase 565's panel announces each percentage point.
- **During a command the section still shows Create (disabled) and the other buttons,** as before.
- **A Discard's first save** (of its cancellation) shows under "checking history on the service" until the discard exchange starts, which follows at once.
- **A replay's carried-source exchanges** (a recovered or replacement baseline; the lab's joined device has one) count as replies but are not on the plan; once the replay reports its total they do not change the figure.
- **The facts do not say who started a command** (requirement 8).

## Not established

- **A phone.** Every timing is from this desktop.
- **Either floor in the lab.** Neither the one-a-second nor the one-in-ten-seconds floor fires there (phase 578's lab, and these runs: every grant by the normal rule). The figure under them is shown on the fake clock only (U4).
- **A sole device's Create in the lab** (the lab account has two devices): its second replay's sizing is shown through the real runner (R1) and on the fake clock (U2, U4), not in a browser.
- **How a person reads "At the current pace",** "more than an hour", the slowed line or the waiting notice: nothing here asked anyone.
- **The automatic scheduler** (its flag is off): its commands report the same facts through the same entry, and nothing shows them; not run.
- **Pages of fewer than eight uploads** (byte-limited) in a real replay: pages per request are measured, but no run had them.
- **That typing is no slower for this step** (Measurements: the base-against-tip runs were not made).
- **Any node file** at the final code (Runs).

## What went wrong, and what was done about it

- **The first lab round showed the figure promising the allowance's burst.** At 0 ms, in all three Creates and Verifies, the section said "about 10 seconds" for the first six seconds of the replay while 15.9 to 10.4 s were left (lowest ratio 0.63): the replay starts at the burst's speed (the allowance is full after the idle minute), and the window took five seconds to fill with the refill's pace. No unit test had a burst. The floor at the allowance's refill was added, with variant F1, the burst assertions in U4 and the pattern's realistic "fast again" (a burst, then 80 ms); the lab was run again at the final tip, where the same moments are 5.3 and 6.4 s (lowest ratio 0.86). Round 1's files are kept (`lab-round1-*`).
- **E6 (a window of the last three replies only) passed every test** of the first variant run: no case had a steady pace with bursts. U5 was added.
- **U1 and P6 had no variant that failed them** in the second run; T4 and P12 were added and fail them.
- **The pattern test's first "fast again" stretch** went at 30 ms a request for 299 requests, faster than the allowance lets a paced command go; it is now a burst of 60, then 80 ms a request with nothing waiting, as at a 50 ms round trip.
- **Test expectations that were wrong, not the product:** "about 1 minute" for 30 s (phase 565's rounding says "about 30 seconds"), "more than an hour" for a 52-minute figure, a window count of 3 where four replies had come, and test facts with a negative window start. Each was found by the first run of its file and corrected before the variants ran.
- **`progress.py` read the whole figure from the wrong group** and stopped at the first two-figure line; corrected before any summary was filed.
- **The reach script first counted type-only imports** (and `deviceRoster.ts`'s `import('…')` types), which put 304 unit files in reach; with those left out, 40 do (54 with phase 578's 23).
- **The 163 node files of phase 578's list were started at the final code by mistake** (the brief asked only for the files that reach the changed modules) and were stopped after five minutes at the coordinating session's instruction. No result from them is counted.

## At review

By the coordinating session, 2026-11-29. This is not a security review. The step adds an observer to the history command that phases 575 and 578 changed, and their security reviews are pending: that reviewer should know it is there (`HistoryCommandSteps.observe` and the wrappers in `src/crdt/historyCommand.ts`).

**Read.** The product diff against the base tree, while the builder was still running its last checks. The hashes at the hand-back are the ones read (`review-sha.txt`). Checked by reading:

- With no observer nothing more is called; each wrapper is chosen only when one is given.
- The paced wrapper gives phase 578's `pacedHistoryRequests` one attempt per request, so a request that is refused or held back keeps the time it first began waiting.
- A reply is told only after the transport or the replay read has returned one.
- The replay's progress hook was already called inside a `try`, after the same liveness check (`reportEnrollmentProgress`); passing a listener adds only that call.
- The waiting notice's two claims hold: devices read only the catalog's latest snapshot (the one `payload: 'latest'` read in `accountReceive.ts`), and prune needs the latest and the previous snapshot with their admissions (`historyMaintenance.ts`, the prune branch).
- Every string the diff adds or changes under `src/ui/` is in the list under "What the section says".

**Own wrong variants.** 22 (P1 to P22), written from the code before reading the builder's variant list. Each ran against only the unit files that cover its file (`review-controls.py.txt`, `review-controls-first.json`). The delivered tests caught 20. Two passed every test:

| | Variant | What was missing |
|---|---|---|
| P1 | A command with an observer is not paced at all: the wrapper tells "waiting" and "sending" and calls the attempt without `pacedHistoryRequests` | R1 counts the events and compares what was sent, but never looks at the admissions. The builder's C8 (the replay not paced) is caught only because its events go missing |
| P3 | An exchange that is refused is told as a reply | No case had a refusal with an observer |

P1 is the one that matters. The owner gives every history command an observer, so a later change of that shape would switch phase 578's pacing off for every command with every test passing.

**Cases added,** two, in `test/historyCommandSteps.test.ts`, titled "phase 579, at review":

- a command with an observer waits on the allowance exactly as one without: one admission for every request, granted before the request is signed and held until it is answered (fails under P1);
- a request refused for capacity is not told as a reply: with nine refusals the observer hears one reply for each request the service answered, and a wait and a start for every attempt (fails under P3, and under P1).

Both variants fail them (`review-controls-second.json`). No product code was changed at review.

**Run again.** The five unit files that cover the changed code: 101 passed as handed back, 103 with the added cases. `pnpm build` and the packaged `history.spec.ts`, the one packaged file this phase changes, under the shared browser lock: 4 passed in 1.5 min, the new case among them (`review-packaged.log.gz`). The lab table was recomputed from the five raw final runs with a script of the coordinating session's own (`review-lab-recompute.py.txt`, output `review-lab-recompute.txt`): every command time, probe, bound, 429 count, paced wait, granting rule and hold-back count matches. So do the section's samples: "Estimating" never, steps 2 and 3 of 3, and a figure below the true time left only at the moments the record names, never by more than 1.7 s (lowest shown-to-left ratio 0.85 by this script's rounding, 0.86 in the record).

**Bookkeeping at review.** The runtime census was recorded again: 532 sources, the new one `src/crdt/historyCommandProgress.ts` (no domain label, no cryptographic call), and the label in `accountReceive.ts` now at line 977, as the builder had read. The construction registry (`docs/account-crypto/constructions.json`) names that line and is kept by hand; the first run of the checks failed on it (the authority map, and with it the adapters and the traceability receipts), the line was corrected from 976 to 977, and the checks were run again. The inventory has 785 test files, 779 required; the plan 1,149 obligations, 572 unresolved (two more of each than before, for the two new test files). The nine checks passed on the tree as saved.

**Not run again:** the other four packaged files (the builder's run of all five at these hashes stands: 13 passed), the 54 unit files (563 passed, the builder's), the lab, the builder's 48 variants. No node file ran for this phase. The full unit suite runs once before merge, by the operator's decision.

**How the build went.** After its final browser run the builder ran five more lab runs and then started the whole 163-file node suite, which the brief had not asked for. The operator asked that hour why these threads take hours: "are they all running the full regression suite? i thought we said not to". The coordinating session told the builder to stop; the node run was killed after five minutes and no result from it is counted. Briefs from phase 580 on name the files to run.

**For the operator.**

1. Every new or changed sentence awaits approval, and the steps of each command are a proposal ("What the section says", "The steps of each command").
2. The last ten seconds always read "about 10 seconds". Phase 565's rounding never goes below ten, so the lab's samples say "about 10 seconds left" with 1.0 s left. It errs on the long side.
3. With no added delay, "Going slower to stay within the service’s limits and leave room for syncing." shows from about five seconds into every Create and Verify at this size with no sync running: the command has spent the allowance's burst and waits for the refill. It is true when it shows, and may surprise.
4. Around the change from the burst to the refill the figure was below the true time left by up to 1.7 s, for two samples a command.
5. It is not established that the progress costs typing nothing. Every probe was under its run's bound, and the spread between this step's own runs is as wide as its difference from phase 578.

## Files

| File | What |
|---|---|
| `README.md`, `evidence.json`, `make_evidence.py.txt` | this record and the script that builds `evidence.json` |
| `variants.py.txt`, `variants.json`, `variants.log`, `variants-T4-P12.json`, `variant-table.py.txt` | the variant driver, the final run, the two added variants, the table script |
| `variants-first.json`, `variants-first.log`, `variants-E6.json` | the first run, and E6 again after U5 |
| `unit-files.txt`, `unit-related.log.gz`, `reach.py.txt`, `unit-numbers.txt` | the 54 unit files, their run at the final code, how they were chosen, the pattern case's printed table |
| `packaged-tip.log.gz`, `packaged-tip-first.log.gz`, `packaged-m1.log` | the five packaged files at the final code and before the floor; M1 |
| `lab-harness.ts.txt`, `lab-playwright.config.ts.txt`, `lab-vite.config.ts.txt`, `lab-instrument.ts.txt`, `lab-round.sh.txt`, `lab-run.sh.txt` | the lab as run (phase 578's, with the progress sampling) |
| `lab-progress.py.txt`, `lab-summarize.py.txt`, `lab-table.py.txt` | the summaries' scripts |
| `lab-f0.json.gz`, `lab-f0b.json.gz`, `lab-f0c.json.gz`, `lab-f50.json.gz`, `lab-f50b.json.gz`; `lab-progress.txt`, `lab-summary.txt` | the final lab runs and their summaries |
| `lab-round1-tip0.json.gz`, `lab-round1-tip0b.json.gz`, `lab-round1-tip50.json.gz`; `lab-progress-round1.txt`, `lab-summary-round1.txt` | round 1, before the floor |
| `lab-section-mid-create-0ms.png` | the section mid-Create |
| `lab-index.txt`, `runs-summary.txt` | every run's start and end |
| `review-sha.txt`, `review-controls.py.txt`, `review-controls-first.json`, `review-controls-first.log`, `review-controls-second.json`, `review-controls-second.log`, `review-lab-recompute.py.txt`, `review-lab-recompute.txt`, `review-packaged.log.gz` | at review (the coordinating session's): the hashes at the hand-back; its 22 wrong variants against the delivered tests, and the two not caught again after cases were added; the lab table recomputed from the raw runs; the build and the packaged history file run again |
