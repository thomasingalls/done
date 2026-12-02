# Phase 583: the lab gate for automatic history under typing (S7)

A measurement with gates. No product code, test, service or bookkeeping file changed. Base: the
product code of `b67fa9565` (phases 579 to 582, signed by the operator at 12:17, before the lab
builds at 12:28; `src/`, `test/` and `account-service/` matched it). The lab build adds
`VITE_ACCOUNT_HISTORY_AUTO=1` to the released flags; the product flag stays off.

## Verdict

| Gate | 0 ms | 50 ms | Bound | Verdict |
|---|---|---|---|---|
| 1 It starts | longest wait from due 62,979 ms; 8 of 22 starts past the bound | 62,966 ms; 9 of 22 | 60,400 ms | **fail** |
| 1 Control (phase 580's rule switched back) | no start in 244 s (A) and 180 s (B) of typing | not run | no start | pass |
| 2 It finishes | Create, Verify, Prune each completed, on both devices; none parked or halted | the same | each completes | pass |
| 3 Typing, during each command | keys ≤ 279 / 244 ms (A / B), cards ≤ 985 / 700 ms | keys ≤ 163 / 156, cards ≤ 693 / 1,192 | keys 595 / 1,172, cards 3,088 / 2,228 (0 ms); 432 / 1,372, 2,604 / 2,204 (50 ms) | pass |
| 3 Typing, in the 15 s after each Verify | cards 6,094 / 3,746 ms; field read-only 5,775 / 3,547 ms | cards 5,632 / 3,469; field 5,709 / 3,450 | the card bounds above | **fail** |
| 4 Cards arrive | longest 36.7 s during a command | 33.7 s | 77.7 s and 69.4 s | pass by its rule; the bound means nothing here |
| 5 Sync is not refused | no 429 of any kind, either device | none | none | pass |

Gate 1 misses by up to 3.0 s, within a fifth of its bound, so a repeat was allowed. None was run:
both runs fail for the same measured reason, and a third could not change the verdict.

## How work was made due

The seed's state; no transform touched a trigger. Each owner inspects once after opening. Create is
due at opening on both devices: the first ledger hint counts every physical record as growth
(A 14,402, B 5,407, over the 1,024), and the hour never binds because each device creates once.
Prune needs two admitted snapshots and the seed has none. So the chain is: A creates, B verifies
and creates its own, A verifies it, both prune. A types from the moment it opens. B opens when A's
first automatic command ends (61 to 62 s in), so B's Create cannot start before A's proposal is
published, and B types from the moment it opens. Each device types a card (5 to 8 keys and Enter)
every 0.4 s. Typing stops once a prune has ended and neither device has had anything due for 70 s.
The longest pause in typing was a 6.6 s hold (gate 3), never ten seconds.

## What ran, and what was only read

Ran: two lab builds, then `ctl0` (control, 0 ms), `tip0` and `tip50` (18 minutes of typing each),
one at a time under the shared lock, released after each (`lab-index.txt`: times, load, `ps`; no
other test process at any start; load 5 to 12). Phase 578's harness and seed (`565i/lab/snap-2000`),
put in `scripts/performance/lab583/` for each run and removed after it, filed as `lab-*.txt`. Its
build transform records the scheduler, the owner's turn, handoff waits and local reduction in the
Account Worker, and for the control switches the start rule back. Read only: the scheduler,
`historyBesideSync.ts`, local reduction, `historyMaintenance.ts`, the receive path, the service's
notifications, phases 578 to 580's records. No unit, node or packaged test was run.

## Gate 2: command times (s), beside phase 579's manual ones

| | Create A | Verify B | Create B | Verify A | Resume A / B | Prune A / B | Inspect |
|---|---|---|---|---|---|---|---|
| 0 ms | 20.4 | 20.6 | 13.8 | 18.0 | 4.7 / 5.9 | 11.3 / 7.3 | 0.7 to 4.9 |
| 50 ms | 31.0 | 30.8 | 19.1 | 19.4 | 5.5 / 8.0 | 12.6 / 9.5 | 0.5 to 4.7 |
| 579, manual | 16.8 to 17.0 (0 ms), 21.3 to 21.9 (50 ms) | the same | | | 1.4 to 1.6 | 3.0 to 3.5 | about 0.3 |

The service ends with snapshots 1 and 2 admitted (0.38 and 1.6 MB). B's prune came after A's, and
it also succeeded.

## Gate 3: the installs after each admission

Keys and cards typed during each command stay well inside their bounds. The failure comes 2 to 3 s
after each Verify ends. The service tells both devices a snapshot was admitted. Each device's
receive lane then installs it in one foreground storage task (`receiveHistory`, by the timing).
At 0 ms that took 1.6 s on B and 3.3 s on A for snapshot 1, and 3.1 s on B and 5.2 s on A for
snapshot 2. Card saves wait behind that task, and the compose field stays read-only ("Waiting to
save…"), so a person's keys would not show. The pattern is the same at 50 ms. The idle part behind
the bounds excludes the 15 s after each command and each device's first 30 s. Counted as idle,
those 15 s made the bounds loose enough to pass these holds.

## Gate 4: the bound says nothing

Cards reach the other device later the longer the typing lasts, with or without a command. At 0 ms
the median for A to B went from 2.5 s in the first minute after B opened to 11.8 s by minute 17.
For B to A it went from 4.5 to 13.4 s. The medians are alike in idle windows (7.4 s) and during
commands (7.2 s), and the control's four minutes match the runs' first four. So sync falls behind
steady typing on two devices in this lab. Twice the idle maximum is then 69 to 78 s. Every card
reached both devices; nothing typed was lost.

## Reported, not gated

- **The owner's turn (HIST-TURN-HELD).** Each command held the turn for its whole length (0.5 to
  31 s) and waited at most 1 ms for it. There were 0 to 4 saves per command, 19 and 20 in all. Two
  saves per run waited for a staged handoff: 1 and 182 ms at 0 ms, up to 26 ms at 50 ms. Three in
  all found a new handoff and went again.
- **Local reduction (HIST-SAVE-INTERRUPTS-REDUCTION).** No attempt on either device in any run. It
  needs ten quiet seconds and the typing left none. So nothing was interrupted, nothing waited for
  the turn, and nothing ran between two commands. The devices stayed unreduced, unlike phase 579's.
- **Pacing.** History had 372 grants per device at 0 ms and 368 at 50 ms, every one by the normal
  rule. No floor, no last place, no hold-back. The longest wait was 297 ms at 0 ms and 1 ms at
  50 ms. At most one request was in flight at a grant, and during commands at most one sync
  request was out at once.
- **Durable at the minute (gate 1's cause).** Found within 0.4 s for 14 and 13 of the 22 starts.
  Every later start waited for `durable` alone (writes pending) and began at the first durable
  moment, 0.42 to 2.98 s after the minute. The workspace went up to about 4 s without one.
- **The views.** During every automatic command the History section showed only its notes and an
  enabled Check history button; the local panel said "Automatic maintenance is on…" throughout.

## Also seen

- **Hints that change nothing restart a sequence.** The session renewal (about every 4.8 min per
  device) and the notification re-subscription 10 s later each call `hint`. Twice per run one
  ended a paused sequence, at the cost of an extra inspect and a minute. A device's own publish,
  admit or prune hints that device too, so its sequence restarts with an inspect a minute later.
  The 22 commands ran 133 s (0 ms) and 171 s (50 ms) in all, spread from 60 s to 850 s.
- **AUTO-HIST-STATUS-WAKES-REDUCTION, measured.** The scheduler switched between idle and waiting at
  nearly every write, as `durable` flipped. That made 1,105 to 1,595 status changes per device per
  run (61 to 89 a minute), and each one refreshes local reduction.

## What I would change (for the coordinating session and the operator; not built)

1. Installing an admitted snapshot should not hold writing for seconds. It could install in
   slices, or beside writes as history commands do since phase 575. Measure it on a reduced device
   first, against the 1.5 to 2.2 s the operator accepted for now.
2. Gate 1 needs a decision. Either state the bound as "one minute, then the next durable moment"
   (about 4 s at worst here), or let a command's first network step start without `durable`. The
   second needs a review of the handoff fences that condition protects.
3. A hint that changes no catalog should not end a paused sequence. A device's own catalog change
   could carry on its sequence, since its answer already says what comes next.
4. Local reduction has no bounded start, so under steady typing it never runs. Phase 580's
   treatment would apply once AUTO-HIST-STATUS-WAKES-REDUCTION is fixed.
5. Peer arrival under steady two-device typing needs its own investigation; it is not history's.
   And the History section should say when an automatic command runs.

## Limits and not established

One Mac, headless Chromium, no phone. Two devices on one machine, the service in the harness's
process, generated accounts in throwaway profiles. A key is timed from its keydown time stamp to
the next frame, and a card from Enter to its insertion in the page, so harness delays slow the
cadence rather than adding to these times. Each page held about 4,000 new cards by the end. Not
established: whether the installs are as long on a reduced device; whether peer arrival falls
behind as fast over 18 minutes without automatic history (the control ran 4); 150 ms (not run).
No tool call was refused. The harness is out of the tree, nothing of this phase listens or runs,
and the lock was released after each run.

## At review

By the coordinating session, 2026-11-29. A measurement; no product code changed, so there is no diff to review.

**Recomputed** from the three raw run files with a script of the coordinating session's own (`review-recompute.py.txt`, output `review-recompute.txt`), without the builder's summary script:

- **Gate 1** matches: the longest wait from due was 62,979 ms at 0 ms and 62,966 ms at 50 ms, with 8 and 9 of 22 starts past 60,400 ms. The control started no command in 244 s and 180 s of typing.
- **Gate 3, the hold after each Verify,** matches where it counts: the compose field was read-only for up to 5,775 ms on device A and 3,547 ms on B at 0 ms, and 5,709 and 3,450 ms at 50 ms, each within about 3 s of a Verify ending. Timed from the card's turn to its showing in the page, the longest card took 6,756 and 4,065 ms at 0 ms (the record gives 6,094 and 3,746 ms by its own measure). A first pass that timed cards from Enter showed nothing, because a read-only field delays Enter itself: the hold is in the harness's `held` figure.
- **During commands** typing stayed inside its bounds (cards at most about 1.0 s at 0 ms, keys at most 278 ms).
- **Gate 5** matches: no 429 among 3,023 and 2,888 recorded requests.
- **Command times** match the table.

**Not recomputed:** gate 4's medians by minute, the owner's-turn and handoff figures, the status-change counts.

**What this means.** The gate is not passed, and the failure is the operator's own condition ("we don't create an unskippable pause on user input if we're running maintenance tasks automatically"): after an admission, every device installs the snapshot in one storage task and nothing typed shows for up to 5.8 s. Typing does not cause it and cannot avoid it. So automation is not ready to be switched on, whatever else passes. Three readings of the coordinating session's own, to be checked:

- This is probably the "1.5 to 2.2 s moment" at admission that the operator accepted for now on 2026-11-28, whose cause was then not established (`docs/decisions.md`, the phase 570 entry). It now has a likely cause, and on these unreduced ledgers it is two to three times longer.
- It is not special to automation. A manual Verify ends in the same admission and the same install on every device. Automation makes it happen without anyone pressing anything.
- The devices in this lab never reduced, because local reduction also waits for ten quiet seconds. Whether the install is as long on a reduced device is the first thing to measure.

**Gate 1** is a question of wording more than of behaviour: every late start waited only for the workspace to have no writes pending, and began at the first such moment, at most 3 s after the minute.

**For the operator.**

1. The install after an admission holds typing for 1.6 to 5.8 s on every device. It needs its own step before automation can be on: measure it on a reduced device, then install in slices or beside writes.
2. Gate 1: either call the bound "one minute, then the next moment with nothing unsaved" (about 3 s more in this lab), or let a command start without that condition, which needs a look at what the condition protects.
3. Under a card every 0.4 s on both devices, cards reach the other device later and later (a median of 12 to 13 s by minute 17), with or without a history command. That load is far heavier than a person typing; whether it matters is yours to say.
4. Local reduction never runs while someone keeps typing, for the reason history did not before phase 580.

`for-backlog.md` is kept as the builder wrote it; its text is merged into `docs/product-backlog.md`.
