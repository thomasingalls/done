# For docs/decisions.md (phase 592)

### 2026-11-29 — A hint asks automatic history for a recheck instead of ending its paused sequence (phase 592)

**Who decided what.** The coordinating session chose this step from the findings of the lab gate
(phase 583, AUTO-HIST-HINT-RESTARTS), on the operator's standing instruction of 2026-11-29 to
"keep going with the patchfiles all the way through automatic history discovery work", which the
coordinating session reads as the automatic service history work. On switching automation on, the
operator's words stand: "i'd like to see it working after the whole set of planned work is done, but
probably yes", so `VITE_ACCOUNT_HISTORY_AUTO` stays off. The coordinating session set the rule (a
hint still makes the scheduler look; a paused sequence ends only when the look shows a different
catalog; a device's own change does not restart its own sequence) and the limits. The builder chose
what the recheck compares, that a hint during a running command is handled by the same recheck,
and one recheck per command.

**What is built.** A hint (a session renewal, a notification re-subscription, a page command's end,
coming online, or any control notification, this device's own included) still asks for an
inspection and is never lost. Before the next command of a paused or continuing sequence that
inspection runs first, at the moment that command was due, and is compared with the answer the
command was chosen from: the latest verified snapshot's sequence, the pending state, how this
device's own saved snapshot stands, and a pending or saved snapshot too large to install with its
size. The same: the command follows at once, keeping its place among the three actions and the wait
it had done. Different: the recheck is the first inspection of a new sequence, whose next command
waits as before. Every other field the next command is chosen from is compared or follows from
those, so a change the scheduler would act on cannot be passed over. Changes the inspection cannot
show (a prune by another device; a membership change while nothing is pending or saved) were never
seen before either, and today's fresh inspection would choose the same command from the same
answer.

**Amends** phase 126's "rechecking readiness, activity and newer control evidence before each"
command and phase 580's "newer control evidence still ends it and asks for a fresh inspection": a
hint is no longer newer control evidence by itself; only a recheck that shows a different catalog is.

**Not amended.** The one-minute bound, the opening floor, the kept conditions, one inspection and at
most three actions a sequence, the backoff and its events, the halts, phase 584's count and delay,
phase 590's discard rules, and nothing cancels a running command. No service change, no new request
beyond the inspection a hint already caused, no stored or wire format change, no product sentence.
`src/crdt/accountReceive.ts` is unchanged.
([phase 592 record](development-evidence/2026-11-27-post-release-repair/592-history-hint-restarts/README.md))
