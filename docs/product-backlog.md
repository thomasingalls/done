# Product follow-ups

Captured 2026-10-17 from the operator's requests in the scheduling/onboarding/enrollment conversation.
This is a parking place for observations and design questions. Order below is not priority or an
implementation plan. The [PRD](./PRD.md) and [TRD](./TRD.md) remain the requirements; individual changes
get a bounded scope and evidence before implementation. General release qualification remains
[paused](./private-release-validation-prep.md).

## Held from the release repair — recorded 2026-11-12

The release-repair slice (phases 538 onward, records under
[development-evidence/2026-11-11-release-repair](development-evidence/2026-11-11-release-repair/))
turned up more than it fixed. The operator asked on 2026-11-12 that everything held back be recorded
here for a future release. Nothing below is scheduled. Items marked *decision* would amend a recorded
decision and need the operator before any work; items marked *unmeasured* rest on reading the code.
The agents' reports behind these items are kept in
[investigations](development-evidence/2026-11-11-release-repair/investigations/README.md).

### History snapshots and pruning

The [2026-12-03 follow-up results](development-evidence/2026-12-03-history-followups/README.md) cover capacity, resuming shared replay, joining and preserving a returning device's writing, identity disputes, and remaining performance work. The bounded first-join writer is opt-in. The compact and chunked installation designs remain investigations.

- **HIST-INSTALL-LIMIT — a workspace above about 1.33 MiB of document state cannot have a service
  snapshot.** *decision.* A device installs a snapshot as one 4 MiB batch that holds the derived
  update and an install event carrying the same snapshot again as hex ciphertext (phase 544;
  1,397,416 bytes on the single-writer fixture, less four thirds of the coverage vectors). Past it,
  service history can never be pruned, and a device that installed a snapshot near that size parks
  reduction at about the same document size under phase 542's 8 MiB baseline ceiling. Candidate: an
  install event without the ciphertext, re-sealed on replay, which lifts the bound to nearly 4 MiB
  and halves the baseline cost; it changes a stored format and the replay proof. Alternatives: a
  larger batch for installation only, or a chunked install with a resumable journal. Since phase
  566, Check history shows the latest verified snapshot's install size against the limit. The
  limit is unchanged, and growth since that snapshot still shows only when a new one is refused.
  For the automatic History release both limits are retained. The 112-card fixture installed at 4,183,180 bytes but could not replace its local baseline (8,421,620 bytes). A future repair must cover a reduced device with local suffix rows, independent verification, safe replacement and cold offline reopening. A successful shared installation alone cannot establish local reducibility. [Native capacity comparison](development-evidence/2026-11-27-post-release-repair/708-snapshot-install-and-baseline-capacity/README.md).
- **HIST-SKIP-UNINSTALLABLE — a device that meets an uninstallable latest snapshot halts receive for
  good.** *decision.* The halt has been deliberate since 2026-10-09. Phase 544 stops new ones being
  published, admitted or pruned past; an account that already holds one stays halted. Skipping it,
  as the code already does for a snapshot needing retired history, would restore receive.
- **HIST-REPLAY-REOPEN — investigate durable partial replay after the next release.** The current owner can yield while unlocked. A closed owner has to begin again at an authenticated baseline. Investigate how to bind an encrypted partial document and verified publisher prefixes to the exact cut, source set, authority and generation, how to invalidate it on change, and how an older reader can reopen safely. Measure saved work, extra writes and cleanup cost before proposing a stored format.
- **HIST-JOIN-RECEIPT-BOUND — keep a first or later joining device usable when its retained enrollment receipts fill.** The factor-sealed joining tuple and its cold reader enforce 4,096 saved events. This is separate from the repaired approving device’s exact-cut replay. Exercise a joining device without an admitted snapshot close enough to the service head. Investigate handing off a verified, dependency-complete prefix to the normal receiver before the reader tuple fills, while preserving old tuple readability and the saved evidence. [Reader inventory](development-evidence/2026-11-27-post-release-repair/681-prune-notification-and-handoff/README.md).
- **HIST-REPLAY-BOUND — resolved in phase 675 for checkpoint creation, independent admission and the recovery source reader.** The previous finding follows. No snapshot can be created or verified past 4,096 positions since the last
  admitted one** (`HISTORY_REPLAY_EVENTS`, `src/crdt/historySource.ts`; verified at node level,
  4,096 replays and 4,097 is refused). Phase 547 warns before the bound. Removing it needs a larger
  bound with memory and time evidence, or a chunked replay. A code trace on 2026-11-27 (read, not
  run; made when the affected account was wrongly thought to be near the bound, it was at 242)
  found what else stops past it: account recovery, which counts from the latest admitted snapshot
  or from zero and refuses with the raw "Recovery history exceeds supported bounds"
  (`src/crdt/recoverySource.ts`), and enrolling a device, where the approving device's replay
  refuses with the raw "History replay exceeds its event bound" (`src/crdt/historySource.ts`) and
  leaves a pending candidate that needs a removal and key rotation to clear. Ordinary send, receive
  and local reduction do not count positions and keep working. The service and the protocol enforce
  no position bound, and every refusal comes before any effect, so a build with a higher bound
  brings a crossed account back.
  *2026-11-29, raised with the operator, who asked about a person on their phone alone for two or
  three weeks:* that is the likely way to cross the bound. In an account with two or more devices
  a snapshot needs a second device to admit it, so a device used alone adds uploads with no
  admitted snapshot; past 4,096 it can no longer create one, the other device can no longer verify
  one, and recovery and adding a device stop as above. Not traced: what happens to a proposal
  already waiting when the other device returns past the bound. Not measured: how many uploads a
  day a person makes on a phone (the affected account stood at 242 since its last snapshot on
  2026-11-27). The person is not told (HIST-SECOND-DEVICE-NOTICE). Look at the bound itself when
  the trigger on uploads (H2) is built.
- **HIST-GATE-FLAG — a two-device account fetches history only because the production service
  advertises membership continuation.** *decision.* A three-device run against the production entry
  showed both outcomes: with the flag a returning device catches up; without it a two-device reader
  at epoch 3 never reads the catalog and strands. Fetching regardless (treat a 404 from the history
  route as "no history here") amends the 2026-10-15 decision "Keep optional receiver discovery
  separate from required authenticated history" and breaks
  `receiver-compatibility.spec.ts` › "…without requesting unsupported history".
- **HIST-PRUNE-READERS — a prune cannot know who is behind.** The service stores no record of how far
  each device has read and the pruning device sees only the roster. A hard refusal would let one
  lost phone block pruning for ever; a warning is the only sensible use of such a record, and a
  service-kept reader mark would be a new data class. **Decided on 2026-11-27:** automatic pruning
  is conditioned on the snapshot (two verified, the newest installable), not on what each device
  has read ("Yes, snapshot-based"; decisions, 2026-11-27). A device that has missed two snapshots
  gets a notice, not a block. No reader record is to be built.
- **HIST-CANNOT-CATCH-UP — a named "this device cannot catch up" state with a guided re-sync that
  carries unsent writing.** Proposed in place of any limit on how far behind a device may fall.
  Catching up costs one snapshot install however long the device was away, and unsent writing
  survives in either order (tested with three devices, two prune cycles and conflicting edits). The
  cases that cannot catch up are an uninstallable snapshot, a cut that cannot be verified against
  reduced history, and a missing certified opener after rotation. [Phase 619](./development-evidence/2026-11-27-post-release-repair/619-snapshot-based-prune/README.md) designs the local diagnosis, retry and preservation of unsent writing. The guided flow is still unbuilt.
- **HIST-FOLD-RESIDUAL — an older build still cannot open a store holding an unfolded verified
  installation.** *decision.* Phase 550 commits a snapshot installation verified against reduced
  history only when a reduction can follow at once, and that reduction carries it into the baseline
  older builds read (10.2 to 10.3 s after the commit, measured). Three cases leave it unfolded for
  longer: capacity first met by the fold (later installations are then held), a device closed during
  the ten-second window or mid-fold (the next open of a newer build folds it), and writing entered
  after the commit while sending fails (folded once it is accepted). An older build then shows
  "Worker operation could not finish." on the unlock screen and writes nothing. Candidates: commit
  the installation and the new baseline atomically (not chosen on 2026-11-12), or a named message in
  a future build for a store it cannot replay.
- **HIST-UNTESTED — both interleavings reached in generated fixtures in [phase 619](./development-evidence/2026-11-27-post-release-repair/619-snapshot-based-prune/README.md).** Pruning inside an outstanding page read preserved the cursor and cold recovery succeeded. A third device offline across removal, rotation and prune verified its own successor wrap, installed the covered snapshot and received the new-generation suffix. The packaged-device walkthrough remains unrun.
- **HIST-TEST-HOOKS — the lost-phone and history-gate browser tests live only in scratch copies.**
  They need designed test hooks before they can be added: holding a device's history fetch and
  receive, allowing reduction with small thresholds, exporting document state, and a service
  configuration that serves history without advertising it.
- **HIST-OTHER — smaller observations.** Snapshots with equal heads are allowed, so one covering no
  new positions is possible (unmeasured). A single-device snapshot replays its history twice. A
  custody-refresh failure after any history command closes the whole account session. The
  `test/account-history` client, service, pruning and automation node tests and
  `test/packaged-account/automatic-history.spec.ts` (repaired in phase 568) are not in CI. A device joined by handoff may
  be shown an account-wide position count larger than its own replay, so Create can be hidden for
  it when it could still make the snapshot (phase 547). (A discard whose reply is lost, followed by
  another device publishing, no longer leaves the client resending a refused cancellation: phase
  551.)

### Automatic service-history pruning

The operator wants it: "the current flow where you have to click a lot of buttons and do a lot of
waiting just doesn't cut it." It exists behind the build flag `VITE_ACCOUNT_HISTORY_AUTO`, off in
production. Pruning the log does not shrink the document; see compaction below.

- **AUTO-HIST-STAGES — a staged path.** Stage 0, refusal messages (done: history maintenance and
  sign-in in phase 551, the send and receive lanes in phase 552) and one status line. Stage 1,
  manual-flow correctness (phases 546 and 547; the scoped service cache wipe, done in phase 553). Stage 2, automatic
  create and verify triggered by 1,024 positions accepted since the latest snapshot (retained on 2026-11-30),
  not by local records and an hourly clock. Stage 3, automatic prune once per snapshot by the
  admitting device. Stage 4, on by default. Investigation 568i (2026-11-27) re-cut the path as
  H1 (make the scheduler safe to leave running), H2 (trigger on uploads), H5 (automatic discard),
  H3 (the producer stops parking its own reduction), H6 (status and progress), H4 (stop pausing
  sync), H8 (automatic prune; asked on 2026-11-27 whether to condition it on the snapshot instead
  of on what each device has read, the operator answered "Yes, snapshot-based"), H9 (on by
  default). Investigation 569i (2026-11-27) planned H4 as S1 (service: new uploads stop restarting
  publish, admit and prune), S2 (the command as short storage steps, still on one task), S3 (run
  it beside sync), S4 (pace history reads), S5 (progress text), S6 (the scheduler starts under
  continuous typing), S7 (a lab gate), S8 (optional fetch-ahead). S2 is done (phase 569). S1 is
  built (phase 570, to the plan review below): publish, admit, discard and prune commit across an
  upload they have proved, and restart as before on anything else. Not deployed, and it needs a
  service rollout. Its security review is pending (the operator: "i'll probably have codex take a
  look at this stage, remind me when we get there"). Codex reviewed it on 2026-11-28: one fix is
  required before it is deployed (AUTO-HIST-S1-REVIEW-FIXES). The fixes are built (phase 572).
  Codex reviewed phases 572 and 573 (filed and acted on in phase 576; it calls itself a
  correctness review and keeps both repairs). On 2026-11-29 the operator lifted the hold on
  deploying phases 570 and 572 ("hold can be lifted"); deploying is theirs and has not been
  reported done. On 2026-11-28 the operator added a
  step between S1 and S3: new snapshots hold exactly the checked uploads (HIST-SNAPSHOT-CONTRACT).
  Built in phase 571 (a finding first reported against it was the test's own timing; 571j).
  S3 is built (phase 575, to the plan review's device findings; security review pending, not
  released): every history command runs beside sync and enters the storage queue only for its
  short steps. S4 is built (phase 578; security review pending, not released): history requests
  are paced so sync keeps its share of the service's request allowance, and a refusal for
  capacity is waited out. S5 is built (phase 579; its sentences approved by the operator on
  2026-11-29, "progress-text stentences are fine too"; not released): while a command runs, the History maintenance section says which step
  of how many it is on, how many uploads of how many a replay has checked, and about how long is
  left for the step and the whole command at the pace the command itself measured. S6 is built
  (phase 580, flag off): ten quiet seconds still start automatic work at once; under input that
  never pauses that long, due work starts at the latest one minute after it became due, and each
  next command of a sequence one minute after the one before; quiet sync lanes are waived once that
  minute is over, every other condition is kept; nothing starts in an owner's first ten seconds
  and nothing cancels a running command. The minute was the builder's proposal; the operator
  confirmed it on 2026-11-29 ("one minute is fine for the scheduler").
  S7 ran (phase 583, lab only, flag off in the product). At 2,207 uploads, with both devices
  typing a card every 0.4 s, Create, Verify and Prune ran on both devices, completed, and admitted
  two snapshots, at 0 and 50 ms, with no 429. The control (phase 580's rule switched back) never
  started. Two gates failed. (1) The bounded start came up to 3.0 s after its minute, in 8 and 9
  of 22 starts, each waiting only for a durable workspace. (2) After each Verify, both devices
  installed the admitted snapshot in one storage task of 1.6 to 5.2 s. Card saves waited behind
  it, with the compose field read-only for up to 5.8 s. Also measured: hints that change no
  catalog (the session renewal about every 4.8 min, the notification re-subscription after it) end
  a paused sequence, as does a device's own publish, admit or prune. So 22 commands of about 2 to
  3 minutes in all spread over 13 minutes. Under typing that steady, local reduction never ran.
  Not yet decided: what gate 1's bound should mean, and the install. S7 is not passed.
  H2 is built (phase 584, flag off): a Create is due when the last inspection showed at least
  1,024 uploads since the latest verified snapshot (the operator's provisional number), not from
  local record growth and an hour per session; once due the scheduler waits a random 0 to 30 s and
  looks again, and another device's snapshot pending or admitted by then means no Create. The
  delay comes before phase 580's wait, so under steady typing the look starts within 90 s of the
  decision.
  H5 is built (phase 590, flag off): the scheduler discards this device's own saved snapshot when
  the owner's answer shows it can never be sent or verified as it stands (blocked, superseded,
  stale; the pending one with the account changed or too large to install; Resume's "too large to
  send"). A blocked one keeps its cancellation until the other snapshot is verified or discarded
  (phase 547). Never one that waits or can be resumed, never another device's. With the scheduler
  driving, the six states of `race.test.mjs` each end with nothing saved and a Create possible;
  the two-device deadlock ends with no one pressing anything.
  The lab gate's third finding is built (phase 592, flag off): hints that change no catalog no
  longer end a paused sequence. Not re-measured in the lab.
  *Phase 594 (lab, a card every 0.4 s on both devices):* at the operator's 1,024 uploads the second
  Create was not due 34 minutes after the first snapshot (996 uploads at the last inspection), so the
  chain stopped at Create, Verify and Resume in a 40-minute run. With the threshold lowered to 256 in a
  lab build only, Create, Verify, Resume and Prune each ran twice, none failed, parked or halted, and
  no request was refused with 429. The start bound still fails as in phase 583: 10 of 24 and 8 of 25
  starts late, each waiting only for `durable` (up to 3.2 s), plus one Prune 5.2 s late because the
  recheck before it (phase 592) ran at its minute. The two decisions phase 583 asked for still stand.
- **AUTO-HIST-H1 — the device side is done (phase 568), the service side is not.** Done, flag still
  off: an ordinary race between devices (another device admitted a snapshot, or the carried sources
  changed, between two of this device's reads) no longer halts the scheduler for the session; it
  looks again on a later event under the same backoff as a connection failure. A Create, Verify or
  Resume refused as too large to install or past the replay bound is kept in the scheduler's status
  and not run again until the catalog's sequence or pending state changes. The producer's own
  proposal waiting for another device reads as waiting once the owner has said so, so account
  notifications no longer resend it; it still resends a proposal the service does not hold and
  still finishes after verification. `test/packaged-account/automatic-history.spec.ts` runs again
  (its test-only transform never reached the Worker bundle) and checks the waiting producer sends
  nothing more. Open from H1: a no-op prune that writes nothing and retires no tips (service, needs
  a security review); inspect from the catalog alone instead of downloading the latest and pending
  snapshots on every account notification.
- **AUTO-HIST-H1-LEFT — what phase 568 found and left.** Each still halts or repeats, at
  `e74b9ce2f` and after: a delivery read that times out or is refused inside Create's or Verify's
  replay halts the scheduler for the session (a `HistoryRefusal` with a connection code, not a
  race); a latest snapshot too large for this build halts it through the unconfirmed-prune check; a
  checkpoint signed under a membership this device does not know yet halts it (a membership race
  cannot be told from an unknown authority). *Closed in phase 584:* a Create that threw (for example a lost publish
  reply) no longer leads to another once its proposal is finished, because the uploads are counted
  again from the snapshot just admitted (the node case for a lost publish shows it). A reopened scheduler cannot tell a single-device account from a multi-device one, so
  it resends its own waiting proposal once per opening before it reads it as waiting. *Closed in
  phase 584:* the scheduler counts the uploads an inspection reports since the latest verified
  snapshot (H2).
- **AUTO-HIST-DECISIONS — what the operator would rule on.** *decision.* Decided on 2026-11-27
  (decisions, same date): the prune condition is on the snapshot, not on devices; the trigger is
  1,024 uploads since the last verified snapshot, provisionally ("feels arbitrary, but fine");
  maintenance the app starts by itself must not put an unskippable pause on input; and the pause
  fix (H4) comes next, before the other steps. Still open: keep second-device admission
  (recommended; automation removes the clicks, not the wait for another device); let automation
  discard its own stale, oversized or definitely refused proposals, which amends the phase 126
  rule of no automatic discard; let the producer clear its saved step once the service shows its
  snapshot waiting; phones verify but never create when another device can; a service-side switch
  for automatic clients.
  *2026-11-29, the operator's answers (decisions, same date):* the hold on deploying phases 570
  and 572 is lifted ("hold can be lifted"). On by default: "i'd like to see it working after the
  whole set of planned work is done, but probably yes", so the flag stays off and the work ends
  with something they can watch working. Second-device admission stays: "i think we currently
  don't tell users clearly enough that they need to do this, but yes, keep so long as it's doing
  meaningful security work" (the notice is HIST-SECOND-DEVICE-NOTICE). Automatic discard of a
  device's own proposals: "good default, go with that". Which device creates: "whichever device
  sees the threshold is the only sensible way", so no phone or laptop distinction. A service-side
  switch: "no i don't want to be able to fiddle with the server without a deploy"; closed.
  **Still open, one item:** the producer clearing its saved step once the service shows its
  snapshot waiting ("don't fully understand this one yet. can you explain and hold onto the
  default?"). The coordinating session explained it the same day and builds to that default with
  the flag off; it amends the phase 126 pin rule and needs a security review before it is on.
  *Phase 590 builds the automatic discard ruling* ("good default, go with that"), with the flag
  off. Not built from its wording: "definitely refused" (a single-device account's Resume refused
  because its own snapshot holds writing the service did not accept, phase 571, stays parked). One
  thing for the producer's saved step, still open: if the producer clears its saved step once the
  service holds its snapshot as waiting, the owner's answer no longer says that the pending
  snapshot is this device's (`saved` is gone), so automation can no longer discard its own pending
  snapshot once the account changes or it is too large to install. Whoever builds that step keeps
  a way for the answer to say so, or that case waits for a person again.
- **AUTO-HIST-DISCARD-TARGET — an automatic Discard can cancel a snapshot it did not choose.**
  **Repaired in [phase 596](./development-evidence/2026-11-27-post-release-repair/596-conditional-automatic-discard/README.md).**
  The phase 595 controls reproduced two cancellations after the durability and owner waits.
  One proposal had become sendable. The other was a healthy replacement. Both lost snapshot
  work. The automatic command now carries the expected checkpoint hash and rechecks the saved
  attempt and its eligibility under the owner's turn. A mismatch returns a fresh inspection.
- **AUTO-HIST-DISCARD-LEFT — what phase 590 found and left.** (1) A blocked snapshot is discarded
  even when the snapshot blocking it is stale and so may later be discarded instead; this device's
  would then have been sendable. The cost is one more Create. (2) Between the inspection that
  decides a discard and the discard itself, the other device can discard its snapshot. A hint ends
  a paused turn first, so only a notification that has not arrived yet leaves the window; the
  owner's Discard then cancels a snapshot that had become sendable. The cost is one more Create;
  nothing a person can use is lost. (3) An automatic discard is silent: the History section shows
  only the page's own commands. A status line (H6) would show it. Any sentence is the operator's
  to approve. (4) Another device's stale proposal is never discarded automatically. If its
  producer is gone (for example removed, which is what made it stale), it stays until a person
  presses Discard, and no device can create meanwhile.
  *Phase 596:* the decision now uses the signed catalog read under the owner's turn. If the blocker
  has already gone away at that read, the original is preserved (item 2). A proposal that is still
  blocked at that read remains eligible under the phase 590 policy (item 1).
- **HIST-SECOND-DEVICE-NOTICE — the app does not tell a person clearly that another device has to
  open before a snapshot counts.** The operator, 2026-11-29: "i think we currently don't tell
  users clearly enough that they need to do this". In an account with two or more devices a
  snapshot one device makes is only waiting until another device has replayed the same uploads
  and admitted it, and nothing in the app says so in words a person would act on. Belongs with
  the progress text (S5) and the status step (H6). Any sentence is the operator's to approve. It
  matters more than wording: a device used alone for weeks cannot get a snapshot admitted, and
  past the replay bound that stops more than snapshots (HIST-REPLAY-BOUND).
  *Phase 579 builds the page's part (sentences approved by the operator on 2026-11-29):* after Create or Resume the section
  keeps "Snapshot saved. Verify it from another approved device." and adds where to do it and
  that until then no device installs it and it does not count toward the two verified snapshots
  pruning needs; after Check history on the device that made it, it says the snapshot is waiting
  for verification (the page cannot tell a sole device from one of several, so the sentence says
  to choose Resume if this is the account's only device). Near or past the replay bound the count
  beside a waiting snapshot no longer says "make one soon" or "no snapshot can be made". Still open:
  the automatic scheduler's status (H6) says nothing yet; a device that is not opened at all is
  told nothing, which only a notice outside the History section could change; and "A snapshot is
  ready for this device to verify." still sits beside "make one soon" near the bound (phase 579,
  found and left).
- **AUTO-HIST-GAPS — known gaps beyond the stages.** Create and verify run inside the storage queue
  for 6 to 14 s per 1,024 positions at 0 to 50 ms round trip (phase 332); investigation 568i
  measured that edits typed meanwhile are saved and shown at once but not sent until the command
  ends (10.3 to 10.7 s at 2,207 uploads with no delay, 20.5 s at 50 ms). Phase 569 split the
  command into short storage steps but still runs them all on one task, so the pause is unchanged,
  plus each step's custody reopen: about 20 to 35 ms a step on a desktop, 0.15 to 0.4 s a command
  (27 steps in a single-device Create, the same at 3 and 2,207 uploads). Running the steps beside
  sync (S3) is what removes the pause. *Phase 575 does that:* sync now waits for one storage step
  at most, and a progress load is answered from memory while custody is unchanged, so a
  single-device Create has 9 storage steps, not 26 (lab numbers in the phase 575 record). Still
  open: the moment the service publishes, admits or prunes (accepted for now). *Phase 578 paces
  history's requests (S4):* no 429 of any kind on the busy device in the lab at 0 ms, Create and
  Verify 16.9 to 17.2 s where they took 13.3 to 13.5 s. Every device prunes once per owner lifetime, re-downloading
  snapshots each open. The automatic status reaches the page but nothing shows it. *Phase 579:*
  the running command's progress reaches the page too, by the same session snapshot, for the
  page's commands and the scheduler's alike; the History section shows it for its own commands
  only, so the scheduler's still reach no view (H6 can show them with the same facts, estimate and
  sentences). No metered, battery or session-length guard on phones. *Phase 580:* the scheduler
  now starts under steady typing (S6). Not yet seen in a browser: whether a durable workspace,
  which holds only between writes, leaves gaps for the bounded start under a card every 0.4 s; and
  whether cards typed during an automatic command started that way arrive in time (S7). A full
  Inspect, Create, Prune under steady typing takes about three minutes plus the commands, since
  each next command waits the minute too. The scheduler's status still cannot say which kept
  condition holds a due start (see AUTO-HIST-STATUS-WAKES-REDUCTION).
  *Phase 584:* the scheduler learns the upload count only when something else makes it inspect:
  opening, a notification handshake (at least each time the stream's grant expires, at most five
  minutes), a control hint, the page becoming visible, coming online, a sign-in change, or the end
  of a command from the page. Content notifications do not. So a device writing alone sees the
  threshold up to about five minutes late while connected; before, its own growth did, after an
  hour. Each inspection is two signed history requests carrying the latest and the pending
  snapshot bodies; this step adds one per Create with a non-zero delay (the look). The 0 to 30 s
  delay is narrow next to preparation: two devices that decide together both prepare when their
  delays differ by less than one preparation, an estimated 39% of the time at 6.5 s (0 ms, 1,024
  uploads), 60% at 11 s, 98% at 26 s (568i's estimates; a uniform-delay calculation, not
  measured). The second sends nothing (phase 547's re-read) but its preparation is wasted. Under
  steady typing up to a minute passes between the look and the Create (phase 580's wait between
  commands); a snapshot a third device admits in that minute is not seen by the look.
- **AUTO-HIST-LOCAL-PIN — a reduced device's Create can be refused after saving progress**
  *Closed in phase 571:* Create no longer reads this device's own writing, so the read and its pin
  are gone (`readNativeHistoryLocal`, `NativeHistoryPin` and the `pinned` comparison removed; the
  baseline check is against the opened slot again). Kept for the record:
  (found in phase 569, by reading; not run). The read of this device's own writing checks a local
  baseline against the slot's marker and record as they were when the command opened its source.
  Create saves progress first whenever its first reads bring a catalog that differs from the saved
  one, and that save changes the record and the marker's copy of its MAC, so the read throws
  "Baseline history authority changed". A Check just before Create avoids it, and so does a retry
  while the catalog stays the same, since the failed attempt saved it.
  Phase 569 keeps the behaviour exactly (the opening step's "pin"). Repair, probably: compare with
  the record as history last wrote it, which S3's custody fence will carry anyway.
  The exact-snapshot step (HIST-SNAPSHOT-CONTRACT) removes this read from Create, which closes
  this item when it lands. Phase 575 (S3) has nothing left to do here: no history step reads own
  writing.
- **HIST-BESIDE-SYNC-STAGING — a history save's turn rests on where receive stages its handoffs**
  (found in phase 575, by design; nothing seen failing). A history save waits until no received
  update is staged for the editor, then checks again inside its own storage task after one
  macrotask, because its custody refresh would invalidate a handoff staged before it and that
  handoff's final check would close the workspace. Inside a receive commit the queue excludes it;
  two Worker routes and the baseline route stage right after a storage task, in the same
  microtask chain, which the macrotask covers. A future route that awaited a timer, a message or
  the network between its storage task and its staging would not be covered, and nothing detects
  that at run time; the outcome would be today's for any stale handoff (the workspace closes,
  writing stays durable, cold replay resumes on reopening). Options: assert in `preparedPromotion`
  that no history save is in flight, or have such a handoff carry over a refresh that changed
  only history's own fields. Not decided.
- **HIST-TURN-HELD — a history save that waits for a staged handoff holds the owner's turn, and
  the wait has no limit of its own** (phase 575, at review; read, nothing seen failing). The wait
  ends when the handoff is applied, the owner closes or the command is retired. Every route read
  that stages a handoff either applies it or closes the workspace or the carrier when its finish
  fails (`admissionQueue.ts` 1127 to 1156; the acknowledged finish's failure callback in
  `accountReceive.ts`), so no path was found that leaves one pending with the owner open. If one
  did, the command would now wait without end and local reduction, which waits for the same turn,
  would wait behind it; before phase 575 the command failed after three tries and reduction
  skipped and tried again. Two things are not measured: how long a handoff stays pending while
  the page is busy (a hidden tab, or the 0.4 to 0.6 s local-reduction commit of
  REDUCE-COMMIT-FENCE), and whether handoffs from two lanes at once (typing and receiving, both
  continuous) can keep the count above zero for long; the unit case covers one lane. The second
  is S6's question (the scheduler starting under continuous typing). A limit, if one is wanted,
  has to come from measurement and may only delay the command, by the operator's rule.
  *Phase 578:* a command also holds the turn while its requests wait for the request allowance.
  At 0 ms a 2,207-upload Create or Verify now takes about 17 s where it took 13 s; under sync that
  alone uses the whole allowance it goes at about one request a second (a 2,207-upload
  single-device Create in about ten minutes), and local reduction waits behind it.
  *At phase 578's review:* a refusal for capacity no longer ends a command, so a service that
  keeps refusing history requests (an overloaded service, its process-wide ceiling, a deployed
  service with lower numbers) holds the turn for as long as it refuses, one freshly signed
  request a second, and local reduction waits that long. Before, the command failed on the third
  refusal and gave the turn up. Nothing was seen doing this; it follows from the code. S6 has to
  settle it together with the above: either a command gives the turn up while it waits for the
  allowance, or local reduction may retire a command that is only waiting (its progress is saved
  and it resumes).
  *Phase 578, second round:* sync that keeps three places busy without a gap can no longer hold a
  command for good: after ten seconds of waiting a history request takes the last free place, once
  in ten seconds (the operator's "Yes, after 10 s", 2026-11-29). A command under such sync goes at
  one request every ten seconds, so a long one still holds the turn for a long time (21 requests
  took 3.5 minutes in the test). What the paragraph above says about a service that keeps refusing
  is unchanged.
  *Phase 580:* S6 was built without settling this, on its brief (which moved it to S7 and forbade
  changing how a command runs). The new rule makes it newly reachable: automatic commands now start
  under steady typing, where staged handoffs from two lanes and sync's use of the allowance are
  highest, so a command is likelier to hold the turn longer, and local reduction, which starts in
  the next quiet, waits behind it. S7 has to measure it; the choice above is still open.
  *Phase 583 (S7, lab):* under two devices typing a card every 0.4 s, each command held the turn
  for its whole length (0.5 to 31 s) and waited at most 1 ms for it. Of 39 saves over two runs,
  four waited for a staged handoff (1, 182, and up to 26 ms) and three went again. No floor or
  last-place grant fired, so the long holds under heavy sync were not reached. Local reduction
  never ran, so nothing waited behind a command. The open choice above stays open; this lab gives
  it no reason to bound the wait.
  *Codex's review, 2026-11-29 (phase 595):* if a bound is ever added, it must cancel the command's
  lifetime and settle the one pending operation before it releases the turn; restarting a partly
  finished Create would bring back the earlier defect.
- **HIST-SAVE-INTERRUPTS-REDUCTION — each history save interrupts a local-reduction preparation
  running beside it** (phase 575, at review; read, not measured). A save's custody refresh
  replaces the stamp a reduction preparation checks (`retentionAuthority`), so the preparation
  ends as interrupted and is tried again. Before phase 575 a command held the storage queue, so a
  preparation waited for all of it and was interrupted once at the end; now a Create interrupts
  it at each of its six saves, spread over the command. A preparation already yields to any
  foreground storage task, so this may cost nothing in practice. It matters only once automatic
  service history runs on a device that is also reducing; measure it at S6 or S7. *Phase 578*
  changes nothing here: the same saves, spread over a longer command at 0 ms.
  *Phase 580:* a sequence paused between two commands shows `waiting`, not `running`, so automatic
  local reduction may now run between two commands of one sequence (before, they ran back to
  back). Neither starts while the other runs. Measure at S7.
  *Phase 583 (S7, lab):* not reached. Local reduction made no attempt on either device in 18
  minutes of steady typing, because it waits for ten quiet seconds. So no preparation was
  interrupted, none waited for the turn, and none ran between two commands. To measure this, a run
  needs pauses in typing, or local reduction needs a bounded start of its own (see the new entry
  below).
- **AUTO-HIST-STATUS-WAKES-REDUCTION — every status change of the automatic history scheduler
  wakes local reduction** (phase 580, read, not measured). `accountReceive.ts` calls local
  reduction's `refresh` on each such change, though reduction reads only whether a history command
  is running; and reduction counts a wake during its own attempt as a new event, so it tries a
  transient refusal again (`automaticLocalRetention.ts`). This is why phase 580 added no status
  field naming what holds a start. A fix would refresh reduction only when the history scheduler
  enters or leaves `running`; it changes when reduction retries, so it needs its own step and test.
  *Phase 583, measured:* under steady typing the history scheduler switches between idle and
  waiting at nearly every write, as the durable condition flips. That is 61 to 89 status changes a
  minute per device, each a refresh of local reduction.
  *Phase 584:* the look after a delay adds one running-to-idle change of the scheduler's status
  per Create, so one more wake of local reduction.
- **HIST-INSTALL-HOLDS-WRITING — installing an admitted snapshot holds writing for seconds on
  every device** (phase 583, measured in the lab). About 2 s after the service announces an
  admission, each device's receive lane installs the snapshot in one foreground storage task. That
  took 1.6 s and 3.3 s for snapshot 1 (0.38 MB) and 3.1 s and 5.2 s for snapshot 2 (1.6 MB), on
  unreduced ledgers of 5,400 and 14,400 records or more. Card saves wait behind it, and the
  compose field stays read-only, so keys typed then do not show. This is the operator's
  "unskippable pause on user input" from automatic maintenance: typing does not cause it, the
  admission does. It goes past the 1.5 to 2.2 s the operator accepted for now. Measure it on a
  reduced device; then consider installing in slices or beside writes.
  *Measured in [phase 588](development-evidence/2026-11-27-post-release-repair/588-snapshot-install-hold/README.md),
  not built.* A short lab scenario reproduces it (manual Create on A, Verify on B, both typing a
  card every 0.4 s, about 1.5 minutes per admission): after a 148 KB admission, cards took up to
  2,535 ms (A, 15,230 saved records) and 1,218 ms (B, 6,423) from their turn to the page; on
  reduced devices (about 1,400 records) up to 379 and 568 ms; with a 1.36 MB snapshot on reduced
  devices up to 2,114 and 2,184 ms. The page is idle meanwhile: it waits for its input queue,
  which the install holds because it uses the fenced handoff. Almost all of the install is the
  readback after the commit: the incremental ledger does not extend over an installation record,
  so the device re-checks every saved record (0.44 s at 1,400 records, 0.9 s at 6,400, 2.1 s at
  15,200, 3.2 s at 17,000). What must have no write in between is the witness-to-commit span,
  which the storage queue keeps exclusive, not the page fence; and, on the fold path only, the
  unsent-writing check through the commit (phase 550), which does need the page fence. Options:
  **P** install through the prepared handoff that receipts use, the fold path still fenced; same
  checks and storage task; amends the scope line of the 2026-10-12 prepared-handoff design
  ("History installation retains the original fenced path"); a lab-only prototype took the
  small-snapshot hold under 110 ms; sync both ways still waits 0.6 to 4.2 s per install. **I** an
  incremental readback over installations (a verification change; would also shorten the sync
  hold). **R** local reduction under steady typing (reduced installs still hold 0.6 to 2.1 s).
  **C** input cuts the install before its commit (never installs under steady typing). The
  coordinating session chose to have P built next as a patch for the operator to sign or refuse;
  the operator has not ruled. Not measured: a phone, a network delay, the fold path under P,
  30,000-record devices.
  *Built in [phase 591](development-evidence/2026-11-27-post-release-repair/591-snapshot-install-prepared/README.md),
  awaiting the operator,* who let it be finished ("Let's let it finish") and approves it by
  committing its patch. An installation that does not make a reduction due goes through the
  prepared handoff, as a receipt does; one that would (the fold) is redone fenced. In the short lab
  scenario (small snapshot), cards after the admission took at most 95 / 111 ms unreduced, 108 /
  102 ms reduced and 115 / 117 ms at 50 ms (bounds 145 to 254 ms), where the base took 2,535 /
  1,218, 379 / 568 and 2,601 / 938 ms; nothing typed was lost and both devices installed. One
  card on each device took 189 ms (bound 156) about half a second before the installs of the
  reduced run; cause not established, the lab gate is to run again. Typing is freed; the rest is
  not. **What it leaves:** the install's single storage task still holds the storage queue for
  its whole length (0.6 to 4.2 s in phase 588), so sync waits both ways and the page is durable
  later; phase 593's design is about that. **The fold path stays fenced,** so a reduced device
  whose snapshot cut lies in retired history still holds input for that install. **Not
  established:** a phone; 150 ms; the gate for a larger snapshot; the fold path on a really
  reduced device; a real authority adoption between the readback and the final apply.
  *Phase 593, design and prototype, not built:* option **I** has a design that meets the operator's
  bar in the evidence gathered ([design](account-install-readback-design.md),
  [record](development-evidence/2026-11-27-post-release-repair/593-install-readback-design/README.md)). The readback after an installation extends the verified view over the two
  new rows instead of re-checking every saved record; while an installation is among the added
  rows, any refusal falls back to the complete check, which gives the verdict and the error. A
  build-time prototype agreed with the complete check in every generated case (275 small and
  163 real-size unreduced, 11 reduced, including fold-due installs, own-publisher receipts and
  receive-side stream conflicts), and all 13 wrong variants were caught. Node, readback only, today against the prototype: 100 against 19 ms at 1,400 records, 460 against 88 ms at 6,400, 1,100 against 206 ms at 15,000, and 533 against 54 ms on a reduced device of 1,722 records. It amends four recorded lines (the 2026-10-09
  "cold-checks the new state", the 2026-10-10 eligibility rule, and the history fallback kept by
  patch 405 and phase 567). It shortens the storage hold P leaves; the installation's own
  verification and the cuts' own-stream rebuild stay. The operator has not ruled.
  *Codex's review, 2026-11-29 (phase 595):* no new route to lost or doubled writing in phase 591;
  it recommends committing it. The test it would add first: a really reduced device whose cut lies
  in retired history, lacking a card, typed into during the install, with zero installation commits
  while the fold is blocked.
  *Phase 594 (the full lab gate on phase 591's code):* typing is no longer held by an install. After
  each of three admissions (0.31 to 1.24 MB) the compose field was never read-only (phase 583: up to
  5.8 s) and cards in the 20 s after stayed inside the gate's bounds: at most 397 / 315 ms and
  342 / 330 ms after the first snapshot (cards took about 150 to 175 ms at the median just before),
  1,405 / 1,677 ms after the 1.24 MB one (about 810 ms before, on pages already slowed by a full day).
  The storage task is as long as before (3.6 to 3.8 s on A with about 18,000 saved records, 1.9 s on
  B with about 9,000; 6.2 and 4.0 s for the 1.24 MB snapshot), and the page waited 109 to 143 ms for
  the final step of the small ones, 413 and 722 ms for the 1.24 MB one. Not measured: that final step
  on a page that is not already slow; a larger snapshot without long cards (phase 594's part C was not
  run).
- **AUTO-HIST-HINT-RESTARTS — hints that change nothing restart a paused sequence** (phase 583,
  measured). The session renewal and the notification re-subscription each call the scheduler's
  `hint`. A device's own catalog change hints that device too. Each ends a paused sequence, and
  the next command waits for a fresh inspection and another minute. In the lab that happened twice
  per run, besides the own-change restarts. A hint should end a sequence only when the catalog
  changed.
  *Built in phase 592 (flag off).* A hint still asks for an inspection, but before a paused or
  continuing sequence's next command that inspection (a recheck) is compared with the answer the
  command was chosen from (sequence, pending state, this device's own saved snapshot, a pending
  or saved snapshot too large to install). The same, the command follows at once, in its place
  and after the wait it had done; different, a new sequence starts from the recheck, as before.
  A renewal, a re-subscription and this device's own change (which the command's own answer
  already shows) no longer cost a minute. Left: one pending snapshot still cannot be told from
  the next at the same sequence (phase 571's limit), so a snapshot discarded and made again
  between two looks continues a paused Verify, which verifies the new one, as a fresh inspection
  would; a prune by another device changes nothing the inspection shows. Each recheck is still
  one inspection (two signed reads); a catalog-only read would make it cheaper (AUTO-HIST-H1's
  open item). Not re-measured in the lab.
  *Measured in phase 594's lab gate:* no needless restart in either run (phase 583: two a run). Of the
  hints that met a paused sequence, the recheck found the catalog changed three times (each time the
  other device's snapshot pending, so Verify replaced a Create that would have been wasted) and
  unchanged once (a Prune went on in place, but 5.2 s past its minute: the recheck took the minute).
- **LOCAL-REDUCTION-NO-BOUNDED-START — local reduction never runs under steady typing** (phase
  583, measured). It needs ten quiet seconds. A device whose person never pauses that long never
  reduces: 18 minutes, no attempt. Phase 580 gave history a bounded start for the same reason.
  Doing the same here waits on AUTO-HIST-STATUS-WAKES-REDUCTION.
  *Phase 588:* reduction also shortens a snapshot install's readback (0.44 s at about 1,400
  records against 2.1 s at 15,200), but a reduced install still holds the page 0.6 s (small
  snapshot) to 2.1 s (1.36 MB) at the base, so it does not settle HIST-INSTALL-HOLDS-WRITING alone.
- **CARD-RENDER-LARGE-DAY — a day holding very long cards slows every card's showing** (phase 588,
  lab, not traced). After two cards of 250,000 characters on the active day, each new card took 95
  to 145 ms at the median from its turn to the page with nothing else running, against 35 to 38 ms
  before. Probably rendering; the page's main thread showed no gap over 200 ms.
  *Phase 591:* not only the active day's rendering. With the two 250,000-character cards two days
  ahead (not rendered), cards still took 90 to 107 ms at the median from their turn to the page,
  against 34 to 35 ms before the cards were added.
  *Phase 594:* short cards do it too, on the active day. Typing a card every 0.4 s on both devices,
  the median card went from 31 ms to 291 ms after 6 minutes, about 1 s after 24 and 1.9 s after 38
  (about 5,900 cards on the day); the page's main thread showed stalls of 250 to 490 ms. This makes
  the automatic history gate unreadable past the first minutes of a run.
- **INSTALL-READBACK-CONTINUATION — build the readback continuation over installations** (phase
  593's design; not approved).
  If the operator approves the design: about 45 lines in `incrementalAccountLedger.ts`,
  `accountReceive.ts` (the continuation closure) and `localBaselineReuse.ts`; the comparison and the
  wrong variants become tests (real-size case beside `test/ledger-real-size/`); a lab run of the
  snapshot install (phase 588's harness) after phase 591, to see what the storage hold becomes.
  Optional with it: mark the reference audit due after an extended installation.
  *Codex's review, 2026-11-29 (phase 595): the design must be revised first.* With compaction and an
  install in one change the prototype refuses a store the complete check accepts, and its fallback
  does not run. Limit the quick path to an unchanged prefix followed by exactly the two expected
  rows, send anything else to the complete check, and keep the paired comparison as a permanent
  test against the real owner, reduced and joined owners included.
- **LEDGER-CONTINUATION-DELIVERY-CONFLICT — the continuation refuses rows the complete check
  accepts after a delivery conflict.**
  Found in phase 593, existing behaviour, not caused by the design. After the service refuses an own
  position it had accepted (a delivery conflict), the next appended peer receipt is refused by the
  continuation ("Inbound acceptance contradicts outbound decision") while the complete check of the
  same rows accepts them: the continuation runs the sync-state check on the receive state after the
  self-receive projection, whose observed cursor already includes the accepted positions, and the
  complete check runs it before the projection (`accountSyncState.ts:17-31`, `:47`;
  `accountReceive.ts:930-938`). The owner then closes where a cold open would succeed. Reached only
  after a service contradiction. Reproduced in all four small ledgers of the phase 593 comparison.
  For the operator's Codex review.
  *Codex's review, 2026-11-29 (phase 595):* reproduced. Repair: fall back to the complete check
  when that delivery conflict already exists; keep the conflict and its accepted prefix; do not
  relax the peer's check. A disputed device should report the same state warm and cold.
  *Repaired in [phase 598](development-evidence/2026-11-27-post-release-repair/598-delivery-conflict-replay/README.md).*
  The verified delivery conflict selects full replay, including when the current append first
  establishes it. The four original comparisons now agree on the full view and indexes.
- **COVERAGE-SAME-IDENTITY — the coverage proof accepts a saved update whose text differs under
  the same Yjs identifiers.** *decision.*
  Found in phase 593, existing behaviour, the same for both checks. A saved update row whose
  inserted text was changed ("peer text" saved as "peer tdxt") is accepted as covering the received
  original, because applying the original to the saved document changes nothing when its item
  identifiers are already present (`inboundLedger.ts:631-664`). At the storage layer every row is
  sealed with authenticated encryption, so such a row cannot come from the disk without the key;
  the ledger check's input is the decrypted rows. Worth a decision on whether the ledger should also
  compare received originals byte for byte with the saved rows.
  Publisher binding and recovery now have one design entry below (phase 631).
  *Codex's review, 2026-11-29 (phase 595):* a stronger case. Two updates with the same identifiers
  and different text, both kept byte for byte, give different documents by order, and the check
  accepts both. Comparing whole rows would refuse honest compaction. Its direction: detect
  incompatible overlaps where independently evidenced edits and retained content first meet, on
  struct identity, placement and comparable content, and name the conflict. A separate change with
  replay and compaction controls. No such collision was seen in an account.
  [Phase 599 design](development-evidence/2026-11-27-post-release-repair/599-coverage-same-identity-design/README.md) proposes checking overlapping
  item identities before merging away evidence. It records the legitimate UTF-16 split and
  deletion cases, the fallback and cache boundaries, and the controls required before activation.
  The operator adopted this evidence boundary. The test-only reference and owner captures are complete.
  The [phase 602 design](./development-evidence/2026-11-27-post-release-repair/602-retention-pre-deletion-design/README.md) specifies both pre-deletion checks. The [phase 603 dry run](./development-evidence/2026-11-27-post-release-repair/603-retention-candidate-dry-run/README.md) exercised both checks on the actual planner candidate before reservation. The [phase 604 Account compaction design](./development-evidence/2026-11-27-post-release-repair/604-ordinary-account-compaction-guard/README.md) keeps saved-only observations at their original keys unless the projected cold reader has an exact surviving copy. The [phase 605 dry run](./development-evidence/2026-11-27-post-release-repair/605-ordinary-compaction-dry-run/README.md) compares the actual merged frame and exact surviving inputs before reservation, including a conflicting receipt that arrives later. The [phase 606 comparator measurements](./development-evidence/2026-11-27-post-release-repair/606-fast-coverage-comparator/README.md) evaluate a faster test path against the reference. Production enforcement and compatibility for existing inconclusive baselines remain separate open items.
- **Identity contradictions — prevention and repair (phase 631, review B6/B10).** Two authenticated publishers, or two positions from the same publisher, can supply incompatible writing at the same Yjs clock. A receipt proves which device sent an envelope. The product currently chooses random writer identifiers per session, and `validateBody` verifies the actor, bounds and Yjs framing without binding a writer identifier to its publisher. Receivers with different arrival orders can therefore preserve different writing. The coverage check can prove the disagreement while leaving responsibility and the correct text undetermined. [Reopen example](development-evidence/2026-11-27-post-release-repair/630-conflict-reopen/README.md).
  - **Prevention.** Decide how to bind newly authored writer identifiers to a device at acceptance. Specify what the receiver can verify, what the service could verify while content remains encrypted, how copied historical structs are distinguished from new claims, how existing undeclared identifiers remain readable, and the CPU, storage and wire cost per update.
  - **Repair.** Specify how a device can safely resume editing after an unattributable contradiction. Until then its previously shown writing opens read-only and can be exported. Specify the evidence for identifying and removing a device at fault, and the behavior when that evidence is insufficient. Settle the disputed edit consistently across devices, account for later honest writing on the stopped stream, and preserve and export local-only edits before changing their dependencies. Include the case where later writing depends on a disputed edit (the legacy AX! case). Design a durable authenticated, reader-fenced local evidence record for future refusals, including offline reopening and service pruning while the service holds the only remaining copy. Define how a new or recovering device replays disputed history and how snapshot creation, verification and pruning avoid choosing a side silently.
  - The operator keeps this plan on the backlog independently of enabling automatic history (2026-11-30).
- **HIST-SNAPSHOT-IDENTITY — repaired for creating and verifying new snapshots ([phase 884](development-evidence/2026-12-26-encrypted-crdt-convergence/hold/884-snapshot-check.md), corrected in [phase 886](development-evidence/2026-12-26-encrypted-crdt-convergence/hold/886-review.md)), and before pruning, whichever build made the snapshots ([phase 887](development-evidence/2026-12-26-encrypted-crdt-convergence/hold/887-before-pruning.md)), not released. Open: recovery and adding a device.**
  *Found by the second review, repaired in phase 887:* updated devices that built on an older snapshot
  pruned without reading the originals it covers. *Not covered:* originals pruned already, an older build
  that prunes by itself, and uploads under a key that the pruning device never had. *Known cost:* reading
  about 2.8 MiB more for each 1,024 uploads. Half of it only guards a rare case.
  *Third review, repaired in [phase 889](development-evidence/2026-12-26-encrypted-crdt-convergence/hold/889-review.md):* two failed reads could
  hide a stream, and uploads after the latest snapshot were not compared. The service now signs where its
  surviving uploads begin. **Update the service before the app**, or automatic pruning waits.
  *Adding a device, phase 886:* with accepted `B!` and the producer's own unsent `A` at one identifier, the
  handoff drops `A` without a notice, and the new device deleting that `B` also deletes the producer's `A`.
  The earlier finding follows.
  A service snapshot can cover two conflicting edits, keep one and let pruning erase the other.
  Found 2026-12-26 in [phase 879](development-evidence/2026-12-26-encrypted-crdt-convergence/hold/879-lost-evidence.md),
  on the development branch, with a forced identifier collision. The Repair entry above already asks how
  snapshots can avoid choosing a side silently. This records that they do choose one today.
  Two devices uploaded different letters under one Yjs identifier. The application's own functions for
  creating and verifying a snapshot both accepted that history. Each replays it in the same order, so both
  dropped the same letter and agreed. A second snapshot and a prune then left neither original readable, and
  the honest deletion of the missing letter deleted the surviving one.
  The block decided on 2026-11-30 stops snapshot work only on a device that has already noticed the
  contradiction. Nothing in the replay itself looks for one.
  *Candidate:* compare each accepted original with what the replay already holds, in the one function that
  creating and verifying share (`readHistorySource`, `src/crdt/historySource.ts`), and refuse both on a
  contradiction. No stored format or message changes. *Before building:* measure the added time and memory
  on a deep account, use the rules of phase 599 so honest compaction and splits still pass, and say what a
  person sees when service history can no longer be shortened. *Not covered:* an account whose latest
  snapshot already hides a contradiction.
  *[Phase 881](development-evidence/2026-12-26-encrypted-crdt-convergence/hold/881-commands.md):* the app's
  own Create, Verify and Prune do this on a reduced device, and Create does it on an unreduced one after
  reopening. One device had noticed and stopped the publisher. After the others pruned, healthy writing no
  longer reached it. On reopening it installed their snapshot, and when that had kept the other letter the
  workspace opened read-only from then on. The candidate refused Create and Verify in a test build, passed
  the 210 history tests it was run with, and added about 40 ms of document work at 4,096 positions on one Mac.
  *[Phase 883](development-evidence/2026-12-26-encrypted-crdt-convergence/hold/883-existing-rules.md):* account
  recovery replays the same way (`src/crdt/recoverySource.ts`) and also kept one letter without a notice.
  Refusing there would shut a person out after losing every device. Recovery should go on, keep the losing
  original readable and say so, which needs its own design. By reading, adding a device replays the same way.
- **REDUCED-INCOMING-IDENTITY — repaired for incoming uploads in [phase 888](development-evidence/2026-12-26-encrypted-crdt-convergence/hold/888-reduced-device.md), corrected in [phase 889](development-evidence/2026-12-26-encrypted-crdt-convergence/hold/889-review.md), not released.**
  A reduced device now refuses the upload, stops that stream and shows the approved notice. A contradiction
  saved before the update is still found only by the next reduction, which now shows the approved sentence
  and stops making and pruning snapshots. Such a device stays editable until a contradiction can be repaired
  (operator, 2026-12-26), as an exception to the read-only ruling of 2026-11-30. The repair itself is the
  Repair entry above. The earlier finding follows.
  *Before the repair:* a device that has reduced its local history accepted a conflicting upload without noticing.
  Found 2026-12-26 in the same [phase 879](development-evidence/2026-12-26-encrypted-crdt-convergence/hold/879-lost-evidence.md),
  on the development branch, with a forced collision. An unreduced device refused the upload, stopped that
  publisher and showed the notice. A reduced one saved it, moved past it and showed nothing.
  `incomingIdentity` (`src/crdt/accountReceive.ts`) returns early for a reduced store. Phase 634 limited
  its check to unreduced devices on purpose. The 2026-11-30 decision that a contradictory stream stops is
  therefore not met on a reduced device, and reduction is automatic. By reading, the released build
  `be7cc88c4` behaves the same way. It was not run.
  *Candidate:* build the same comparison for a reduced store from its saved snapshot and the records after
  it. The saved snapshot kept the insertions in every reduced case tried. *Before building:* measure
  opening time and memory on a deep reduced account, decide what an inconclusive saved snapshot does
  (2026-11-30: it must not block opening), and repeat phase 634's cases on a reduced store.
  *[Phase 881](development-evidence/2026-12-26-encrypted-crdt-convergence/hold/881-commands.md):* the evidence
  survives, because the next local reduction compares the saved snapshot with later uploads and refuses. That
  refusal does not stop snapshot work, and the device can no longer reduce its local history.
- **SYNC-STEADY-TYPING-BACKLOG — under steady typing on two devices, cards reach the other device
  later and later** (phase 583, lab, with or without a command running). With a card every 0.4 s
  on both devices, the median arrival went from 2.5 to 4.5 s in the first minute to 11.8 to 13.4 s
  by minute 17. Not history's; its cause is not established.
  *Phase 594:* the same in both full runs: arrival on the other device had a median of 9.9 s (0 ms,
  40 minutes) and 7.4 s (50 ms, 19 minutes), at most 44.9 s and 31.6 s, with or without a command.
  The lab's account service runs in the harness's process, which stalled over 100 ms 417 times in the
  40-minute run (longest 2.0 s) and also drives both browsers; that may add to it, and to typing.
- **HIST-REPLAY-REQUEST-EXPIRY — repaired in [phase 597](./development-evidence/2026-11-27-post-release-repair/597-replay-request-expiry/README.md).**
  The phase 595 clock-jump control reproduced an expired replay request. Accepted-position reads,
  carried-source fetches and previous-checkpoint fetches now rebuild and sign the unsent request
  inside its pacing admission if signing exceeded ten seconds or the clock moved backward.
- **HIST-PACING-LIMITS — what history's pacing cannot promise sync** (phase 578, by design and
  measured on a fake clock against the service's own budget; amended in its second round). The
  device keeps a conservative estimate of the session's allowance, not an exact copy. History
  takes only what the estimate shows sync does not need (it leaves 60 units, and starts only while
  at most two of the four places are taken), with two exceptions, both floors: once a history
  request has waited a second it may take a unit sync wanted, at most once a second; and once it has waited ten seconds it may take the last free
  place (at most three in flight), at most once in ten seconds (the operator, 2026-11-29: "Yes,
  after 10 s"; ten seconds is the coordinating session's judgement). Under sync that alone uses
  the whole allowance (16 a second), sync is refused about once every ten seconds (56 to 57
  refusals in a ten-minute command, none failing; sync keeps 15.5 of its 16 a second); at 15 a
  second, never. Under sync that keeps three or four places busy without a gap (a request a second,
  each 3.25 s), history goes at one request every ten seconds and sync was not refused in the test;
  sync that wants a fourth place at the moment history's one is out would be. A sync burst of more
  than 60 units while a command runs can also be refused. Every background request is checked again
  when it is about to be sent and held back if sync took the places meanwhile. What the estimate
  cannot see, each of which can cost a sync refusal: other clients of the same login session
  (rotation resume, enrollment); a request the device stopped that the service is still working on
  after ten seconds (the service frees its place only when that work settles,
  `account-service/scoped-http.ts`, which a client rule cannot close); the time between the device
  sending and the service counting; the service's process-wide ceiling; a deployed service with
  other numbers. Each shows as 429s, which empty the estimate. The two floors' intervals are the
  dials if the operator wants history slower and sync safer, or the reverse.
  At phase 578's review the coordinating session added two more. While batch reads that carry one
  read each keep coming faster than four a second, the estimate stays at its floor (a batch is
  charged four whatever it carries) and history gets the floor's one request a second though the
  service is not short; giving back the reads a batch did not start, when it is answered, would
  close that. And the estimate starts empty, so a command started in the first seconds after an
  owner opens goes at the floor's pace: Check history or Create pressed right after opening takes
  2 to 4 s longer than before, and the packaged `history.spec.ts:24` 15.5 s where it took 6.6 s.
  Starting the estimate at the reserve would remove most of that and could, after a reload in the
  middle of a catch-up, cost sync a refusal. Not ruled; the operator's to choose, and S6 has to
  keep it in mind when it changes when the scheduler starts.
- **HIST-PRUNE-END-SEND — a card typed on the busy device in the last moment of its prune reaches
  the other device about 2 s later** (found in phase 578's lab; at the base too). In two tip runs
  the service accepted it 1.8 and 2.0 s after it was typed, with no paced wait and no 429; at the
  base, with cards every 1.4 s so that one fell at the end of the prune, 1.8 s and 2.8 s to the
  other device. Earlier labs never typed on the busy device during a prune. Probably not the
  service's prune transaction alone: in one tip run the prune's reply had arrived 24 ms before the
  card was typed (in the other it arrived 8 ms after). Cause not looked into; candidates are the
  command's last save and custody refresh, and local reduction refreshed as the command ends.

### Document growth

- **DOC-COMPACTION — the document never discards deleted content.** Every limit above is reached by
  document state, not by visible text: a 142 KB export was already heading for the 1.33 MiB
  snapshot limit. Compacting the document would break the rule that each snapshot covers the one
  before it, so it needs its own baseline type and a decision (TRD §10.4). A device offline across a
  compaction cannot merge structurally; the shapes discussed were a grace window in which the
  service keeps the pre-compaction snapshot, the returning device re-expressing its unsent edits on
  the compacted document, and rescuing older edits as plain text for the person to place.

### Long text in one action

Phase 548 made a long card save in slices and made every other oversized action a refusal instead of
a stall. What it left:

- **TEXT-CEILING — built in phase 581.** The operator decided on 2026-11-12 to lower the
  one-action text ceiling from 1,048,576 characters to 256 KiB, for after the next release. One new
  compose or paste now carries at most 262,144 UTF-16 units (256 Ki units), and over it the page
  says "That text is over 262,144 characters, too long for one action. Split it into smaller cards,
  or paste it into a card in parts." (sentence awaiting the operator's approval). Saved text and
  writing from another device are not bounded. Measured in headless Chromium at the ceiling: both
  single-byte and three-byte text take longer than the 15 s aimed at (figures under TEXT-SAVE-COST
  and in the [record](development-evidence/2026-11-27-post-release-repair/581-text-ceiling/README.md)).
  *2026-11-29, the operator,* shown the timings and asked whether to keep 262,144 or lower it to
  180,000: "Keep 262,144". Told the sentence still awaited approval: "it's fine, i approve". The
  number, the unit and the sentence are settled.
- **TEXT-SAVE-COST — saving sliced text costs the square of its length.** Each 1,000-unit slice
  forks the workspace history and re-encodes the whole remaining text (read from the code; the
  split between the two is unmeasured). Measured in phase 548:
  200,000 characters took 14.5 s in headless Chromium; 1,048,576 single-byte characters took 114 s
  in Node; 696,000 three-byte characters had not finished after 23 minutes. Pastes always had this
  cost. Nothing shows progress while it runs.
  *Phase 581* measured one compose of exactly 262,144 units once each in headless Chromium on the
  packaged build, one device, a loaded shared Mac: 18.9 s for single-byte text and 30.9 s for
  three-byte text (786,414 UTF-8 bytes). Both are over the 15 s TEXT-CEILING aimed at; a 256 KiB
  byte bound would allow 87,381 three-byte characters. A paste into a card at the ceiling, a
  phone, and the second device's receiving time are not measured.
  At review, with nothing else running, one compose each: 262,144 characters 18.9 s single-byte and 29.7 s three-byte; 200,000 characters 11.2 s single-byte and 17.4 s three-byte; 160,000 characters 7.5 s single-byte and 11.1 s three-byte.
- **TEXT-REDO — Redo of a card or paste over 16 KiB is refused.** Undo removes a long card in one
  step and Redo cannot bring it back, because Redo restores stored history as one change. Before
  phase 548 that Redo stalled the device. Fixing it needs a sliced Redo or a larger update limit.
- **TEXT-GOALS-COPY — copying or moving many short Goals lines whose total is over 16 KiB is
  refused**, although it could be split per card. Duplicate, Done for now, merge, split and Next to
  Goals over 16 KiB are refused because a crash between slices would leave a broken state; a
  two-phase form could lift that.
- **TEXT-STUCK-UPDATE — a page already stuck on an older build cannot update itself.** "Reload to
  update" fails while that build's queue is blocked. The person has to press Discard pending input
  (the draft stays in the field) or close every window. The stuck input lives only in memory.
- **TEXT-OTHER — smaller observations.** Slices never end inside a surrogate pair, but a combining
  accent or a joined emoji can be divided, so another device may briefly show a broken glyph while
  slices arrive. A crash between slices keeps the slices saved and loses the rest, as for a paste.
  Filing a long unfiled card to Goals takes the same refusal path and is untested. In reference mode
  a refused action still emits an empty two-byte update.
  The ceiling's sentence (phase 581) counts UTF-16 units as "characters": an emoji counts as two,
  so text full of emoji is refused below 262,144 visible characters. `src/editor/admittedText.ts`
  keeps its own 1,048,576-unit insert bound with a developer message; that surface is used only by
  tests and browser harnesses, not by the app.

### Returning to the app and start-up

- **WARM-BYTE-COMPARE — compare stored bytes on return in place of a full baseline replay.**
  *decision.* On a reduced device the first load after a return decrypts and replays the whole
  baseline. The threat the invalidation answers is stored bytes changed in place by something
  outside the app while timers were stopped; a byte comparison with already-verified memory answers
  that, and the unreduced path already works this way. Amends the wording of the 2026-10-12
  decision. After phase 545 the remaining cost was 0.4 to 2.2 s per return in Node at 2 to 8 MiB;
  decide after measuring on a device.
- **WARM-REAL-SUSPENSION — invalidate only after a real suspension.** *decision.* A freeze or resume
  event, a heartbeat gap, or hidden longer than the audit interval, so a quick tab switch on desktop
  skips the re-read.
- **START-ONE-OWNER — verify saved history once on a normal open.** *decision.* Phase 555 measured
  the temporary custody owner's pass at 5.48 s of an 11.08 s open (49.5%) on the 3,000-position
  original device that has not reduced, and 4.64 of 8.66 s on its joined device. The one-owner path
  was not built: on a device that has not reduced, that pass is the only place the fallback
  inbound-coverage branch runs at open, and the required control "cold replay refuses missing or
  changed content" (Q-01, 2026-09-12) asserts both coverage branches refuse there. Choose: amend
  that control, or build one owner and keep the fallback coverage check once at open on the live
  verified census (estimated a few hundred ms, unmeasured), or keep the pass
  ([record](development-evidence/2026-11-11-release-repair/555-startup-pass-a/README.md)).
  *2026-11-28 (phase 574's survey):* this is worth less than it looked. At 2,000 positions an
  unreduced original device opens in 6.1 s (the two passes 2.9 and 2.8 s), and the same device
  after local reduction opens in 0.43 s (0.17 and 0.04 s); a joined device 5.1 s and 0.45 s. The
  released build reduces by itself, so the saving applies only until a device's first reduction
  completes, or where reduction does not complete: the affected account as last reported, and a
  freshly recovered device ("Recovered-device local reduction"). Not measured: a reduced device
  that has written since its reduction.
  *2026-11-29, the operator's answer:* keep both passes and put the effort into reduction
  completing ("this seems like the right call"). They asked whether a likely case exists where
  reduction can never happen, such as a phone used alone for weeks. From reading the code: a
  device's local reduction waits for no other device, so that case does not keep the phone
  unreduced today; it would once automatic service history is on if the producer's saved step
  still parked reduction (AUTO-HIST-DECISIONS, the one item still open).
- **START-JOINED — the second slice of the start-up fix.** A joined device's pre-verification
  (`src/crdt/joinedAccount.ts`) has the same shape as the original device's and needs its own change.
  Also deferred: streaming one encoded state to the page in place of paged records, and marking the
  semantic audit due at open.
- **CATCH-UP-REDUCED — a reduced device still catches up more slowly than an unreduced one.**
  After phase 549 kept the completed background replay, a returning reduced device at a 300 ms round
  trip took 135.5 s where an unreduced one took 90.1 s with a similar amount of its own writing; a
  run that sent 1 position of its own instead of 22 took 65.5 s. The remaining gap is not the
  background replay; per-position cost on a reduced device is the likely cause (unmeasured). The
  device's own card-membership repair sends change catch-up time about twofold.
- **CATCH-UP-NO-VIEW — input or suspension that interrupts the background replay's index pass leaves
  no warm view**, so the next load, possibly a foreground one, replays in full. Queued work no
  longer causes this after phase 549; input and suspension still can.
- **CATCH-UP-LAB-RTT — the lab runs with no round-trip time**, so its catch-up figures understate a
  phone's. The 150 s catch-up of investigation 16 did not recur at phase 548 without a delay (24 to
  28 s) and never finished in 180 s with 300 ms; the phase 549 record has both.

### Sending

- **SEND-FURTHER — steps that amend recorded decisions or are large.** *decision.* Only if the
  queued send-path fixes miss their target (a sent position at 3,000 positions within 1.2 times the
  cost at 300, and under about 250 ms). A delivery-scoped speculative check in place of a whole-view
  clone (phase 143). Skipping the unchanged-load byte comparison or giving the plaintext one owner
  (phases 142 and 409). Limiting the adoption erase to dropped buffers (phase 142). Structural
  sharing in the ledger extension (large). A semantic-oracle trigger proportional to history, with
  no full re-read on every interruption (phases 416 and 417). A shape check once per storage task
  (2026-10-12). Measured at phase 554 on a device that has not reduced, after F1 and F1b, the slope
  from 300 to 3,000 positions is 1,299 ms per sent position; by timers that partly nest, the shape
  checks are 265 ms, the speculative check 280, the compares 342 (unchanged-load 228, prefix 114),
  the adoption erase 144, selection clones 123, the expected-position chain 73 and source selection
  58. F2 and F3 reach at most about 250 ms of it, so the target needs these steps too.
- **SEND-ROW-BOUND — resolved in phase 567.** Past 32,768 rows, 32 MiB of record bytes, 32,768
  logical rows or 32,768 sources, a device lost its ledger indexes and every ledger change ran the
  complete check: six per sent position and two proposal fallbacks, minutes per card on the
  affected desktop (35,379 rows), and phase 539's hold parked new cards while a reduction attempt
  ran. Phase 567
  ([record](development-evidence/2026-11-27-post-release-repair/567-ledger-index-bounds/README.md)),
  approved by the operator on 2026-11-27, removes the four bounds and replaces them with nothing:
  on a signed 44,900-row, 34 MB ledger a sent position runs no complete check and no proposal
  fallback. What remains: a sent position still costs more as history grows (about 0.6 s of
  validation at 44,900 rows and 2 s at 72,000 in Node; SEND-FURTHER); the opening check is a
  complete check (16 to 17 s at 44,900 rows in Node) and so is each background reference audit
  (about 9 s there, since it reuses remembered signature results; every 256 rows, 1,024 positions
  or 5 minutes, yielding to input), which such a device did not run before because every change
  was already a complete check; nothing runs the owner itself past 32,768 rows in a test, so the
  affected desktop is the first observation of it; a device still stays on the complete check for structural reasons
  (counter version 1, receipt extents without a proof-byte observation, `LEDGER=reference`), where
  the hold still applies; and a history installation or an own-publisher receipt still takes one
  complete check, which rebuilds the indexes. Not yet seen on the affected account.
- **SEND-REDUCED-300 — a reduced device's 300-position seed costs 266 ms per sent position**, against
  190 ms at 1,000 and 3,000, because its shape check takes 84 ms per send instead of 15 (phase 554,
  both builds). Not investigated; it is the one size where the reduced device misses 250 ms.
- **SEND-PROMOTION-HEX — every send re-serializes the promotion marker and hex-encodes it to compare.**
  *unmeasured.* `assertCurrent` in `src/crdt/accountSpool.ts` runs before every submission and in
  publication checks. It builds the promotion payload, which carries the genesis and catch-up
  checkpoint ciphertexts as hex, re-parses the genesis and unhexes the catch-up ciphertext, then
  hex-encodes the whole payload (about four characters per ciphertext byte, no bound on the total)
  only to compare it with the copy taken at open. Phase 559 made the encoding about eleven times
  cheaper; comparing the bytes, or a digest kept at open, would drop it and the re-parse.

### Local history reduction

- **REDUCE-FURTHER — steps beyond the slice-budget change (phase 556 built A and D).** *decision.*
  Shrinking the fenced save from history-plus-saved-work to history-plus-slice, which amends the
  exact authenticated readback decisions (phase 127). Counting only input jobs for "Input is
  waiting to be saved.", or moving progress saves off the page's input queue as before the
  2026-11-08 release, which amends phase 187. A continuous pass with background saves. Measured
  remainder after phase 556 (Node probe, own-plus-peer pairs): saves are constant (0 or 1) and full
  inventory reads 8 at every size, but a reduction needing more than one slice still pays one extra
  attempt's setup, one fenced save and the journal's per-check bookkeeping. At 1,024 pairs that is
  15.8 s against 10.9 s uncached (1.44 times by wall clock, 1.88 by CPU); at 2,048 pairs 1.22 to
  1.24 times by wall and 1.47 to 1.51 by CPU, against the stop condition of 1.5 times at every
  size. The uncached pass's coverage stage was quadratic (one whole-document fork and comparison per
  content row); phase 557 checks rows a batch at a time with the same verdict per row, and that
  stage is now 94, 194 and 458 ms at 512, 1,024 and 2,048 pairs (the pass 9.6 s at 2,048, from
  33.5 s). What remains of the uncached pass is its verifying stage (7.3 s at 2,048, 76% of the
  pass), mostly linear crypto-bound work plus a quadratic term from one Yjs transaction per content
  row while building its receipt-coverage document (about 1.6 s at 2,048 in the probe's fixture,
  which has one Yjs client per own position), and a building stage that grows about four times per
  doubling (0.7 s at 2,048, 3.2 s at 4,096 on the phase 556 source; not profiled). The ratios above
  were measured against the phase 556 uncached pass. Re-measured once at phase 557's review, a
  sliced reduction takes 7.0 s at 1,024 pairs and 15.8 s at 2,048 (from 15.8 s and 43.3 s), which
  is 1.81 and 1.71 times the new uncached pass by wall clock and 2.08 and 2.16 by CPU: the extra
  attempt's setup and its save cost about the same seconds as before (3.1 s and 6.6 s) on a
  lower floor, so the 1.5 times stop condition is no longer met at either size.
  Also from phase 556's review: a device whose grown slices are all cut advances only by its
  two-second slices and loses a grown slice between each pair, so it is slower than before that
  phase (not measured; a cut could instead require more saved plain slices before growing again);
  and a first slice capped by the window has no margin for its save (phase 564 reserves it: the
  last measured save, else the attempt's setup).
- **REDUCE-CYCLE-REPEAT — every attempt re-reads every row and re-hashes every saved receipt.**
  *decision.* Phase 556 change D decrypts every row each attempt, and the journal re-hashes every
  saved input before its first fresh check, so a cycle's setup grows with history and with saved
  work (lab, ×100: verify before the first miss grew from 0.6 to 1.7 s over 156 cycles). Phase 564
  sizes windows to it but does not shrink it. Options: E from investigation 10 (saves of O(H +
  slice), amends the exact authenticated readback decisions); checking saved receipts lazily at use
  instead of re-hashing all of them; keeping the opened rows of a run across its saved slices
  (crosses phase 187's rule that read evidence expires with its task).
- **REDUCE-PROGRESS-LINE — reduced by phase 565 to what remains.** The History panel now names the
  step of three, the share of checking done across passes (saved results plus the active pass's
  fresh ones, never re-reads) and the pass, about how long the step and the whole reduction have
  left (from this run's measurements, "estimating" until there are some), what is saved while
  paused, any fall as checking to be redone, and when it finished. What remains: *measured, phase
  565.* The census total behind the percentage was exact to one result on the unit fixture and
  about 10% high on the lab seed, and can be low when a source capsule holds several updates; it is
  not checked on the live devices. Estimates are optimistic while a cheap family of checks runs
  ahead of a slower one (replay r06: about five times early on), and the pass after a cut is sized
  with the last budget though the owner keeps it to the plain target. A reduction whose counter is
  already v5 verifies without the journal and shows no percentage. Not run online, at phone speed
  or past 32,768 rows.
- **LONG-OPERATION-PROGRESS — the same kind of progress on other long operations.** *started: history
  commands in phase 579.*
  Phase 565's display (which step, saved progress, about how long the step and the whole have left,
  only from what the device measured, never zero, falls shown) covers local history reduction
  only. Candidates, by the coordinating session's reading (the operator asked for this on
  multi-step operations in general and has not named these): creating and verifying a service
  history snapshot (History snapshots and pruning; *built in phase 579 as the plan's step S5, for
  every history command; the operator approved its sentences on 2026-11-29*), catching up after
  time away (Returning to the app and start-up; catch-up), and opening. Each needs its owner to report counts and a total it
  can stand behind; the additional device replay's progress (decision of the phase recorded at
  transport commits `e31b5eaf` to `465c5e07`) shows stage counts with no time or overall
  percentage, by decision, and would be amended.
- **BANNER-NOT-INPUT — "Input is waiting to be saved." shows with nobody typing.** It shows whenever
  the page's admission queue holds a non-flush job (`admissionQueue.ts`, `pendingItems`): each
  reduction progress save and commit (through the page's input queue), and for about 0.1 s at every
  routine receive pass (lab, phase 564: every 16 to 18 s on an idle online device). Related to
  REDUCE-FURTHER's "count only input jobs". *Phase 574's survey:* at a routine pass the notice
  shows for 2.3 to 2.7 ms (an empty handoff, 11 messages each way); during a reduction commit it
  shows for the whole commit, and there it is true (REDUCE-COMMIT-FENCE). *Phase 585, at the
  base:* during a reduction commit the notice showed for the whole 598 ms fence (606 ms on screen)
  while six keys waited, so there it was true. A 2 ms flicker followed about 270 ms after the
  fence ended, 126 ms after the last key; its cause was not traced.
- **REDUCE-COMPACTION-STALE — content compaction can discard saved reduction progress.** *code,
  not observed.* The admission queue compacts content after 128 changes and 750 ms of idle; a
  compaction rewrites rows below a saved preparation checkpoint's prefix, so the next attempt reads
  the checkpoint as `stale` and starts over, without any message.
- **REDUCE-MAX-CHUNKS — after about 255 saved slices the rest of a pass cannot pause.**
  `PREPARATION_MAX_CHUNKS` = 256 chunks and deltas. Past it the journal is full: nothing more is
  kept and the pass runs to the end in one attempt. If priority-only work cuts it there, the device
  parks with "History maintenance was interrupted by other work on this device and had no saved
  progress to resume from…" until new history or Check again. Phase 564's real-owner test reached
  157 attempts held to the 2 s floor at its small history; phase 564 removes the floor offline and
  sizes windows online, which makes this rarer, not impossible.
- **REDUCE-WINDOW-LIVENESS — an attempt that never ends now defers routine polls, or parks
  sending, without limit.** *review, phase 564.* Phase 564 removed the ceiling on the window before
  a run's first save, on the operator's rule that a limit may delay reduction but not prevent it.
  The old ceilings were also what let routine sync resume under an attempt that hung. A running
  attempt that neither saves nor ends would now keep routine idle polls deferred, and on a
  full-check device keep new envelopes parked, until the workspace is reopened. Hints and the
  notification stream still arrive and input still cuts the attempt. No hang is known. A repair
  would grow the window only while the attempt shows it is alive, which first needs every stage to
  report (building, installing and readback report nothing while they run).
- **REDUCE-HOLD-RESIDUAL — a held window can still recur once per history change** when every window
  is cut short (phase 546, by design). Also noted: a device on the full check holds sync while
  offline, and other fenced callers (history install, authority adoption, the "Check history" dry
  run, manual install and replace) still meet the busy-handoff refusal.
  *Phase 591:* the history install is no longer a fenced caller except on the fold path; it now
  holds the one handoff slot as a prepared flight, so the other fenced callers still meet the
  busy-handoff refusal while an install runs, as they do behind any receipt.
- **HEX-DECODE — `lowerHexBytes` and `unhex` cost about 6.4 ns per byte** (53.7 ms at 8 MiB,
  214 ms at 32 MiB in Node). After phase 559 that is most of what remains of a large baseline
  decode: about 100 of 185 ms at the 32 MiB read bound, about 15 ms per decode at the 8 MiB write
  ceiling, twice per baseline load. Held because `lowerHexBytes` parses peer- and service-supplied
  input, so a replacement needs its acceptance set proven exhaustively (every pair of characters,
  chunk boundaries, non-ASCII), and the saving on this build's path is small. `unhex` has the same
  loop plus a regular expression; its large callers are checkpoint ciphertexts, which a create
  re-parses four to five times. Options measured at phase 559:
  - the string through `TextEncoder.encodeInto` in 32,768-pair chunks, then a 65,536-entry pair
    table: 22.7 against 51.4 ms at 8 MiB with no extra memory, which meets that phase's build bar;
  - the same without chunks: as fast, but triple the peak;
  - a nibble table on `encodeInto`: 1.3 times faster;
  - `Uint8Array.fromHex`: 25 times faster, but not in the es2022 target, and it accepts upper case.

### Account service

- **SVC-ERROR-CLEARS — scope the error-path cache wipes** in `account-service/delivery.ts`,
  `discovery.ts` and `successor.ts` to the failing publisher. Held to be shown to the operator
  separately from the history-route scoping, which phase 553 built. They still clear every account:
  phase 553's quarantine test shows one refused read retiring every tip.
- **SVC-PRUNE-OWN-TIPS — keep the pruned account's own verified tips across a prune.** *decision.*
  At 35,000 positions the first post-prune mutation took 8.333 s, of which 6.822 s was the fresh ledger check. [Phase 679](development-evidence/2026-11-27-post-release-repair/679-post-prune-catalog/README.md) measured successful cold inspection with that retirement intact.
  Phase 553 retires them, as the 2026-10-11 policy requires, so that account's devices re-verify
  each stream once after every prune. A prune keeps each stream's count, witness and chain
  commitment (receipts carry the original hash), so the tips would stay valid, and the commit
  fence still refuses any capture whose served bytes changed. Needs a separate operator amendment.
- **SVC-PRUNE-COMMIT — make a prune's commit proportional to changed rows.** Today it captures and
  re-encodes every blob and checkpoint inside one synchronous transaction, so every request waits.
  Medium, and it needs security review because it is the destructive operation.
- **SVC-MUTATION-TIME — a history publish, admit, discard or prune verifies every ledger from its
  first row, so its time grows with the service's rows for the account** (phase 572, raised at its
  review). *Current result (phases 672–679):* first publish/admit after restart took 7.151/6.719 s at 35,000. First prune committed in 22.360 s. A warm prune converted 56,000 rows before expiry, and 60,000 was the first sampled failure. [Capacity and limits](development-evidence/2026-11-27-post-release-repair/678-prune-capacity-and-reconciliation/README.md). The following timings describe earlier revisions. *Phase 670:* [prepared receipt verification and cold-prune timing](development-evidence/2026-11-27-post-release-repair/670-prune-receipt-verification/README.md). *Phases 666–669:* publish, admit and prune now reuse a complete physically matched prefix. Cold verification, the final comparison and first-time receipt conversion still scale with depth. Discard retains the original check. [Repaired timings and remaining cost](development-evidence/2026-11-27-post-release-repair/669-service-mutation-remeasurement/README.md). *The original measurements were in-process; the affected account's service size is not known. The [phase 642 scoped HTTP measurements](development-evidence/2026-11-27-post-release-repair/642-http-history-deadlines/README.md) distinguish client timeouts, later commits, and expiry during prune.* A history
  read starts from the verified tip; these four never do (they take plain captures, by reading
  `account-service/historyCheckpoint.ts`), and that is older than phases 570 to 572. Phase 572's
  builder measured, in-process on a desktop: a publish or admit took 1.1 s at 2,207 uploads and
  about 17 s at 35,000 with nothing else running; a prune 2.3 s at 2,207 with nothing landing and
  65 s at 35,000 with a card every 50 ms (alone at that size: not measured). The HTTP route ends a
  reply at 10 s; the work goes on and can commit only until the request's signed expiry, which the
  packaged client sets **30 s** ahead (`HISTORY_EXCHANGE_REQUEST_LIFETIME_MS`; 60 s is only how
  far ahead a verifier accepts an expiry), and the service checks that expiry again just before it
  commits. So at 35,000 service rows a manual Create or Verify would lose its reply and may still
  commit, and a prune that takes 65 s cannot commit at all: that run committed only because its
  harness held the service clock still, so it shows the proofs converged under traffic and not
  that such a prune finishes. A longer HTTP timer alone does not fix that. *Phase 578:* pacing
  waits only before a history request is signed, so it never eats into that 30 s, and a mutation
  refused for capacity is now signed afresh and sent again instead of ending the command. Since
  its second round an exchange checks progress before its expiry is created as well as after
  signing, and one whose check after signing takes more than 10 s is built afresh instead of sent
  (Codex found a 31 s progress read expiring a signed exchange unsent). *Corrected in phase 576
  from Codex's review of phases 572 and 573; this entry said "60 s lifetime", which was the
  coordinating session's error.* Codex asks that timely completion through the real route stay
  open for large histories before automatic maintenance is relied on there. **What is not known:** how many rows the service holds for the affected account.
  The 35,000 came from that account's desktop, which had 35,379 saved records on the device; the
  coordinating session used it as the size to measure, and it is not the service's count. The
  operator pruned that account's service history on 2026-11-27, so its commands did finish then.
  First: one timed Create or Prune on the affected account by the operator, or the number of
  uploads the service holds for it, read by the operator. Then, if the time is near 10 s: let a
  mutation start from a verified tip or a kept complete census (security review), or give this
  route a longer timer. Bears on prune's 10 s deadline, which was never put to the operator, and on
  automatic history at size (AUTO-HIST-APPEND-ROUNDS).
- **SVC-CENSUS-PROOF-BYTES — a census continuation shares its proof byte arrays with its
  caller** (Codex's review of phases 572 and 573, low; read by the coordinating session in phase
  576, not run). A completed census returns accepted and refused proofs as `Uint8Array` values
  and keeps the same maps for a continuation (`account-service/delivery.ts` 899, 1036), copying
  the maps but not the arrays. In Codex's two-row fixture, zeroing a returned proof and then
  continuing left the continuation and a fresh full census agreeing on count and final
  commitment and differing in that proof's bytes; the stored row was intact. No current
  checkpoint caller writes those bytes. When that interface next changes: keep the
  continuation's evidence private, or hand the caller a detached copy of the proof it asks for,
  and add the two-row regression.
- **SVC-WORKER-TIPS — verification in a worker.** Only if measurement still shows saturation after
  SVC-ERROR-CLEARS and SVC-PRUNE-COMMIT.
- **SVC-OPS — deployment values in the infrastructure repository.** The API container requests 100m
  CPU with no limit; the WebCrypto thread pool is at its default of four.
- **SVC-NO-LOGS — the operator declined request and cache-wipe logging on the service**
  (2026-11-11). Evidence for service behaviour comes from counters in tests and what a device shows.
- **SVC-SIGN-IN — the desktop sign-in failure during the phone's maintenance is unexplained.** The
  text recalled, "Account verification could not finish", exists only in a file nothing imports.
  Likely a census-bound step gone cold after the phone's cache wipes, or the device's own
  four-request budget (unmeasured). Phase 553 removes the history route's wipes; the error-path
  wipes (SVC-ERROR-CLEARS) remain. The pod's restart count for 2026-11-08 would show whether it was
  killed.
- **SVC-SNAPSHOT-HEX — the service's ledger snapshot hex-encodes every row on every comparison.**
  *unmeasured.* `snapshotBytes` in `account-service/delivery.ts` turns each row's submission and
  response into hex, and `unchanged()` builds it twice for about 15 routes. Each submission is at
  most 512 KiB, but the total grows with rows since the last prune and has no bound. Phase 559 made
  the per-row encoding about eleven times cheaper; the walk over every row remains.

### Tests and tooling

- **TEST-BROWSER-BASELINE — `pnpm test:local-baseline` is required by the release policy, is not in
  CI, and failed on main** since the owner moved into a Worker. A repair exists uncommitted on
  another branch. Until it lands, phase 542's larger carrier has no real-browser coverage.
  Phase 575 moved the anchors of `test/local-baseline/history-handoff.ts` (its test-bundle probe of
  the history handoff, which would otherwise fail to build) to the new write's turn and changed its
  expectations to match; it was not run.
- **AUTO-HIST-PLAN-REVIEW — S1 and S3 are to be built to the outside review of 2026-11-28, not to
  the lab prototypes** (`plan-review-codex.md` in the phase 569 record; the operator asked for a
  review of the plan before coding). The review keeps the order and the approach. **Service (S1):**
  a real upload arriving during a publish, admit, discard or prune is safe, and the released app
  is unaffected by the older heads in the reply; but the prototype ignored witnesses, so with a
  witness missing from the database it published and pruned where today's code refuses
  (reproduced by the reviewer on the real service fixture; no lost writing shown). Build instead:
  the exact witness for every unchanged stream; for a stream that grew, proof of a valid extension
  from the captured rows to the current ordinal, commitment and witness under the same authority
  (verified outside the write transaction, its endpoint compared inside), otherwise today's retry;
  the relaxed rule for the four mutations only; streams compared by publisher, not by position.
  Controls owed: both missing-witness cases, a joined publisher's first upload, an appended
  refusal, a competing prune, loss of the grant at commit. *Built in phase 570* to these points,
  with each control (`test/account-history/proved-append.test.mjs`, and
  `append-size.node.mjs` by hand at 2,207 covered uploads); not deployed, security review
  pending. Still open from the review's service part: reads (`read`, `source`) keep the exact
  comparison, so steady uploads can still exhaust a read's four attempts (seen in-process with
  an upload about every 20 ms; not at the lab's 0.4 s), and the final comparison still reads the
  whole history in the write transaction (held 20 to 54 ms at 2,207 uploads on a desktop;
  the 1.5 to 2.2 s moment the lab saw is not this, and its cause is still not established).
  **Device (S3):** (1) the existing retry
  (`afterReceivedHandoffs`) runs the whole command again when receiving is busy, which in a split
  command can start a fresh Create after an admission committed (reproduced; Resume recovered): a
  busy write must wait for its own reserved turn and never start over, and an uncertain admission
  must never become a new Create; (2) a fence of `handoff`, `base` and `expectedRecord` does not
  see local reduction retiring the read era, manual commands are counted (`historyFlights`) but
  not excluded from each other or from reduction, and membership installation writes its marker
  before it replaces `base`: use an owner-scoped command lifetime that is retired before an
  authority handoff can yield, and per-owner arbitration for every manual and automatic entry;
  (3) an authority change needs the scheduler's recoverable account-moved outcome (phase 568),
  not a refusal that halts it; (4) stopping the command must reach the waits for pacing, tokens
  and capacity, and a request already sent must be reconciled, not assumed lost; (5) key copies
  are bound to the owner and the command and erased on every exit (phase 569 covers the window
  while the opening step hands them over). No corrupt baseline, stale membership or lost writing
  was observed for the device findings; they are gaps in the argument.
  The review's row 2.4 (this device's own saved writing entering Create, so a peer's newly
  committed writing could enter early) is gone with phase 571: Create no longer reads own writing,
  and a verifying device requires the snapshot to equal its own replay.
  *Device findings built in phase 575* (security review pending, not released): (1) a write that
  meets a staged receive handoff waits, outside both queues, for it to be applied and then takes
  its place in the storage queue at that moment and runs once; nothing runs a command again as a
  whole (`afterReceivedHandoffs` is gone), and a lost admission reply is reconciled by Resume;
  (2) one history command or local baseline change at a time per owner, first come first served,
  and an owner-scoped lifetime retired synchronously by membership installation, successor
  adoption, device removal, a rotation's handoff, a failed custody refresh and both local
  reduction sites before they can yield; (3) a retired command ends as `HistoryAccountMoved`
  (`raced`); (4) every new wait stops on the owner's close and on retirement, and a stopped
  request no longer waits out login access or another request's grant; (5) key copies are erased
  on every exit through the new waits. Each has a unit case and a recorded variant that fails it
  ([evidence](development-evidence/2026-11-27-post-release-repair/575-history-command-beside-sync/README.md)).
- **HIST-SNAPSHOT-CONTRACT — new snapshots are to hold exactly the uploads a second device
  checked; built in phase 571.** (First recorded here as not shippable until HIST-NEVER-PAIRED-RECOVERY
  was answered; investigation 571j showed that finding was the test's own timing, so it is withdrawn.)
  *Built:* Create builds from the accepted replay alone; the verifier also requires the proposal
  to equal its own replay (`sameDocState`), refusing with its own code and sentence
  (`history-unaccepted-writing`, wording not yet seen by the operator); the scheduler parks a
  Verify or Resume refused that way; no service or format change
  ([evidence](development-evidence/2026-11-27-post-release-repair/571-exact-history-snapshots/README.md)).
  Still open from this entry: one run of the released build against an updated device; the
  deleted-content limit (HIST-DELETED-CONTENT-GAP). During the update, a released device's snapshot
  is refused when its local merge holds a change beyond the signed cut, even if that change uploads
  before the other device verifies; the remedy is a fresh snapshot at a cut that covers it. The text below is as written before the build.
  (the operator, 2026-11-28: "ok yes, we're adopting the updated direction,
  reversing the previous two yesses"; `docs/decisions.md`). Today the producer merges its own
  local document into the snapshot (`createHistoryCheckpoint`) and the verifier checks only that
  nothing it replayed is missing (`admitHistoryCheckpoint`), so a second device will certify a
  snapshot holding edits, deletions included, that the service never accepted. To build, as the
  next phase, before S3 (investigation 571i, filed in the phase 570 record): Create builds from
  the accepted replay alone, which removes the own-writing storage step, its pin and
  `readNativeHistoryLocal`; the verifier requires `sameDocState` with its own replay; no service
  or format change. Tests owed, each failing on today's code: an extra deletion, an extra
  insertion and rewritten content are refused; an exact snapshot is admitted; the producer's
  unsent edit is absent from its snapshot, survives the producer's own install and reduction,
  uploads afterwards and reaches the other device; a snapshot built on an older one inherits what
  that holds; the mixed-version cases. Four packaged specs prove "came through the snapshot" by
  blocking the producer's uploads and must be redesigned (`history.spec.ts` case 2, both
  `recovery.spec.ts` cases, `membership-connection.spec.ts`, `receiver-compatibility.spec.ts`).
  What it costs, which the operator accepted: an edit that existed only on a device lost, wiped
  or removed before upload, or on a device whose sending has stopped for good, is no longer
  rescued by a snapshot that device made. Not yet put to the operator: the sentence for a named
  refusal ("holds writing that was not accepted": discard on the device that made it, then create
  again), and one run of the released build against an updated device before release. P-8 item 3
  becomes true and enforced for new snapshots; `docs/account-history-management.md` (the
  sentences about owners adding their originals) and `docs/TRD.md` near 1453 need amending then.
- **HIST-HANDOFF-UNSENT — the add-a-device handoff still carries the source device's unsent
  writing into shared state** (the operator, 2026-11-28: "Ok to leave the add-a-device handoff
  for now, but I'll want that on the to-do list we have going"). When a device is added, the
  existing device builds the handoff snapshot from the accepted replay merged with its own local
  document (`src/crdt/replacementCheckpoint.ts`, through `prepareNativeReplacement`), and every
  later history snapshot lists it as a source. So a faulty or compromised source device can still
  change what other devices restore through that snapshot alone, which is what
  HIST-SNAPSHOT-CONTRACT closes for history snapshots. It is a manual step the person starts on
  the device in their hand. Closing it is separate work on the add-a-device flow: build the
  handoff from accepted writing only and have the joining device, or a second existing one, check
  it; the same own-writing read also still runs unreduced there (see AUTO-HIST-LOCAL-UNREDUCED).
- **AUTO-HIST-S1-REVIEW-FIXES — the service change (phase 570) is not to be deployed until its
  security review's fixes land** (Codex, 2026-11-28, filed in the phase 570 record as
  `security-review-codex.md`; the coordinating session read the code for each point and agrees).
  (1) Required: a publisher's ledger quarantine lives in the verification owner's memory and is
  consulted when a mutation verifies that ledger, not when it commits; since phase 570 another
  device's upload mid-way no longer starts the mutation over, so it can commit against a ledger
  quarantined in the meantime. Re-check every publisher the mutation used, synchronously, inside
  the final transaction, with a test of that in-flight ordering, with and without an upload.
  (2) The eighth proving round's proof is discarded: count the budget in proofs and allow one last
  comparison. (3) The continued census accepts a warm census's result, whose maps cover only the
  suffix: make its input obtainable only from a complete verification of that ledger, bound to its
  publisher and authority. (4) From the coordinating session's review: when the append view cannot
  be built, fall back to the exact comparison. The next phase. Reads being starved by steady
  uploads is separate (AUTO-HIST-PLAN-REVIEW).
  *Built in phase 572, not deployed; the security review of these fixes is pending.* (1) Every
  mutation re-checks quarantine inside its final write transaction, after the comparison and
  before the seal, the grant and any write, for the original device's ledger and every publisher
  it verified, including those that never published; this also refuses the no-upload ordering the
  code before phase 570 committed. Reads already re-check at their commit, unchanged. (2) At most
  eight proofs an attempt, then one more comparison that can commit (nine write transactions at
  most). (3) A continuation takes only a `CompleteLedgerCensus`, bound to its account, stream and
  authority object. (4) The exact comparison when there is no append view; no capture can produce
  that case. Still open before rollout: the security review of these fixes, and the service rollout.
  *2026-11-29:* Codex's review of phases 572 and 573 is filed in phase 572's record
  (`correctness-review-572-573.md`; it calls itself a correctness review and keeps both repairs)
  and acted on in phase 576. Asked whether the hold on deploying phases 570 and 572 stands, the
  operator answered "hold can be lifted". The service rollout is theirs and has not been reported
  done.
- **AUTO-HIST-APPEND-ROUNDS — the service's bound on proving appends is a judgement, unmeasured at
  the affected account's size** (phase 570; raised at its review). A publish, admit, discard or
  prune now looks up to 8 times per attempt, 4 attempts, each look proving what landed during the
  last; it gives up with `state-changed` only if an upload lands in every one of 32 rounds. A
  round took 24 to 47 ms at 2,207 uploads on a desktop, in-process. Each round still serializes
  the whole history, so its length grows with the ledger: perhaps 0.4 to 0.75 s at 35,000 rows
  (an estimate by proportion, not a run), which a card every 0.4 s could keep up with. The
  operator's rule is that a limit comes from measurement and may slow this work but never block
  it. Measure a round at 35,000 rows; then either bound the rounds by the request's lifetime in
  place of a count, or stop re-serializing the whole history each round. Reads have the same
  exposure and no relief yet (AUTO-HIST-PLAN-REVIEW).
  *Phase 572 (not deployed; its security review is pending):* the budget is now at most 8 proofs
  and 9 write transactions an attempt (the last proof is compared), 32 proofs and 36 transactions
  a request. Measured in-process on a desktop, a card every 50 ms: a round took 23 to 44 ms at
  2,207 uploads and **0.39 to 0.60 s at 35,000 rows**, most of it synchronous serialization of the
  whole history, which blocks the service's event loop; there the prune still committed on its
  first attempt, in four rounds, but took 65 s in all (the verification before the rounds), and its
  commit held the write transaction 0.87 s (a publish or admit 0.32 to 0.42 s). Building that
  account took 227 s. Not measured: typing at a card every 0.4 s at 35,000 rows. The remedy above
  is still open.
  *At that phase's review:* "the affected account's size" in this item's title is the coordinating
  session's mistake. 35,000 is about what the affected desktop holds in saved records on the
  device (35,379); how many rows the service holds for that account has not been read
  (SVC-MUTATION-TIME). The measurements stand as measurements at 35,000 service rows.
- **AUTO-HIST-LOCAL-UNREDUCED — the own-writing step is unmeasured on an unreduced device**
  *Closed for history commands in phase 571* (they no longer read this device's own writing); the
  measurement is still owed for the add-a-device handoff, which keeps the read (HIST-HANDOFF-UNSENT).
  (raised by the outside review, 2026-11-28). After S3 one storage step still holds the queue for
  its whole length: reading this device's own saved writing. The lab timed it at 0.14 to 0.21 s on
  reduced owners. On an unreduced device it reads the journal and content, authenticates the
  ledger and replays the document inside the step; the affected devices had 32,644 and 35,379
  local records. Measure typing to durable, delivery both ways and completion on a representative
  unreduced history before the lab gate (S7); a remote arrival time alone does not show it.
  The exact-snapshot step (HIST-SNAPSHOT-CONTRACT) removes this read from history commands, so
  the measurement is then owed only for the add-a-device handoff, which keeps it.
- **TEST-HISTORY-SPEC-FAULT — the history spec's second case fails at the base** *Repaired in phase
  571:* the fault and an observer now run in the page's Workers and report through the Worker's
  console, and the interrupted installation is the producer's own, so the case runs to its end.
  Found while repairing it: the joined device's session can end right after it verifies a snapshot
  (the page returns to the account chooser), which also stopped the old case (TEST-JOINED-SESSION-ENDS).
  As first found (in phase
  569). `test/packaged-account/history.spec.ts` "two native device owners independently admit
  snapshots and keep two-way delivery" times out at line 136 waiting for its page-side IndexedDB
  fault (`historyFault.aborted`), at `5dcce8a60` and after phase 569. Likely cause, not
  investigated: the installation it interrupts runs in the Account Worker, which a patch of
  `IDBObjectStore.prototype.add` in the page does not reach. Not in CI.
- **HIST-RECOVERED-EPOCH2-RECEIVE — a recovered never-paired account stops receiving with an integrity
  refusal** (found in phase 571; cause established by investigation 571j). What a person sees on the
  recovered browser: Sync shows "Receiving: blocked", "Reason: receive:integrity" and a "Retry
  receiving" button that fails again. Their writing still shows and still uploads; nothing is lost.
  Cause: a recovered device's receive context always uses baseline kind `content-checkpoint`
  (`src/crdt/joinedAccount.ts:652`), and inbound verification refuses that kind below epoch 3
  (`src/crdt/accountInbound.ts:167`, `(baseline.kind === 'content-checkpoint' && (!input.history ||
  a.tip < 3))`); a never-paired account's recovery is epoch 2 (`account-service/lostDeviceRecovery.ts`
  creates `p.epoch + 1`). Paired accounts recover at epoch 4 or later and pass. It is in the release
  (`dc6003f2d` has the same line) and is unchanged by phase 571. It clears once another device is
  added and the app is reopened (571j, run F). The fix is inbound verification, so it is
  security-sensitive and gets its own phase and review; 571j's one-line relaxation was a probe, not a
  proposed fix. History of this entry: it was first filed in phase 571 as HIST-NEVER-PAIRED-RECOVERY,
  "recovering an account whose only device was never paired restores none of its writing unless a
  snapshot carried that device's own document". That premise was false: the packaged test's waits
  caught the app's automatic uploads, so the two edits it called accepted were never accepted; with
  the test waiting for real acceptance, recovery from exact snapshots restores them (571j).
  Phase 573 fixes the self-read on this branch. Both the preceding and repaired readers reopened
  the same reduced stores. The old build still reports its receive refusal after rollback.
  [Implementation and focused checks](./development-evidence/2026-11-27-post-release-repair/573-recovered-device-receiving/README.md).
- **Recovered-device local reduction.** In phase 573, immediately after successful direct and
  paired-account recoveries, the predecessor's local reducer returned `durable-attempt` with
  confirmed writing. *Phase 582:* the recovery ceremony keeps its progress in the device-approval
  slot for good, and the reducer's check knew only an additional device's own enrollment, so a
  recovered device never reduced, across reloads and later device approvals. The check now counts
  a retained recovery settled when its own verified outcome, key sealed, is exactly the authority
  the active installation was installed with; the record stays in place. Built, security review
  owed before release (the operator, 2026-11-29: "i'll do codex reviews in bulk before release");
  the operator approved the rule as written on 2026-11-29. Still open: enrolling a
  further device from a reduced recovered device, rotation and a second recovery after reduction
  were not run; the browser cases called the reducer directly, not through the automatic
  scheduler; the History panel's sentence for a held reduction still names only a snapshot, an
  approval or a removal; nothing ran on a phone.
- **HIST-DELETED-CONTENT-GAP — snapshot equality does not compare content deleted on both sides**
  (found in phase 571, by test). `sameDocState` falls back to comparing both documents normalised
  through a collecting Yjs document, which keeps deleted items' identifiers and lengths and drops
  their content, so a proposal that rewrites only text the verifier's replay also holds deleted is
  admitted. Nothing in the product shows deleted content today. The same normalisation keeps an
  honest proposal admissible when its deleted text is held as placeholders, so a plain
  non-collecting comparison would refuse honest snapshots (variant V10 in the phase 571 record).
  Closing it needs a comparison of deleted content where both sides still hold it.
- **AUTO-HIST-REFUSED-PARK-IDENTITY — the scheduler cannot tell one pending snapshot from the next**
  (phase 571, by design and test). A Verify refused for unaccepted writing is parked until an answer
  shows another catalog sequence or pending state. A snapshot discarded and made again between two
  of this device's looks gives the same answers, so it is verified only once the state changes or
  the scheduler reopens. Fixing it needs an identity of the pending snapshot in the owner's answer.
  Phase 575 keeps the park exactly as it is: the owner's refusal and the scheduler are unchanged,
  and `test/automaticServiceHistory.test.ts` passes unchanged apart from its wiring text.
- **TEST-ACCEPTANCE-WAITS — packaged tests took "a submit reply came back" as "this text was accepted"**
  (found in phase 571 by investigation 571j; repaired there for the five packaged history files).
  After an account opens, the app first uploads small automatic changes, so the first reply usually
  answers one of those. `test/packaged-account/devices.ts` now has `watchSeals`, `acceptedText`,
  `underCut` and `unsentText`, which tie a text to the service's decision row whose stored envelope
  carries it. Other browser specs that refer to `/account/delivery/submit`
  (`test/packaged-account/generation-retry.spec.ts`, `non-overlapping-sessions.spec.ts`,
  `test/device-enrollment/flow.spec.ts`) were not audited.
- **TEST-JOINED-SESSION-ENDS — a joined device's session can end right after it verifies a snapshot**
  (found in phase 571 in the packaged history spec; not investigated). Sometimes within about 0.15 s
  of "Verified snapshot 1 is saved." the page returns to the account chooser, and once it did so
  again right after reopening. The page's fallback for an unexpected storage closure does this.
  Not seen in every run.
- **TEST-RECOVERY-SCHEMA — two `test/account-recovery` node cases fail on the service's schema
  number** (found in phase 568, which does not touch the service). `commit.test.mjs` ("schema 22
  requires an explicit upgrade…") and `login.test.mjs` ("schema 23 upgrade is explicit…") expect
  the upgraded store at schema 25 and read 26. Nothing in hosted CI runs them. The repair is
  probably the expected number, after checking that the upgrade to 26 preserves what each case
  asserts.
- **TEST-PACKAGED-FLAGS — the packaged browser tests run a build without the released flags**
  (noticed in phase 574's survey). `pnpm build` leaves local reduction and range receive off; the
  released build compiles in retention with its automation and resume, the incremental ledger,
  coordinated batches and range receive (the table of compiled values in
  `docs/account-release-repair-publication.md`). So the five packaged files most phases run
  "after `pnpm build`" do not exercise the released configuration unless a phase sets the flags
  itself, as phase 573's comparison did. Decide whether the packaged config should build with the
  released flags, or run both. Phase 582's `test/packaged-account/recovered-reduction.spec.ts`
  needs a send-cost build with the released flags in `RECOVERY_REDUCTION_BUILD` and skips without
  it, like the upgrade-and-rollback spec; `pnpm build` compiles no reducer. So it runs only when
  someone sets that up.
- **TEST-RECOVERY-HEAD-CHECK — no case shows which check refuses an out-of-date recovery read**
  (phase 576). With the membership-head comparison in the read loop removed
  (`account-service/lostDeviceRecovery.ts` 578 to 583), a request prepared before an admission is
  still refused `state-changed`, so "a competing valid membership head invalidates recovery read"
  passes either way. Another check answers first or as well; which one was not looked into. Either
  the comparison is a second line that nothing exercises alone, or a case needs a request whose
  attempt is still eligible while the head has moved.
- **TEST-RECOVERED-EMPTY-READ — the packaged empty-read check can pass before the owner has
  accepted that reply** (Codex's review of phases 572 and 573, low; read by the coordinating
  session in phase 576, not run). `test/packaged-account/recovered-receive.ts` records the empty
  page in the route handler before forwarding it, then checks for any successful receive time and
  no integrity notice, both of which can already hold from the read before. The non-empty check
  is stronger, and `test/recoveredSelfRead.test.ts` verifies an empty reply directly. To
  strengthen: observe an owner completion that belongs to that final empty read; delaying the
  reply should keep the assertion pending. No failure to process an empty page was seen.
- **TEST-RECOVERY-READ — resolved in phase 576. One `test/account-recovery/read.test.mjs` case
  failed, at the release too** (reported by Codex in phase 573; traced by the coordinating
  session). *Cause, from Codex's review and confirmed by a probe: the case never checked its
  admission, which was refused because the publisher stays quarantined in that service process,
  so the membership head it expected to have moved had not. It is now two cases, each asserting
  admission's answer; the file passes 9 of 9.* As first filed: "a competing valid
  membership head invalidates recovery read; corrupt accepted history cannot be hidden" deletes a
  service row, restores it, admits a device and expects `state-changed`; the service answers
  `unavailable`. It fails the same way with the service and protocol files as at `8e17c2dbe`
  (before phase 572), `36b7c39d2` (before phase 570) and `60413e4c8` (the release merge), so the
  service change did not cause it. Cause not established; possibly the quarantine that outlives
  restored bytes, which would make the case's expectation stale. Nothing in hosted CI runs it, and
  phases 570 and 572 did not run this file.
- **TEST-LEDGER-CONTROLS — `test/incremental-ledger/controls.test.mjs` fails and nothing runs it**
  (found in phase 567). Its "late" fault anchor occurs twice in `src/crdt/verifiedRecords.ts`
  (lines 215 and 228 at `49b41e631`), so its fixture build refuses. It is in neither CI nor
  `package.json`. Its three controls (stale success after abort, late reinstatement, a changed old
  row classified as an append) have no other home; the repair is to name which of the two sites
  the fault belongs to.
- **TEST-LIVENESS-ANCHOR — six `test/account-liveness` cases fail** (found in phase 570, which
  does not touch what they measure; the same at its base `36b7c39d2`). Five stop at "Unsupported
  function anchor": `test/account-liveness/instrument.mjs` treats every variable named `state` in
  `src/crdt/accountReceive.ts` as a function to instrument, and that file has non-function ones
  (the same declarations are there at phase 568). The sixth, `service-cache.test.mjs` with a
  64 KiB checkpoint, counts 116 signature checks between a cold and a warm inbound read where it
  expects 105. Not in CI; the `pnpm account:liveness` campaign runs some of them. Not investigated.
- **TEST-NODE-OLD-FAILURES — thirteen more node cases fail on this branch before phase 575, and
  nobody has looked at why** (found by phase 575's builder, who ran the 155 node files that reach
  the modules it changed; each fails the same way with that phase's product files put back to
  `31b385e37`). Seven `test/account-residue` cases and one in `test/account-failures/http.test.mjs`:
  the residue-write-leak plugin finds no anchor in `src/crdt/admissionQueue.ts`. One whole file,
  `test/account-receive-editor/prepared.test.mjs`: "Select the prepared product path explicitly",
  which reads like a setting the plain `node --test` run did not give it. Three
  `test/account-receive/batch-transport.test.mjs` cases: a receipt list `[1, 2, 3, 4]` where
  `[1, 2, 3]` is expected. One in `test/account-decision-composition/native.test.mjs`: `'conflict'`
  where `'operation-failed'` is expected. None of those test files, nor `admissionQueue.ts`, has
  changed since the release merge (`60413e4c8`), so the residue eight cannot have been introduced
  on this branch. The batch-transport three and the decision-composition one **fail the same way
  with every product file put back to the release merge** (phase 577, run by the coordinating
  session), so this branch did not introduce them either. Why any of the thirteen fails has not
  been looked into; they will show when the full suite is run for a merge. The source-census file
  is TEST-FROZEN-OVERLAYS, already known.
- **TEST-EXACT-LIMIT-FLAKE — an older node case fails now and then** (found at phase 578's
  review). "a latest snapshot that needs exactly the limit is installable"
  (`test/account-history/client.test.mjs:455`, phase 566) failed in 3 of 22 runs of its file under
  the coordinating session's variant driver, under three unrelated variants, and once in the
  phase 578 builder's three runs of the node files, each time because `short % 3` was 1. Alone it
  passed 30 of 30. The failing line comes before the case runs any history command: it only builds
  snapshots with the fixture's `sized` and measures them. Likely cause, from reading and not
  confirmed: the fixture's document is made with a random Yjs client number
  (`test/account-history/service-fixture.mjs`), which encodes a byte shorter when it is below
  2^28, about one time in sixteen, and the case needs a size that lands exactly on the limit. A
  fixed client number for the fixture's document would settle it; the fixture is shared by the
  account-history node files, so all of them run again with it.
- **TEST-MOCK-CYCLE — an import cycle through `src/crdt/inboundLedger.ts` can leave a test's mock of
  it silently unapplied** (found in phase 545). Tests that mock it should assert the mock ran.
- **TEST-NODE-VERSION — local Node is 26; CI pins 24.22.1.**
- **TEST-PARSER-CI — `pnpm account:parser-conformance` is required by the release policy and its six
  files are in the release inventory, but nothing in CI runs them** (phase 560). The baseline
  differential failed from 2026-10-13 until phase 560 without anyone seeing it. CI's adapter test only
  checks the files' registration. Adding it would take one step in the build job after Chromium is
  installed: `node --test --test-concurrency=1` over the five Node files (`objects`, `wires`,
  `submission`, `controls`, `baseline`; about 6 s here) and `native.test.mjs` (one Chromium case, about
  1.5 s). The checkout already fetches full history (`fetch-depth: 0`), which the baseline needs for
  `f0b6acd2`. The campaign's other stages either run in CI already (typecheck, the vector chain) or
  belong to other suites.
- **TEST-FROZEN-OVERLAYS — tests that swap an old file into the current module graph break, or drift,
  as current modules change** (phase 560 survey, build-only). Two no longer build:
  - `test/account-ledger-contract/source-census.test.mjs`, which is blocked in the inventory: the
    `4bcac419` `spoolRecord.ts` lacks `inspectSpoolSteps` and `nextSpoolPosition`;
  - the handoff fixture's `HANDOFF_SLOT_BASELINE=1` path: the `beed8cf` `slotUnlock.ts` lacks
    `verifySessionSlotUnlock` and `verifyRecoverySlotUnlock`.

  Seven old-reader overlays of `promotionRecord.ts` (genesis, admission, editing, handoff, spool, capture
  and delivery native fixtures) still build, but each runs one old file among current modules. The
  repair is phase 560's loader (the whole graph at the commit, byte-checked) or
  `scripts/lib/historical-bundle.mjs`, one fixture at a time, each with a control. The release
  inventory pins only the four parser files the baseline names. The test itself now checks the other
  29 modules and the lockfile at run time, but the adapter's pins do not cover them, as
  development.md already notes for rebuilt historical fixtures.

### Continuous integration

CI has not passed since 2026-10-16. Phase 561's investigation and CI history are in its
[record](development-evidence/2026-11-11-release-repair/561-stale-browser-tests/README.md); phase
562 repaired the unit case that timed out.
Hosted CI's unit step passed on `913b58642` on 2026-11-27 (run 45978159042), so
that repair held on the runner; the job was still cut by its 20-minute limit. The same day the
operator decided the shape of the repair, which is not built: the checks that the work is tracked
properly stay in the blocking job, and product correctness, unit and integration tests move to a
parallel job and are run locally before a release ([decision](decisions.md)).

- **CI-UNIT-BUDGET — one unit case kept CI red from 2026-11-07; the cases next to it are held.**
  *decision.* `test/inboundReceiptViews.test.ts` › "all72 admitted extents expose exact positions,
  predecessor links and original bytes for two publishers" took 3.1 to 3.3 s on fast hosted runners
  and 5.5 to 5.8 s on slow ones, so it timed out at Vitest's five-second default on about half of
  hosted runs. It did not get slower: it was added near the limit (phase 389, 2026-11-05) and failed
  on the first slow runner it met. Phase 562
  ([record](development-evidence/2026-11-11-release-repair/562-receipt-view-bytes/README.md))
  repaired it on the 2026-10-16 decision "Keep unit deadlines and exact bytes while bounding hosted
  contention": 97.4% of its time here was two `toEqual` comparisons per entry view (`event.page`,
  11,483 bytes, 93%, and `event.request`, 536 bytes, 4%, over 240 views), which now use
  `assert.deepStrictEqual`. Here it went from 2,869 to 3,026 ms to 50.9 to 52.4 ms; changed-byte and
  wrong-type controls fail. Still open: no hosted run has confirmed it (CI runs Node 24.22.1; the
  controls ran on Node 26 only), and CI cannot pass while CI-JOB-LIMIT stands.

  The decision held here is whether to widen the replacement to cases that have not timed out; the
  precedent covers timed-out cases only. Phase 562 measured the cases next nearest the limit (worst
  share of five seconds in the 11-07 to 11-12 CI logs in brackets) on this Mac, five runs each with one
  worker, and timed their equality matchers in three more:

  | Case | Here, ms | CI worst, ms | Share in `toEqual` on byte data |
  |---|---|---|---|
  | `inboundStaleTurnControl.test.ts:4` (85%) | 1,799 to 2,029 | 4,263 | none |
  | `inboundPageCodec.test.ts:26` (76%) | 1,806 to 1,829 | 3,818 | 49% on byte arrays up to 12,258 B, and 48% on the decoded record holding the 11,483 B page |
  | `inboundMixedReplay.test.ts` seed407 (73%) | 1,378 to 1,399 | 3,653 | 22%, on arrays of at most 389 B (964 calls) |
  | `workspaceAdmission.test.ts:1256` (68%; slowest of five parametrizations) | 1,026 to 1,051 | 3,385 | none (other `toEqual`, 3%) |
  | seed406 (63%) | 1,233 to 1,252 | 3,138 | 22%, small arrays |
  | `inboundMixedReaders.test.ts:124` (63%) | 1,402 to 1,430 | 3,149 | 68% on byte arrays up to 24,591 B |
  | seed408 (58%) | 1,157 to 1,238 | 2,900 | 23%, small arrays |
  | `preparationReceiptJournal.test.ts` all72 (55%) | 1,269 to 1,362 | 2,736 | 66% on byte arrays of 12,258 B |

  The same replacement would move `inboundMixedReaders.test.ts:124`, `preparationReceiptJournal.test.ts`
  all72 and the byte line of `inboundPageCodec.test.ts:26`, and about a fifth of each replay seed. The
  codec case's record line compares an object, where Node's strict equality also checks
  `undefined`-valued keys and constructors, so it is a stricter assertion, not the precedent's shape.
  It would not move the stale-turn case (whose helper builds a module with Vite twice; not profiled)
  or the admission case. Those two and the replay seeds also have the largest CI-to-here ratios (2.3
  to 3.3, against 2.1 to 2.2 for the byte cases and 2.0 for all72), so they look likeliest to trip
  next; the ratios mix runner speed, Node versions and code changes since CI's commits. Other options
  for them: profile and shorten each case's own work; a per-case deadline, which the recorded rules
  allow only with the operator; or a faster runner, which costs money.
- **CI-JOB-LIMIT — the 20-minute job limit now cuts the packaged browser step.** *decision.* Fixing
  CI-UNIT-BUDGET alone will not make CI green. Since the last green run (2026-10-16) the
  onboarding, account compatibility and device-removal browser step has grown from 35 tests
  (2.8 min) to 54 (56 since phase 563, whose two new cases take about 4 s each here), of which the
  13 `enrollment-*` cases take about 430 s, and "Check native sync
  authority" (2026-10-23) added 2.2 to 4.4 min before it. Of the runs since then that passed the unit
  step, 16 ended at `timeout-minutes: 20`, 11 of them inside that browser step, and one was
  superseded. The fastest, 43072060806 on 2026-11-11, had passed 41 of 54 browser tests at the cut;
  finishing would take about 25 minutes. No run since 2026-10-16 has reached that step's last
  specs (`removal-regressions` and `welcome`) or "Check development onboarding and service
  shutdown" (`pnpm test:account-setup`), which is how phase 561's stale tests went unseen.
  Options: run the browser suites in a job of their own, shard them, or raise `timeout-minutes`;
  the last amends the limit the 2026-10-16 decision keeps. A step added to this job, such as
  TEST-PARSER-CI's, would also land after the cut.

### Worker and page boundaries

- **WORKER-PAGE-SURVEY — measure what still crosses between the page and the Workers.**
  *unmeasured.* The operator asked on 2026-11-13, for after the release, whether the code has been
  adequately disentangled from when everything ran on the page: much now runs in Workers, and some
  of the remaining traffic with the page may be unneeded or a poor choice now. No survey has been
  made. What the release repair already shows: send and receive run inside the Account Worker, and
  at open the stream to the page plus the page's own replay and comparison is 0.21 s of an 11 s
  open at 3,000 positions (phase 555). Candidates read from the phases, none measured as a boundary
  cost: the page keeps a full replica of the document and re-checks what the Worker streams;
  reduction's progress saves travel through the page's input queue (REDUCE-FURTHER); one handoff
  slot between page and Worker that background work can find busy (phase 546,
  REDUCE-HOLD-RESIDUAL); a setup Worker and the live owner each verify saved history at start-up
  (START-ONE-OWNER); whole-view copies on the send path (SEND-FURTHER). Passkey prompts have to
  stay on the page. First step: profile-only counters of every crossing per user action (key
  press, card move, open, send, receive, one reduction slice) with payload sizes, in the style of
  phase 554's timers, before any structure is proposed.
  *Surveyed on 2026-11-28, with no code change* ([phase 574](development-evidence/2026-11-27-post-release-repair/574-worker-page-survey/README.md)). The operator asked to
  start it while Codex reviewed other work. By count, size and page time the boundary is cheap: a
  key press, card move, send or receive is 28 to 40 small messages each way (3 to 7 KB) and under
  5 ms of page handler time, the same at 0 and at 2,000 positions; the page works about 115 ms of
  a 6.0 s open. There are no Worker-to-Worker channels on this path. Of the candidates above: the
  page's replica costs about 140 ms an open at 2,000 positions and is still needed while the
  journal lives in `localStorage`; the two start-up verifications are Worker work, not traffic
  (START-ONE-OWNER); the handoff slot is in use 0.02% of idle time; the send path's copies are
  inside the Worker (SEND-FURTHER). What it did find is filed as REDUCE-COMMIT-FENCE,
  SEND-EMPTY-FLUSH and SESSION-UNUSED-METHODS. Not seen from the page, and left for an
  instrumented phase if one is wanted: time inside the Worker per message, and time the Worker
  waits for the page (the record lists the places).
- **REDUCE-COMMIT-FENCE — typing does not appear while a local-reduction commit runs.** *measured
  at 2,000 positions on a desktop; in the released app* (phase 574's survey). The commit of a
  reduction runs inside a fence the page enters by taking the head of its own input queue
  (`src/crdt/workerWorkspaceQueues.ts`, `withFence`; `src/crdt/admissionQueue.ts`, `pump`), so
  input waits behind the Worker's whole commit. Keys pressed in that window showed nothing for
  0.4 to 0.6 s, then appeared together; "Input is waiting to be saved." showed throughout;
  nothing was lost, and the typing did not cut the commit short. Two attempts, fences of 0.50 and
  0.60 s, and 0.69 s in an earlier untyped run. A phone and a larger history were not measured;
  by reading, the work inside the fence grows with history. This is automatic work holding up
  input, which the operator ruled out on 2026-11-27 for maintenance the app starts by itself.
  The fence is needed to switch the page's journal to new key material with no input in between;
  whether the heavy part of the commit must also run inside it is the design question. Not
  measured: progress saves, which use the same queue (none happened at this size).
  *Investigated in [phase 585](development-evidence/2026-11-27-post-release-repair/585-reduction-commit-fence/README.md),
  not built.* At 2,000 positions in Chromium the fence was 598 ms, almost all of it the Worker's
  own commit work (storage waiting 16 ms over the whole run; the page's flush 0.6 ms; the page's
  key switch 1.2 ms). Split: preflight 88 ms, reserve 115 ms, the era switch 176 ms, readback,
  reload and replay 166 ms, context copy and key switch about 19 ms. Six keys pressed inside it
  showed 73 to 600 ms late; idle keys showed in 2 to 5 ms. In the unit harness every history-sized
  step doubles from 14,400 to 28,800 rows (commit 299 to about 610 ms). What must have no input in
  between is the flush, the era switch and the page's key switch: an old-era key journaled before
  the switch is refused afterwards and leaves the device needing repair. The verification after
  the switch is inside by decision (2026-10-13; removal contract step 5). The era switch alone
  exceeds 100 ms, so no change inside the recorded decisions makes typing show. Options, with the
  fence left at 2,000 positions: A, preflight and reserve before the fence (370 to 395 ms); B, A
  plus replay after the switch (255 to 280 ms); C, a small switch transaction with retired rows
  deleted later outside the fence (a stored-format change; the only option that does not grow with
  history; not measured); D, input cuts the commit before the switch (worst case about 370 ms).
  Not measured: a phone, 8,000 positions, option C.
  *2026-11-29, the operator:* "small fix now, record your design for the format change and call it
  out loudly for codex, and remind me about it before i pass work for review to codex". Option D
  is being built (phase 586). Option C is written as a design, not built:
  [the switch design](account-local-retention-switch-design.md) (phase 587). **Codex's review is
  required before any of it is built, and the operator asked to be reminded of it before they pass
  work to Codex.** Inside the fence the commit would write only the new baseline chunks, pointer
  and era, plus a signed list of the retired rows (a new `history` value under counter v5 and one
  new metadata record), in a transaction that reads and deletes no row; preflight, reserve and seal
  move before the fence and the replay verification after it; a Worker task deletes the retired
  rows later in checked batches, outside the fence. Estimated fence 35 to 95 ms on a desktop, flat
  in rows, by reading and assumption, not measured. It amends nine recorded contracts and
  decisions, is one-way for the 2026-11-27 build, and stops two partial restores being detected
  while deletion is pending. Before building: measure the fence at the size an ordinary automatic
  reduction commits (the released build reduces once 1,024 records have accumulated; the 598 ms
  was a first reduction of 14,435 rows), and the switch transaction in Chromium against the
  design's kill lines.
  *Partly repaired in [phase 586](development-evidence/2026-11-27-post-release-repair/586-reduction-commit-input-cut/README.md)*
  (option D, the operator's choice). Input reported while the commit holds the input queue now
  ends the attempt at its next point before the era switch; the key shows once the attempt
  unwinds, and the scheduler retries by its existing clocks (no sooner than 60 s, after 10 s
  without input). At 2,000 positions in a browser a key pressed before the reserve showed in 14 ms
  and one during the reserve in 55 ms (fences of 17 and 205 ms, against 73 to 600 ms late at the
  base). The worst case before the switch is about 100 to 135 ms, a key landing as the reserve
  exchange starts. Nothing was lost, and the third attempt completed after two automatic retries.
  From the era switch on nothing changed: a key pressed then still waits for the switch, readback,
  replay and the page's key switch, and that part grows with history. Only option C removes it.
  Phase 586 joins the bulk Codex review. Not measured: a phone, a larger history, how often steady
  typing cuts a commit.
  *Measured at the ordinary size in [phase 589](development-evidence/2026-11-27-post-release-repair/589-ordinary-reduction-fence/README.md)*
  (desktop headless Chromium, released flags, one run per size, no phone). The policy counts rows of
  the three content stores, and a commit leaves none, so rows at a commit are records since the last
  reduction. The fence of the next commit, nothing typed: 88 ms at 1,150 rows, 103 ms at 2,088, 153 ms
  at 4,071, against 499 ms for a first reduction of 14,402 rows in the same lab (phase 585: 598 ms).
  About 60 ms of it does not shrink with rows (entry checks, baseline reload and replay, the page's
  key switch). With phase 586 only a key from the era switch on waits: about 50 ms at 1,150 rows, 56 at
  2,088 and 83 at 4,071 by the Worker timers, about 306 ms for a first reduction. At 1,175 rows a key
  before the reserve showed in 12.5 ms, one after it in 11.0 ms and one after the switch began in 43.7
  ms; idle keys 2 to 5 ms; nothing lost. No progress save at these sizes. By reading, a card a minute
  commits at about 1,030 rows; a card every 10 s never has the 10 s quiet while writing, so its commit
  covers everything since the last one (about 2,950 rows after an hour); editing text adds about 2.2
  rows a character. **So on a desktop the ordinary automatic commit is inside 100 ms, and the format
  change (phase 587's design) is needed for a first reduction and for a long gap**: the fence passes
  100 ms near 2,000 rows and the worst key near 4,000 to 5,500 (extrapolated). Not measured: a phone,
  keys at 2,000 and 4,000 rows, stores with rows received from another device.
  *Codex's review, 2026-11-29 (phase 595):* it recommends deferring the format change of phase
  587's design as written (four gaps, listed in that record) and measuring a first or long-gap
  reduction on a phone before paying its costs. Of the desktop figures only the smallest cohort's
  whole fence (88 ms) is under 100 ms.
  **Disposition for this release, phase 661.** Keep the atomic writer. The [phase 658 design](development-evidence/2026-11-27-post-release-repair/658-retirement-switch-design/README.md) retains authority, exact deletion evidence, durable reopen and journal binding. The [phase 659 disposable switch](development-evidence/2026-11-27-post-release-repair/659-small-switch-reopen/README.md) settled in 0.9/1.0 ms at 36,864/44,900 rows, but full-reader holds were 149.3/314.8 ms and boundary keys waited 147.8/185.5 ms. On the [current writer](development-evidence/2026-11-27-post-release-repair/660-already-reduced-boundary/README.md), 12/12 recurring boundary keys and 8/12 whole holds met 100 ms. At 4,096 rows holds were 129.1–147.3 ms. For replacements above 4,096 rows the operator accepts the observed deep-conversion wait.
  To resume, measure detaching the old verified view and erasing alias-free buffers outside the fence, and separate pre-switch readiness from semantic reopen. Repeat on a phone, at the carrier chunk boundary and with a key at each irreversible boundary. Obtain a ruling about delayed detection of untracked changes to retired bytes. A new writer would require reader-first format rollout and a compatible rollback image, custody and journal fences, authenticated restartable cleanup, disk space for both representations and tests for quota failure, restore and interrupted upgrades. The switch exists only in disposable test instrumentation.
- **REDUCE-SAVE-FENCE — a reduction progress save holds input too.** *read, and measured in the
  unit harness only* (phase 585). A save goes through the same fenced flight as the commit
  (`accountReceive.ts`, `contextQueue.run`; `workerContextQueue.ts`), then a context copy and a
  same-key rebind, so local input waits for the whole save. The harness's save work: 516 ms at
  14,400 rows with a forced 500 ms slice, 1,120 ms at 28,800 rows with the production slice. Saves
  happen where slices are cut: longer histories and slower devices, so the hold is longest on a
  phone. A save changes no key material; its fence comes from the 2026-10-29 decision "maintenance
  final effects require the actual admission head" and its journal-empty check. The resumption
  design lists "No storage/admission monopolization" for saves. Taking saves out of the page fence
  would amend that decision; the operator's call, not yet asked. Not measured in a browser.
  *Phase 589:* no progress save happened at 1,150, 2,088, 4,071 or 14,402 rows in a desktop browser;
  preparation finished in one slice (342 ms to 9.3 s). By reading, saves come where a slice is cut, on
  a slower device or a larger store; a save is still not measured in a browser.
  Phase 647 measured a key waiting 4.65 seconds during a progress save and 1.45 seconds inside a successful final exchange in native Chromium. [All holds, regular typing and boundary controls](development-evidence/2026-11-27-post-release-repair/647-chromium-reduction-typing/README.md).
  Phases 648–651 moved progress inspection, sealing and full readback outside the page fence. The longest measured progress-save hold was 85.2 ms. The 44,900-row ten-second cut horizon and the separate final replacement hold remain open. [Split-save evidence](development-evidence/2026-11-27-post-release-repair/651-split-save-at-depth/README.md).
  Phases 652–657 removed the redundant replacement preflight, preserved the exact in-transaction deletion proof and added automatic cooldown retries for abandoned progress-save reservations. The installed hold and the key submitted at the write boundary still exceed 100 ms at both depths. For the separate planner problem, a 500 ms interrupted slice made one durable advance at 44,900 records. Full completion with ten-second cuts still needs evidence. [Final replacement measurements](development-evidence/2026-11-27-post-release-repair/657-final-replacement-at-depth/README.md). [Ten-second planner cuts](development-evidence/2026-11-27-post-release-repair/656-planner-cut-attribution/README.md).
  Phase 665 closed the separate 44,900-row planning question. The complete plan returned after 148.61 s with ten-second cuts on an unlocked desktop owner. The [comparison and shorter schedules](development-evidence/2026-11-27-post-release-repair/665-planner-interruptions/README.md) record the cost of the extra saves and repeated opens. Phase 661 records the disposition of the physical replacement above.
- **SEND-EMPTY-FLUSH — two of the three journal flushes on every send are empty** (phase 574's
  survey; small). Preparing an envelope asks the page to make its journal durable twice
  (`workspaceDurable`), and each ask runs a flush with its own three-call journal read even when
  the page has nothing unsaved. That is 10 of a key press's 29 messages each way; under 1 ms of
  page time each. The page already tracks whether its journal is dirty. Not tried.
- **SESSION-UNUSED-METHODS — session methods and channel modules with no caller in the product**
  (phase 574's survey; read, no run-time cost). About 16 non-composed session methods
  (`receiveFetch` to `receiveApply`, `baselineStart`, `authorityStart`, `baselineFinish`,
  `status`, `baselineStatus`, the four `composition…` methods) are called only by tests and
  `scripts/performance/send-cost/driver.ts`, since the product opens the session only in composed
  mode; the Worker still registers their handlers. `workspaceChannel.ts` and `textChannel.ts` have
  no importer and are not in the production bundle.
- **SETUP-CLOSING-STUCK — resolved in phase 563.** A sync setup whose local data was removed in
  another tab stayed on "Locking and finishing storage operations…" with "Your writing stays in this
  workspace." until Back or a reload. Phase 563
  ([record](development-evidence/2026-11-27-post-release-repair/563-setup-closing-notice/README.md))
  ends it at once on the unlock screen with the alert "Sync setup stopped because another tab began
  removing this device’s data. Reload this tab to continue.", and the setup Worker ends. The
  coordinator itself now shows that notice when its slot is retired, which also covers the
  page-hosted mode (`networkSessions` false), and the Worker tells the page with a `cause` on its
  `setupClosed` message. Corrected dating: the stuck screen dates from `42ebdd12d` (2026-10-15),
  which added the coordinator's retirement close in the same commit as `removal-regressions.spec.ts`;
  that spec suppressed the notice from the start, so the cooperative path never ran in it. Phase 226
  (`98de7c303`) only stopped the page-side suppression from hiding it. Phase 563 ran phase 225
  (`700087b07`, coordinator still in the page: the same stuck screen) and inferred `42ebdd12d` from
  its identical close. What remains: in the page-hosted mode the final screen's unlock form does
  nothing, because the retired coordinator accepts no command; a reload continues, as the notice
  says. In the Worker host a code entered there starts a fresh inspect-only Worker (phase 230). Not
  run on a hosted runner or under CI's Node 24.22.1.
- **CEREMONY-STALE-AFTER-REMOVAL — device enrollment and recovery stay on a live screen after their
  local data is removed in another tab.** Seen in phase 563's probes
  ([record](development-evidence/2026-11-27-post-release-repair/563-setup-closing-notice/README.md)),
  one run each, not changed. With enrollment open on the existing device at "Connect devices" (the
  invitation link, Copy link, Check again), and with recovery open on a new device at its review step
  ("Recover on this device and disconnect the previous devices"), removing that slot's local data in
  another tab completed ("Removed from this device"). The ceremony tab kept its live screen for the
  20 s watched. Its next action (Check again; the Recover button) was refused, and the alert showed
  the raw reason code "device-data-removal" instead of a sentence. Neither ceremony Worker listens on
  `done/slot-lifecycle` (by the code, and no retirement message reached either Worker in the probe),
  so neither closes itself the way setup does. Nothing was recreated: no database reappeared and the
  removal page still said "Removed from this device". Recovery at its earlier save-code step had
  nothing to remove yet ("Nothing to remove"). Not tried: enrollment's new-device side, other steps,
  and reloading either tab.

### The affected account

- **ACCOUNT-UNCONFIRMED — none of phases 538 onward is confirmed on the account that prompted them.**
  Its devices are not the ones measured in earlier phases, and its row counts, document state size
  and snapshot history were never observed.

## Current position — 2026-10-28

Production now serves **b6f0160a**. The [signed release packet](development-evidence/2026-10-28-resumable-sync-release/README.md)
records the tested source/artifact; the rollout and operator walkthrough are recorded in
[infrastructure PR38](https://codeberg.org/oxidationlabs/ol-infra/pulls/38), awaiting the operator's
later review. The operator confirmed the version and ordinary walkthrough checks, then reported
the sustained-use problems below. Preserve both observations; the earlier acknowledgment does not
close the new reports. Startup feels faster and sync slightly faster to the operator, **without
timed evidence or attribution**.

Released work includes sidebar organization/presentation and User vocabulary; the whole date-picker
target; the specified macOS editing bindings and whole-line Cut; the concrete split/merge focus-trap
repair; Duplicate to Scheduled; Gentle context and breadcrumb menus/full outline; optional card
heading breadcrumbs; mobile reorder/handle repairs; Done dimming with interaction restoration; and
the later Goals breadcrumb menu behavior. These entries remain below as historical/product context,
not a request to implement them again. Gboard's intermittent invisible quick entry, continuous phone
deletion smoothness and saving-status layout movement remain open.

Automatic **local** history reduction and durable preparation resumption are enabled in the released
image. Automatic **service** snapshot/admission/pruning remains off. Backup readback cadence/backoff,
opening proof reuse and the catch-up/publication repairs are released; their finite tests do not
establish that every account or physical phone is responsive.

## Immediate post-release reports and architecture discussion — 2026-10-28

- **PERF-STALL — New long input stalls after the release.** The operator reports long pauses on
  mobile open/refocus, and occasional complete desktop input stalls, especially during a long
  sentence. Reported as new in the latest release; no isolated reproduction, duration or cause is
  established yet. Keep this distinct from the earlier pre-edit opening delay and held-backspace
  report. The four accepted scripted journeys passed the unchanged 16ms input and 2.5s peer gates,
  but their p95 measurements do not exclude infrequent long stalls or establish sustained typing/
  focus-return behavior. Reuse existing evidence and investigate these missing paths, including
  longest blocking operations, rather than repeating the entire old baseline.
- **ARCH-WORKER — Keep input/rendering free of account-runtime work.** Requested for discussion,
  not an authorized redesign. Consider moving heavy verification/recovery, history preparation,
  serialization, document replay and their coordination into a browser worker, leaving the page
  responsible for the editor/DOM and a small explicit bridge. Browser account work currently runs
  in the page context; cooperative checkpoints cannot interrupt a single synchronous operation.
  Evaluate a dedicated worker as the active runtime owner separately from service-worker wake/
  suspension behavior. Preserve encrypted local admission before claiming accepted writing:
  the current synchronous journal uses Window localStorage, so fully moving admission requires a
  deliberate acknowledgment/lifetime protocol, not merely replacing a call with postMessage.
  Bound message copying and worker queues; preserve local input priority, undo, key lifetime,
  lock/removal cancellation, stale-message rejection and multi-tab ownership. No worker split or
  changed durability contract is selected. Related: PERF-STALL and UX-18.
- **SYNC-BULK — Catch up to a known frontier without visibly replaying each edit.** The operator
  wants everything available since the last sync fetched promptly on return, rather than waiting
  through successive visible increments. Current reads request one publisher position at a time,
  grouped up to four; the next receive pass waits for the current group's verification/admission.
  Investigate separating a bounded download/staging cursor from the verified durable cursor and
  coalescing UI updates. A finite per-publisher target, streaming or encrypted staging can express
  one logical catch-up without an unbounded in-memory response or delaying all application until
  download completes. Downloaded bytes are not accepted/synchronized writing. Keep ordered proofs,
  fresh authority/witness/commit checks, request expiry, revocation/rotation handling, interruption,
  storage limits and fairness with local editing and other accounts. Existing read requests expire
  after 30s; deferred verification needs an explicit valid-context/revalidation design. Consider an
  admitted snapshot plus tail for deep backlog. No bulk protocol, staging format, worker mechanism
  or service automation is selected; source inspection identifies coupling, not its share of the
  operator's current delay.

These reports lead the next discussion; the older list is not a newly selected implementation order.

**Phase162 — bounded sustained-typing investigation:**
[Evidence and preserved failures](performance-experiments/2026-10-28-goals-stalls/phase162/README.md)
cover a seven-sentence paragraph at80 standardized typing wpm in the released frontend. Mobile CPU
emulation observes120 long tasks during online typing and zero in a fresh offline control; desktop
quiet time also has a922ms task. This implicates network-driven account work on the fixture without
establishing every production cause. The largest mapped application CPU sample weights are private
record comparison/projection and ownership cleanup. Physical Android hidden/suspended return remains
unestablished; only an unlocked focus transition is observed. Preserve the mobile prefix-expectation
failure and the offline control's15s same-context reopen failure alongside independent exact-writing/
offline persisted-profile checks; this is no repair or acceptance result. The proposed worker boundary
keeps the private account owner and state together with a small journal/UI/activity bridge.

**Catch-up objective clarified by the operator:** starting the next download must not require the
current chunk to finish verification and display. Treat downloaded/staged, verified-durable and
displayed progress as separately bounded queues. The [ownership/queue map](performance-experiments/2026-10-28-goals-stalls/phase162/worker-boundary.md)
records the current single-flight/request-cursor coupling and unresolved protocol obligations;
no particular worker or staging implementation is selected yet.

**Phase163 — ownership contract and native feasibility:**
[Kernel and contract](performance-experiments/2026-10-28-worker-owner/phase163/README.md) run the actual
first-device account owner in a worker, with original crypto/native storage and Window passkey/journal
endpoints.14 browser and14 protocol cases pass, including exact writing through normal shipping-reader
reopen, uncertain journal acknowledgments, cancellation and native mixed-owner fencing. The experiment
catches exclusive-Account compatibility and a queued-cohort deadlock; both are preserved, with an
explicit lab-only reservation/barrier/nonqueued-join protocol. Production remains unchanged.

The kernel's shared-memory bridge/isolation headers and lock adaptations are not a selected product
API. Keep local admitted mutation and sealed journal synchronous in the Window for the first
integration; a worker RPC acknowledgment cannot replace that guarantee. Next extract explicit runtime
environment/lifetime ports without changing page execution, then integrate a compatible cohort owner
and bounded admitted Window mirror. Actual Goals/IME/peer gates, phone suspension and large-archive
delta messaging remain untested; no speedup or16ms/2.5s acceptance claim. Independently progressing
download/verification/display queues remain a separate subsequent slice.

**Phase164 — explicit ports, existing page execution retained:**
[Extraction/evidence](performance-experiments/2026-10-28-worker-owner/phase164/README.md) adds fixed
internal activity, native lifetime/retirement and fresh synchronous journal endpoints. Remaining
owner algorithms/public APIs are byte-exact under the declared substitutions. Full2225unit cases,
35native cases,11detected native mutation controls and111metadata cases pass; all old tests remain.
Worker/cohort execution and the admitted Window mirror are still ahead, with local synchronous
acknowledgment, compatibility and all input/peer gates preserved. No performance claim or release
preparation; general qualification stays paused with the new required test uncredited.

**Phase165 — mixed-owner native fencing:** the [internal cohort](performance-experiments/2026-10-28-worker-owner/phase165/README.md)
passes20 Chromium/Firefox native cases and14 new unit cases. Unique incarnation and member leases
reject delayed/replayed joins; actual barriers retain exclusion through drain. Existing Account
factories remain exclusive and application execution stays on the page. The admitted Window mirror
and verified worker composition are still the next slice; no latency or release claim.

**Phase166 — admitted Window mirror:** [implementation and isolated real-account composition](performance-experiments/2026-10-28-worker-owner/phase166/README.md)
preserve the original command/Undo queue and synchronous sealed journal. Eight native account cases
cover held/busy worker, credential/stale-handoff refusal, Window/worker loss, quota and lost commit
reply, each reopening exact writing in the unchanged shipping app. Full2256unit cases/one existing
skip pass. The default app still runs on the page: replace the lab-only storage bridge, bound/stream
large bootstrap and integrate actual Goals/joined/receive/maintenance paths before activation and
input/peer acceptance. No reported-stall closure or performance credit; service automation stays off.

**Authorized continuation,2026-10-29:** complete the worker conversion in bounded phases and sequential
patches, then measure unchanged16ms input/2.5s peer/all-marker/30s targets. Through [175](performance-experiments/2026-10-28-worker-owner/phase175/README.md),
the actual authenticated dedicated-worker owner, scoped async journal transport, original admitted
Window mirror, native lifetime fences, bounded advisory activity and safe hot context rebinding are
implemented internally. Default application execution is still on the page. Full2336unit cases/one
existing skip,36native cohort cases and17rebuilt real-account Worker/page cases pass, including actual
native first/replacement eras, queued input, cancellation and lost reply with shipping cold reopen. [173](performance-experiments/2026-10-28-worker-owner/phase173/README.md)
repairs state observation with unchanged original assertions/deadlines; complete admission/journal/
lifetime campaigns and every fault control pass. Earlier failed attempts remain recorded.

[176](performance-experiments/2026-10-28-worker-owner/phase176/README.md) adds a genuine task-held
acknowledged receive finish, retaining the unchanged Page path;104 focused/42 native cases pass.
[177](performance-experiments/2026-10-28-worker-owner/phase177/README.md) adds actual Worker-owned
network login/signed receive, bounded original-frame transport and acknowledged final apply.20 native
account cases,2375 units/one skip pass; default execution is still Page.
[178](performance-experiments/2026-10-28-worker-owner/phase178/README.md) preserves joined physical
custody/logical Account scopes through actual native admission, Undo, era handoff and cold reopen.
21 native cases and2384 units/one skip pass.
[179](performance-experiments/2026-10-28-worker-owner/phase179/README.md) copies fresh journal context
inside the actual final task held through Window rebinding, with shared one-use acknowledgment.
Next original sync/workspace composition and bounded scheduling hints, resumable automatic preparation, fresh
ceremony ownership, all application/Local routes and offline artifact integration. Only then run the
original performance workloads. Data messages, queue fences and cached snapshots confer no native
verification authority. Preserve synchronous sealed input, actual native final checks and security
boundaries. Service history automation stays off; no preview/commit/push/release work is authorized
by this continuation. These implementation phases supersede the original discussion-only status.

## UX follow-ups and retained implementation context

- **UX-01 — Left sidebar.** Rework its organization, hierarchy and interactions. Review everyday
  navigation alongside identity/preferences, installation, local protection and sync setup.
  **Released organization/presentation repairs;** further polish needs concrete follow-up observations.
- **UX-02 — Account wizard presentation.** Polish the setup, connection and recovery screens. Review
  spacing, typography, hierarchy, credential explanations and indications of progress together, while
  preserving the agreed security steps and restart/retry behavior.
- **UX-03 — Friendlier styling.** Explore alternatives to the current visual style. The interface should
  get out of the way, but it may currently read as severe. Compare directions before choosing one;
  friendliness and visual quiet both matter.
- **UX-04 — macOS editor shortcuts.** Identify the specific broken or awkward shortcuts and reproduce
  them on Mac. Check native editing expectations, browser conflicts, selection and undo behavior before
  changing bindings. **Released:** native Option-Backspace, Cmd-] indentation, disabled Cmd-Enter
  checkbox cycling, Enter finishing card editing, Shift-Enter newline and three-Shift-Enter splitting;
  whole-line Cmd-X is covered by UX-17. Further conflicts need a specific report.
- **UX-05 — Mobile formatting controls.** Explore a small extension above the on-screen keyboard with
  one-tap heading and list formatting, especially in Goals. Evaluate keyboard/viewport behavior,
  selection, focus and available writing space on actual phones.
  [Investigation62](product-design/2026-10-23-goals-context/mobile-formatting.md), 2026-10-23,
  recommends a Goals-only in-app strip using existing CodeMirror panels/admitted commands, with
  a stable editor-attached fallback. Perfect keyboard docking is not universally standardized;
  composition/focus behavior must select the approach before implementation. No library or app
  code was added, and no toolbar implementation is selected yet.
- **UX-06 — Continuous mobile deletion.** The operator's barometer: “can I hold down backspace on mobile
  and watch the line disappear without pauses?” Pauses remain. Reproduce and measure sustained deletion
  on a physical phone, including while sync is active, alongside the existing typing measurements.
  Preserve writing, undo and durability guarantees while attributing the pauses. On 2026-10-23,
  after the sync release, the operator reports improvement but periodic pauses remain during held
  deletion on a phone; longer pauses also show the syncing warning. Native-input smoothness is not
  established. This UX patch series records the observation without claiming a performance repair.
  **2026-10-26:** Goals-only slowdown partly improves with Gentle context off. Later released82 adds
  numeric interval reuse/no-op effect suppression;83–84 prioritize sync over local-history preparation.
  Long synthetic backspace probes also fail
  final-text checks on both released/candidate builds; capture focus, selection, admitted operations
  and actual final text before attributing that failure. [Evidence](performance-experiments/2026-10-26-goals-context/README.md).
  **2026-10-28:** the final four desktop journeys pass the16ms gate
  ([scoped results](performance-experiments/2026-10-28-envelope-projection/phase156/README.md)); native
  phone deletion smoothness remains unestablished. PERF-STALL records the new sustained-use report.
- **UX-07 — Saving-status layout movement.** “Still saving” warnings currently move the text around.
  They make remaining latency visible during debugging, but this movement is unacceptable in the user
  experience. Keep save state truthful while making status changes preserve editor layout, selection,
  focus and scroll position. Treat the underlying delay and its presentation as separate problems.
- **UX-08 — Goals to day view.** Explore a more intuitive, inline or contextual way to bring material
  from Goals into the day view than the buttons at the bottom of the screen. Compare interactions on
  desktop and mobile; decide the interaction before changing movement/copying semantics. **Parked:**
  the operator retained footer controls after comparing nearby alternatives; see UX-20.
- **UX-09 — Day-card Markdown fit.** Reopen the discussion about whether the underlying Markdown format
  fits the day-card view. First clarify the concern: authoring, rendering, card boundaries, storage or
  export. No replacement format is selected. Consider existing writing, import/export fidelity and
  compatibility if a proposal changes stored representation. The separate day-container question below
  is related technical history, not an assumed answer to this design question.
- **UX-10 — Copy or move a Goals list item with its subtree.** Agreed in discussion on 2026-10-17;
  pending implementation. The current list item becomes the card title, and its descendants become
  the card body. Include the whole subtree until the next sibling or ancestor; retain the descendants'
  relative nesting inside the card. Acting on a child includes only that child's subtree, not its
  siblings or parent. For several selected sibling items, create one card per item, each carrying
  its descendants. Do not also create duplicate cards for children already included through a parent.
  Copy retains the source subtree; Move transfers the entire subtree in one undoable action.
  For example, `Plan the trip` with children `Book trains` and `Find somewhere to stay` becomes one
  card titled `Plan the trip` with those children as a Markdown list in its body; any grandchildren
  stay nested beneath their parent. This adds transfer semantics alongside UX-08's separate question
  about where the controls belong. Multiline cards remain essential. The later released keyboard
  changes use three **Shift-Enters** to split; Enter finishes editing. No new content format is selected.
- **UX-11 — Goals lenses for scanning and gathering.** The operator primarily scans Goals to gather
  possible work, rather than sending items across while writing. As the document grows, surveying it
  becomes burdensome. Explore low-effort ways to bring relevant writing into focus without requiring
  the user to formulate a search or supply extensive categorization. Heading navigation already exists
  and does not answer the whole need. Preserve the premise that actively prioritizing helps the user
  do the work; automatic recurring tasks or AI-selected priorities are not the solution requested here.
  This is a design problem to explore, not a selected lens or implementation.

  **Direction updated 2026-10-23:** the operator withdrew gathering/the gather tray as too rigid.
  Continue with scanning instead. [Design study61](product-design/2026-10-23-goals-context/README.md)
  compares folds in the original document with a compact reading projection that exposes nested
  items and notes in source order. Neither alternative is selected for implementation.

  **Browser-review clarification, 2026-10-23:** retain the formatted live-preview editor and caret
  syntax reveal; no separate scanning mode or outliner. [Revision64](product-design/2026-10-23-goals-context/editor-study.md)
  compares gentle caret-context dimming, per-crumb menus, experimental scroll-opening and a reading
  rail. None is selected for application implementation.

  **Selected 2026-10-25:** gentle context with a settings-sidebar toggle, default on, plus
  per-breadcrumb menus **and retention of the existing full-page outline dropdown**. Preserve the
  formatted editor and caret reveal. Scroll-opening and the reading rail are parked after review;
  a fixed viewport/percentage boundary does not establish the operator's attention. See the
  [selection and remaining details](product-design/2026-10-23-goals-context/selection-2026-10-25.md).
  That design selection alone did not authorize implementation; subsequent authorization did.

  **Implemented in phases66–68, subsequently released:** operator authorization includes
  the offscreen-caret fallback. Gentle context defaults on, has an immediate browser setting, and
  per-heading menus complement the full outline in the same formatted editor. Bounded unit/browser
  evidence and remaining limits are in the [implementation record](development-evidence/2026-10-25-goals-navigation/phase68/README.md).
  Later released changes refine context performance and root/child menu navigation. The full outline
  remains available; scroll-opening, the reading rail and gather tray remain parked.

- **UX-12 — Card focus trap.** Reported 2026-10-23 after an unknown desktop Tab/modifier
  sequence. Patch42 reproduces a concrete trap after split/merge: outside blur leaves a saved
  focus request, reopening the editor and stealing later input. Regression checks cover outside
  click and action Tab navigation. **Released.** This explains one path, not every possible focus defect.
- **UX-13 — Intermittent invisible mobile quick entry.** Android with Gboard: the Today add-item
  field sometimes shows no text and Add stays disabled while keyboard suggestions follow typing.
  The operator does not recall a reliable trigger; suggestion taps have also worked normally.
  Track separately from UX-12 and from IME-confirmation handling. Do not infer a physical-phone
  repair from synthetic events or a Chromium mobile user agent. Patch43 separately repairs
  IME confirmation being mistaken for submission; the intermittent phone symptom stays open.
- **UX-14 — Duplicate cards to Scheduled.** Add a Duplicate control in Next, Done and Scheduled,
  retaining the source and copying its whole multiline body into a new Scheduled card. Preserve
  writable-day and durability rules; do not turn duplication into movement out of Done. **Released.**

- **UX-15 — Sidebar presentation and user-facing vocabulary.** Requested 2026-10-23, **released**
  in the sidebar repair series. The request covered styling, spacing, vertical rhythm and visual balance in Account
  and the other sidebar sections. The operator’s [Account screenshot](product-references/2026-10-23-sidebar-account.png)
  is the visual reference: form rows are crowded while section/action spacing and control
  alignment feel uneven. Prefer **User** to **Actor** in the visible identity label; this is
  wording for the interface, not a change to internal actor identity or authorization.
  Related to UX-01/UX-03; broader stylistic exploration remains separate from this completed repair.
- **UX-16 — Whole date control opens the native picker.** Requested 2026-10-23, **released**.
  The original report was that only the calendar icon opened the picker. The repair makes the
  displayed date and calendar icon one complete click/tap target, retaining native date selection
  and keyboard access. The earlier overlay implementation alone did not establish full-area opening
  in every browser; bounded evidence for the repair is recorded below.
- **UX-17 — macOS whole-line Cut.** Requested 2026-10-23, **released**. Cmd-X originally appeared to do nothing
  when the operator expects the current whole line to be cut. With no text selected, copy
  the whole line to the clipboard and delete it; retain ordinary cutting of a selection.
  Preserve clipboard success/refusal, native user-gesture permissions, storage admission,
  undo and line/EOF boundaries
  without deleting writing that was not successfully copied. Extends UX-04; implementation
  and bounded regression evidence are recorded below.

- **UX-18 — Background sync and ready-on-return feasibility.** Queued 2026-10-23 as a
  design investigation, **not implementation**. The operator wants an unfocused PWA to keep
  up so reopening does not begin with a catch-up wait. Treat “sync likely pauses on unfocus”
  as a reported concern to trace, not an established browser-independent cause.
  - Distinguish an unfocused but running window, hidden tab, minimized app, suspended process,
    phone screen lock, closed app and an explicitly locked workspace. Establish what the app
    stops itself versus what the browser/OS stops, including the existing notifications,
    reconnect and lifecycle owners. Measure transfer, verification and apply time separately.
  - Produce a current browser/OS capability matrix for desktop Chrome/Firefox and mobile
    Android/iOS, installed and ordinary-tab contexts. Evaluate service-worker Push, one-off
    Background Sync, Periodic Background Sync and foreground continuation where supported;
    verify wake/time/permission constraints, battery/data costs and delivery guarantees from
    primary documentation and device observations. No mechanism or compatibility claim is
    selected by this queue entry.
  - Compare keeping the existing unlocked runtime working, background transfer of encrypted
    records for later verified application, and full background verification/application.
    Identify authentication, key custody, renewal, multi-tab/storage ownership, replay and
    retry requirements for each. Preserve fresh authority/history checks and canonical storage
    admission; downloaded ciphertext or a notification must never count as accepted writing.
  - Keep existing protected-workspace lock/sign-out/removal guarantees. Do not persist unlock
    secrets or silently add remembered unlocking to enable background work. If an option needs
    a changed guarantee, make that an explicit separate decision; remember-me remains deferred.
  - Deliver a recommendation with tradeoffs, bounded implementation phases/effort, an honest
    fallback when background work cannot finish, and physical-device acceptance measurements
    across background/return boundaries. Target writing already caught up on return where
    feasible, without promising continuous execution or immediate freshness without evidence.
  Related: device-setup interruption, UX-06/UX-07 and the separately deferred WebSocket transport
  question. Investigate lifecycle and transport separately; switching transport is not a
  selected remedy. No runtime or service-worker changes authorized by this reminder.

**Implementation/investigation status, 2026-10-23:** UX-15 is implemented in patch48
(sidebar layout and User vocabulary); UX-16 in patch49 (whole native date target); UX-17 in
patch50 (whole-line Cut with clipboard/storage guards). UX-18’s investigation is complete in
patch51: [findings and proposed next phases](background-sync-feasibility.md). Background sync
behavior is unchanged; physical-device lifecycle evidence is still needed before selecting a repair.
[UI evidence and limits](development-evidence/2026-10-23-sidebar-cut-background/README.md).

## Earlier conversation items retained

- **UX-19 — Automatic card context from Goals headings.** Requested 2026-10-23 for specification
  before coding. [Study61](product-design/2026-10-23-goals-context/README.md) mocks a captured heading
  breadcrumb and compact-label alternative. The initial study left capture, snapshot/live behavior,
  encryption and export/import policy open; the implementation below resolves those choices.
  Browser feedback approves breadcrumb placement only: preserve existing card styles/chrome.
  [Revision64](product-design/2026-10-23-goals-context/editor-study.md) reuses the current renderer/CSS.
  **Implemented in phases69–72, subsequently released:** card transfers keep advisory heading
  snapshots in encrypted workspace content. Paths appear beneath existing card writing with no
  leading icon. Account → Editor has a default-on, browser-local display switch; hiding does not
  erase context or stop capture. Optional export sidecars preserve Markdown. Mixed old clients may
  omit/retain stale advisory metadata; no live backlink, backfill or Move-back command is added.
  [Implementation evidence](development-evidence/2026-10-25-card-breadcrumbs/phase72/README.md).

- **UX-20 — Move/copy controls near the source.** Requested 2026-10-23; extends UX-08.
  [Study61](product-design/2026-10-23-goals-context/README.md) compares an explicit gutter popover
  with an attached action strip. Whole-subtree scope, current destination day and one-step Undo
  remain requirements; no application placement or new transfer implementation is selected.
  **Parked after browser review:** keep the existing footer controls; neither extra popover nor
  attached strip is selected. Desktop transfer shortcuts remain a separate candidate, with native
  editing/browser conflicts and exact bindings to be resolved.
- **UX-21 — Return a card to Goals using captured heading context.** Proposed by the operator on
  2026-10-23. Resolve the longest current root-prefix heading match, disclose ambiguity/missing paths,
  and append in a way that preserves the intended heading scope. The parent-with-subheadings insertion
  problem, multiline encoding and missing-context policy are recorded in
  [revision64](product-design/2026-10-23-goals-context/editor-study.md). No command is implemented.

- **Paid sync and storage.** The operator wants to charge for hosted sync/storage and address this
  before formal qualification. Pricing, entitlements and the associated UX need their own design pass.
  [PRD §11 question 1](./PRD.md#11-remaining-product-questions) retains the earlier pricing question;
  its older “downstream” wording is not the operator's current scheduling preference.
- **Remember me.** Design an optional way to avoid repeated local unlocking separately from onboarding.
  Keep existing protected workspaces protected. Remembered network login and remembered local unlocking
  are different mechanisms; the presence of one does not settle the other.
- **Goals and Next naming.** Keep both names for now; revisit whether they communicate the paper-list
  metaphor and the distinction between the running notes and what matters now.
- **Mascot.** Revisit the fastidious snail: a todo list carrying its house on its back. This remains a
  separate creative pass.
- **Agent integrations.** Deferred, reaffirmed by the operator on 2026-10-17. Keep advisory assistance
  separate from agents that can author writing as authorized members. Roles/capabilities, enrollment,
  attribution and the human's control need a dedicated design before implementation.
  [PRD phases 5 and 6](./PRD.md#10-phasing) retain the earlier scope; UX-11 does not authorize agents
  to prioritize on the user's behalf.
- **Possible multiuser support.** Retain human collaboration as a separate exploration: invitations,
  sharing, permissions, attribution and navigation across workspaces need their own product and
  authorization design. No commitment to build it or change the current single-person experience.
  [PRD deferred scope](./PRD.md#11-remaining-product-questions).
- **WebSockets instead of SSE.** Revisit the transport choice as deferred engineering work, as recalled
  by the operator on 2026-10-17. The current notification design uses authenticated fetch streaming
  with SSE framing; no replacement is selected by this reminder. Establish the intended benefit and
  preserve authorization, bounded reconnect/catch-up and the rule that a notification is not approval
  or content authority. [Current notification design](./account-sessions-subscriptions.md#6-notifications-fetch-streaming-with-sse-framing).
- **Disappearing desktop account.** Keep the production Firefox incident open for new evidence. The
  recorded-action audit found no recorded computer-use action targeting production, and the tested
  Chromium upgrade paths preserved their data; neither establishes the cause of the Firefox incident.
  Preserve the [investigation and limitations](./development-evidence/2026-10-16-account-upgrade-investigation/README.md),
  including the early-bootstrap offline-unlock failure and missing Firefox-specific upgrade coverage.
- **Device setup under interruption.** Revisit phone screen lock/backgrounding and incremental replay
  resumption. Recent progress and bounded retry work does not establish continued work while the OS
  suspends the app. The [enrollment evidence](./performance-experiments/2026-10-16-enrollment-throughput/README.md)
  retains the tested behavior and physical-device limitations.
- **Reconnect versus account recovery.** The production walkthrough exposed a UX gap: reconnecting a
  missing browser when another device still works should be clearly distinguished from recovery that
  disconnects previous devices. Review guidance and progress feedback without silently changing the
  authority of either flow.

## Older written questions to check against the current app

These are leads recovered from older documents, not a claim that every item is still unimplemented.
Confirm current behavior and subsequent decisions before promoting one into an active phase.

- **Long Goals navigation:** section focus, heading folding, manual archive and search/command palette.
  [PRD §4.9](./PRD.md#49-long-document-navigation) records the intended sequence and the distinction
  between navigation, temporary focus and changing text.
- **Card splitting:** whether three consecutive returns is discoverable and the right threshold.
  [PRD §4.8](./PRD.md#48-editing-experience) and §11 question 6 retain this as a tunable interaction.
  Discussion on 2026-10-17 confirms multiline cards matter. Later released keyboard changes retain
  splitting on three Shift-Enters while Enter finishes editing; UX-10 is still unimplemented.
- **Done ordering after concurrent day creation:** observe whether reconstructed ordering is visibly
  wrong in real use. [TRD §10.8](./TRD.md#108-a-days-collections-are-containers-created-concurrently--deferred)
  records the mitigation, root-type alternative, migration costs and triggers for reopening it.
- **Identity/presence details:** stale-device muting, same-kind device disambiguation, provenance-mode
  controls, and local versus remote caret distinction in both themes. Some device naming/code work has
  already landed; reconcile these older questions with it rather than reopening settled behavior.
  [PRD §11 questions 3, 4, 9, 14 and 15](./PRD.md#11-remaining-product-questions).
- **Installed-app storage context:** verify whether the installed PWA and ordinary tabs share storage
  on each supported platform; avoid treating installation as either shared or independent by assumption.
  [PRD §11 question 16](./PRD.md#11-remaining-product-questions).
- **Operational recovery:** automatic reconciliation remains a separately deferred protocol decision;
  first publication selected operator-led recovery with explicit possible writing loss.
  [Recovery choices](./recovery-options.md) retains the alternatives and failure assumptions.

There may be other older conversation-only items. This recovery pass checked the repository's product
questions, decision/completion records and the available conversation; it is not an exhaustive
reconstruction of every past session. Add newly recalled items here with their source and status.

## Automatic history maintenance — reported 2026-10-26, status updated 2026-10-28

Growing-account open/sync delay is reported, without attributing the current account's cause.
[Private scheduling73](./account-local-retention-automatic.md) reuses the earlier depth and preparation
studies and adds automatic calls to the existing local removal owner. Capacity/refusal presentation,
activation/rollback policy and durable resumable preparation are implemented. The released image
enables local reduction and resumption; source defaults and image activation are distinct. Physical
phone responsiveness remains a concern, including PERF-STALL. Separately consider automatic server
snapshot/admission/pruning without weakening the two-snapshot or multi-device rules; it remains off.
No user-visible writing is selected for age-based deletion. Do not repeat the already completed
preparation-task optimization as though it were still outstanding.

**Follow-up74–75:** local capacity/refusal presentation and paced explicit retry are implemented, with
quiet ordinary deferrals and a collapsed Data marker for persistent issues. The coherent automatic
release profile and compatible reader rollback were implemented/tested before activation. The
[runbook](./account-local-retention-activation.md) covers build-time flags and cached-client adoption.
Later production releases activated local reduction, most recently with durable resumption in
b6f0160a. Automatic service snapshots/admission/pruning remain separate and disabled.


## Startup and backup follow-ups — reported 2026-10-26, status updated 2026-10-28

- **PERF-OPEN — Active synced account takes about a minute before editing.** Reported on the phone
  after the operator confirms covered service history was pruned. Service pruning and device-local
  baseline reduction are separate; check whether the latter completed before attributing startup.
  Trace numeric unlock/authentication/classification/replay/render phases on the actual slow path;
  reuse existing depth evidence rather than repeat a broad sweep. Preserve all authority/lifetime
  and replay guarantees. The operator locates the wait after code/passkey entry, under a stale
  passkey title. Phase91 fixes that presentation and adds opt-in numeric census/opening timings;
  Back aborts/drains rather than removing data. Later [Android traces119–120](performance-experiments/2026-10-27-android-opening/phase120/README.md)
  capture the slow opening and confirm a reduced local baseline after maintenance; the operator then
  reports opening around7s. [First-conversion investigation121](performance-experiments/2026-10-27-android-opening/phase121/README.md)
  identifies repeated validation, without establishing how the phone's entire maintenance wait was
  spent. Same-owner/first-conversion proof reuse and resumable preparation are now released. The
  latest report describes improved startup qualitatively and new open/refocus stalls (PERF-STALL);
  it is not a timed phone confirmation of the remaining opening cost.
- **OPS-B2 — Released (phase90 and subsequent evidence).** The operator selects one remote
  verification cycle/hour, including unfamiliar retained keepers, and five-minute local encrypted
  checksums. New uploads stay prompt; receipts remain distinct from verified recovery-point credit.
  Quota circuits/backoff and retained exact-version receipts stop unchanged reuploads and redundant
  readback. A download cap pauses reads/pruning until UTC reset while allowing new uploads. Exact
  readback still gates anchor/keeper/prune credit. The cap is unchanged. New uploads can remain
  unverified for an hour; local checksum is not decryption/restore proof. Release checks do not
  grant aggregate qualification credit; general qualification remains paused.

[Discussion, source evidence and boundaries](development-evidence/2026-10-26-account-startup-and-backup-cadence/README.md).
These follow-ups were included in the later b6f0160a release; the linked packet records their earlier
development state rather than current deployment status.


## Catch-up performance — 2026-10-27

- **PERF-RECEIVE-COPY — Released, initially implemented in94.** Read preparation/status were copying all inbound
  receipt histories before selecting a publisher or scalar result. Project cursor metadata inside the
  existing verified owner before detached copying. Real encrypted receiver regressions observe zero
  retained payload copies while preserving old-position replay, conflicts and cold/reduced-baseline
  behavior; all old tests remain byte-exact. Synthetic copy timings support the mechanism, not total
  catch-up latency. Later matched whole-client work rebuilt both clients with the original
  responsiveness/durability/fairness gates intact, culminating in the four passing
  [phase156 journeys](performance-experiments/2026-10-28-envelope-projection/phase156/README.md).
  Earlier failures and scope limits remain recorded. The operator's new input-stall report and
  bulk catch-up question are open above; no service-only timing establishes these client outcomes.
  [Initial checkpoint](performance-experiments/2026-10-27-receive-projection/README.md).


**Phase180 — scheduling bridge:** one outstanding observation plus latest state; no input-handler
RPC or fake update frames. Original barrier remains authoritative.2400 unit cases/one existing skip,
40 focused and98 metadata pass; Page/native/scheduler logic retained. Composed Worker integration is
next; default app still Page, unchanged performance gates pending. [Evidence](performance-experiments/2026-10-28-worker-owner/phase180/README.md).


**Phase181 — composed final queues:** original prepared receive and fenced context mutation now
have bounded Worker/Window data handoffs.48 controlled focused cases/98 metadata pass, including
refusal retirement after a caught deadlock; no native/latency claim. Original runtime bodies exact,
application still Page. Next connect original composition/bootstrap. [Packet](performance-experiments/2026-10-28-worker-owner/phase181/README.md).


**Phase182 — actual composed Account Worker:** original scheduler/native operations now use the
real Window mirror/queues in the internal path.2417 unit cases/one skip,24 focused,98 metadata,
34 existing session-client cases pass;27/28 real native matrix, with joined late-marker deep catch-up
still over30s (continued progress and429 retained). No timing/activation credit. Next native-owner
retirement propagation, automatic context changes and remaining application integration; default app
still Page. [Evidence](performance-experiments/2026-10-28-worker-owner/phase182/README.md).


**Phase183 — native retirement coupling:** both real before failures (native member gone but
Window still active) repaired by direct carrier-signal retirement and reentrant-safe shutdown. Six
affected native cases,50 focused and98 metadata pass; original native checks/drain/obligations remain.
Default app still Page. Continue context/UI/resumable/Local/ceremony/offline conversion;182 deep
joined late-marker continuation remains open. [Evidence](performance-experiments/2026-10-28-worker-owner/phase183/README.md).


**Phase184 — automatic context coherence:** genuinely certified epoch3->5 now refreshes the
Window source context before later input. The complete prior receive-source control still captures3;
current captures5 and preserves commit/Undo/cold replay, including input/flush during proof checking.
42 affected unit/98 metadata checks pass; old checks/blocks remain. Continue UI/resumable/Local/
ceremony/offline integration before default activation and timing gates. [Evidence](performance-experiments/2026-10-28-worker-owner/phase184/README.md).


**Phase185 — Worker session/UI ports:** bounded public status and explicit original actions pass
controlled and five real Worker checks. Original jitter regression repaired in the bridge only; all
native/security/scheduling checks remain. Continue cancellation, terminal outcomes, resumable work,
Local/ceremony lifetimes and offline/default activation before performance acceptance.
[Evidence](performance-experiments/2026-10-28-worker-owner/phase185/README.md).


**Phase186 — scoped passkey cancellation:** independent reconnect cancellation no longer depends
on closing the editor; late assertions are rejected and erased. Controlled fault sensitivity and six
actual Worker checks pass. Original native verification retained. Continue remaining UI/configuration,
resumable, Local/ceremony and offline/default boundaries before acceptance.
[Evidence](performance-experiments/2026-10-28-worker-owner/phase186/README.md).


**Phase187 — Worker resumable local maintenance:** isolated read-only observation cannot authorize
mutation; progress save/removal retain fresh final head checks. Actual saved-slice/cold-resume/7275-row
reduction/input/Undo/original-read passes with network scheduling parked. Preserve separate30s catch-up
failure. Next repair: full-history validator still emits revision0 after a snapshot advances actual
predecessor to1, causing a correct native refusal on later maintenance. Then continue remaining Worker
configuration/terminal/Local/ceremony/offline integration before timing acceptance.
[Evidence](performance-experiments/2026-10-28-worker-owner/phase187/README.md).


**Phase188 — stale maintenance predecessor repaired:** full-history scheduling now uses the
existing metadata revision after validation, preserving the original wrong-predecessor refusal.
Primary/joined Worker warm/cold and real resumable reduction checks pass. Continue configuration,
terminal UI, Local/ceremony and offline/default integration. Separate catch-up outcomes remain open;
no performance acceptance claim.
[Evidence](performance-experiments/2026-10-28-worker-owner/phase188/README.md).


**Phase189 — Worker retirement notices:** actual native removal now keeps its original Window
explanation after the command channel closes. Fresh verified readiness clears its matching notice;
locked/unrelated accounts do not. Prior-control failure/six current native passes retained; no false
removal or cleanup-success inference. Continue live configuration, Local/ceremony and offline/default
integration before timing gates.
[Evidence](performance-experiments/2026-10-28-worker-owner/phase189/README.md).


**Phase190 — live capability updates:** open Workers now observe matching-pin updates without
polling/retry reset. Native discovery3->5/input/cold read and late-refusal key erasure regressions
pass, with both failing controls retained. Continue Local/ceremony lifetime proofs and offline/default
integration before measuring unchanged gates. Default Page and separate catch-up outcomes remain.
[Evidence](performance-experiments/2026-10-28-worker-owner/phase190/README.md).


**Phase191 — Local ownership:** retain existing shared writers, independently pin actual Worker client,
real native phase permits and physical fences through cleanup. Native coexistence/exclusion/replay/failure
and Account controls pass. Continue Local journal/mirror and ceremony/default/offline conversion before
unchanged timing gates. [Packet](performance-experiments/2026-10-28-worker-owner/phase191/README.md).


**Phase192 — Local native carriers/recovery:** original factor/census/crypto and exact Page cold reads
pass with cancellation, wrong-code preservation and single async recovery ownership. Continue Window
Local admission/Undo, ceremonies/default/offline conversion before unchanged timing gates.
[Packet](performance-experiments/2026-10-28-worker-owner/phase192/README.md).


**Phase193 — Local Window admission/Undo:** busy Worker zero-RPC sealed input, quota fallback, native
loss recovery and old/new-writer CRDT union pass. Carry over Local maintenance before startup/ceremony/
offline/default activation and unchanged timing gates.
[Packet](performance-experiments/2026-10-28-worker-owner/phase193/README.md).


**Phase194 — maintenance boundary:** pending-native-lock alternative rejected by browser falsifiers;
no candidate runtime retained. Continue with Worker heavy verification/preparation plus a narrowly owned
Window final commit preserving fresh synchronous journal validation. Default Page; conversion/gates
remain pending. [Packet](performance-experiments/2026-10-28-worker-owner/phase194/README.md).


**Phase195 — authenticated journal observations:** actual old shared writer causes stale comparison
refusal; fresh read matches, plaintext erases and IDs expire in Chrome/Firefox. Continue actual Local
maintenance head/final native Window commit, ceremonies and offline/default conversion before unchanged
timing gates. [Packet](performance-experiments/2026-10-28-worker-owner/phase195/README.md).


**Phase196 — Local maintenance foundations:** actual head expiry/interruption and owning parser are
covered, original native automatic maintenance retained in Chrome/Firefox. Continue bounded encrypted
census/final Window commit then remaining worker startup/ceremonies before unchanged timing gates.
[Packet](performance-experiments/2026-10-28-worker-owner/phase196/README.md).


**Phase197 — Local worker automatic maintenance retained:** actual stale journal refuses deletion,
fresh retry and foreground interruption preserve exact cold writing in Chrome/Firefox. Continue
hard-death withdrawal, startup/ceremony/default/offline conversion before unchanged performance gates.
[Packet](performance-experiments/2026-10-28-worker-owner/phase197/README.md).


**Phase198 — native hard-death withdrawal:** Window automatically retires without port acknowledgement,
sealed data cold-replays and fresh Worker opens without lock leak. Continue startup/ceremony/offline/
default conversion before unchanged gates.
[Packet](performance-experiments/2026-10-28-worker-owner/phase198/README.md).


**Phase199 — read-only Local startup moved:** actual native protected/automatic routing and legacy
preservation pass in Chrome/Firefox; supervisor cannot substitute for storage owner. Continue genesis/
resumption/protection then account ceremony/default/offline conversion before unchanged timing gates.
[Packet](performance-experiments/2026-10-28-worker-owner/phase199/README.md).


**Phase200 — Worker Local genesis/resumption:** original code/factor and one-winner creation survive
physical interruption and retained protected custody stays protected. Continue Local protection with
safe original exclusive journal cleanup, account ceremonies and app/offline/default conversion before
unchanged timing gates. [Packet](performance-experiments/2026-10-28-worker-owner/phase200/README.md).


**Phase201 — read-only journal transport:** one scoped bounded implementation, actual Worker AEAD,
no mutation/pinned permission for startup supervisor. Continue original protection with target coverage/
retirement proof, then account ceremony/UI/offline/default conversion before unchanged gates.
[Packet](performance-experiments/2026-10-28-worker-owner/phase201/README.md).


**Phase202 — represented journal preparation:** actual exclusive scope, original source/target crypto
and full byte equality verified after content retirement; uncovered valid ciphertext remains. Continue
protection matched cleanup/lost-reply/resume then account/UI/offline/default conversion before gates.
[Packet](performance-experiments/2026-10-28-worker-owner/phase202/README.md).


**Phase203 — native Local protection:** exact covered cleanup and interruption/lost-reply/death/resume
checks pass in both browsers. Continue actual Local UI, Account ceremony/handoff and offline/default
conversion before measuring unchanged gates. [Packet](performance-experiments/2026-10-28-worker-owner/phase203/README.md).


**Phase204 — complete Local UI Worker adapter:** full original controller flows pass both browsers;
Page remains default until Account same-realm ceremony/handoff and offline activation are ready.
[Packet](performance-experiments/2026-10-28-worker-owner/phase204/README.md).


**Phase205 — Account entry foundation:** extracted original owner and fixed203 runtime dependency cycle.
Continue same-realm ceremony/UI/default conversion. OPEN: composed history-rebind old packaged cold
reader misses15s on candidate twice while204 predecessor passes; retain and resolve before acceptance.
[Packet](performance-experiments/2026-10-28-worker-owner/phase205/README.md).


**Phase206 —205 evidence closure:** corrected packaging recorded separately without replacing205.
Same-realm handoff continues as207.205 cold-reader blocker remains open.


**Phase207 — native lifetime handoff:** same Worker realm with fresh actual Account ownership passes
both-browser functional/failure checks. Next genuine setup/recovery approvals, Account UI/credentials
and offline/default activation, then unchanged gates;182/187/205 blockers remain.
[Packet](performance-experiments/2026-10-28-worker-owner/phase207/README.md).


**Phase208 — genuine native approvals:** same-realm handoff consumes original approvals without an
extra prompt, reuses login and rejects a copied approval. Next actual wizard/browser/workspace ports
and offline/default activation before measurements;182/187/205 failures remain open.
[Packet](performance-experiments/2026-10-28-worker-owner/phase208/README.md).


**Phase209 — avoid duplicate initialization mechanism:** original final Account journal/generation
checks already cover native opening. Continue explicit wizard browser/workspace ports and same-realm
handoff, retaining original final-owner boundary. [Packet](performance-experiments/2026-10-28-worker-owner/phase209/README.md).


**Phase210 — minimal wizard workspace port:** Page behavior/native checks retained, async name reads
and immediate shutdown supported. Next credential port/native coordinator/Account UI/offline/default
activation before gates.182/187/205 remain open. [Packet](performance-experiments/2026-10-28-worker-owner/phase210/README.md).


**Phase211 — credential effect port:** one provider lifetime, original verification and JSON/slot
wire checks pass. Next idle ceremony reservation contention and native wizard wiring/offline/default
activation before measuring unchanged gates;182/187/205 remain open.
[Packet](performance-experiments/2026-10-28-worker-owner/phase211/README.md).


**Phase212:** idle setup no longer blocks unrelated fresh Account ownership; actual native slot-task fencing remains. Next native wizard/browser/workspace handoff, recovery/enrollment, offline/default activation, then unchanged measurements. [Packet](performance-experiments/2026-10-28-worker-owner/phase212/README.md).


**Phase213:** original setup browser effects isolated; compact planning snapshot retains all obligations and limit. Next native setup composition/context and stable controller channel; defaultPage, unchanged gates pending. [Packet](performance-experiments/2026-10-28-worker-owner/phase213/README.md).


**Phase214:** same-realm setup refs plus canonical name effects verified. Next original native controller with stable UI control and quiescent handoff, enrollment/recovery/offline/default activation, then unchanged gates. [Packet](performance-experiments/2026-10-28-worker-owner/phase214/README.md).


**Phase215:** tracked ceremony phase and fixed command/display projection ready. Next stable native UI control and actual controller handoff; defaultPage and performance acceptance pending. [Packet](performance-experiments/2026-10-28-worker-owner/phase215/README.md).


**Phase216:** original returning setup runs in native Worker through actual canonical mirror. Next fresh creation/promotion and failed-opening retry, enrollment/recovery, offline/mixed/default activation, then unchanged targets. One independent Window slot-index lookup deliberately retained. [Packet](performance-experiments/2026-10-28-worker-owner/phase216/README.md).


**Phase217:** complete native fresh and returning/cancel-retry flows verified; keep original initializer. Next lifetime edge cases, enrollment/recovery, PWA/offline/default activation, then unchanged measurements. [Packet](performance-experiments/2026-10-28-worker-owner/phase217/README.md).


**Phase218:** bounded cancellable presentation transport verified; reuse for remaining native device/recovery hosts without sharing authority. Next those flows, offline/default activation, then unchanged measurements. [Packet](performance-experiments/2026-10-28-worker-owner/phase218/README.md).


**Phase219:** both original enrollment routes and selector have explicit workspace/browser ports with real Page evidence. Next common native UI/lifetime assembly, device flow/notifications, recovery, offline/default activation, then unchanged targets. [Packet](performance-experiments/2026-10-28-worker-owner/phase219/README.md).


**Phase220:** shared genuine native UI lifetime verified with original first-device adapter. Next device connection/notifications and recovery, offline/mixed/default activation, then unchanged gates. [Packet](performance-experiments/2026-10-28-worker-owner/phase220/README.md).


**Phase221:** shared genuine Window supervisor and fixed first-device display verified. Next native device controller/notifications, recovery, offline/mixed/default activation, then unchanged targets. [Packet](performance-experiments/2026-10-28-worker-owner/phase221/README.md).


**Phase222:** Native enrollment joined path verified; next notification ownership, complete recovery, default/offline/mixed activation, then unchanged16ms/2.5s/30s gates. No staging, signing, push, preview8443, release or deployment. [Packet](performance-experiments/2026-10-28-worker-owner/phase222/README.md).


**Phase223:** Notifications native and verified. Next complete recovery, remaining screen entry/default activation, offline and mixed-owner checks; then unchanged16ms/2.5s/30s measurements. No release preparation. [Packet](performance-experiments/2026-10-28-worker-owner/phase223/README.md).


**Phase224:** Recovery effect boundaries ready; next same-realm native recovery controller and Window presentation, then remaining UI/default/offline/mixed activation and unchanged performance targets. [Packet](performance-experiments/2026-10-28-worker-owner/phase224/README.md).


**Phase225:** Native recovery complete and verified. Next wire app screens, native pending-device preparation, remaining Window custody callers/default activation, offline/mixed-owner checks; then unchanged16ms/2.5s/30s measurements. [Packet](performance-experiments/2026-10-28-worker-owner/phase225/README.md).


**Phase226:** Default Local/public Setup native. Next enrollment/recovery screen activation and pending-session drain, remaining caller/offline/mixed checks, then unchanged performance gates. [Packet](performance-experiments/2026-10-28-worker-owner/phase226/README.md).


**Phase227:** Default Local/setup/enrollment native and verified. Next actual recovery screen, remaining caller/offline/mixed and final gate measurements. No release prep. [Packet](performance-experiments/2026-10-28-worker-owner/phase227/README.md).


**Phase228:** All public Local/setup/enrollment/recovery screens use native owners. Next remaining Window boundary, mixed/offline/update and interrupted-source refusal review; then unchanged input/peer/delivery measurements. No release preparation. [Packet](performance-experiments/2026-10-28-worker-owner/phase228/README.md).


**Phase229:** Recovery Back repair recorded. Next retirement and recovered-device invitation blockers, then boundary validation and unchanged performance gates. [Packet](performance-experiments/2026-10-28-worker-owner/phase229/README.md).


**Phase230:** Retirement replacement implemented/unit verified, full browser continuation pending. Next recovery closing-field transition, remembered-name observation, then detached reopening and unchanged old recovery cases. [Packet](performance-experiments/2026-10-28-worker-owner/phase230/README.md).


**Phase231:** Recovered-account invitation transition repaired with original whole-case pass. Next isolate remembered-name overwrite, finish retirement and conversion compatibility checks, then unchanged performance measurements. [Packet](performance-experiments/2026-10-28-worker-owner/phase231/README.md).


**Phase232:** First-name entry race repaired; native actor algorithm unchanged. Next preserve account transition display and complete detached-copy checks, then remaining conversion validation and unchanged performance gates. [Packet](performance-experiments/2026-10-28-worker-owner/phase232/README.md).


**Phase233:** Promotion-device retirement/detached continuation now verified end to end. Next narrow comprehensive expected-removal entry fixture and remaining joined/recovery/offline/mixed checks, then unchanged performance gates. [Packet](performance-experiments/2026-10-28-worker-owner/phase233/README.md).


**Phase234:** Comprehensive recovery branches pass. Existing compatibility checks found a live-provider cancellation message lost across the Worker boundary; repair next without weakening its offline/resume assertions, then remaining conversion validation/performance. [Packet](performance-experiments/2026-10-28-worker-owner/phase234/README.md).


## 2026-10-29 — phase235: live credential cancellation

Phase235 closes cancellation/offline/resume compatibility. Continue remaining Worker boundary/lifecycle checks and explicit older failure review, then unchanged performance gates. [Evidence](performance-experiments/2026-10-28-worker-owner/phase235/README.md).


## 2026-10-29 — phase236: packaged offline Worker assets

Phase236 packaged Worker chunks and protected offline writing verified. Continue original native compatibility outcomes and final boundary audit before performance measurements. [Evidence](performance-experiments/2026-10-28-worker-owner/phase236/README.md).


## 2026-10-29 — phase237: Worker boundary and inconvenient results

Phase237: public heavy owners execute in actual Workers. Cold public entry after native baseline/maintenance remains unresolved; repair three config-return expectations and diagnose cold boundary before performance acceptance. [Evidence](performance-experiments/2026-10-28-worker-owner/phase237/README.md).


## 2026-10-29 — phase238: exact configuration fixture

Phase238 resolves the three classified full-unit fixture failures; whole-suite rerun remains due after runtime closure. Post-baseline public cold entry trace next. [Evidence](performance-experiments/2026-10-28-worker-owner/phase238/README.md).


## 2026-10-29 — phase239: Worker placement complete, measure next

Phase239: conversion complete on normal public paths; remaining work is measured performance/latency debt. Cold public entry~21s misses15s and deep joined catch-up misses30s. Run seven-sentence Goals input and whole-client peer cases with unchanged gates; no release preparation. [Evidence](performance-experiments/2026-10-28-worker-owner/phase239/README.md).


## 2026-10-29 — phase240: Worker measurements retain the acceptance block

Phase240 closes the requested conversion-and-measurement run. Normal public heavy owners are Workers; prepared sequential patches through240 remain uncommitted. Performance follow-ups: trace the normal final-marker2.836s failure and195–204s full catch-up; preserve16ms/2.5s/every-marker/30s gates. Cold post-maintenance~21s still misses15s; deep joined30s remains open. Strict no-catch-up driver and real-device suspension/throttle evidence are measurement gaps. No release preparation. [Evidence](performance-experiments/2026-10-28-worker-owner/phase240/README.md).


## 2026-10-29 — phase241: signed Worker checkpoint and matched protocol

Phase241: conversion is signed locally. Matched before/after catch-up comparison is next/in flight, followed by missed2.5s marker attribution. No product repair or release preparation selected. [Protocol](performance-experiments/2026-10-29-worker-catchup/phase241/protocol.md).


## 2026-10-29 — phase242: matched catch-up comparison

Phase242: apparent2x Worker catch-up slowdown not reproduced under matched current conditions; common226–240s throughput still deserves later server/apparatus/host isolation. Now trace the reproducible2.5s late-marker misses, retaining security and every existing gate. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase242/README.md).


## 2026-10-29 — phase243: late-marker attribution protocol

Phase243: trace scheduler send wait/prelude and receiver quiet-stream sweep on separately identified diagnostic. Keep2.5s gate blocked and security checks unchanged; do not lower publication timing or prioritize an unauthenticated publisher hint. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase243/README.md).


## 2026-10-30 — phase244: invalid midnight diagnostic retained

Phase244: original matched latency misses remain. Detailed attribution pending corrected civil-date fixture and finally-safe trace collector; do not infer upload/authority failure from a keyboard attempt against a frozen card. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase244/README.md).


## 2026-10-30 — phase245: corrected diagnostic apparatus

Phase245: finish late-marker attribution with corrected calendar/collector; original every-marker gate remains blocked. No product repair or release preparation. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase245/README.md).


## 2026-10-30 — phase246: late-marker attribution closed

Phase246: next cooperative receive-sweep yield for due sending, with regression tests and original two-receiver2.5s gate; follow with repeated receiveStatus proof-reuse investigation. Matched current catch-up overhead3–4%, historical2x not reproduced. Aggregate acceptance remains blocked; no release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase246/README.md).


## 2026-10-30 — phase247: due-send yield contract

Phase247: implement due-send publisher-boundary yield, continuation/scope/backoff regressions, then matched native normal/withheld two-receiver cases. Original2.5s gate stays blocked pending results; no release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase247/README.md).


## 2026-10-30 — phase248: due-send publisher-check yield

Phase248 implementation/regressions complete. Run fixed before/after normal/withheld two-receiver comparison, original16ms/2.5s every-marker/30s/600s/cold guards; keep proof reuse separate until results identify next clear repair. No release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase248/README.md).


## 2026-10-30 — phase249: matched due-send comparison apparatus

Phase249: run four fixed serial native before/after normal/withheld journeys; original2.5s gate unresolved. Continue clear attribution/repairs only after preserving outcomes. No release preparation. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase249/README.md).


## 2026-10-30 — phase250: due-send comparison outcomes

Phase250: yielding improves peerp95 but not aggregate acceptance; throughput cost requires investigation. Next same-source verified warm/selection0vs1 configuration control with native security guards, then follow clear evidence. Original2.5s/16ms gates and all old failures stay; no release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase250/README.md).


## 2026-10-30 — phase251: existing verified-selection control

Phase251: measure existing guarded verified-selection path before writing new reuse. Product source remains248; all2.5s/16ms/throughput concerns and prior failures retained. Clear next repair follows actual control results; no release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase251/README.md).


## 2026-10-30 — phase252: verified-selection control outcomes

Phase252: next bounded input-delay attribution with event/longtask/driver timing, original16ms/2.5s unchanged. Existing verified path is useful; all earlier disabled gate/throughput/cold concerns remain. No release prep or acceptance claim. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase252/README.md).


## 2026-10-30 — phase253: input-delay attribution protocol

Phase253: attribute pre-beforeinput stall before any product repair. Preserve38ms input failure, disabled2526ms marker failure and15s cold control failure. No release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase253/README.md).


## 2026-10-30 — phase254: pre-event input-delay attribution

Phase254: next bounded delivery-backend crossover to distinguish Playwright path from remaining CDP/host scheduling. Keep all16ms/2.5s gates and previous physical/UI/input/cold failures; no blind application repair or release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase254/README.md).


## 2026-10-30 — phase255: native delivery crossover protocol

Phase255: measure delivery API versus other pre-event scheduling, then repair only clearly identified cause; all originalgates/source248/security intact. No release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase255/README.md).


## 2026-10-30 — phase256: keyboard crossover result

Phase256: stop delivery-API repair hypothesis. Verify/record production-flag mismatch and reported outside-load overlap, then correct Page/Worker baseline before further mechanism. All gates/failures unchanged; no release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase256/README.md).


## 2026-10-30 — phase257: baseline scope correction

Phase257: previous warm-off3–4%overhead and public/deep deadline failures do not establish production-default behavior. Rebaseline Page8d/Worker0ab with warm flag unset on coordinated quiet host; original gates/failures remain. Attribute before new repair; no release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase257/README.md).


## 2026-10-30 — phase258: production baseline apparatus

Phase258: production-flag Page/Worker ABBA now prepared. Use coordinated quiet host and no concurrent heavy work; retain every gate/failure. Original publiccold/deepjoined reruns follow separately. No new mechanism or release prep. [Protocol](performance-experiments/2026-10-29-worker-catchup/phase258/protocol.md.gz).


## 2026-10-30 — phase259: production baseline outcomes

Phase259: corrected baseline all absolute gates pass; repeatable>10%Worker slowdown remains inconclusive. Do original productionflag publiccold/deepjoined next, then clean withheld inputcontrol and request/commit/Window counts/Worker profiles. Keep248yield candidate unaccepted and all previous qualified failures. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase259/README.md).


## 2026-10-30 — phase260: production cold compatibility apparatus

Phase260: original publiccold/deepjoined checks ready at actual release settings. Run unchanged deadlines/guards, then sourcebound work/input attribution. No repair selected from brief estimates; no releaseprep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase260/README.md).


## 2026-10-30 — phase261: production cold compatibility outcomes

Phase261:182/205/187fullcase deadline blockers persist at production flags; intermediate maintenance is sound in this run but publiccold remains slow. Keep every original failure/deadline; no releaseprep. Next quiet withheldinput control and measured native/Window/commit work, not another speculative mechanism. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase261/README.md).


## 2026-10-30 — phase262: quiet-host input protocol

Phase262: quiet-host withheld original/diagnostic controls ready. Preserve261cold/deep failures and all gates; next count actual request/commit/Window work and profileWorker before adopting brief mechanism hypotheses. No releaseprep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase262/README.md).


## 2026-10-30 — phase263: quiet-host input outcomes

Phase263: productionflag ordinary withheld input/peer gates pass once; diagnostic inputtail remains precreation and quiet warm0marker fails. Next actual native work counts and WorkerCPU(emptyreceive/envelope), then side-effect audit before any emptyWindow-flight/publication repair. Preserve261deadline blockers, all gates,248candidate status and no releaseprep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase263/README.md).


## 2026-10-30 — phase264: disposable request-budget protocol

Phase264: next is lab-only budgetfalsifier, then publiccold numeric/WorkerCPU trace. Native workcounts moveafter current blocker attribution. Preserve current productyield/oldfailures/allgates; no productionrate/releaseprep change. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase264/README.md).


## 2026-10-30 — phase265: disposable request-budget outcome

Phase265: budget contributes but deepjoinedstillblocked30s; retain447/703failures. Next uncappedPage/Workercomparison after validcivilfixture, plus independent publiccold profiling. Do not raise productionrate or choose newmechanism from roughcounts; keepsecurity/allgates. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase265/README.md).


## 2026-10-30 — phase266: public cold-open attribution protocol

Phase266: trace repeatedbaseline/nativecost in both originalpubliccold failures next. Keep265partialbudgetresult and normalfixturecalendarrefresh pending; allgates/security/sourcecandidateunchanged. No releaseprep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase266/README.md).


## 2026-10-30 — phase267: partial public cold-open attribution

Phase267: repeatedbaseline candidate now measured5replaysbeforeeditor; actualWorkerCPU stillneeded. Prioritize actual maintenanceopening failure/errorboundary before treatingsecond15smissasperformance. Correcttarget/errorenumtrace next; no newtrustwindow/securityrelaxation/releaseprep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase267/README.md).


## 2026-10-30 — phase268: actual cold owner/error protocol

Phase268: diagnoseactualcoldopeningfallback andcollectcorrectWorkerCPU next; repeatedbaselinecountsvalid butCPUcausepending. Preserve265partialbudgetresult and originalgates/failures. No performanceortrustmechanism/releaseprep selected. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase268/README.md).


## 2026-10-30 — phase269: cold CPU and recovery compatibility target

Phase269: next boundedregression/repair targets authenticatedbaseline state0 through Workerrecovery, preserving strictlypositive diskrecords and all authority/history/journal/fencing. Then rerunoriginalmaintenancecold. Repeatedbaselineperf and labbudgetPageWorkercompare remain pending; no releaseprep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase269/README.md).


## 2026-10-30 — phase270: baseline recovery red contract

Phase270: implement narrowfirststatezero transportcompatibility, retain allnative/diskchecks, then focused/fullunits/sourcebookkeeping and unchanged realcoldcases. Repeatedbaselineperf, higherbudgetnormalcompare/fixture refresh and yielddecision remain pending; no releaseprep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase270/README.md).


## 2026-10-30 — phase271: baseline recovery compatibility repair

Phase271: narrowbaselineprojectionrepair passes affected/fullunit/bookkeepingchecks. Next exactcumulativecandidate at originalnativecold/deepgates withoutdiagnostics. Keepsecurity/freshchecks/oldfailures; repeatedbaselineperformance and budget/fixture/yield followups stillopen. No releaseprep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase271/README.md).


## 2026-10-30 — phase272: repaired native walkthrough protocol

Phase272: originalnative aftercases next, then closecompatibilityrepair onlyifactual coveredhistoryremoval/coldarchive/Undo passes. Remainingstartupcost/budgetnormal/yieldquestions separate; no releaseprep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase272/README.md).


## 2026-10-30 — phase273: repaired native walkthrough outcome

Phase273: Workerrecovery baseline0 compatibility repaired/realmaintenancecold verified. Remainingdeepcatchup30s/unreducedcold15s, capfreePageWorkercompare aftercivilfixture refresh, Page/WorkerMainlongtasks/Goals andmissing0abwithheld/yielddecision stayopen. No releaseprep or productionrate/automation change. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase273/README.md).


## 2026-10-30 — phase274: unreduced baseline exact-evidence contract

Phase 274: implement bounded same-carrier unreduced exact-proof reuse, then verify cold behavior. Normal Page/Worker comparison is held. Deep at/headersAt and multi-entry reads/fairness come next, followed by deep Page64, reproducible fixture refresh and withheld/normal gates. No release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase274/README.md).


## 2026-10-30 — phase275: unreduced same-carrier exact reuse

Phase 275: same-carrier unreduced exact reuse implemented and checked. Next actual cold after-check, then deep request at/headersAt and multi-entry/fairness. Preserve normal Page/Worker hold and step order; no release prep or production limit change. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase275/README.md).


## 2026-10-30 — phase276: unreduced cold after-check protocol

Phase 276: run the frozen unreduced/reduced cold after-check next, retaining all prior outcomes. Then trace deep at/headersAt before multi-entry reads and fairness. Normal comparison held; no release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase276/README.md).


## 2026-10-30 — phase277: native cold after-check outcome

Phase 277 closes item1 cold same-carrier reuse at the original native gates. Next item2 deep traffic start/header timestamps and read extents, then multi-entry verification/read repair and fairness. Item3 Page deep64 and item4 fixture recipe/withheld/normal gates follow. Normal comparison held; no release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase277/README.md).


## 2026-10-30 — phase278: deep traffic attribution protocol

Phase 278: run original deep joined case with traffic timing/extent next. Then design multi-entry verifier and durable replay with byte/record limits and position-weighted fairness preserved. Page deep64 and recipe/withheld/normal gates follow; normal comparison held, no release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase278/README.md).


## 2026-10-30 — phase279: deep request trace outcome

Phase279: deep request cadence/extent recorded. Next implement and test bounded multi-entry receive including durable receipt replay, safe large-entry fallback and four-position fairness; then actual deep/fairness checks. Page deep64 and reproducible fixture/withheld/normal gates follow. Normal comparison held, no release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase279/README.md).


## 2026-10-30 — phase280: multi-entry reader contract

Phase280: implement reader-first bounded multi-entry verification and indexed v2 replay across all tag consumers, with unchanged v1 and interior-cut semantics. Then separate planner/large-entry/fairness phase and deep rerun, Page deep64, fixture recipe/withheld/normal gates. Normal comparison held; no release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase280/README.md).


## 2026-10-30 — phase281: diagnostic work-count protocol

Phase281 adds cold editor work-count and unreduced live-publish observations before continuing multi-entry implementation. V2 remains development-only; cover all v1 tag readers, range4/8, stale tabs and rollback. Then deep/fairness, Page deep64 and fixture recipe/withheld/normal gates; no release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase281/README.md).


## 2026-10-30 — phase282: diagnostic work-count outcome

Phase282 confirms cold exact reuse is exercised, but opens explicit unreduced post-commit cost:one source22.378s/+10full replays, observer-inclusive. Preserve exact-evidence boundaries. Continue multi-entry reader/planner with all tag readers, ranges4/8, stale-tab/rollback record; then deep/fairness, Page deep64 and fixture/withheld/normal gates. No release prep. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase282/README.md).


## 2026-10-30 — phase283: range and reader coverage contract

Phase283: implement shared v1/v2 tag recognition, exact indexed receipt reader/range verifier and all reader paths, preserving old v1 API and original checks. Then reader fault/bookkeeping checks, separate planner/deep/fairness. V2 development-only; stale-tab/rollback before release work. Retain unreduced mutation cost, normal comparison hold and remaining Page64/fixture/withheld/gates. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase283/README.md).


## 2026-10-30 — phase284: development range reader

Phase284 reader-first boundary complete: all v1/v2 tag readers and4/8 indexed replay/storage/handoff checks pass. Next bounded planner/writer with safe large-entry fallback and four-position fairness, then actual deep4/8 and Page deep64. Evaluate evidence duplication costs; native stale-tab/rollback before any release work. Keep unreduced mutation cost open, normal comparison held and fixture/withheld/normal gates pending. [Evidence](performance-experiments/2026-10-29-worker-catchup/phase284/README.md).


### 2026-10-30 — Worker catch-up phase285

Phase285 enables development-only four-position range planning. Next: rebuilt deep4, bounded network8 continuation/fairness and deep8, Page64 deep, repeatable date fixture then withheld/normal gates. Keep unreduced live-publication cost and native stale-tab/rollback obligations open. See [phase285](./performance-experiments/2026-10-29-worker-catchup/phase285/README.md).


### 2026-10-30 — Worker catch-up phase286

Phase286: execute the frozen original deep4 cell; preserve the complete outcome before planning network8 continuation and Page64. See [phase286](./performance-experiments/2026-10-29-worker-catchup/phase286/README.md).


### 2026-10-30 — Worker catch-up phase287

Deep4 improves deadline progress but still fails30s. Next bounded8download/unverified-tail/four-position fairness and clean oversized-range Worker fallback, then actual8deep and Page64. Normal comparison/release remain held. See [phase287](./performance-experiments/2026-10-29-worker-catchup/phase287/README.md).


### 2026-10-30 — Worker catch-up phase288

Implement bounded preparation from phase288 before raw-tail/planner8. Preserve full-range all-or-nothing contract, four-position native turns and clean size fallback; all native/performance/rollback obligations stay open. See [phase288](./performance-experiments/2026-10-29-worker-catchup/phase288/README.md).


### 2026-10-30 — Worker catch-up phase289

Phase289 closes bounded preparation. Next raw signed-original tail cache and8entry planner with fresh native checks/four-position turns; test clean Worker size fallback and actual8deep/fairness. Preserve all other held gates and rollback obligations. See [phase289](./performance-experiments/2026-10-29-worker-catchup/phase289/README.md).


### 2026-10-30 — Worker catch-up phase290

Phase290 closes raw-tail integration functionally. Before timed8 inspect/alleviate partial-turn3+4+1 alignment; then rebuilt deep8, native composed size/fairness and Page64. Keep normal comparison/release held and all gates unchanged. See [phase290](./performance-experiments/2026-10-29-worker-catchup/phase290/README.md).


### 2026-10-30 — Worker catch-up phase291

Phase291 closes partial-turn alignment. Execute rebuilt291deep8at original30s/default limits, retain complete traffic, then Page64and remaining native/gate obligations. No normal comparison or release work yet. See [phase291](./performance-experiments/2026-10-29-worker-catchup/phase291/README.md).


### 2026-10-30 — Worker catch-up phase292

Execute frozen deep8cell next; record actual native progress/failure and traffic before Page64and remaining held gates. See [phase292](./performance-experiments/2026-10-29-worker-catchup/phase292/README.md).


### 2026-10-30 — Worker catch-up phase293

Deep4and8both fail30s. Next real Page syncing joined deep at lab64, then fixture recipe/withheld/normal gates. Preserve native range fallback/fairness and stale-tab/rollback obligations; no release work. See [phase293](./performance-experiments/2026-10-29-worker-catchup/phase293/README.md).


### 2026-10-30 — Worker catch-up phase294

Run frozen joined Page64deep once next; preserve actual outcome before fixture recipe and withheld/normal gates. No normal comparison/release activation. See [phase294](./performance-experiments/2026-10-29-worker-catchup/phase294/README.md).


### 2026-10-30 — Worker catch-up phase295

Next rerunnable civil-date fixture generation with early editable cards and unchanged history/device asymmetry; then withheld yield cell/normal gates. Bulk4/8and Page64all fail30s; preserve proof/evidence-cost investigation and native compatibility obligations. See [phase295](./performance-experiments/2026-10-29-worker-catchup/phase295/README.md).


### 2026-10-30 — Worker catch-up phase296

Run the phase296recipe, retain generation failures/success identities, then fresh civil preflight before withheld signed0ab/yield cell and normal gates. Do not append late cards after old backlogs or bypass freeze logic. V2 compatibility/fairness obligations remain. See [phase296](./performance-experiments/2026-10-29-worker-catchup/phase296/README.md).


### 2026-10-30 — Worker catch-up phase297

Fresh civil fixture is now verified. Next signed0abwithheld/default flags, then normal cases with original gates and per-case editability preflight. V2 remains development-only; preserve all deep failures and compatibility obligations. See [phase297](./performance-experiments/2026-10-29-worker-catchup/phase297/README.md).


### 2026-10-30 — Worker catch-up phase298

Fresh fixture now has semantic writer-role adapter. Freeze and run signed0abwithheld first, then yield-only matched withheld and current ordinary/fairness cases with original absolute/native gates. Deep and compatibility blocks remain. See [phase298](./performance-experiments/2026-10-29-worker-catchup/phase298/README.md).


### 2026-10-30 — Worker catch-up phase299

Execute missing signed0abwithheld first under299, record functional and independent latency outcomes, then matched yield-only/current ordinary/fairness cases if classification allows. All deep/compatibility and release holds remain. See [phase299](./performance-experiments/2026-10-29-worker-catchup/phase299/README.md).


### 2026-10-30 — Worker catch-up phase300

Missing signed0abwithheld baseline nowpasses. Next matched248-onlywithheld, then current291normal/multi-account fairness. Preserve tails, all deep failures and v2compatibility/release blocks. See [phase300](./performance-experiments/2026-10-29-worker-catchup/phase300/README.md).


### 2026-10-30 — Worker catch-up phase301

Next run pinned-browser cohort in fixed source order; do not pair across the old/new binary break. Preserve ordinary/deep/compatibility and release blocks. See [phase301](./performance-experiments/2026-10-29-worker-catchup/phase301/README.md).


### 2026-10-30 — Worker catch-up phase302

Next fixed248-onlywithheld, then current291normal and fairness under301. Input miss, deep failures and v2compatibility remain open. See [phase302](./performance-experiments/2026-10-29-worker-catchup/phase302/README.md).


### 2026-10-30 — Worker catch-up phase303

Next fixed current291normal then multi-account fairness. Yield withheld gap is filled; current range deep/compatibility and release blocks remain. See [phase303](./performance-experiments/2026-10-29-worker-catchup/phase303/README.md).


### 2026-10-30 — Worker catch-up phase304

Finish frozen fairness, then approved lab-only Worker CPU profile/factorial4range screen; default-off writer and realv5publish before any landing. Deep/marker/compatibility blocks remain. See [phase304](./performance-experiments/2026-10-29-worker-catchup/phase304/README.md).


### 2026-10-30 — Worker catch-up phase305

Next default-off range writer, realv5livepublish and approved isolated7factor range4lab screen/profile/ablations. Current normalmarker/fairness/deep and stale-tab/rollback blocks stay open. See [phase305](./performance-experiments/2026-10-29-worker-catchup/phase305/README.md).


### 2026-10-30 — Worker catch-up phase306

Begin fictional-only range4Worker CPU profile and seven-toggle8run+2plain lab screen, then contributor ablations and one frozen original-gate stack. Measure realv5publication; v3lab result is not established production cost. Writer stays default off; full-red attempt and marker/fairness/deep/compatibility blocks remain. See [phase306](./performance-experiments/2026-10-29-worker-catchup/phase306/README.md).


### 2026-10-30 — Worker catch-up phase307

Lab screen/ablations/original-gate challenge complete with failures retained. Next isolate
withheld-hint scheduling (16.609/18.967speerp95) with C/E/GwithoutunsafeF, then native8fairness
and verification hardening separately. Byte-comparison/storage work is the stronger profile lead.
Keep range writer default off, all gates, full-unit red history and v2stale-tab/rollback holds;
no normalPage/Workercomparison or release work. See
[phase307](./performance-experiments/2026-10-29-worker-catchup/phase307/README.md).

### 2026-10-31 — Worker catch-up phase308

Next bounded performance investigation: use the retained 2,048-position failures to trace why
local preparation repeatedly returns `activity-or-journal` and does not commit after typing
stops. All six runs have 112–120 overlapping keys, passing input/peer/marker timings and exact
archive/Undo checks, but zero completions and counter v2 after the unchanged 120-second wait.
Cold reopening was not reached. Preserve this before evidence and its deadline. The trace can
begin without a phone.

Then address R's initial missing-hint wait, its 2.560/2.553-second post-drain diagnostic tail,
and healthy-hint arm/rearm behavior. Harden G and any immutable-prefix reuse separately.
Named hints show modest traffic savings. Review the design-only self-contained page receipt
against the ten-reader inventory, membership/replacement replay, cuts within pages, logical
budgets, audit units and old-tab/rollback fences before implementing a format. Keep the range
writer default off, V confined to the lab, service automation off and every gate unchanged.
No release preparation. See [phase308](./performance-experiments/2026-10-29-worker-catchup/phase308/README.md).


### 2026-10-31 — Worker catch-up phase309

The maintenance trace confirms periodic idle receive enters membership discovery's storage queue,
interrupts preparation and incurs60sretry. It also contradicts the proposed inevitable verifying
stall: with those periodic polls paused, unchanged preparation/removal completes in36.012s and
actual cold passes. The operator's stop condition applies before S/Y/P. Both grown typing cases
and idle-with-polls retain their120scompletion failures; no cold credit for those timeouts.

Reconsider the next lab repair with this evidence: distinguish discovery queue priority from
typing-driven flushes before Y; measure S as efficiency rather than assume one-miss starvation.
The approved dense P exploration, P/V screens, R1scomparison,3072index diagnostic, three new
D pairs and original/grown three-replicate gates remain unrun after this stop. Landing requirements
for S/Y/G/R/D/P are separate in the report; no hardening is started. Keep V out of candidate,
all security checks/gates/deadlines,750msquiet/defaultoff writer/service automationoff, and the
frozen phase308lab intact. See
[phase309](./performance-experiments/2026-10-29-worker-catchup/phase309/README.md).


### 2026-10-31 — Worker catch-up phase310

Next SxYnormal/withheld once per arm, original writer-only120swait and >=60keys unchanged;
report every reader's completion/journal/capacity and best-arm reader-idle with polls on.
Reader S0paused confirms one-entry slice cliff; S1progresses rapidly then capacity-halts before
cold. Pmay remove duplicated-page pressure but is unbuilt. Keep all later P/V/R/index/D/gate
screens, reader diagnostics in every grown/index case, all security/compatibility holds and
no-hardening rule. See
[phase310](./performance-experiments/2026-10-29-worker-catchup/phase310/README.md).


### 2026-10-31 — Worker catch-up phase311

Next isolated Pdense-receipt build and interior-page-cut/cold probe, then P/Vandremainingordered
screens using S1Y1. Writer completion now passes both hint conditions in that arm, while reader
capacity remains. Include reader completion/journal/capacity in every grown/index case and
preparation bytes in Pcomparison. All originalgates/limits,3replicates/anyfailure rule,Vcomparison
only,defaultoffwriter/serviceautomationoff remain; no hardening. See
[phase311](./performance-experiments/2026-10-29-worker-catchup/phase311/README.md).

- 2026-10-31 phase312 checkpoint: P exploratory prototype/probes complete, no acceptance or landing. Continue with genuinely P-grown cohorts and the declared P/V, maintenance, R,3072,D and original/grown three-replicate screens. Reader capacity and all failed cells stay visible. Physical-browser same-page-cut/process-reopen, all compatibility/format/verification hardening and separate S/Y/G/R/D landing needs remain open; do not start hardening without operator decision. [Evidence](./performance-experiments/2026-10-29-worker-catchup/phase312/README.md).

- 2026-10-31 phase313: P with full comparison clears the three-replicate deep screen (19.268/22.011/19.764s); Poffmisses one at33.468s. All12cold exact, no credit/landing. Genuine paired2,048writer fixtures ready. Next execute the eight declared grown cells with reader capacity/durablebytes, then R,3072,D and all original/grown three-replicate gates. Do not start hardening; Pcompatibility/format and separate S/Y/G/R/Dlanding obligations stay open. [Evidence](./performance-experiments/2026-10-29-worker-catchup/phase313/README.md).

- 2026-10-31 phase314: four Ponpaired-grown writer journeys meet measured predicates and both offline cold profiles; four Poffwriters hit preparation capacity (one also peer2.5smiss). One Ponreader completes belowcap, otherscensored. All attempt/family/capacity/load evidence retained. Next R1500/1000,3,072reader/index diagnostics,Dpairs,original+grownthree-replicate gates; no hardening or credit. Capacity-refusal owner-error/UX remains separate. [Evidence](./performance-experiments/2026-10-29-worker-catchup/phase314/README.md).

- 2026-10-31 phase315: R1000gives1.91/1.95spost-drainp95 versus1500's2.51/2.45; carry1sforremaininglabworkonly. Normal repair remains armed96.9%/50.7%oftyping, so unchanged-traffic claim is open; maintenance completion censored. Next3,072reader/index diagnostics,Dpairs,alloriginal+grownthree-replicate gates. No hardening or qualification. [Evidence](./performance-experiments/2026-10-29-worker-catchup/phase315/README.md).

- 2026-10-31 phase316: common3,072history ready via real accepted edits, with original30minute failure and one helper failure retained. Pending input recovered offline, final+1,024/only-target archive independently checked; no cold failure. Next four reader/index/capacity diagnostics P0/P1/P1/P0, then Dpairs and original+grownthree-replicate gates. Rnormal-traffic cost remains open; no hardening. [Evidence](./performance-experiments/2026-10-29-worker-catchup/phase316/README.md).

### 2026-10-31 — Phase317: Continue D cost controls, then original and grown gates

All four predeclared real3,072 reader diagnostics retained. Full per-run index fallback, map-family/durable bytes, timing curve, interruptions and cold exposure recorded; capacity throws remain owner-error/halted, not parked. Reopen behavior traced without building a fix. S landing explicitly requires specific skipped/capacity mapping and reopened-journal coverage. Two Roff normal controls declared before D pairs. Evidence/docs only, no credit or hardening. See[phase317](./performance-experiments/2026-10-29-worker-catchup/phase317/README.md).

Phase317 measurement limitation: all four detailed event buffers filled before the boundary, so exact first fallback positions and late native per100costs are unmeasured. Retained uncapped scalars/network show77versus1full ledger checks and a P0cursor bend at2,400–2,600; those do not replace the missing event. Dense-on27.887MBfits, but one of two reader maintenance windows times out; no qualification claim.

### 2026-10-31 — Phase318: normal cost controls and separate D benefit

All eight predeclared normal runs pass functional,16cold and measured predicates. Roff2controls versus R1000/Doff3arms show no added token/quiet-read cost in these windows, with0Ractivations in all3R1000/Doffarms; prior315normal episodes remain. Dspeeds H1in all3pairs(~7.5sin the two less-contended pairs), removing/defering unrelated quiet-peer probes; H2mostlyunchanged. Source/build/gates unchanged. Continue smallest selected Doffstack to3rep original/grown challenge; no hardening or credit. See[phase318](./performance-experiments/2026-10-29-worker-catchup/phase318/README.md).

### 2026-10-31 — Phase319: retain original preconditions and immediate cold-stop visibility

Recreated genuine current-civil original1024single-entry caught-up H2profile through real sync, whole archive exact/counterv2/onlyH2changed; retained distinct grown2048and native/Goals prepared-v5preconditions. Added observation-only cold-stop markers and explicit old-fixture selector; independent ASTchecks preserve all old expectation/test/wait nodes and existing config hashes. Declared30original+6separate grown runs before start, unchanged gates/deadlines,3percell/onefailfailscell; per-owner interruption/retry reporting. Evidence/docs only, no hardening or credit. See[phase319](./performance-experiments/2026-10-29-worker-catchup/phase319/README.md).

### 2026-10-31 — Phase320: retain exposure failures; no hardening without operator decision

All36declared journeys retained, functional/cold guards pass, no no-Fcold failure. Eight of ten original cells meet all predicates; both old1024maintenance cells fail unchanged>=60overlap in all3runs(19–31keys), all other predicates pass. Both separate grown cells pass3/3including85–120overlap,120swriter completion,16msinput/2.5speer/markers/cold. Late withheld post-drainp95=1.832/1.710/1.824s. Grown writers finish40.8–76.7safterlastkey;32priority interruptions/retry clocks recorded, no startsduringtyping/drain, readercompletion1/6otherscensored. Capacity mapping/reopen and separate landing contracts documented; exact3072index fallback remains unmeasured due event overflow. No hardening, credit or release work. See[phase320](./performance-experiments/2026-10-29-worker-catchup/phase320/README.md).

### 2026-10-31 — Phase321: reader censoring resolved for the observed grown cohort

Six predeclared grown diagnostics on unchanged313assets/stack retain the original writer wait, then observe both owners to completion/halt/absolute120safterlastkey before original cold. All6readers(43.982–90.905s)and6writers(53.123–79.245s)complete inside120s; zero capacity/halts,12coldchecks exact. Five readers finish4.263–22.817safter writers. Perowner attempts/jobs/retry clocks/journal peaks retained;38priority10sclocks, no new startsduringtyping/drain. Application source/build unchanged, only observation spec copy; no gate credit/hardening.

Operator amendment effective from321: >=60typing/catch-up overlap applies only to grown fixtures. Future1,024-position old-maintenance cells report overlap as information; every other predicate stays required. The assumption that the old backlog lasts for60keys has expired. Phase320recorded failures/verdicts are preserved byte-for-byte and not regraded. This321diagnostic is not a gate and grants no acceptance credit. Future gate plans must carry the amended scope explicitly. Hardening remains an operator decision; none started. See[phase321](./performance-experiments/2026-10-29-worker-catchup/phase321/README.md).

### 2026-11-01 — Catch-up serialization lab stopped at phase322

Resolve the profiled diagnostic's cold WebAuthn failure before further lab runs, under the no-Fcold stop rule. Then run75msbaseline and compare batched/concurrent/both starting from main's bounded receivePrefetch; evaluate transferred ordinary handoff separately from mandatory rotation/maintenance fences, then timing ablations with actual live/maintenance exposure. Current0/50msdata show serial-latency sensitivity and mostly idle Window, not a complete explanation of remaining4.0–4.4s. No candidate built, no hardening or release credit. [Evidence](./performance-experiments/2026-10-29-worker-catchup/phase322/README.md).

### 2026-11-01 — Phase 323: review before any hardening

Review idle-check coalescing/read-ahead as a network-latency tradeoff, with 0 ms regression and wider-page index amplification retained. Choose P’s durable-format contracts before landing; rerun beyond the index limit and multi-account fairness for B8. Review zero-extra-priority-retry latency versus replay/CPU/battery cost; preserve every authority/journal/handoff guard and fix the separate capacity→owner-error mapping only in an authorized bounded repair. Audit actual fixture document sizes before claiming nominal 13 k Goals coverage. No hardening/release work begun. [Results and separate landing requirements](./performance-experiments/2026-10-29-worker-catchup/phase323/README.md).

### 2026-11-01 — Phase 324: stopped parsed-page reuse experiment

Before resuming the lab, repair the prototype's dense stored-replay mode only in a new bounded phase, reviewing all expectedRecord branches and adding expired-historical versus expired-live, tuple/duplicate and erasure controls. Preserve the failed cold journey. Then revisit the remaining mixed B×P screen, profiles, live/grown checks, cap prediction, sender wait study and read-only signed multi-publisher-tip contract. No winner or production/default decision yet. [Stopped evidence](./performance-experiments/2026-10-29-worker-catchup/phase324/README.md).

### 2026-11-01 — Phase 325: sender-wait three-arm comparison queued

After the phase 324 cold-replay blocker and valid candidate-stack screen, compare coordinated-2000, reference and immediate/in-flight coalescing in 18 declared journeys: paired 150 ms and single 500 ms, three per cell. Include both directions, accepted positions per 100 keys, route-specific read/write costs and timed exact offline cold opens; preserve all gates and leave defaults unchanged. No implementation or measurements yet. [Declared order and controls](./performance-experiments/2026-10-29-worker-catchup/phase325/README.md).

### 2026-11-01 — Phase 326: lab screen completed; maintenance and paired-writing blockers

Keep stored-mode repair and parsed-page reuse development-only pending separate hardening decisions. Next bounded diagnosis should capture the original snapshot-building owner-error (all3 grown withheld writers, not measured capacity) and the Worker/Window workspaceFinish refusal behind paired-writing closure; preserve synchronous journal admission and every fence. Repeated deep screen selects E1B1P1 for lab stages only; index charge is not RAM. Sender policy remains undecided despite complete grid because paired cells fail and latency/cost/cold must be assessed together. Review the signed multi-publisher-tip contract separately before any endpoint. Existing dense-format old-tab/rollback/handoff contracts, capacity mapping and fairness/past-cap work remain open. No release prep/hardening. [All runs and queue](./performance-experiments/2026-10-29-worker-catchup/phase326/README.md).

### 2026-11-01 — Phase327: local baseline warm-audit disagreement is the next fault target

A tagged paired reference run pinpoints repair-required in localBaselineReuse.compare, reached by the scheduled full warm audit; subsequent native-owner withdrawal closes the Window. Next isolate the first differing census/delivery/inbound field and exact committed-prefix/owner/baseline evidence on both sides, with bounded hashes/counts rather than writing. Preserve the full semantic oracle and terminal security behavior; determine which projection or comparison scope is wrong before repairing. No observed RPC quota saturation, and Window fail callbacks were downstream. This does not prove all prior closures or phase326's grown building failure share a cause. Lab-only; no landing/hardening/release. [Trace and separate requirements](./performance-experiments/2026-10-29-worker-catchup/phase327/README.md).

### 2026-11-01 — Phase 328: provenance correction complete; fault target unchanged

The phase327 log-index correction changes no result. The next substantive diagnostic remains the first differing census/delivery/inbound field and captured evidence identity in the warm full-versus-incremental ledger comparison; preserve every guard. [Correction](./performance-experiments/2026-10-29-worker-catchup/phase328/README.md).

### 2026-11-01 — Phase329: scope diagnosis confirmed; paired latency and unrun controls remain

The lab mixed dense/legacy replay reuses a stale turn; focused controls and a matched unrepaired grown recurrence confirm the retained receipt defect. Private repair passes18paired functional/both-maintenance/cold journeys and3repaired grown measured journeys. All6paired latencycells remain red, including one1.422sinputp95outlier; trace on the common larger fixture before selecting a sender policy. Device1single500 and finaldeep0 control are unrun because the unrepairedP1maintenance owner-error triggered the explicit functional stop. Resumption and hardening need operator direction; no main/source/default/format change or release work. [Allruns and separate limits](./performance-experiments/2026-10-29-worker-catchup/phase329/README.md).

### 2026-11-01 — Phase330: admitted-checkpoint return comparison remains unmeasured

The first new harness attempt stops before history creation because it compares offline pre-backlog C to the final archive. Correct C's normal-sync preparation on a separately resumed attempt, retaining full archives/catalog exposure/install/Undo/cold checks and the frozen0/50ms ×3 plan. All12Breturn journeys and6loaded A/C companions are unrun; no snapshot speedup or storage-tail input result exists yet. Do not conflate the harness precondition failure with a product install defect, or phase329's unresolved paired latency. [Stop and declaration](./performance-experiments/2026-10-29-worker-catchup/phase330/README.md).

### 2026-11-01 — Phase331: previously unrun controls complete

Device1single500all3policies and repaireddeep0nowfunctionally/coldexact; no acceptance credit. Continue matched checkpoint preparations and only then the separately declared idle-warm-audit arm. Existing paired latency deficits remain unresolved. [Controls](./performance-experiments/2026-10-29-worker-catchup/phase331/README.md).

### 2026-11-01 — Phase332: checkpoint comparison measured; idle-audit arm next

Matched checkpoint cuts return visibility18.939→2.363s/26.243→2.760s at0/50ms on1024corpus, all primaryarchive/Undo/cold exact. Loadedproducer/admitterinputp95under16ms inthislab; install itself n0/1unexposed. Keep unresolvedone-offdownloadobservationtimeout visible, no browser20limit claim. Automatic service history remains off; no default/format/trust changes. Proceed idle-warm-audit arm with full oracle/guards/hardrowbound, same329fixture. [Allattempts](./performance-experiments/2026-10-29-worker-catchup/phase332/README.md).

### 2026-11-01 — Phase333: idle-audit evidence available, no candidate promoted

Twelve declared paired journeys and per-audit/read-turn/native-queue observations preserved, functional maintenance/cold exact. Consult every directional predicate before selecting further work; no default/hardening/landing or release preparation. The reference-policy input outlier remains unresolved by this two-policy screen. [Results](./performance-experiments/2026-10-29-worker-catchup/phase333/README.md).

### 2026-11-02 — Phase334: trace-only follow-up after signing241–333

All93preparedcommits signed locally; no push/release. Next possible lab questions are aggregated-instrumentation/exactcooperativeprefixloop cost and receiver progress under continuousbidirectional writing, including untaggeddelivery storage boundaries. Existing30journeys/60owners retained; four333latencycells remain failed despite exactwriting/cold. No implementationselected or hardeningstarted. [Details](./performance-experiments/2026-10-29-worker-catchup/phase334/README.md).
