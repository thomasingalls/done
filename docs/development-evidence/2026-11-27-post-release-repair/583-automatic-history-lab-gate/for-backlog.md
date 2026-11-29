# Backlog changes from phase 583

**AUTO-HIST-STAGES**, after the phase 580 sentences about S6, add:

> S7 ran (phase 583, lab only, flag off in the product). At 2,207 uploads, with both devices typing
> a card every 0.4 s, Create, Verify and Prune ran on both devices, completed, and admitted two
> snapshots, at 0 and 50 ms, with no 429. The control (phase 580's rule switched back) never
> started. Two gates failed. (1) The bounded start came up to 3.0 s after its minute, in 8 and 9 of
> 22 starts, each waiting only for a durable workspace. (2) After each Verify, both devices
> installed the admitted snapshot in one storage task of 1.6 to 5.2 s. Card saves waited behind it,
> with the compose field read-only for up to 5.8 s. Also measured: hints that change no catalog (the
> session renewal about every 4.8 min, the notification re-subscription after it) end a paused
> sequence, as does a device's own publish, admit or prune. So 22 commands of about 2 to 3 minutes
> in all spread over 13 minutes. Under typing that steady, local reduction never ran. Not yet
> decided: what gate 1's bound should mean, and the install. S7 is not passed.

**HIST-TURN-HELD**, at the end, add:

> *Phase 583 (S7, lab):* under two devices typing a card every 0.4 s, each command held the turn
> for its whole length (0.5 to 31 s) and waited at most 1 ms for it. Of 39 saves over two runs,
> four waited for a staged handoff (1, 182, and up to 26 ms) and three went again. No floor or
> last-place grant fired, so the long holds under heavy sync were not reached. Local reduction
> never ran, so nothing waited behind a command. The open choice above stays open; this lab gives
> it no reason to bound the wait.

**HIST-SAVE-INTERRUPTS-REDUCTION**, at the end, add:

> *Phase 583 (S7, lab):* not reached. Local reduction made no attempt on either device in 18
> minutes of steady typing, because it waits for ten quiet seconds. So no preparation was
> interrupted, none waited for the turn, and none ran between two commands. To measure this, a run
> needs pauses in typing, or local reduction needs a bounded start of its own (see the new entry
> below).

**New: HIST-INSTALL-HOLDS-WRITING — installing an admitted snapshot holds writing for seconds on
every device** (phase 583, measured in the lab). About 2 s after the service announces an
admission, each device's receive lane installs the snapshot in one foreground storage task. That
took 1.6 s and 3.3 s for snapshot 1 (0.38 MB) and 3.1 s and 5.2 s for snapshot 2 (1.6 MB), on
unreduced ledgers of 5,400 and 14,400 records or more. Card saves wait behind it, and the compose
field stays read-only, so keys typed then do not show. This is the operator's "unskippable pause on
user input" from automatic maintenance: typing does not cause it, the admission does. It goes past
the 1.5 to 2.2 s the operator accepted for now. Measure it on a reduced device; then consider
installing in slices or beside writes.

**New: AUTO-HIST-HINT-RESTARTS — hints that change nothing restart a paused sequence** (phase 583,
measured). The session renewal and the notification re-subscription each call the scheduler's
`hint`. A device's own catalog change hints that device too. Each ends a paused sequence, and the
next command waits for a fresh inspection and another minute. In the lab that happened twice per
run, besides the own-change restarts. A hint should end a sequence only when the catalog changed.

**New: LOCAL-REDUCTION-NO-BOUNDED-START — local reduction never runs under steady typing** (phase
583, measured). It needs ten quiet seconds. A device whose person never pauses that long never
reduces: 18 minutes, no attempt. Phase 580 gave history a bounded start for the same reason. Doing
the same here waits on AUTO-HIST-STATUS-WAKES-REDUCTION.

**AUTO-HIST-STATUS-WAKES-REDUCTION**, at the end, add:

> *Phase 583, measured:* under steady typing the history scheduler switches between idle and waiting
> at nearly every write, as the durable condition flips. That is 61 to 89 status changes a minute
> per device, each a refresh of local reduction.

**New: SYNC-STEADY-TYPING-BACKLOG — under steady typing on two devices, cards reach the other
device later and later** (phase 583, lab, with or without a command running). With a card every
0.4 s on both devices, the median arrival went from 2.5 to 4.5 s in the first minute to 11.8 to
13.4 s by minute 17. Not history's; its cause is not established.
