# Phase 584: automatic history creates from uploads since the last verified snapshot

Step H2 of investigation 568i. Built on `06e26af1d` (phase 578) plus the waiting patches of phases
579, 582, 581 and 580, in that order. `VITE_ACCOUNT_HISTORY_AUTO` stays off. No product sentence,
stored format, wire message or service change.

## The trigger as built

A Create is due when the last inspection showed `positions.since >= 1,024` (uploads the service
accepted since the latest verified snapshot; since the account began, before the first) at the
catalog sequence of the latest answer, with nothing pending and Create not parked (`threshold`,
`src/account/automaticHistoryMaintenance.ts:231`; `SERVICE_HISTORY_MIN_UPLOADS`, `:11`). The count is
`historyReplayPositions(page.heads, latest.heads)` over the signed page (`historyMaintenance.ts:434`),
so it does not depend on local rows: a reduced device reads the same number (node case N1 reads
1,100 on a device with no local records). Every inspection answer carries it. Each count serves one
Create: it is dropped when a Create starts, whatever the outcome (`:369`). Gone: the record
constant, the hour, the growth counters. The scheduler no longer reads the local-retention hint and
the owner no longer passes it; local reduction still reads it (`accountReceive.ts:4321`).

## How it learns the count, and what an inspection costs

Only from an inspection. What makes it inspect is unchanged (read from the code, not measured):
opening; each notification `ready` (every subscription handshake; the service ends a stream when
its grant expires, `account-service/notifications.ts:162`, and grants last at most five minutes),
each control `hint` (membership, snapshot publish, admit, prune, discard, its own included) and each
`resume` (the page becomes visible), all at `accountReceive.ts:4607`; the browser's `online`; a
sign-in change; the end of a command the page ran. Content notifications do not. Before this phase,
growth past 1,024 local records with an hour passed also started a turn (and so an inspection).

One inspection (`historyMaintenance.ts:558-570`): two signed history requests, `read latest` and
`read pending`, each paced by phase 578. Each reply is a signed page with the catalog, one head per
device, the carried source references and one snapshot with its admission: the latest verified
snapshot's body, and the pending one's if any. Both are verified and the latest's install size is
computed; locally one progress load and a save only if the catalog changed. Bytes: up to two
snapshot bodies, about 41 KB each in 568i's lab account (2,207 uploads), at most about 1.33 MiB of
document state for one devices can install. The probe here (tiny document, no snapshot): 86 ms.

Does the cost matter more? Not in number: the growth-started turn (at most hourly) is gone and one
inspection is added per Create with a non-zero delay (the look), small beside a Create's replay (281
delivery reads at 2,207 uploads, 568i). In timing, yes: a device writing alone sees the threshold at
its next inspection, about five minutes late at most while connected.

## The delay, and phase 580's waits

When a turn first finds the threshold it draws `floor(r × 30,001)` ms, r from the injected `random`
(`Math.random` in the product): 0 to 30,000 ms inclusive (`:156`, `:398`). With no delay the
deciding inspection goes on to Create. Otherwise the turn ends, and a new turn, which begins with an
inspection (the look), becomes due when the delay ends; only an answer that arrived at or after the
delay's end goes on to Create. A decision is dropped once an answer shows another sequence or no
threshold (`:381`): another device's snapshot pending means Verify instead; one admitted means the
count is read again, and if it is still past the threshold a new decision draws a new delay.

From the delay's end, phase 580's rule applies unchanged (`startAt`, `:248`): ten quiet seconds, or
at most one minute; never before the opening floor or the retry clock; kept conditions still hold it
with no timer. The delay's end is fixed when drawn, so input cannot push the look out. Under steady
typing the look starts at most 30 s + 60 s after the decision (plus a keystroke gap) and the Create
at most 60 s after the look ends (phase 580's wait between commands): at most 2.5 minutes plus the
look. A notification's inspection during the delay runs as before and neither ends nor redraws it.

## What did not change, and the replay bound (4,096)

Verify, resume and prune still come before the threshold in a turn. A producer waiting for another
device has `pending` not `none`: no Create. A Create refused as too large or past the replay bound
stays parked at that catalog state (`threshold` checks `parks`). A turn is still one inspection and
at most three actions; the look is the next turn's inspection. Backoff, halting and phase 580's
waits are untouched; a malformed count halts like any malformed field. Near the bound: before, the
scheduler never read the count, so at 3,073 a Create ran if growth and the hour allowed, and past
4,096 it ran, the owner refused before reading (`replay`, `new`) and it was parked until the catalog
changed. Now at 3,073 a Create is due at the next inspection; past 4,096 it is due, runs once, and is
refused and parked the same way. Nothing happens at three quarters (that warning is the page's).

## What changed

- `src/account/automaticHistoryMaintenance.ts`: constants `:11`, `:15`; `random` `:125`; state and
  `delay` `:151-160`; `threshold`, `due` `:231-240`; `startAt` `:248`; `capture` `:296`, `:315`; the
  turn `:369-401`. `src/crdt/accountReceive.ts`: no `hint` passed to the scheduler.
  `docs/account-service-history-automatic.md`: amended under "Owner and policy".
- `test/packaged-account/automatic-history.spec.ts`: three anchors fixed (the constant,
  `options.observe();`, the destructuring with `since`); its two waits for a Create 30 s longer.

## Tests and the variants they catch

C0 is the control: the scheduler as phase 580 left it (with this phase's two constants exported so
the tests load) against the new cases; all nine fail (`control.json`). V1 to V12 are run by
`variants.mjs` against `test/automaticServiceHistory.test.ts` only (`variants.log`): 12 of 12 caught.

| Test | Trips | Caught |
|---|---|---|
| unit `:959` 1,023, 1,024, 3,073, 4,097 uploads, no local growth | only 1,023 creates nothing | C0, V1 (more than, not at least) |
| unit `:970` 1,024 to 2^53 local records, a reduction reset, hours; 10 uploads | no Create, no inspection of its own | C0, V2 (growth counts again) |
| unit `:145` a second Create one second after the first | no hour needed | C0, V3 (the hour again) |
| unit `:998` draws 0, 0.5, 0.99999 | Create at the decision; look at exactly +15 s, +30 s, Create after it | C0, V4 (no delay), V5 (never 30 s), V7 |
| unit `:1030` another device's snapshot pending, or admitted with the count still high, during the delay; with and without a notification | Verify instead; or a new decision and a second look | C0, V6 (decision survives an admitted snapshot), V8 |
| unit `:1070` a notification 5 s into a 15 s delay | looks at once, no Create; Create at exactly +15 s; one draw | C0, V7 (redrawn), V8 (the notification's look creates) |
| unit `:1089` steady typing (a card every 0.4 s), delay 0 and 30 s | look within delay + 60 s (+0.4), Create within 60 s (+0.4) of the look | C0, V9 (delay inside the bound), V10 (input pushes the look) |
| unit `:630` a negative count | halts | V12 (accepted) |
| existing cases (`:171`, `:780` and others) | a Create runs once per count | V11 (the count is not used up) |
| node `:385` B reduced, no local records, 1,100 uploads by A since the verified snapshot | B: `inspect, create`, one publish, its snapshot pending | C0 (`inspect` only) |
| node `:405` A with 2,000 local records growing by 2,000 an hour, 10 uploads | `inspect` on each event, no Create | C0 (`inspect, create`) |

## Existing cases changed (one line each)

The unit fixture now adds `positions` to each inspection answer that names none (1,024 by default,
as the real owner always reports), draws no delay unless a case sets one, and still passes the old
local hint so that a variant counting it meets it.

- `test/automaticServiceHistory.test.ts:116`, `:129`, `:233`, `:367`, `:475`, `:608`, `:806`:
  `f.hint({records})` became `f.uploads(n)`, since the default count would start a Create. `:572`:
  `f.uploads(0)` once the other device verified (the count restarts there). `:630`: a negative count
  is one more malformed field. `:145` (was "creates only for growth, keeps a one-hour cadence"):
  rewritten for the new rule. `:927` (phase 580's review case for A4): the fourth command now leaves a
  Verify due, since growth no longer makes a Create due; it still fails under A4. `:171`, `:188`,
  `:200` pass unchanged, though their titles still speak of growth.
- `test/accountSessionBridge.test.ts:660`: the inspection answer carries the count.
- `test/account-history/automation.test.mjs`: constants written out; no delay drawn; the three
  cases where the scheduler creates upload 1,024 for real, not 2 (`:109`, `:216`, `:246`); the
  lost-publish case now ends with no second Create (`:281`).

## What ran

- `vitest run test/automaticServiceHistory.test.ts`: 44 passed (38 existing, 6 new), 0.5 s. The
  three named unit files together at the final product code: 119 passed, 1 failed (the bridge's
  parked-Create case, which relied on growth); after its one-line fix, the bridge file: 19 passed.
- `node --test test/account-history/automation.test.mjs` under the lock (12:27:50 to 12:28:50): 11
  passed, 59 s (`node.log.gz`). 1,100 real uploads take about 5 s (4 ms each), so no smaller size.
- `tsc -b --noEmit`, `oxfmt --check`, `oxlint` on the changed files: clean.
- Under the lock from 12:53:33 to 12:55:29 (after phase 583's timed run): the variants, the control
  (also run once at 12:34), `pnpm build` (passed), then the packaged `automatic-history.spec.ts` once:
  **2 passed in 1.4 min**, 34.0 s and 45.0 s (`packaged.log.gz`; phase 580: 25.9 and 37.7 s). Both
  run in quiet. Nothing else ran.

## Decided without asking

- The look is a fresh inspection, not Create's own reads: they stop on a pending snapshot but would
  build on one admitted meanwhile.
- The delay comes before phase 580's wait, not inside it; inside, steady typing absorbs it.
- A zero delay needs no second look; a notification's inspection during the delay is not the look.
- The count stays out of the published status (no bridge change, and a new field would wake local
  reduction, AUTO-HIST-STATUS-WAKES-REDUCTION). H6 can show it.

## Found and left

- **The 30 s window is narrow next to a Create's preparation.** Two devices that decide together
  both prepare when their delays differ by less than one preparation `p`: `1 − (1 − p/30)²`, about
  39% at 6.5 s, 60% at 11 s, 98% at 26 s (568i's Create estimates at 1,024 uploads and 0, 50,
  150 ms; a calculation, not measured), against 100% with no delay. The second sends nothing (phase
  547's re-read) and verifies, but its preparation is wasted.
- Under steady typing up to a minute passes between the look and the Create; a snapshot a third
  device admits in that minute is built upon (a pending one stops Create's own reads).
- AUTO-HIST-H1-LEFT's "a Create that threw … another Create starts at once" closes as a side effect.
- The packaged spec patches the threshold to one upload; with the hour gone, any inspection after an
  upload in its journeys decides a Create. The look adds one status change per Create, so one more
  wake of local reduction.

## Not established

1,024 (the operator's, provisional) and 30 s (the brief's) are not measurements. No browser has
timed the delay or the look under typing or load. How often real sessions inspect is read from the
code, not measured.

## At review

By the coordinating session, 2026-11-29. The flag stays off. No product sentence.

**Read.** The scheduler's change against phase 580's file, and the one line removed in the owner. The count is taken only from an inspection's answer at the catalog state of the latest answer, is used for one Create at most, and never stands for proof: Create reads and checks the catalog itself. The quotation of the operator's answer on the number ("1024 uploads seems fine. feels arbitrary, but fine.") was checked against `docs/decisions.md` and is exact; their answer went on to voice the concern about a pause on input.

**Own wrong variants.** Four (B1 to B4), written from the code before reading the builder's script (`review-controls.py.txt`, `review-controls-first.json`). The delivered tests caught two. Of the other two:

| | Variant | Verdict |
|---|---|---|
| B3 | A decision stays due while something is pending, so the scheduler keeps inspecting | A real gap. With a Create decided, the look finds another device's snapshot pending, and verifying it is refused: the decision then stayed due and the scheduler inspected again and again without waiting for an event. The product code does not do this; no test would have noticed if it did. Closed by one added case |
| B4 | Any command's answer updates the upload count, not only an inspection's | Not a fault. Every answer names the catalog state it was read at, so a count from another command's answer is as good as an inspection's. Which is used is a choice between two safe behaviours; argued here, not tested |

**Case added,** one, in `test/automaticServiceHistory.test.ts`, titled "phase 584, at review": a decided Create is dropped when the look finds another device's snapshot pending, also when verifying it is then refused; ten minutes pass with no further inspection and no timer left. B3 fails it (`review-controls-second.json`). No product code was changed at review.

**Merged** into the main working copy. The builder's files replaced the main copy's, which had not changed since its base, and their hashes are the hand-back's (`review-sha.txt`).

**Run again,** on the merged code: the scheduler's unit file, 44 passed as handed back and 45 with the added case; with the session bridge's and the history command's files, 121 passed. The node file `test/account-history/automation.test.mjs`, under the shared lock: 11 passed in 59 s, both full-size cases among them. A fresh `pnpm build` and the packaged `automatic-history` file, once: 2 passed (`review-runs.log.gz`). Both cases run in quiet.

**Bookkeeping at review.** The runtime census was recorded again (532 sources; the scheduler has no domain label and no cryptographic call; the registry line in `accountReceive.ts` did not move, since the one line this phase removes is below it). The inventory still has 787 test files, 781 required; the plan 1,151 obligations, 574 unresolved; the reviewed general-test case count stays 3,152. The nine checks passed on the tree as saved.

**Not run again:** the builder's control and its 12 variants. The full unit suite runs once before merge, by the operator's decision.

**How this sits with the lab gate (phase 583),** which ran before this phase was merged and so used the old trigger: nothing here addresses its two failures. The install after an admission still holds typing, and automation is still not ready to be switched on.

**For the operator.**

1. **A device writing alone sees the threshold late:** up to about five minutes while connected, because it inspects on events and on the stream's reconnects, not on its own writing. Harmless at 1,024 against a bound of 4,096, and worth knowing.
2. **The random delay only partly prevents double work.** By the builder's calculation, two devices that decide together both build a snapshot about 39% of the time with no network delay and nearly always at 150 ms. The second sends nothing and verifies. A wider delay, or a cheaper inspection that lets the second device look again just before building, would cut it; neither is built.
3. **1,024 and 30 s** are not measurements. You called the first provisional.

**Files added at review:** `review-sha.txt`, `review-controls.py.txt`, `review-controls-first.json`, `review-controls-first.log`, `review-controls-second.json`, `review-controls-second.log`, `review-runs.log.gz`. `for-decisions.md` and `for-backlog.md` are kept as the builder wrote them; their text is merged into `docs/decisions.md` and `docs/product-backlog.md`.
