# Backlog changes from phase 580

**AUTO-HIST-STAGES**, after "S2 is done (phase 569)." and the S1 sentences, add:

> S6 is built (phase 580, flag off): ten quiet seconds still start automatic work at once; under
> input that never pauses that long, due work starts at the latest one minute after it became due,
> and each next command of a turn one minute after the one before; quiet sync lanes are waived once
> that minute is over, every other condition is kept; nothing starts in an owner's first ten
> seconds and nothing cancels a running command. The minute is the builder's proposal and waits for
> the operator's confirmation. S7 (the lab gate) has not run.

**AUTO-HIST-GAPS**, at the end, add:

> *Phase 580:* the scheduler now starts under steady typing (S6). Not yet seen in a browser: whether
> a durable workspace, which holds only between writes, leaves gaps for the bounded start under a
> card every 0.4 s; and whether cards typed during an automatic command started that way arrive in
> time (S7). A full Inspect, Create, Prune under steady typing takes about three minutes plus the
> commands, since each next command waits the minute too. The scheduler's status still cannot say
> which kept condition holds a due start (see AUTO-HIST-STATUS-WAKES-REDUCTION).

**HIST-TURN-HELD**, at the end, add:

> *Phase 580:* S6 was built without settling this, on its brief (which moved it to S7 and forbade
> changing how a command runs). The new rule makes it newly reachable: automatic commands now start
> under steady typing, where staged handoffs from two lanes and sync's use of the allowance are
> highest, so a command is likelier to hold the turn longer, and local reduction, which starts in
> the next quiet, waits behind it. S7 has to measure it; the choice above is still open.

**HIST-SAVE-INTERRUPTS-REDUCTION**, at the end, add:

> *Phase 580:* a turn paused between two commands shows `waiting`, not `running`, so automatic
> local reduction may now run between two commands of one turn (before, they ran back to back).
> Neither starts while the other runs. Measure at S7.

**New: AUTO-HIST-STATUS-WAKES-REDUCTION — every status change of the automatic history scheduler
wakes local reduction** (phase 580, read, not measured). `accountReceive.ts` calls local
reduction's `refresh` on each such change, though reduction reads only whether a history command is
running; and reduction counts a wake during its own attempt as a new event, so it tries a transient
refusal again (`automaticLocalRetention.ts:623`). This is why phase 580 added no status field naming
what holds a start. A fix would refresh reduction only when the history scheduler enters or leaves
`running`; it changes when reduction retries, so it needs its own step and test.
