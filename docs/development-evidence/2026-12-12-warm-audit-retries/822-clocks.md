# Phase 822 · Three independent budgets can charge one another for the same pause

An audit can spend almost the entire initial inspection waiting on timers. The owner checks whether independent replay matches the retained result. It gets interrupted before it can even finish walking the input.

## Why this can happen

1. The [capture owner](../../../src/crdt/accountCapture.ts) puts a [budget](../../../src/crdt/cpuBudget.ts) around each v9 storage operation with CPU yielding enabled. It puts a second budget around the interruptible background job. The [maintenance wrapper](../../../src/crdt/contentMaintenance.ts) has its own timer. All three are in the chain for one audit.
2. [Full verification](../../../src/crdt/accountReceive.ts) asks [cooperative inspection](../../../src/crdt/inboundLedger.ts) to call the task's wait method at each checkpoint. One checkpoint can invoke all three timers in order. These are checkpoints in a generator, not separate uploads or cryptographic checks.
3. Each wrapper pauses for a new task after eight elapsed milliseconds and restarts its own clock on return. Once all three are due, a four-millisecond wake time is enough for the other two waits to consume the first wrapper's entire next budget. The same applies to the second and third wrappers. Even an empty continuation can repeatedly take three timers until an interruption or faster wake breaks the pattern. Actual wake times vary.
4. Foreground work still interrupts this audit. After the physical pass reaches the end, a failed semantic attempt loses the independent reconstruction and forces another physical pass before trying again. That makes the extra waits especially expensive.

## Controlled reproduction

Run `node test/automatic-history-lab/audit-clock-controls.mjs`. It loads the real wrappers with private test clocks and a no-work continuation. Start with all three due. Count the timers fired by 100 consecutive checkpoints.

| Simulated time to wake | Independent timers | Shared last yield | Longest uninterrupted series with all three firing, independent |
| ---: | ---: | ---: | ---: |
| 3 ms | 3 | 1 | 1 |
| 4 ms | 300 | 1 | 100 |
| 5 ms | 300 | 1 | 100 |

In both modes another eight milliseconds of work caused a further yield. In four separate cases, queued work, input, suspension or closing the owner during the first yield interrupted the task before the test effect ran.

## Generated browser experiment

The [probe](../../../test/automatic-history-lab/audit-probe.mjs) counts checkpoints during initial inspection only. It tracks the three exact task objects in the active audit and records sequential waits, including resumption overhead. A triple means all three fired at the same checkpoint. Elapsed inspection spans entry to successful return, or to the last observed timer return if interrupted. An interruption can therefore exclude a final interval of work. Timers exclude ordinary I/O and other awaits. These are elapsed times, not CPU samples.

The optional `LAB_AUDIT_SHARED_CLOCK=1` build uses the most recent completed yield by any of these three tasks as a lower bound for each wrapper's own last yield. It does this throughout that audit turn, including outside inspection. The binding ends on release. No sharing across turns or owners. This is a transform of the generated lab Worker only. It keeps all three checkpoints, current-owner checks, authority and integrity checks, the interruption conditions and the eight-millisecond threshold. It caches no evidence and changes no persisted data.

Follow [phase 820](820-method.md), now with the timer hooks included in the probe. Set `LAB_STEADY_SECONDS=30` for the short comparison and 120 for the sustained check. Build once with the extra option unset and once with it enabled. Use fresh generated profiles, a 45-second observation after drain and the same simulated 40 ms per direction. The comparison and host summaries are in [phase 823](README.md).
