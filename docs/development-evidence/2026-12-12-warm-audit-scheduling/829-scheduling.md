# Phase 829 · Separate ordinary replay retries from the rolling cursor

**Hypothesis.** The previous 120-second trace measured 40.57 combined device-seconds of background jobs that never reached a reference attempt. On the same generated accounts, these jobs and total queue occupancy including independent replays should fall on both devices. A reduction that trades the queue time for continuous bulk reads, stops retrying under load or misses independent equality after quiet is not a win. Measure foreground overlap and peer delivery separately.

## Conditions

- Keep the warm load, authenticated counter, per-store counts and bounds, 16-row / 128 KiB slice, interruption and authority checks. Every rolling pass still has a fixed target, with the original 256-row or five-minute deadline. A completed pass records a boolean inside that view only, including a pass finished by a foreground read. An unfinished first pass, new physical pressure, invalidation, resume, replacement or a baseline disables the shortcut.
- When ordinary replay is due, the next maintenance turn still checks the counter, shape and a bounded slice. If the preceding pass finished on this view and the rolling deadline is not due, proceed to fresh authority and independent replay even if this slice is not the last. Retain no partial semantic result. The full read compares the whole retained view before same-counter reuse (phase 828). Completion still requires independent equality.
- One timer per owner. The first forced attempt at 1,024 rows or positions remains immediate. A new crossing of either threshold interrupts a wait. After interruption of eligible work, wait at least one second between attempts and wake at quiet, subject to the original foreground rule. Under continuing forced pressure the scheduling delay is capped at five seconds from interruption, even with repeated input. A physical deadline takes precedence. Queue waits, suspension and runtime timer throttling can still delay actual execution. The same guard still yields to input and foreground work. Close cancels the timer.
- No changes to reduced replay, foreground verification, durable data, count queries or service operations.

## Controls

76 tests passed across warmAuditScheduler, warmContent and localBaselineWarm. The six new timing controls failed against immediate retries. Covered quiet and foreground settlement, sustained input, crossing each force threshold, an earlier physical deadline, close and a still-incomplete physical scan. Storage controls exercise foreground completion, new appends, elapsed time, resume and reduced exclusion. Type checking, changed-file lint and audit probe controls passed.

Next check a real ordinary owner across interruption, retry, semantic disagreement and cold reopen. Then repeat the two-profile desktop comparison at 400 ms cadence, 120 seconds of writing, 40 ms simulated each way and 45 seconds after drain. Keep the candidate separate from the envelope experiments.
