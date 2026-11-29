# done — Active slice

**This file is disposable, and that is its function.** It holds the slice of work that is active right now
and nothing else. Nothing of record value lives here: decisions go to [decisions.md](./decisions.md), and
closed work goes to [completed.md](./completed.md).

## How this file works

**Everything below the rule is replaced wholesale when the active slice changes.** Not amended, not struck
through, not archived in place — deleted and rewritten. A working document that accretes is a working
document nobody reads, and the two files that _are_ records already exist.

**One thing must happen first.** When a slice closes, write its outcome into
[completed.md](./completed.md) _before_ rewriting this file. That ordering is the only thing protecting
the record, because after the rewrite the evidence is gone.

**It grows a tree when the slice deepens.** If work goes deeper without the slice changing — an item turns
out to have four parts, one of which has three — nest it. Nesting is free and says something true about
the shape of the work. What is _not_ allowed is a second top-level slice **inside one document**: two active
slices in one document means it has stopped answering the question it exists to answer, and one of them is
really next-up.

**The file is a stream of documents, one per seat, separated by `---` as YAML separates its own.** The
original rule assumed one slice because it assumed one worker, and that assumption broke the first time two
gates ran in parallel seats — `L-1` in its worktree and `L-2` in another, neither waiting on the other,
neither with anywhere honest to say so. A seat owns its own document and edits nothing below or above the
separator, which is what keeps the wholesale-replacement rule intact per document and keeps two live sessions
out of each other's paragraphs. Each document opens with its keys, because once there is more than one the
first question is always *whose is this, and where is it running* — gate, seat, branch, status, and what
blocks it.

**One document per seat is a ceiling, not a target.** A second document is a claim that two gates genuinely
do not block each other, checkable at `action-tree.md`'s prerequisites — not a place to park work that is
really next-up. When a seat's slice closes, its outcome goes to [completed.md](./completed.md) and **its
document is deleted**, separator and all.

**A document whose seat is gone is closed at the operator's direction, from any seat.** The separator
rule assumed every seat lives long enough to close its own document. `L-2`'s did not: its work carried
on under other seats and merged, and its document stood untouched from 2026-08-29 to 2026-10-10,
naming as next a service that had already been deployed. Leaving it alone was the rule working as
written and the file failing at the one question it exists to answer. So when a seat no longer exists,
the operator may direct any seat to write that document's outcome into
[completed.md](./completed.md) and delete it. The bar is both halves — the seat is gone, and the
operator said so. A live seat's document is still nobody else's to edit.

**Status vocabulary**, deliberately small: **not started** · **in flight** · **done** · **blocked** (which
must name what it is blocked on).

**Being wrong here is cheap.** This file is allowed to lag by a day. It is not allowed to describe a slice
that is no longer active.

---

## Active slice: editing latency (`F-17`)

```yaml
gate: L-1 # F-17; the open debt names "L-1 Local editor responsiveness work" as owner
seat: /Users/thomasingalls/Code/done
branch: claude/f17-editing-latency
status: in flight # deployed behaviour measured; order of repair not yet chosen
scope: meet the typing and navigation budgets on the Local and Account paths with every admission guarantee intact
blocks_on: the operator's choice of repair order
release_validation: paused until explicit operator resumption
updated: 2026-10-10
```

**Why this is the slice.** On 2026-10-10 the operator called editing latency catastrophic for the
product and the work to do now, and put architecture changes in scope up to a wholesale
rearchitecture, provided the product guarantees survive. The public installation at
`https://done.oxidationlabs.com` serves `5501f7b9`; its rollout is closed in
[completed.md](./completed.md).

**What is measured.** The last application gate (2026-09-15, Local factory, `local-snapshots`) fails
two budgets on CPU-4x Android emulation: card typing **38.7 ms** p95 against <16 ms, and settled
`goTo` navigation **113.6 ms** against <100 ms. Desktop card typing is 9.0 ms. The debt and its
closure criterion are [f17-rc-latency-debt.json](./review/implementation/f17-rc-latency-debt.json);
the experiment history is in [performance.md](./performance.md).

**What the operator observes is worse than that, on desktop, and it is now measured.** Reported
2026-10-10 from the public installation: input latency obvious at an ordinary typing speed, the saving
indicator flickering, more pronounced with sync. A diagnostic the same day reproduces it against a
local service ([packet](./performance-experiments/2026-10-10-account-desktop-typing/README.md)). Local
typing is fine at 4.0/6.4 ms p50/p95. On the Account path key-to-paint is 16.9/82 ms on a fresh
account and 711/1,400 ms after 2,020 edits, because each edit triggers a re-validation of every stored
account record on the main thread, and keystrokes queue behind it. The cost is about 0.35 ms per key
for every prior edit, the stored rows never shrink, and stopping the service does not remove it.

**The Account path also runs the slower preparation.** Every Account constructor
(`accountWorkspace.ts`, `accountCapture.ts`, `accountSpool.ts`, `accountReceive.ts`) calls
`createAdmittedWorkspace` without a preparation mode and so gets `reference`: whole-document forks, an
undo-stack copy and complete canonical comparisons per command. Only the Local factory selects
`local-snapshots`. On the measured small workspace that synchronous work is about 3 ms p50, but its
p95 grows with undo depth to 56 ms after about 2,200 edits. No application latency gate has been run
on the Account path, and none has measured it on the September gate's seeded corpus.

**Where a keystroke goes today.** The editor intercepts input and submits a command
(`src/editor/admittedEditor.ts`). Preparation forks or replays a second workspace-history document
and runs the command there (`src/crdt/admittedWorkspace.ts`). The update is sealed and journalled
synchronously, canonical state is promoted, and the two documents are compared in full. Publication
then rebuilds a whole-workspace snapshot for React (`src/ui/workspaceUi.tsx`) and dispatches the
accepted text back into CodeMirror. The synchronous encrypted write, the one step the contract
requires inside the handler, measured 35–240 µs on a Pixel 9a (TRD §12). On the Account path the
keystroke then causes the asynchronous work the measurement found: journal flushes, envelope
preparation, delivery and the read-back of the device's own position, each re-validating the stored
ledger. [client-trace.md](./performance-experiments/2026-10-10-account-desktop-typing/client-trace.md)
has every step.

**What any design must keep** (TRD §6's journal and admission rules, SC-01/02):

- A locally originated update is sealed and journalled synchronously, before its handler returns.
- Nothing becomes authoritative without a durable carrier. A handler that meets a refusal returns
  with the document equal to recoverable state, and the input is held as pending.
- Later input cannot bypass an uncommitted predecessor.
- Pending content is absent from ordinary editor text, export, accepted undo and transport.
- Received updates are persisted before canonical promotion and never enter human undo.
- What the user is shown equals accepted canonical state.
- No update exceeds `MAX_UPDATE`; large commands slice.
- Undo is actor-scoped across text and structure, and Account source capture keeps each
  transaction's actor and bytes.

**What the three read-only studies found.** They ran beside the measurement, are retained in the same
[packet](./performance-experiments/2026-10-10-account-desktop-typing/README.md), and agree with it on
where the cost is.

- *Client trace* ([client-trace.md](./performance-experiments/2026-10-10-account-desktop-typing/client-trace.md)).
  Every storage task reloads and re-validates the whole local ledger, by its count about 30 times per
  delivered position, and nothing trims capsule, spool, delivery or inbound rows. Flushes, send-path
  flushes, received pages and compaction all occupy the head of the queue that admits keystrokes. The
  device reads its own positions back one at a time and replays them through the editor path.
- *Protocol audit* ([protocol-audit.md](./performance-experiments/2026-10-10-account-desktop-typing/protocol-audit.md)).
  The wire protocol is not the problem; the implementation departs from the TRD in four places. §7.1
  says nothing on the write path may await sync state, yet sync runs in the admission queue. The TRD
  asks for flush-interval batching, heads amortised over a run, one `(seq, link)` per credential and
  no verification on local replay; the code sends a position every 50 ms pass, keeps a head per
  position in an append-only log, and re-verifies its own envelopes. The service reads a publisher's
  whole decision ledger on every request and has one rate limit shared by all clients.
- *CRDT study* ([crdt-study.md](./performance-experiments/2026-10-10-account-desktop-typing/crdt-study.md)).
  What Yjs lacks here is a transaction model, not a merge algorithm or a format. Computing a text
  edit's update bytes before applying them removes the fork and comparison with no format change, and
  is the first piece of any engine the project might later own. A new format would have to admit
  signed Yjs-format envelopes from devices offline across the cutover.

**Next: choose the order of repair with the operator.** The measurements rank the causes: ledger
re-validation per transaction, keystrokes queued behind asynchronous work, undo-stack copying under
`reference` preparation, then constant factors (hex, a `Y.Doc` per record, byte compares). None of the
first three needs a wire-format change. Record the chosen order in [sessions.md](./sessions.md). The
editing-core changes and the recorder's floor remain open behind them: the bare-CodeMirror control has
itself recorded 15–19 ms p95 on later blocks under the current recorder.

**Next-up, not this slice.** Acceptable post-setup usability: an opt-in way to use the app without
entering credentials repeatedly. The operator named it on 2026-10-10 as the phase after performance.

**Not in this slice.** The open operations and product items listed at the previous slice's close in
[completed.md](./completed.md). Release validation, which stays paused on purpose.


---

## Active slice: post-release repair

```yaml
gate: post-release repair after the 2026-11-27 release
seat: /Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1
branch: claude/history-size-and-sending
status: in flight # phases 563 to 565 merged as PR 66; their rollout and the affected account's reading not yet reported here; phases 566 to 573 on this branch, local only; phase 573 repairs receiving after direct recovery; phase 574 is the page-and-Worker survey, with no code change; phase 575 (`8a1bbe03b`) runs a history command beside sync, reviewed by the coordinating session, its security review pending; phase 576 files Codex's review of phases 572 and 573 and acts on its findings, with no product change; on 2026-11-29 the operator lifted the hold on deploying the service changes of phases 570 and 572 ("hold can be lifted"); deploying them is the operator's act and has not been reported; phase 577 (`30c2b4ad7`) records that four old node failures fail the same way with the release's product code; phase 578 paces a history command's requests so that sync keeps its share of the service's request allowance, reviewed by Codex at the operator's request and by the coordinating session in two rounds, signed in by the operator as `06e26af1d`, its security review pending; phase 579 has a running history command say which step it is on and about how long it has left, reviewed by the coordinating session, every new sentence awaiting the operator, waiting as a patch for the operator's signature; phase 582 lets local reduction run on a recovered device once its recovery is installed, built in a working copy of its own beside phases 580 and 581 at the operator's request of 2026-11-29, reviewed by the coordinating session, its security review owed and the operator's ruling not yet given, waiting as a patch; phase 581 lowers the text one paste or compose may carry to 262,144 characters with its own sentence, built the same way, reviewed by the coordinating session, the sentence, the unit and the number awaiting the operator, waiting as a patch; phase 580 has the automatic history scheduler start after a bounded wait when someone keeps typing (flag still off), built the same way, reviewed by the coordinating session, its one-minute bound awaiting the operator, waiting as a patch; the lab gate (S7) is next
scope: the work the operator scheduled for after the release, and what the affected account's first reading requires
blocks_on: the rollout of PR 66 and the affected account's reading; the operator decisions under Next
release_validation: paused; planning inventory 1151 / 574 unresolved
updated: 2026-11-29
```

**Active outcome.** Phases 535 to 562 merged on 2026-11-27 as `5d0705fc2` and, by the operator's report, were released that day; that slice's outcome, the affected account's first reading and the rollback notes for phases 538 to 562 are in [completed.md](./completed.md). This branch is cut from that merge. Phase 563 ends a sync setup on a final notice when another tab removes its data (SETUP-CLOSING-STUCK, resolved). It adds one product sentence, which awaits the operator's review, and files CEREMONY-STALE-AFTER-REMOVAL for enrollment and recovery.

**The affected account.** Sync is restored; reduction has completed on neither device, by the operator's observation over a day. A lab diagnosis (filed in phase 564's record) found three causes. Online, an attempt was protected from routine polls for a fixed 60 s, and the phone needs longer than that to read its 32,644 records, so it never saved. Offline, the same window held every slice to 2 s of new work, so the cycle the operator watched was progress at a rate of over a hundred full re-reads. And the desktop's 35,379 records are past the 32,768-row index bound (SEND-ROW-BOUND), so each sent position costs six full ledger checks and takes minutes; the phone is about 124 rows short of the same bound. Phase 564 makes the windows come from what the device measured, with no ceiling before a run's first save, on the operator's rule that a limit may delay reduction but never prevent it. Phase 565 makes the History panel say which of three steps reduction is in (check saved history, build the smaller history, save it), how much checking is done and how much of it is saved, about how long the step and the whole have left from what this device measured, and when work was lost and is being redone; the operator asked for it on 2026-11-27 after a day in which a pass that saved and a pass that lost its work looked the same. The account has verified service snapshots (242 positions since the last) and the operator pruned covered service history on 2026-11-27.

**Since PR 66.** Phases 563 to 565 merged on 2026-11-27 as `60413e4c8` ([PR #66](https://github.com/thomasingalls/done/pull/66)); the publication seat ran the full unit suite on that candidate and records its images and rollout steps. This branch is cut from that merge. Phase 566 makes Check history say how much the latest verified snapshot needs to install against the 4.0 MiB limit (HIST-INSTALL-LIMIT), which until now showed only in a refusal; the operator asked for it so the distance to that limit can be read off a device. It is the latest verified snapshot's size, not the workspace's as it is now. Phase 567 removes the four fixed sizes past which a device lost its ledger indexes (32,768 rows, 32 MiB, 32,768 logical rows, 32,768 sources) and replaces them with nothing (SEND-ROW-BOUND, resolved). Past them every ledger change ran the complete check, six per sent position and two more for its proposals; the affected desktop is past them. An investigation the same day found the sizes were chosen as a precaution on 2026-10-10, never measured, and take no part in verification; shown its options, the operator answered "i agree with this" to removing them. Every check on the rows still runs. On a signed 44,900-row ledger a sent position now runs no complete check. Phase 568 is the first step towards automatic service history, with the build flag still off: the scheduler that has existed since phase 126 now looks again after another device moved the account instead of halting for the session, does not repeat a command refused as too large or past the replay bound, and does not send its own waiting snapshot again on every notification; its browser test, broken since the scheduler moved into the Worker, runs again. It removes no press yet and the scheduler is still not safe to leave running (a network timeout inside a snapshot's replay still halts it). Phase 569 is the first built step of the sync-pause fix and changes nothing the operator does or sees except time: a history command's storage work is now a few short steps around the work that needs no storage, the root key derived at unlock is held only inside a step, and production still runs every step on the one storage task, so the pause is not fixed. Each command is 0.15 to 0.4 s longer on a desktop because every step reopens custody; released before the step that runs the command beside sync, every manual history command would pause sync that much longer than today. Phase 570 is the service change, built to Codex's review of the plan and not to the lab prototype: a publish, admit, discard or prune now finishes across an upload once the service has proved that upload against its witness, and still starts over on anything else, so someone typing no longer makes snapshots fail or prune time out. Reads are unchanged. It is not deployed. Codex reviewed it on 2026-11-28: it closes the missing-witness defect, and one fix is required before rollout (a ledger quarantined mid-way is not re-checked at commit), with two smaller ones (AUTO-HIST-S1-REVIEW-FIXES). Phase 571 makes new snapshots exact, as the operator decided: the producer builds a snapshot from the accepted uploads alone, the verifying device refuses one that differs from its own replay, with its own sentence, and Create no longer reads the device's saved writing, which removes the one storage step whose cost grew with history. Writing a device has not uploaded is no longer carried by a snapshot that device makes. Building it turned up a defect in the released app: a browser that recovers an account which never had a second device shows "Receiving: blocked" afterwards; nothing is lost (HIST-RECOVERED-EPOCH2-RECEIVE). Phase 572 builds the fixes from Codex's security review of the service change. The service remembers a damaged ledger in memory until it restarts, even after the bytes are put back, and since phase 570 a publish, admit, discard or prune could commit against such a ledger if it was quarantined mid-way; each now asks again inside its final write transaction, before any write, and refuses. The eighth proof of an attempt is now compared and can commit, proving an append continues only a complete census of the same ledger, and with no append view the attempt uses the exact comparison. It is not deployed, and its own security review is pending: the operator will have Codex look at it together with the recovered-device fix. Its run at 35,000 rows also showed each publish and admit taking about 17 s with nothing else running and a prune 65 s under traffic, against a route that ends a reply at 10 s. That is older than these phases, and 35,000 is not known to be the affected account's size on the service: it is about what that account's desktop holds in saved records on the device (SVC-MUTATION-TIME).

[Phase 573 recovery and rollback evidence](./development-evidence/2026-11-27-post-release-repair/573-recovered-device-receiving/README.md) records the epoch-2 repair, both reduced-store round trips and the predecessor’s retained recovery-progress condition.

**Next.**
0. Patches: phases 575 to 577 were cut as patches while the operator was away, at their request of 2026-11-29 (decisions.md), and the operator signed them in that day as `8a1bbe03b`, `6f5cee81d` and `30c2b4ad7`, each with the tree recorded for it. A later phase finished while the operator is away waits the same way in `patches/` in this worktree; `patches/README.md` says what is there. The operator signed phase 578 in the same way on 2026-11-29, as `06e26af1d`. Phase 579 waits there now, as patch 0001 of a new series on `06e26af1d`, phase 582 behind it as patch 0002, phase 581 as patch 0003 and phase 580 as patch 0004.
1. The affected account, once PR 66 is rolled out: what "History on this device" says on each device through a quiet period (step, percentage, pass, estimate, any redo line), and whether reduction completes. Phase 564 was measured at 1,000 and 2,000 positions with scaled clocks and phase 565's panel at 2,000 positions offline at desktop speed.
2. Sending, once phase 567 is released: how long a card takes to be accepted on the affected desktop (35,379 rows; minutes before). That device is the first run of the real owner past the old sizes; tests cover a copy of its steps at 44,900 rows and the real Worker at 429. What remains is the cost that grows with history (SEND-FURTHER) and the background audit, a complete check of about 9 s at 44,900 rows in Node that such a device now runs like any smaller one.
3. Automatic service history, which the operator restated as a priority on 2026-11-27. Investigation 568i's plan (filed in phase 568's record) and the operator's decisions on it are in decisions.md under 2026-11-27: the prune condition is on the snapshot, not on what each device has read; the trigger is 1,024 uploads since the last verified snapshot, provisionally; maintenance the app starts by itself must not put an unskippable pause on input; and the pause fix comes next. The pause fix: investigation 569i reported on 2026-11-28 (filed in phase 569's record), and the operator adopted its recommendations and its order the same day (decisions.md, 2026-11-28): the service change, the restructuring (phase 569, done), running the command beside sync, pacing its reads, progress text, the scheduler starting under continuous typing, a lab gate. At the operator's request Codex reviewed the plan before coding; it keeps the order and finds both lab prototypes decide "safe to finish" too loosely, so the service change and the run-beside-sync step are to be built to that review (AUTO-HIST-PLAN-REVIEW). Built so far: the restructuring (569), the service change (570), exact snapshots (571), which the operator added on 2026-11-28 when they reversed that morning's two snapshot decisions, and the fixes from Codex's security review of the service change (572; AUTO-HIST-S1-REVIEW-FIXES). Phase 573 repairs the recovered device’s authenticated self-read and keeps existing reduced stores compatible in both reader directions (HIST-RECOVERED-EPOCH2-RECEIVE). Next in the agreed order are review of the service fixes and recovered-device work before deployment, then running the command beside sync, to Codex's review of the plan (AUTO-HIST-PLAN-REVIEW), pacing its reads, progress text, the scheduler starting under continuous typing, and a lab gate. The add-a-device handoff keeps its unsent writing for now, on the list at the operator's word (HIST-HANDOFF-UNSENT). Open on the service: one round of its bound took 0.39 to 0.60 s at 35,000 rows, most of it blocking (AUTO-HIST-APPEND-ROUNDS); a publish, admit or prune itself took 17 s and more at that size, and how many rows the service holds for the affected account is not known (SVC-MUTATION-TIME); and reads can still be starved by steady uploads. After the pause fix: trigger on uploads, automatic discard, the producer no longer parking its own reduction, status and progress, automatic prune, on by default. Open operator decisions are under AUTO-HIST-DECISIONS. Running the command beside sync is built (phase 575): a history command now enters the storage queue only for its short steps, so a card typed during Create or Verify at 2,207 uploads reached the other device in about 0.5 s in the lab where it took up to 10.6 s. Its security review is pending. Pacing its reads is built (phase 578): the scoped transport keeps a conservative estimate of the session's request allowance, sync waits for nothing, and a history request waits, before it is signed, until the estimate shows it can go and still leave sync 60 units and three of the four places. In the lab at 2,207 uploads the busy device then drew no 429 in any command, where one sync request per Create or Verify had drawn one and arrived a second late; Create and Verify took 16.7 to 16.9 s with no delay where they took 13.3 to 13.5 s, and 21.8 s at 50 ms as before. Codex reviewed the first version at the operator's request and found four things, all acted on in a second round; on its one policy point the operator ruled that a history request that has waited ten seconds may take the last free request place ("Yes, after 10 s"). Its security review is pending. The progress text is built (phase 579): while a history command runs, the History maintenance section says which step of how many it is on, how many uploads of how many a replay has checked, and about how long is left at the pace the command itself has measured, and a snapshot waiting for a second device says how to verify it there; every sentence awaits the operator. The scheduler starting under continuous typing is built (phase 580): ten quiet seconds still start due work at once, and under input that never pauses that long it starts at the latest one minute after it became due, with quiet sync lanes waived once that minute is over and every other condition kept; nothing starts in an owner's first ten seconds and nothing cancels a running command. No browser has run the one-minute start. Next in the order: the lab gate (S7), which measures whether typing is held and cards arrive in time under automatic commands started that way.
4. Operator: review phase 563's sentence; decide on the bounds table in phase 564's record; choose among START-ONE-OWNER's options, which phase 574's survey shows is worth less than it looked (a reduced device already opens in 0.43 s at 2,000 positions); decide what to do about typing not appearing during a local-reduction commit (REDUCE-COMMIT-FENCE); deploy the service changes of phases 570 and 572 when they choose (hold lifted 2026-11-29; SVC-MUTATION-TIME's caution about large histories stays open); rule on the open automatic-history items put to them on 2026-11-29 (decisions.md); and, once the planned work is done, watch automatic service history working before deciding whether it is on by default ("i'd like to see it working after the whole set of planned work is done, but probably yes"); confirm or change phase 580's one-minute bound (and whether the same minute should apply between the commands of one sequence); rule on phase 582's change to when a recovered device may reduce its local history, and arrange its security review; confirm or change phase 581's text ceiling (as built, one save at the ceiling takes 18.9 s for single-byte text and 29.7 s for three-byte text, against the 15 s aimed at) and approve its sentence; approve or change phase 579's sentences and the steps it proposes for each command (listed in its record); arrange the security reviews of phases 575 and 578 before either is released; and say whether a history command started in the first seconds after the app opens should stay a few seconds slower, as phase 578 leaves it, or the estimate should start part full (HIST-PACING-LIMITS). (Phase 566's sentences were reviewed: "this is all fine, text-wise".)
5. Then, in the order the coordinating session suggested on 2026-11-27 and the operator has not confirmed: the document size against HIST-INSTALL-LIMIT once phase 566 is released, opening (WORKER-PAGE-SURVEY is done, phase 574: the lever is reduction completing, since an unreduced device takes 6.1 s to open at 2,000 positions and a reduced one 0.43 s), cheaper reduction passes (REDUCE-CYCLE-REPEAT) if the reading needs them, TEXT-CEILING. TEST-BROWSER-BASELINE, TEST-LEDGER-CONTROLS, TEST-RECOVERY-SCHEMA, TEST-HISTORY-SPEC-FAULT, TEST-LIVENESS-ANCHOR, TEST-NODE-OLD-FAILURES (thirteen node cases that fail at the release too; phase 577), AUTO-HIST-LOCAL-PIN and the CI split the operator decided on 2026-11-27 are not built. LONG-OPERATION-PROGRESS is not started.

**Evidence and limits.** [Phase 563 record](./development-evidence/2026-11-27-post-release-repair/563-setup-closing-notice/README.md), [phase 564 record](./development-evidence/2026-11-27-post-release-repair/564-reduction-slice-windows/README.md) [phase 565 record](./development-evidence/2026-11-27-post-release-repair/565-reduction-progress-display/README.md), which lists every new sentence, [phase 566 record](./development-evidence/2026-11-27-post-release-repair/566-snapshot-size-line/README.md) and [phase 567 record](./development-evidence/2026-11-27-post-release-repair/567-ledger-index-bounds/README.md), which holds the sending investigation's report, and [phase 568 record](./development-evidence/2026-11-27-post-release-repair/568-automatic-history-scheduler-races/README.md), which holds the automatic-history investigation's report, and [phase 569 record](./development-evidence/2026-11-27-post-release-repair/569-history-command-storage-steps/README.md), which holds the sync-pause investigation's report, the request for a review of its plan and Codex's answer, and [phase 570 record](./development-evidence/2026-11-27-post-release-repair/570-service-history-proved-append/README.md), which holds the argument for the service change action by action, the exact-snapshot investigation's report and Codex's security review, and [phase 571 record](./development-evidence/2026-11-27-post-release-repair/571-exact-history-snapshots/README.md), which holds the two investigations of the recovery case, and [phase 572 record](./development-evidence/2026-11-27-post-release-repair/572-service-history-review-fixes/README.md), which holds the variants, the measurements at 2,207 and 35,000 rows and what the security reviewer is asked to look at first. Phase 564 ran 13 unit files and its lab runs in headless Chromium on one Mac; the lab seeds have 101 to 201 received positions, no installed snapshot and 7,202 to 14,402 rows, against 3,999, at least two and about 35,000 on the live devices, and a phone was emulated by scaling the clocks. Phase 563 ran its unit files, CI's packaged browser step (56 of 56) and `pnpm test:account-setup` (20 of 20) on this Mac under Node 26; no hosted run and no full unit suite. Phase 565 ran 60 unit files and the packaged application on the 2,000-position seed, offline, in headless Chromium; its percentage rests on a census estimate that was exact to one result on the unit fixture and about 10% high on that seed, and its time estimates are optimistic early in a reduction (about five times in a replay of a phase 564 run). Phase 566 ran its unit files and a case against the real service fixture; it was not seen in a browser. Phase 567 ran 27 unit files, a long-running case outside `pnpm test` on a signed 44,900-row ledger (`node --test test/ledger-real-size/real-size.test.mjs`, about 50 s, run by hand and by nothing else), and its restated browser case once at 429 rows; the before-and-after figures in a browser at 36,000 and 72,000 rows are estimates. Phase 568 ran its unit files, node cases in which the scheduler drives two or three real devices against the real in-process service, and its packaged browser spec; no test makes a race inside a native owner or in a browser, and the flag is off, so nothing of it has run on a device. Phase 569 ran a new unit file that drives the real command with fake storage (18 cases, one at 2,207 positions), the five packaged browser files that reach the real owner before and after (11 pass and the same 1 fails, TEST-HISTORY-SPEC-FAULT), and a recorder showing the same requests in the same order for Create, Verify, Resume and Prune; its native binding is pinned by source text only, and nothing ran at 2,207 uploads in a browser or on a phone. Phase 570 ran a new node file on the real in-process service and signed protocol (45 cases), the account-history node files (170 pass), a by-hand case at 2,207 covered uploads, and the five packaged browser files (11 pass and the same 1 fails); everything in one process on one Mac, nothing above 2,207 uploads, and the released client argued from its code. Phase 571 ran its unit files (77 cases), the account-history node files (180 pass) and the five packaged browser files (12 of 12, the second history case running to its end for the first time); its browser cases now prove acceptance from the service's own rows, after an investigation showed the old waits had been catching automatic uploads; mixed versions were tested against a frozen copy of the release's two functions, not the released build. Phase 572 ran two node files on the real in-process service and signed protocol (47 and 24 cases), the account-history node files (206 pass), a by-hand case at 2,207 covered uploads and one run at 35,000 rows, and the five packaged browser files (12 of 12); everything in one process on one Mac, nothing through the HTTP route at size, and no test can interleave anything between its commit check and the commit, so that part is argued from the code being synchronous. The affected account's reading is the operator's, off the screens. Phase 575's [record](./development-evidence/2026-11-27-post-release-repair/575-history-command-beside-sync/README.md) holds the design answer to each of the plan review's five device findings, 33 wrong variants of the builder's and 12 of the coordinating session's, the lab runs at 2,207 uploads and what the security reviewer should look at first; its owner wiring is pinned by source text and shown by browser runs at a few uploads and by the lab, and no browser case retires a command or stops one in a wait. Phase 576's [record](./development-evidence/2026-11-27-post-release-repair/576-codex-review-of-572-573/README.md) holds what was done about each finding of Codex's review, which is filed in phase 572's record; it corrects the coordinating session's statement that a request lives 60 s (the packaged client signs 30 s), which means a prune of 65 s at 35,000 service rows could not commit. Phase 578's [record](./development-evidence/2026-11-27-post-release-repair/578-history-read-pacing/README.md) holds Codex's correctness review of its first version and what the second round did about each finding, the exact guarantee to sync with its named exceptions, 48 wrong variants of the builder's and 21 of the coordinating session's, the lab runs at 2,207 uploads from both rounds and what the security reviewer should look at first; its guarantees were measured on a fake clock against the service's own request budget and in a lab whose busy device never had more than one sync request out at once, so neither floor and no hold-back at dispatch has been seen in a browser. Phase 579's [record](./development-evidence/2026-11-27-post-release-repair/579-history-command-progress/README.md) lists every new or changed sentence and the steps proposed for each command, the lab's once-a-second samples of what the section said beside the true time left, and 48 wrong variants of the builder's and 22 of the coordinating session's, two of which passed the delivered tests and are caught now; it was not run on a phone, neither pacing floor fired in its lab, no node file ran for it, and it does not establish that the progress costs typing nothing. Phase 582's [record](./development-evidence/2026-11-27-post-release-repair/582-recovered-device-reduction/README.md) says what a completed recovery's saved record still protects (nothing reads it once the installation exists), the three conditions under which the reducer now counts it settled, and why that is safe; two browser cases reduced a recovered device's history (never-paired and paired) and reopened it reduced, with a build made for them, and nothing was run on a reduced recovered device beyond that. Phase 581's [record](./development-evidence/2026-11-27-post-release-repair/581-text-ceiling/README.md) has the new sentence, where the ceiling is checked and where it is not (saved text and writing from another device are never bounded), and one timed save at each of three sizes on a quiet desktop; nothing was timed on a phone. Phase 580's [record](./development-evidence/2026-11-27-post-release-repair/580-scheduler-bounded-wait/README.md) has the scheduler's rule as built, each readiness condition with whether it is kept or waived and what wakes it, and the wrong variants (22 of the builder's, 6 of the coordinating session's, two of which passed the delivered tests and are caught now); it is shown on a fake clock and by two packaged cases that run in quiet, not by any browser run under typing. Nothing on this branch beyond PR 66 is merged or deployed.


---

## Active slice: post-release repair publication

```yaml
gate: public-release-handoff
seat: /Users/thomasingalls/.codex/worktrees/c030/done
branch: codex/post-release-publication
status: in flight
scope: prepare signed phases 563–565 for the application merge and image handoff
release_validation: paused
updated: 2026-11-27
```

[Application PR #66](https://github.com/thomasingalls/done/pull/66) carries the setup removal notice, adaptive reduction windows and History panel progress. The runtime source is `dc6003f2d`. The [publication packet](./development-evidence/2026-11-27-post-release-publication/README.md) records artifact identities, compatibility and test results. Operator review covers the removal notice and the remaining reduction bounds. After the application merge, verify the build inputs, publish the retained compatible reader and candidate, then propose the infrastructure pin.
