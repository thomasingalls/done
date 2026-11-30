# Automatic service history — phase126, 2026-10-27

**Current release objective, 2026-11-30.** The intended release enables `VITE_ACCOUNT_HISTORY_AUTO=1`. The ordinary build remains off until the operator authorizes activation. Automatic local reduction and automatic service history have separate flags. The following phase records preserve how the policy evolved. The [rollup in progress](progress.md) links to the latest measurements and open decisions.

## Owner and policy

The composed, scoped-access Account owner schedules the existing serial `history` commands.
Development bearers, detached accounts and receive-only owners cannot acquire the capability.
The same durability/handoff and pending-promotion fences, fresh authority/custody checks,
reserved sealing invocations, exact retained attempts, independent cold replay and authenticated
responses remain. No new stored format, server endpoint or cryptographic permission is added.

An unlocked, visible, online, active/durable owner waits for ten seconds of input quiet and quiet
foreground send/receive lanes. It does not overlap manual history work or automatic local
reduction. A turn contains an inspection and at most three existing actions, rechecking readiness,
activity and newer control evidence before each. One in-flight command still owns its native task
until it settles; the scheduler cannot cancel or shorten that command by declaring it idle.

*Amended by phase 580 (2026-11-29).* The assumption under the ten-second quiet rule, that a command
holds the storage queue for its whole length, expired with phases 575 and 578. Ten quiet seconds
with every condition holding still start a command at once. Under input that never pauses that
long, a due command starts at the latest one minute after it became due (the first look that found
it due; for each later command of a turn, the end of the one before); input never moves that
moment. Once the minute is over, quiet sync lanes are no longer required; visible, gate, sign-in,
durable workspace, no other history command, no local-history removal and no automatic local
reduction still are, and no timer runs while one of them fails: the event that restores it calls
the scheduler. Input between two commands pauses a turn instead of ending it; newer control
evidence still ends it. Nothing starts in an owner's first ten seconds. Nothing cancels a running
command ([evidence](development-evidence/2026-11-27-post-release-repair/580-scheduler-bounded-wait/README.md)).

*Amended by phase 592 (2026-11-29).* The assumption that a control hint is newer control evidence
expired: a hint says nothing about what changed, and the session renewal, the notification
re-subscription and a device's own publish, admit, discard or prune hint as another device's
change does (phase 583 measured each ending a paused turn, at the cost of an inspection and a
minute). A hint still asks for an inspection and is never lost. Before a paused or continuing turn's
next command, that inspection (a recheck) is compared with the answer the command was chosen from:
the sequence, the pending state, how this device's own saved snapshot stands, and a pending or
saved snapshot too large to install. The same, the command follows at once, in its place among the
three actions and after the wait it had done; different, the recheck is the first inspection of a
new turn, as before. One recheck before each command, however many hints
([evidence](development-evidence/2026-11-27-post-release-repair/592-history-hint-restarts/README.md)).

Inspect once after opening even with no new local growth, so a peer proposal can be discovered.
Resume saved publication/admission/discard intent through the existing owner. Independently verify
peer proposals. Keep a producer waiting for another device parked, and leave stale work for explicit
resolution. Never automatically discard a proposal or substitute the producer for an independent
admitting device. The existing single-member self-admission rule remains separate.

*Amended by phase 590 (2026-11-29), on the operator's ruling that day ("good default, go with
that").* The assumption under "never automatically discard", that a person has to decide each
discard, expired with phase 547: the owner now classifies this device's own saved snapshot against
the authenticated catalog, and some classes can never be sent. Automation discards this device's
own saved snapshot, through the existing Discard command, when the owner's answer says it is
blocked, superseded or stale, it is the pending snapshot and the account changed or it is too large
to install, or Resume says it is too large to send. A blocked one keeps its cancellation until the
other snapshot is verified or discarded (phase 547). Never one that waits for another device or can
still be resumed, never a cancellation already kept, never another device's proposal, including a
stale one any device may discard by hand. This also narrows blocker 2's "auto-discard manual work"
to snapshots that can still be sent
([evidence](development-evidence/2026-11-27-post-release-repair/590-automatic-discard/README.md)).

An automatic Discard carries the hash of the producer's saved checkpoint privately through the
durability wait and the owner's command queue. Under its turn the owner verifies the saved
attempt and reads the signed catalog again. It may record or send a cancellation only for that
same attempt if it still qualifies. A size refusal for saved writing is checked against the
checkpoint itself. If the attempt changed, became sendable, or is already being cancelled, the
command returns the fresh inspection. Resume can finish an earlier durable cancellation. The
hash stays inside the Worker. Manual Discard retains its existing behavior.

Create after **1,024 observed physical-record growth**, with at least **one hour between creations
within this owner lifetime**. These are conservative starting choices, not measured optima or a
durable cross-device quota. Growth is accumulated from already successful ledger-validation hints;
a local baseline cut must not erase growth already observed. Custody refresh invalidates the live
hint during history inspection. The policy retains numeric scheduling debt across that refresh,
then invokes a newly verified owner command. It retains no proof, keys, writing or authority from
the hint. A newly opened already-reduced account with no subsequent observed growth may not create
a snapshot immediately; inspection still discovers peer work. Persisting a global cadence or
measuring growth from service frontiers is separate work.

*Amended by phase 584 (2026-11-29).* The assumption under the paragraph above, that this device's
local record growth measures what the service history needs bounding, expired: a reduced device has
little local growth, a session rarely lasts an hour, and what grows is the uploads the service
accepted. A Create is now due when the last inspection showed at least **1,024 uploads since the
latest verified snapshot** (since the account began before the first; the inspection's
`positions.since`, counted from the signed catalog), the operator's retained release threshold (2026-11-30). Local
growth and the hour no longer decide anything here, and the scheduler no longer reads the local
hint. Once due, it waits a random 0 to 30 s and looks again (an inspection); a snapshot of another
device pending or admitted by then means no Create from that decision. The look becomes due when
the delay ends, and from then the rule under phase 580 applies unchanged
([evidence](development-evidence/2026-11-27-post-release-repair/584-history-upload-trigger/README.md)).

Only two or more snapshots schedule a prune command. That command still independently reads and
verifies **two unchanged admitted snapshots** and their parent relationship before requesting the
exact covered cut. Remember a successful pruned sequence within this owner to avoid redundant
unchanged pruning. A scheduling sequence, notification or local baseline cannot authorize pruning.

There is no new periodic catalog poll. Use the existing authenticated subscription's control and
ready hints, normal reopening, reachability/login changes and validated workspace/readiness events.
Content-only notifications do not request a new catalog inspection. Waiting/stale results park
until a meaningful control hint. A connection failure requires a new event and a minimum one-minute
retry delay, escalating to sixteen minutes; hints never erase that failure clock. Unclassified,
integrity, malformed-result or uncertain owner failures halt this policy for the owner lifetime.
Closing/locking disposes the timer, listeners and presentation port; late results cannot revive it.

The optional `devices.automaticHistory` port exposes frozen phase/reason and numeric/history-status
copies only. It is not a new permission or a public activation UI. Observer failures are isolated.
The existing explicit history controls and refusal behavior remain available.

## Activation blockers

1. ~~Native `create`/`verify` still perform potentially long cold preparation in the storage tail.~~
   *Amended by phase 575 (2026-11-28).* The assumption under this blocker, that cold preparation
   has to run in the storage tail, has expired: every history command now runs beside sync, in the
   owner's network task, and enters the storage queue only for its short storage steps (opening,
   custody, the first progress load, each save), so sending and receiving run between them
   ([evidence](development-evidence/2026-11-27-post-release-repair/575-history-command-beside-sync/README.md)).
   What remains of the blocker: quiet at entry still does not guarantee responsiveness at the
   moment the service publishes, admits or prunes (the 1.5 to 2.2 s the lab saw, accepted for now
   by the operator), the scheduler does not yet start under continuous typing (S6), and the lab
   gate (S7) has not run. Do not enable unattended production work until those are met.
   *Phase 580 (2026-11-29)* builds S6 (above, under "Owner and policy"); the bound is the builder's
   proposal and not yet confirmed, and S7 has not run.
   *Amended by phase 578 (2026-11-29).* The command's requests are now paced (S4): each history
   request waits, before it is signed, until the session's request allowance can spare it while
   leaving sync half the burst and room for its own requests, and a refusal for capacity is
   waited out instead of ending the command. In the lab at 2,207 uploads and 0 ms the busy device
   received no 429 during any command and every card stayed within the bound
   ([evidence](development-evidence/2026-11-27-post-release-repair/578-history-read-pacing/README.md)).
   Phase 597 applies the main exchange’s ten-second signing window to replay reads. If signing
   exceeded that window or the clock moved backward, the live owner builds a fresh request with a
   new nonce and expiry inside the same admission. A stopped owner ends the read. The freshness
   check is at handoff to the transport. Grant acquisition and the network can still take time.
   What pacing cannot promise: under sync that alone uses the whole allowance, history's floor of
   one request a second takes a unit sync wanted, about one sync refusal every ten seconds in the
   test; under sync that keeps three requests in flight without a gap, history takes the last free
   place once in ten seconds (the operator's decision, 2026-11-29: "Yes, after 10 s"), which can
   cost a sync request that wants a fourth place at that moment a refusal (none in the test); the
   device's estimate of the allowance cannot see a request the service still holds after the
   device stopped it, nor other clients of the same login session; and a card typed on the busy device in the last moment of its prune still took about 2 s
   in the lab, at the base too.
2. A saved proposal awaiting another device currently pins local retirement. Reconciliation after
   independent admission clears that pin through the existing exact saved attempt. With an offline
   peer the wait can be long. Do not silently remove the pin, auto-discard manual work or weaken
   admission; an earlier cut's source/reopen dependencies need their own proof and regression slice.
3. The unchanged **2.5s peer p95 gate**, typing, catch-up competing with editing and phone short-session
   bounds still apply before activation. Tiny correctness journeys do not establish those budgets.
   No new whole-client performance acceptance or phone speedup is claimed here.

## Evidence

[Phase126 packet](performance-experiments/2026-10-27-maintenance-continuation/phase126/README.md)
retains deterministic policy cases, deliberate-fault controls, actual scoped/native browser flows,
failed attempts and ordinary source/inventory checks. The initial older bearer fixture is retained
as a rejected test apparatus; granting it history access was not the repair. General qualification
and release preparation remain paused. Nothing is signed, pushed or deployed by this phase.

Phase130 follow-up: durable local preparation is implemented behind its own default-off
`VITE_ACCOUNT_RETENTION_RESUME` experiment. This does not enable the service policy or clear its
activation blocker: whole-client preparation/editing contention must still meet2.5s peer p95 and
phone/session budgets must be established separately. See [the implemented boundary](account-local-retention-preparation-journal.md#implemented-boundary-phases128130).

The 2026-11-30 start criterion measures from the original due time through the first eligible turn. The durability and authenticated catalog recheck waits remain. Use the [current part-A scorer](../test/automatic-history-lab/score.py) for subsequent lab runs. The phase 594 scorer and historical results retain their original definition.
