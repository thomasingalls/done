# Phase 590: automatic history discards this device's own snapshot that can never be sent

Step H5 of investigation 568i. Built on `b67fa9565` (phase 580) plus the waiting patches of phases
583/585/587 (records), 584 and 586, in that order. `VITE_ACCOUNT_HISTORY_AUTO` stays off. No product
sentence, service change, stored or wire format change. The operator's ruling, 2026-11-29: "good
default, go with that" (docs/decisions.md, "The operator rules on the open automatic-history items").

## What changed

`src/account/automaticHistoryMaintenance.ts` only:

- `:101` the scheduler may run `discard` (it was excluded); `:107` `UNSENDABLE` = blocked,
  superseded, stale.
- `:318-327` `capture` derives `unsendable` from the owner's answer (below); nothing new is published.
- `:412-415` an unsendable answer makes Discard the next command, before every other choice.
- `:394-396` a discard whose own answer is still unsendable throws, so the scheduler halts as for an
  unconfirmed prune. A discard is never run twice on one state.
- `:343-345` Resume's "saved snapshot too large" no longer parks Resume: the discard follows instead,
  and a failed discard leaves Resume, which sees the size again, runnable on the next event.

`docs/account-service-history-automatic.md`: amended under "Owner and policy".
`test/packaged-account/automatic-history.spec.ts`: two anchors follow the changed lines.

## The states, and what automation does with each

The owner's answer for this device (`HistoryMaintenanceStatus`, phase 547's classes):

| Answer | Meaning | Automation |
|---|---|---|
| no `saved`, pending `none` | nothing saved | as before (prune, or Create by the count) |
| `saved: sendable` | own, not on the service, nothing in the way | Resume sends it; never discarded |
| `saved: waiting`, pending `resume` or `waiting` | own, pending, waiting for another device (Resume admits it on a sole device) | Resume once, then waits (`peer`); never discarded |
| `saved: waiting`, pending `stale` | own, pending; the account changed, no device can verify it | **Discard**: the service cancels it |
| `saved: waiting`, `tooLarge: pending` | own, pending; too large for any device on this build to install | **Discard**: the service cancels it |
| `tooLarge: saved` (only Resume says this, only for this device's attempt) | own saved snapshot too large to send | **Discard**: cancelled, kept or dropped as its class needs |
| `saved: blocked` | own; another device's snapshot pending; it blocks verifying that one here | **Discard**: cancellation kept (phase 547), then Verify the other |
| `saved: superseded` | own; another snapshot admitted since | **Discard**: nothing to cancel |
| `saved: stale` | own, not pending; membership or sources changed | **Discard**: nothing to cancel |
| `saved: cancelling`, nothing else pending | a discard here not yet recorded on the service | Resume sends it, once (as before); never discarded again |
| `saved: cancelling`, another device's pending | the cancellation waits | Verify the other (its admission clears it); never discarded again |
| no `saved`, pending `resume` | an admission or own admitted snapshot whose reply was lost | Resume reconciles (as before) |
| no `saved`, pending `verify` (with or without too-large, replay or phase 571's refusal) | another device's | Verify, or parked; never discarded |
| no `saved`, pending `stale` or `waiting`, `canDiscard` | a pending snapshot the answer does not show is this device's saved one | left, as before (`stale`, `peer`) |
| replay bound, new or pending; too large, new or latest; `raced` | nothing saved, or not this device's to discard | as before (parked) |

Left on purpose: a sole device's own pending snapshot past the replay bound, and phase 571's
refusal of its own snapshot on a sole device (the ruling's "definitely refused"; not in the step's
list). Both stay parked as before.

## How "own" is known

Only from the owner's answer about its saved attempt with no admission, whose producer it checked
equals this credential when it loaded progress (`historyMaintenance.ts:287-296`, `own()` `:386`):
`saved` (`savedState`, `:388-403`, against the authenticated catalog); `tooLarge.snapshot ===
'saved'`, produced only by Resume for that attempt (`:547`); a pending snapshot stale or too large
counts only with `saved: 'waiting'`, which means that attempt's hash is the catalog's pending hash.
`canDiscard` is never read: it is also true for another device's stale proposal (2026-10-09 rule).
The owner's Discard classifies again on a fresh catalog: with an own attempt it drops it, cancels it
or keeps its cancellation, never another device's (`:605-623`). Its path that cancels another
device's stale proposal needs no own attempt; only a page command can remove the attempt between the
deciding answer and the discard, and its end sends a hint that ends the turn first (phase 580).

## What a person sees

Nothing changes on screen: the History section shows only the results of commands run there, and no
view reads the scheduler's status. After Check history it shows the owner's fresh answer, with
existing sentences: "No verified history snapshot yet.", "Verified snapshot N is saved.", or "A
snapshot is ready for this device to verify." with "A snapshot discarded on this device will be
cancelled on the service once the other device's snapshot is verified or discarded." (still true:
it was discarded on this device). A section left showing an earlier "Discard it." stays until the
next press; Discard then answers with the current state, or, if another device's current snapshot is
pending, "Only the device that made this snapshot can discard it. Verify it here, or discard it on
that device." (true). No sentence becomes untrue; none was added.

## Tests and the variants they catch

C0 is the control, the base scheduler (phase 584, checksum checked by `variants.mjs`). V1 to V15
are run by `variants.mjs` against `test/automaticServiceHistory.test.ts` only (`variants.log`):
**15 of 15 caught**, and C0 by six unit cases and three node cases.

| Test | Trips | Caught by |
|---|---|---|
| unit `:1207` the six discarded states | Discard once, next; later events only inspect | C0, V5, V8 to V13 |
| unit `:1225` eight kept states (sendable, own pending three ways, two kept cancellations, a lost reply) | never Discard | V1, V3, V5, V13 |
| unit `:1280` eight answers of another device's or unshown snapshot, Verify answering or refused | never Discard | V2, V5, V13 |
| unit `:1315` a discard lost twice (blocked; too large to send) | no retry without an event; once per event, doubled backoff | C0, V5 to V8, V11, V13 |
| unit `:1350` after a discard, 1,024 and 1,023 uploads | Create by the count, within inspection plus three actions | C0, V1, V8, V13, V14 |
| unit `:1376` a kept cancellation, the other snapshot unverifiable here, then discarded | no second Discard; Resume sends it once | C0, V3, V5, V11, V13 |
| unit `:1413` steady typing; a hint while the discard waits | starts within the bound; the hint's fresh look resumes instead | C0, V1, V5, V11, V13, V15 |
| unit `:1442` a discard whose answer still shows the snapshot | halts; never sent again | C0, V4 |
| node `:478` race state 1, a raced Create | B verifies, A resumes; nothing saved; Create possible | passes at C0 (no discard needed) |
| node `:500` race state 2, the two-device deadlock | B: inspect, discard, verify; no cancellation sent; later B creates at 1,024 | C0 |
| node `:530` race state 3, A discards by hand meanwhile | B's next turn: inspect, resume; one cancellation; the snapshot refused as cancelled | C0 |
| node `:554` race state 4, three devices, superseded | B: inspect, discard, verify, prune; no cancellation | C0 |
| node `:584` race state 5, own sendable then waiting | resumed, never discarded; B verifies | passes at C0 |
| node `:613` race state 6, another device's waiting, lost replies | verified and reconciled, never discarded | passes at C0 |

Variants: V1 discards a snapshot that only waits; V2 another device's stale proposal; V3 never
sends a kept cancellation; V4 no confirmation, so it discards again and again; V5 discards a kept
cancellation again; V6 parks a too-large saved snapshot as before; V7 retries a failed discard
without an event; V8 to V11 keep, in turn, a saved snapshot too large to send, its own pending one
made stale, its own pending one too large, a blocked one; V12 decides after waiting and stale; V13
discards whatever `canDiscard` allows; V14 a discard uses up the count; V15 a hint does not end a
paused discard. The node cases are in `automation.test.mjs`, which has the scheduler harness;
`race.test.mjs` is unchanged.

Existing cases changed: unit `:452` (its Resume line was "too large to send", now discarded; it now
parks a Resume past the replay bound). Unit `:211`, "never discards stale progress", passes
unchanged and is now half true: its answer is a stale pending snapshot the answer does not show is
this device's. The node helper `automate` gained `after` and `ran`.

## What ran

All at the final product code (`0525f9f6…`), the node files and the last four under the lock.

- `vitest run test/automaticServiceHistory.test.ts test/accountSessionBridge.test.ts`: 72 passed.
- `node --test test/account-history/automation.test.mjs test/account-history/race.test.mjs` (14:11:40
  to 14:13:01): 22 passed, 1 failed, my expectation in race state 4 (the Prune that was due). Fixed
  in the test; that case alone again (14:22:12 to 14:22:16): passed. `race.test.mjs`: 6 of 6.
- 14:27:20 to 14:30:32: the variant pass with the node control; `vitest run` of the two unit files
  plus `test/historyCommandSteps.test.ts`: 128 passed, 1 failed, not mine (below); `pnpm build`:
  passed; the packaged `automatic-history.spec.ts` once: **2 passed in 1.7 min** (52.0 s, 47.4 s;
  phase 584 had 34.0 s and 45.0 s). No discard happens in its journeys. Logs in `runs.log.gz`.
- `tsc -b --noEmit`, `oxfmt --check`, `oxlint` on the changed files: clean.

Not mine: `historyCommandSteps.test.ts:1148`, phase 575's source-text case, expects
`enterRetentionFence(() => enqueue(`; the base patch of phase 586 made it
`fencedReductionCommit(enqueue, …)` (`accountReceive.ts:4194-4197`). Left for the coordinating session.

## Decided without asking

- Discard comes before every other next command, so a blocked snapshot is discarded whatever
  blocks it, even another device's stale proposal (left below).
- `canDiscard` is never read; a pending snapshot counts as this device's only with `saved: waiting`.
- An unconfirmed discard halts, as an unconfirmed prune does; it never repeats.
- Resume's "too large to send" no longer parks Resume.
- The ruling's "definitely refused" is not built (not in the step's list).

## Found and left (detail in `for-backlog.md`)

- If the producer's saved step is cleared once its snapshot is waiting (the open ruling), the
  answer no longer says the pending snapshot is this device's, and this phase's two pending cases
  stop working. That step must keep a way to say it.
- A discard decided on one look can meet a snapshot that became sendable before the other device's
  notification arrived; the owner then cancels it. Cost: one more Create.
- A discard is silent on screen (H6). Another device's stale proposal is still left for a person.

## Not established

- Stale and too-large states were not driven against the real service with the scheduler: the node
  fixture cannot change membership, and a too-large snapshot needs about 1.33 MiB of document. The
  unit cases use the owner's answer shapes; the owner's Discard for them is phase 547's, not re-run.
- No browser journey reaches a discard. Real devices, timings and the lab were not run.

## At review

By the coordinating session, 2026-11-29. The flag stays off. No product sentence.

**Read.** The scheduler's change against phase 584's file: about thirty lines. Whether a snapshot is this device's own and can never be sent is decided only from the owner's word about its saved attempt (`saved`, or the two cases the record names); `canDiscard`, which is also true for another device's stale proposal, is never read. A discard is chosen before any other next command, counts as one of a sequence's three actions, and a discard whose answer still shows the snapshot halts the scheduler, as an unconfirmed prune does. The operator's words ("good default, go with that") were checked against `docs/decisions.md` and are exact; that entry reads "superseded, too large to install, or definitely refused", and the plan's step adds stale and blocked, which is what was built.

**One thing checked beyond the record.** The owner's Discard has a path that cancels another device's stale proposal when this device has no saved attempt; a person can do that by hand. Could the scheduler's discard reach it? Only if this device's saved attempt disappeared between the answer that decided the discard and the discard itself. By reading: between that decision and the command's entry into the owner's turn nothing else can run (the code between them is synchronous), and a sequence paused there is ended by the hint that any page command sends when it finishes. So not by any path found.

**Own wrong variants.** Three (D1 to D3), written from the code before reading the builder's script (`review-controls.py.txt`, `review-controls.json`): a stale or too-large pending snapshot discarded whoever made it; any too-large snapshot counted as this device's own, the latest verified one included; a discard that left the snapshot in place tried again. The delivered tests caught all three.

**Merged** into the main working copy. The builder's five files replaced the main copy's, which were the builder's base byte for byte, and their hashes are the hand-back's (`review-sha.txt`).

**Run again,** on the merged code: the scheduler's unit file, 53 passed; with the session bridge's file, the history command's and the three other files that read product source text, 175 passed. The two node files that drive the scheduler and the race states against the real service (`test/account-history/automation.test.mjs`, `race.test.mjs`): 23 passed, none failed, the six phase 590 race states among them. After a fresh build, the packaged automatic-history file: 2 passed (1.9 minutes); neither journey reaches a discard.

**Not run again:** the builder's control and its 15 variants. The full unit suite runs once before merge, by the operator's decision.

**For the operator.**

1. **Not built from your ruling's wording:** "definitely refused". On a single-device account, a Resume refused because this device's own snapshot holds writing the service did not accept stays parked, as before. Say if automation should discard that one too.
2. **An automatic discard is silent.** Nothing on screen says it happened until Check history is pressed. The status view (H6) would show it; any sentence is yours to approve.
3. **Another device's stale proposal is never discarded automatically.** If the device that made it is gone, it stays until a person presses Discard, and no device can create meanwhile.
4. **A blocked snapshot is discarded even if the one blocking it is later discarded too,** in which case this device's would have become sendable. The cost is one more Create.
5. **Not driven against the real service:** the stale and too-large states (the fixture cannot change membership or make a snapshot that large). They are covered by unit cases with the owner's answer shapes.

**Files added at review:** `review-sha.txt`, `review-controls.py.txt`, `review-controls.json`, `review-controls.log`, `review-runs.log.gz`. `for-decisions.md` and `for-backlog.md` are kept as the builder wrote them; their text is merged into `docs/decisions.md` and `docs/product-backlog.md`.

## After Codex's review (2026-11-29)

**A defect, to fix before automation is switched on.** The scheduler decides to discard from one answer and then sends the bare command. The owner runs it after waiting for durability and for its turn, and decides afresh from whatever is saved, so it can cancel this device's snapshot that has become sendable, or a different snapshot the device made meanwhile. Codex showed both against the real service. The coordinating session's review above was wrong to say no path reached a different snapshot, and wrong to rate the sendable case as one more Create. The fix Codex names: a discard bound to the snapshot the scheduler chose, with its eligibility checked again under the owner's turn before any cancellation is saved or sent. See [phase 595](../595-codex-review-2026-11-29/README.md).
