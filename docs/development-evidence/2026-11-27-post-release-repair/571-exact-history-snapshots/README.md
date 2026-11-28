# Phase 571 — A new history snapshot holds exactly the accepted writing, and a verifying device refuses one that holds more

Before this phase, a history snapshot was the device's independent replay of everything the service had accepted, merged with that device's own local document. The device that verified it checked only that nothing it had replayed was missing. So a second device would certify a snapshot holding edits, deletions included, that the service never accepted. **Now a snapshot is the accepted replay alone, and the verifying device requires the proposal to equal its own replay.**

- **What the producer does.** Create builds the snapshot from the accepted replay and nothing else. It no longer reads this device's own saved writing at all, so one storage step and its "pin" are gone. Writing this device has not uploaded stays on the device and uploads as usual.
- **What the verifier does.** It still refuses a proposal that leaves out accepted writing, and now also one that differs from its replay in any way it can see: an extra insertion, an extra deletion, or other content under identifiers the service accepted. Content that both sides hold as deleted is not compared.
- **What a person sees.** That refusal has its own sentence, telling them to discard the snapshot on the device that made it and create it again once that device's writing has been sent. The sentence is for the operator's review (below).
- **Automatic maintenance** (still switched off). After this refusal the scheduler does not check the same pending snapshot again until the catalog changes. Before, it stopped for the session.
- **Unchanged:** the account service, every stored and wire format, every other product string, installation, local reduction, recovery, and the add-a-device handoff, which still merges the source device's own document.

**A finding first reported here, then withdrawn.** My first hand-back put first a finding that recovering an account whose only device was never paired lost two edits the service had accepted. Investigation 571j showed that the test's own timing was wrong: those two edits were never accepted, because each of the test's waits caught one of the app's automatic uploads instead. The exact rule rebuilds accepted writing exactly; with the test waiting for real acceptance, the case passes at the tip and fails against a base build at its unsent-edit check. What is real is a separate receiving refusal on a recovered never-paired account, in the release too (HIST-RECOVERED-EPOCH2-RECEIVE). Details, and what was first believed, under "Recovery of a never-paired account".

## Why this step, and who decided

The operator, 2026-11-28, after a note from Codex and the coordinating session's explanation of the trade-off (recorded in `docs/decisions.md`, the entry recorded with phase 570):

> "ok yes, we're adopting the updated direction, reversing the previous two yesses"

About the add-a-device handoff, the same day:

> "Ok to leave the add-a-device handoff for now, but I'll want that on the to-do list we have going"

The contract this phase builds is that entry's: a new snapshot holds exactly what the service accepted up to its signed positions, on top of the previous admitted snapshot and the handoff sources it names; the verifying device rebuilds that state independently and requires the proposal to match it, deletions included; a device's edits that have not been uploaded stay on that device and upload normally; an edit from another device arriving during preparation is not included early; snapshots admitted before stay valid, and one built on them inherits what they hold.

- **The outside reviewer (Codex)**, in its plan review of 2026-11-28 (`plan-review-codex.md` in the phase 569 record, "Product contract" and row 2.4), found that the verifier's check was a coverage test that passes when visible text changed through later insertions or deletions, and reproduced a second credential admitting a snapshot whose text changed from "before" to "after" beyond its cut (`plan-review-evidence/device-probe.mjs.txt`).
- **Investigation 571i** (read-only, 2026-11-28, filed in the phase 570 record) planned the build: findings 1 to 9 and a build plan. It is a reading of the code; where this phase's evidence differs, it says so below.
- **The coordinating session** set the scope in its brief: the producer, the verifier, a named refusal, the scheduler, phase 569's tests, the listed tests, the four packaged specs, and no service, format or logging change.

## What changed

### 1. The producer (`src/crdt/historyCheckpoint.ts`, `historyCommand.ts`, `historyOwner.ts`, `membershipSource.ts`)

- `createHistoryCheckpoint(accepted, key, authority, producer, heads, previous, sign, sources)`: the `local` parameter and its two lines are gone.
- `runHistoryCommand`'s `prepare` replays, checks liveness and creates; it no longer reads `storage.local`. `HistoryCommandStorage.local` is gone from the interface.
- The native binding no longer has a `local` operation or a `pin`. `membershipSource.ts` loses `readNativeHistoryLocal`, `NativeHistoryPin`, `hold.pin` and the `pinned` parameter; a local baseline read by `source.local()` is checked against the slot's marker and record as the source opened them, as before phase 569.
- `source.local()` stays: `prepareNativeReplacement` (the add-a-device handoff) uses it, and it still merges the source device's document (HIST-HANDOFF-UNSENT).
- The command still runs as one storage task. A sole-device Create takes 26 steps at 3 and at 2,207 positions; it took 27 at the base.

### 2. The verifier: what "equal" means, and what it does not see (`admitHistoryCheckpoint`)

It keeps "History checkpoint omits accepted writing" and adds, after it:

```ts
if (!sameDocState(doc, baseline))
  throw new HistoryRefusal('history-unaccepted-writing', 'History checkpoint holds writing that was not accepted');
```

`doc` is the opened proposal; `baseline` is a fresh copy of the verifier's independent replay. `sameDocState` (`src/crdt/yjs.ts`) is true when:

1. the two Yjs snapshots are equal: the same state vector (which writers wrote how much) and the same delete set (which of those items are deleted);
2. their pending updates are the same (both are empty here: each document is checked complete first); and
3. their encoded content is the same, byte for byte, or, when the bytes differ, after each is applied to a fresh collecting (`gc: true`) Yjs document and encoded again.

So it sees an extra insertion (the state vector differs), an extra deletion with an unchanged state vector (the delete set differs), and other content under identifiers the service accepted, including other text of the same length, other parents or other neighbours (the normalised bytes differ). The tests show each.

What it does not see:

- **Content deleted on both sides.** A collecting document keeps a deleted item's identifier and length and drops its content, and replaces everything inside a deleted container with placeholders. So a proposal that rewrites only text the replay also holds as deleted is admitted. A test shows this, for strings under and over 32 characters (the comparison has a separate path for long strings; both fall back the same way). Nothing in the product shows deleted content: there is no undelete in Yjs, and an undo stack refers only to items deleted in the same session. Filed as HIST-DELETED-CONTENT-GAP.
- **Why I did not close it.** The same normalisation is what admits an honest proposal whose deleted text is held as placeholders (as a collected encoding of the same writing holds it) while the verifier's replay holds the text. A test shows such a proposal admitted, and variant V10 (normalising through a non-collecting document) refuses it. A producer and a verifier can start from different baselines (a previous snapshot, or a replacement or recovery reading), so I could not establish that deleted content is always held the same way on both sides. Closing the gap needs a comparison of deleted content only where both sides still hold it. That is not small, so it is filed, not built.
- **Split items.** Investigation 571i asked to confirm that equality does not refuse an honest snapshot whose items are merely split differently. Inside `admitHistoryCheckpoint` both documents are fresh applies of an encoding (`openHistoryCheckpoint` applies the proposal's bytes, and `apply(baseline, accepted)` copies the replay), and applying merges every mergeable neighbour, so a split difference alone never reaches the comparison. A test splits an item of the verifier's replay (outside a transaction, so nothing merges it back) and the proposal is admitted. The only representation difference that does reach the comparison is how deleted content is held, which also splits items differently; that is the placeholder case above, and it is what the byte-for-byte variant (V3) refuses.

`openHistoryCheckpoint` already requires the manifest's coverage to equal the decrypted document's, so a proposal equal to the replay also has a manifest that describes the replay.

### 3. A named refusal

- `src/account/historyFailureCodes.ts`: `history-unaccepted-writing`, in the closed list under "This device's own checks". The Worker channel passes the code to the page, which accepts any code matching `^[a-z-]{1,64}$`.
- `src/ui/historyFailureMessages.ts`: its sentence (below). `historyCommandFailure` keeps the code, so a page-requested Verify or Resume ends with that sentence.
- `src/crdt/historyCheckpoint.ts` throws it as a `HistoryRefusal`. `runHistoryMaintenance` does not wrap an owner's admission error, so the code survives to the page.
- The receive lane's sentence table maps history codes it does not name to "unavailable"; this code does not reach the receive lane (installation does not call the verifier).
- No other product string changed.

### 4. The automatic scheduler (`src/account/automaticHistoryMaintenance.ts`; flag `VITE_ACCOUNT_HISTORY_AUTO` stays 0)

After this refusal only the producer can discard the proposal, and every check of it would be refused the same way. At the base the refusal was an unclassified error, so the scheduler halted for the session (`owner-error`) and, after a reopen, checked the same snapshot once more.

Now, modelled on phase 568's parking:

- A new option, `refused(cause)`, says whether a failure is this refusal. The live wiring in `accountReceive.ts` is `cause instanceof HistoryRefusal && cause.code === 'history-unaccepted-writing'`.
- When a Verify or Resume fails that way and the answer that started it named that pending state, the command is parked at that answer's catalog sequence and pending state, the status reason becomes `refused`, and the scheduler does not halt, back off or wait for an event. Nothing was admitted or saved.
- Later turns inspect as usual; while the answer shows the same sequence and pending state, the parked command is not run, and the reason stays `refused`. An answer with another sequence or pending state (for example after the producer discards it) ends the park.
- The session bridge's closed list of reasons accepts `refused`.
- A Create, or any other failure, is not parked: it halts as before.

What it cannot do: one pending snapshot cannot be told from the next at the same sequence, because the owner's answer carries no identity of the pending proposal (and the scheduler keeps no identifier, by design). If the producer discards and creates again between two of this device's looks, the answers are the same, and the new snapshot is verified only once the state changes or the scheduler reopens (a new session). A unit test pins this. Filed as AUTO-HIST-REFUSED-PARK-IDENTITY.

### 5. Not changed: the add-a-device handoff

`src/crdt/replacementCheckpoint.ts` and `prepareNativeReplacement` are untouched, as the operator decided. They still merge the source device's own document into the handoff snapshot, and later history snapshots list it as a source (HIST-HANDOFF-UNSENT).

## Recovery of a never-paired account

`test/packaged-account/recovery.spec.ts` case 2 ("a never-paired account recovers and admits its next device without an original handoff checkpoint") uploads two edits from the only device, makes two snapshots (the device admits its own), prunes, and recovers on another browser. I redesigned it to keep a third edit unsent and to check, after recovery, that the two accepted edits are back (pruned, so only a snapshot can carry them) and the unsent one is not.

**What I first believed (kept for the record).** At the tip the recovered device showed none of the three edits and "Receiving: blocked" (`receive:integrity`); against a base build it showed all three, the unsent one included. The stored snapshots differed: at the tip two writers with 4 and 6 changes (2,020 characters of record), at the base three writers with 4, 76 and 42 (4,310); a recovery with no snapshot at the tip showed none either. I concluded that on this account the accepted history did not rebuild what the device showed, that the release's recovery had relied on the snapshot's merge of the device's own document, that this contradicted investigation 571i's finding 4, and that a released producer might be refused even with nothing unsent. I put it first in my hand-back and in the decisions entry as a reason not to ship.

**What investigation 571j established** (2026-11-28; eleven browser runs with content-level tracing; its report is filed in this record by the coordinating session):

- The two edits the test called accepted were never accepted. After an account is created or opened, the app first uploads small automatic changes: the device's name, the owner's actor record, today's day structure. The test's `waitForResponse(… '/account/delivery/submit' && r.ok())` caught one of those each time. The cards were sealed into a later position, which the test's own route block then stopped, so the snapshots were cut at position 3: the promotion genesis plus three automatic writes (the 2,020 characters, writers 4 and 6). The base's 76 and 42 changes were exactly those never-accepted cards, carried by its merge of the device's document.
- The cold replay omits no accepted writing: for every accepted position its decoded updates equal what the producer sealed. With the test waiting until the cards are accepted, the tip passes (the recovered browser shows both texts and not the unsent one), with and without snapshots, and the base with no snapshot shows them too.
- So investigation 571i's finding 4 stands, and my inference that a released producer with nothing unsent would be refused is false for this shape: with nothing beyond the cut, the base producer's merged document equalled its replay (571j, run E2).
- The same flaw was in the post-recovery wait (its first reply was the device's name).
- Separate and real, in the release too: the recovered device shows "Receiving: blocked", reason `receive:integrity`. A recovered device always uses baseline kind `content-checkpoint` (`src/crdt/joinedAccount.ts:652`), inbound verification refuses that kind below epoch 3 (`src/crdt/accountInbound.ts:167`), and a never-paired account's recovery is epoch 2. Nothing is lost, sending works, and it clears once a device is added and the app reopened. Filed as HIST-RECOVERED-EPOCH2-RECEIVE; not fixed here (inbound verification, its own phase).

**The repaired case.** Each text it calls accepted now waits for its own accepted decision on the service, not for a reply, and the case proves three things from the service's rows and the stored snapshots: both texts have an accepted decision before Create; their positions are at or below each snapshot's signed cut; and the third edit has no decision row when the snapshots are cut (and its device did encrypt it, so the check is not vacuous). After the prune, both accepted texts' rows no longer hold their envelopes. The recovered device's new edit is gated the same way and checked under the third snapshot's cut. A test-only probe (`watchSeals` in `test/packaged-account/devices.ts`) ties a text to a decision row: it sees each plaintext a page Worker encrypts and reports the first 32 bytes of the ciphertext when the plaintext holds the text; the row whose stored envelope contains those bytes is that text's upload. Results under "Browser" below.

## Where my reading differs from the investigation's

- **Finding 4, "nothing depends on the snapshot carrying the producer's own writing".** I first objected, from the never-paired recovery case; 571j showed my objection came from the test's timing, and the finding stands. It holds for installation, local reduction and both recovery cases as now tested.
- **Finding 2, the deleted-content residual.** Real, shown by test. The investigation calls its impact low; I agree for display. I add that the same normalisation keeps honest proposals admissible (the placeholder case), so the obvious fix refuses honest snapshots.
- **"Split differently."** Split items cannot differ at the comparison (both sides are fresh applies). The honest difference that reaches it is how deleted content is held.
- **Finding 6, mixed versions.** I first inferred that a released producer might be refused even with nothing unsent; 571j showed that false for the never-paired shape (with nothing beyond the cut its merge equals its replay). What is true, more precisely than the investigation's "refused when it had unsent writing": a snapshot proposed by a device on the release is refused when its local merge holds a change beyond the signed cut, even if that change uploads before the other device verifies; the remedy is a fresh snapshot at a cut that covers the change. That is narrower than "every snapshot" and wider than "only while something is unsent" (in the seconds after a device opens, its automatic changes and fresh typing are often still queued).
- **TEST-HISTORY-SPEC-FAULT's likely cause** ("the installation runs in the Account Worker"). Confirmed and incomplete: the installation runs in a page Worker (the setup Worker that hosts the session; for the joined device here, `enrollmentOwner.worker`), and the joined device's session also sometimes ends right after it verifies (the page goes back to the account chooser, about 0.13 s after "Verified snapshot 1 is saved." in one run), so a fault armed in that session never meets the installation.
- **Finding 1, step count.** Confirmed: 27 to 26 in a sole-device Create, the same at 3 and 2,207 positions.

## Tests

The operator's standard: each test is built to trip the condition it guards, with a wrong variant it catches, at real sizes where size matters. Every new verifier test builds its proposal with the released build's producer (frozen in test code, below) or as a forged producer could, so that the case is the same at the base and only the verifier differs. Each refusal case fails at 0976dd619 at its refusal assertion (variant V1 is that verifier). The admission cases pass at the base as well, because their point is that equality does not refuse an honest snapshot; they catch V3 and V10 instead. The scheduler and bridge cases fail at the base (V5, V9).

The frozen release: `test/account-history/release-checkpoint.ts` is `createHistoryCheckpoint` and `admitHistoryCheckpoint` as at `dc6003f2d` (identical at 0976dd619; sha256 of the file at both `aa898ec8…`), with only the imports changed and the product's own `openHistoryCheckpoint`. It is test code only, exported from the account-history client bundle as `release`.

### Unit (vitest)

| File | Cases base → tip | What changed |
|---|---|---|
| `test/historyCommandSteps.test.ts` | 18 → 19 | The own-writing document test is replaced by: Create reads none of this device's own writing, takes 26 steps at 3 and 2,207 positions, and the proposal it publishes and admits, opened with the key, equals the accepted replay and lacks an edit the fake storage still offers through an un-typed `local` read (as the base's storage did; the base reads it and includes it). New: a sole device's saved attempt made by the released producer with unsent writing is refused on Resume with the new code, nothing is admitted, then Discard and Create are admitted (6d). A plain storage error now comes from the custody step. The native binding's source-text check reads no `local`, `pin` or `readNativeHistoryLocal`, one `source.local()` (the handoff), and the baseline compared with the opened slot. |
| `test/automaticServiceHistory.test.ts` | 24 → 27 | A refused Verify and a refused Resume are each parked: three notifications, the backoff and the hour only inspect; a discard ends the park and the next snapshot is checked and admitted (at the base: halted). Negative controls: a Create meeting the same refusal, and a Verify with another failure, halt. The documented limit: a snapshot discarded and made again between two looks is not checked until a new scheduler. The source-text check pins the live `refused:` wiring. |
| `test/accountSessionBridge.test.ts` | 17 → 18 | The scheduler's parked refusal crosses the bridge with reason `refused` (at the base the bridge refused that reason). |
| `test/accountHistory.test.tsx` | unchanged count | The shipped sentences include the new one; the loop over every code shows it reaching the page as its sentence through the Worker channel. |
| `test/historyInstallBound.test.ts` | unchanged count | The new signature only. |

### Node

| File | Cases base → tip | What changed |
|---|---|---|
| `test/account-history/checkpoint.test.mjs` | 7 → 12 | Existing cases on the exact producer (an accepted later deletion and insertion are in the next snapshot; writing never accepted is not). New: a second credential and a sole device refuse an extra deletion only (state vector unchanged, checked), an extra insertion only, a long insertion, text changed beyond the cut, and the same with a long string, each of which the released verifier admits (V1); the reviewer's "before" to "after" case; rewritten text under the same identifiers and deletions, under and over 32 characters (V2); an exact snapshot admitted by a sole device and a second credential, also against a replay with a split item and with the proposal's deleted text held as placeholders (V3); and the documented deleted-content limit. |
| `test/account-history/source.test.mjs` | 10 → 11 | New: on a single-device account, a first snapshot made and admitted as the release did, holding writing never accepted (this build's verifier refuses it; the release admitted it); after one more accepted position, this build's producer, replaying from it, makes a snapshot that keeps that writing, and a verifier's own replay from the same snapshot admits it; a producer that rebuilt from genesis without it is refused ("omits"). |
| `test/account-history/exact-snapshots.test.mjs` (new) | 3 | Two certified devices on the real in-process service: a producer on the release with unsent writing is refused by an updated verifier with the code and sentence the page shows, nothing is admitted, the verifier cannot discard it, a second check refuses again, and after the producer discards it and its writing reaches the service the same released producer is admitted (6a, 6b); an updated producer's exact snapshot is admitted by a released verifier, and a released producer with nothing unsent by an updated one (6b, 6c); a released verifier admits a released producer's snapshot with unsent writing, where an updated one refuses it. |
| `test/account-history/automation.test.mjs` | 6 → 7 (8 → 9 counting the two subtests) | New: the scheduler drives B against A (on the release, with unsent writing): B refuses, reason `refused`, no halt; three notifications an hour apart only inspect, one admission attempt in all; A discards (B's next look ends the park), A's writing reaches the service, A creates again, and B's next look verifies and admits. At the base the first refusal halted B. The fixture's scheduler gains the `refused` option as the product wires it. |
| `test/account-recovery/history.test.mjs` | 5 → 6 | New (5): restoring from an exact snapshot made from an independent replay of the uploads, plus one accepted position after it, equals the full accepted writing; an insertion and a deletion the producer never uploaded are absent; the suffix is read from position 1. Two titles relabelled as covering snapshots an earlier build admitted. |
| `test/account-history/install.test.mjs` | unchanged count | Signature; the installation case relabelled as a snapshot an earlier build could admit. |
| `test/account-history/client.test.mjs` | unchanged count | "creation refuses a snapshot devices cannot install … the largest one is published and admitted" made its largest snapshot from the fixture's document plus added characters and self-admitted it against the document without them; the exact rule refuses that (seen in the first tip run). The added characters now stand for accepted writing: its admission step returns the admission `sized` already made against the snapshot's own document. Its purpose, the install bound, is unchanged. |
| `test/account-history/{replay-bound-source,service-fixture,devices-fixture}.mjs`, `test/account-ceremony/content-transfer.test.mjs`, `test/local-baseline/fixtures.mjs` | unchanged counts | The new signature. `devices-fixture.mjs` also gains `prepareAsReleased(local)` and `verifyAsReleased()` and exposes its document and key. |

The earlier primitive cases that show a snapshot holding writing never uploaded can still be opened, installed and recovered from are kept, relabelled where their titles said "snapshot-only", as covering snapshots an earlier build admitted.

The producer's own unsent edit (test 4 of the brief) is covered in three places: the unit case above (absent from the published proposal); the packaged history case 2 below (absent on the verifier, before and after reopening; present on the producer after its own interrupted and then completed installation of the admitted snapshot, and after lock and reopen; reaches the verifier once uploads resume); and `exact-snapshots.test.mjs`. Local reduction was not driven: it refuses while any position this device allocated is unaccepted (`localBaselineReplay.ts`, read, not run), so it cannot run while the edit is unsent.

### Browser (packaged)

Each redesigned case no longer blocks the producer's uploads to prove "this came through the snapshot". Where it still blocks them, it is to keep an edit unsent and check that it does not arrive; the old "snapshot-only writing arrives" checks are now checks that it does not. For each, the variant it catches is the base build (the released producer and verifier), run against the redesigned specs: each fails at its new negative check, where the old snapshot carried the unsent edit (runs below).

- **`history.spec.ts` case 2** (two native owners). The fault and an observer (`watchStorage` in `test/packaged-account/devices.ts`) run in every page Worker, now and later, and report through the Worker's console, so a closing Worker does not lose them. The interrupted installation is now the producer's own: with the producer's ordinary reads blocked (so a received-content commit can only be the installation), its probe aborts the first content-plus-heads transaction after the peer admits; then a reopened producer (no fault) commits its installation. It proves the installation came through by that commit. It checks the producer's unsent edit is on the producer after both and after lock and reopen, is not on the verifier before or after its reopening, and reaches the verifier once uploads resume; the verifier's own offline original stays and reaches the producer. It catches the old producer (the verifier shows the unsent edit) and an installation that drops or marks unsent originals as sent (the edit never reaches the verifier). It runs to its end at the tip.
- **`recovery.spec.ts` case 1.** The third device's unsent edit is in no snapshot: the replacement does not show it after verifying, and the final recovery does not either (the third device was removed before it uploaded: the rescue the operator accepted losing). Proof another way: the replacement makes a second snapshot, the third device verifies it, and covered history is pruned (rows converted, checked in the database), so writing accepted before the first snapshot ("Writing from a device enrolled after recovery") reaches the final recovery only through a snapshot. Catches the old producer (the replacement shows the unsent edit).
- **`recovery.spec.ts` case 2.** Proof by the existing pruning: the two accepted edits are pruned and must come back through the snapshots; the unsent edit must not. Before 571j it failed at the tip on the first of those, because its waits were wrong (above); repaired, it passes at the tip and fails against a base build at the unsent-edit check.
- **`membership-connection.spec.ts`** (joined device invites a third). Proof another way: two snapshots (the first by the first device, verified by the joined one; the second by the joined one after its own accepted edit, verified by the first) and a prune, then the third device joins: it shows the first device's earlier writing (pruned, so through history) and the joined device's covered edit, and not the first device's unsent edit, which reaches both other devices once uploads resume. Catches the old producer (the third device shows the unsent edit).
- **`receiver-compatibility.spec.ts` case 2.** Proof another way: the verifier's installation shows as a received-content commit in its storage while there is nothing else to receive, and later, with the capability hint saying history is off and history unavailable, it reads nothing the ordinary way, which only installed history makes it do. The unsent edit is not on the verifier after verifying or after reopening, and arrives once uploads resume. Catches the old producer (the verifier shows the unsent edit).

Results before 571j (logs `packaged-tip.log.gz`, `packaged-base.log.gz`): at the tip 11 of 12 passed, the never-paired recovery case failing at its first content check after recovery (`recovery.spec.ts:425`: the test's timing, above); against the base build the five redesigned cases failed at their new negative checks and the other seven passed. At the base as committed (phase 570's record) 11 of 12 passed, `history.spec.ts:56` failing at line 136.

**After 571j: every acceptance and every "unsent" checked on the service.** Each text these specs call accepted now waits for its own accepted decision (`acceptedText`) and, where it is meant to be in a snapshot, is checked at or below that snapshot's signed cut (`underCut`); each text called unsent is checked to have no decision row (`unsentText`) at the moments the claim matters. The audit below asked, for each old wait, whether its claim was true: a temporary copy of the specs with soft observations added (`audit-old-waits.py.txt`, restored and sha256-checked; `audit-old-waits.log.gz`) ran once at the tip with the old waits. My first tip run's service files were not kept, so this re-run stands in for it; timing varies, so "true in this run" is not "always true", which is why every wait is now gated.

| Spec, case | Text and claim | Old wait | Claim true with the old wait? | Now |
|---|---|---|---|---|
| history 2 | "First device writing not yet sent" unsent | route block | yes: no decision row at admission | `unsentText` at admission and before unblocking |
| history 2 | "Second device retained offline original" unsent | route block | yes | the same |
| history 3 | "Covered remote writing 1" and "2" accepted under snapshot 1 and 2 | the accepted count grew (any automatic write also grows it) | yes in this run: positions 5 and 6, cuts 5 and 6 | `acceptedText` and `underCut` |
| history 3 | "Unsent local writing survives server pruning" unsent | route block | yes: no row; never encrypted for sending (the device locks at once) | the joined device's ledger does not grow before the prune |
| recovery 1 | "Uploaded before the first invitation" accepted before the invitation's content checkpoint | first submit reply | **no**: no decision when the reply came; accepted later at position 4, above that checkpoint's cut (2). The old assertion (any head above 0) held through automatic writes | `acceptedText` before inviting; that checkpoint's head for its stream at or above its position |
| recovery 1 | "Writing from the recovered device" accepted | first submit reply | yes: position 2 when the reply came | `acceptedText` |
| recovery 1 | "Writing from a device enrolled after recovery" under snapshot 1 (pruned since) | arrival on the replacement | yes: position 2, cut 2 | `acceptedText` and `underCut(1)` |
| recovery 1 | "Kept only on the third device, never uploaded" unsent | route block | yes: no row | `unsentText` after snapshot 1, before the prune, after the rotation |
| recovery 1 | "Accepted writing covered by the second snapshot" under snapshot 2 | first submit reply | yes: position 3, cut 3 | `acceptedText` and `underCut(2)` |
| recovery 1 | "Writing after recovery and rotation" accepted before the final recovery | first submit reply | yes: position 4 when the reply came | `acceptedText` |
| recovery 2 | "Uploaded without pairing", "Offline writing before pairing" accepted under both cuts | first submit reply, each | **no** (571j: never accepted; cut at 3, the cards at 4) | `acceptedText`, `underCut(1)` and `(2)`, and no envelope left after the prune |
| recovery 2 | "Unsent writing on the first device" unsent | route block | yes (571j) | `unsentText` when the snapshots are cut |
| recovery 2 | "Writing after first-device-only recovery" in snapshot 3 | first submit reply | **no** in 571j's runs (the reply was the device's name); not in my audit | `acceptedText` and `underCut(3)` |
| membership | "Original writing before the third connection" under snapshot 1 (pruned since) | arrival on the joined device | yes: position 5, cut 5 | `acceptedText` and `underCut(1)` |
| membership | "First device writing not yet sent" unsent | route block | yes: no row | `unsentText` before the prune and before unblocking |
| membership | "Joined device writing in the second snapshot" under snapshot 2 | first submit reply | yes: position 2, cut 2 | `acceptedText` and `underCut(2)` |
| receiver | "First device writing not yet sent" unsent | route block | yes: no row | `unsentText` after verification |
| `devices.ts` | `add`, `pairedEditors` make no acceptance claim | — | — | holds the new helpers |

So two redesigned or kept claims were false with the old waits (recovery 2's two texts, which 571j found, and its post-recovery edit), and one claim in a case I had not redesigned (recovery 1's invitation text). `automatic-history.spec.ts` makes no such claim.

Results after 571j (`packaged-tip-after-571j.log.gz`, `packaged-base-after-571j.log.gz`): at the tip 12 of 12 pass, the never-paired case included (17 s). Against a base build (vite build of the base product files, tip specs) the five redesigned cases fail at their unsent-edit checks (`history.spec.ts:138`, `membership-connection.spec.ts:181`, `receiver-compatibility.spec.ts:114`, `recovery.spec.ts:234` and `:475`) and the other seven pass; the never-paired case passes all its acceptance and cut checks there and fails only where the base snapshot carries the unsent edit.

## Variants

`variants.py.txt` applies each variant as an exact replacement (each anchor present once), runs the node files `checkpoint`, `exact-snapshots`, `source` (account-history) and `account-recovery/history`, the automation file where marked, and the vitest files `historyCommandSteps`, `automaticServiceHistory`, `accountSessionBridge` and `accountHistory`, records the failing cases, restores every touched file and checks its sha256 (`variants.json`, `variants.log.gz`). All ten are caught; with no variant everything passes.

| Variant | What it does | Caught by |
|---|---|---|
| V1 containment only | the released verifier: the new check removed | 8 cases: every refusal case in `checkpoint`, the reviewer's case, rewritten text, the old-baseline case (its refusal of the old snapshot), two of the three `exact-snapshots` cases (their refusals), the automation case, the sole-device Resume case |
| V2 state vector and delete set only | equality of `sv`/`ds` in place of `sameDocState` | rewritten text under the same identifiers |
| V3 byte-for-byte | equality of the two encodings | the exact-snapshot case (placeholders), and the documented-limit case |
| V4 producer merges own writing | Create reads `storage.local` when offered and merges it | 8 `historyCommandSteps` cases, among them "Create reads none of this device's own writing" and the sole-device Resume case |
| V5 refusal halts | the scheduler's new branch disabled (the base's behaviour) | the automation case, the bridge case, both refused-park unit cases |
| V6 unpark on every notification | `hint()` clears the park | the automation case, both refused-park unit cases, and phase 568's park cases |
| V7 park any command | park on the refusal whatever the command or answer | the negative-control unit case (a Create halts) |
| V8 plain error | the refusal without its code | every case that checks the code, the automation case, the sole-device Resume case |
| V9 bridge refuses the reason | `refused` left out of the bridge's list | the bridge case |
| V10 non-collecting normalisation | a naive closing of the deleted-content gap | the exact-snapshot case (the placeholder proposal is refused: a false refusal) and the documented-limit case |

Not tried as variants: an installation that drops or marks unsent originals as sent (browser only; packaged history case 2 checks for it), and the local-baseline comparison in `membershipSource.ts` (no test reaches it; the native binding's source-text check pins its text).

## Mixed versions: what a run of the real released build would need

What the tests show, stated as 571j and a second reading of its evidence have it: a snapshot proposed by a device still on the release is refused by an updated verifier when its local merge holds a change beyond the snapshot's signed cut, even if that change uploads before the other device verifies; the remedy is a fresh snapshot at a cut that covers the change. That is narrower than "every snapshot" (with nothing beyond the cut the released producer's merge equals its replay, 571j run E2) and wider than "only while something is unsent" (in the seconds after a device opens, its automatic changes and fresh typing are often still queued). The node tests emulate the unsent case only.


Not done here. It would need: the released build (`dc6003f2d`) and this build served side by side to two browser contexts of one account against one service (the packaged harness serves one `dist` per service; a second static server, or `startService` with `RECEIVER_TEST_BUILD`, which `receiver-compatibility.spec.ts` uses for one build only, would have to serve both at once); a released producer with an edit it has not uploaded makes a snapshot and the updated device verifies it (expected: the named refusal, nothing admitted; then discard on the released device and Create after its edit uploads, admitted); an updated producer and a released verifier (expected: admitted); and a never-paired or long-lived account, to see whether a released producer's snapshot is refused even with nothing unsent (the finding above).

## Runs

All on this Mac, one at a time (`runs.sh.txt`, `runs-summary.txt`; each start and end records a `ps` check for other Playwright, Chromium, vitest or `node --test` runs: none at any point, 15:30 to 17:00; two long-running account servers started weeks ago were the only other node processes). The base runs swap the product files (or, where marked, every tracked file the phase changes) to 0976dd619 with `at-base.py.txt`, which restores them and checks their sha256.

| Run | Base | Tip |
|---|---|---|
| `node --test test/account-history/*.test.mjs` | 170 passed, 194 s (the base as committed) | first run 178 of 180 (the `client.test.mjs` size case above, and the phase 566 exact-limit case once; see "Found and left"); after the size case's repair, 180 of 180, 219 s |
| vitest: `automaticServiceHistory`, `accountSessionBridge`, `historyCommandSteps`, `accountHistory`, `historyInstallBound` | 72 passed (every changed file as at the base) | 77 passed |
| `node --test test/account-recovery/*.test.mjs` | 91 of 96 (every changed file as at the base) | 92 of 97; the same five fail at both: three schema-number cases (`commit`, `login` and `preparation`'s "offline schema upgrade", TEST-RECOVERY-SCHEMA), "recovery native installation resumes…" (`EADDRINUSE` on port 4999, two files at once), and `read.test.mjs`'s "a competing valid membership head…" (`unavailable` where it expects `state-changed`) |
| `node --test test/account-ceremony/content-transfer.test.mjs` | 171 passed (every changed file as at the base) | 171 passed |
| packaged, five files, after `pnpm build` | base build, tip specs: 7 of 12 (the five redesigned cases fail at their negative checks), before and after 571j | 11 of 12 before 571j; 12 of 12 after the acceptance repairs |
| audit of the old waits (temporary soft observations) | — | 5 cases passed; observations in the table above |
| variants | — | ten caught, none passing wrongly |

Not run: the full unit suite (the operator's rule since 2026-11-27); the `test/local-baseline` native harness (TEST-BROWSER-BASELINE); other node files that reach the changed modules only through imports.

## Bookkeeping

Following `docs/development.md`, "Release bookkeeping".

- **Runtime census** (`node scripts/account-crypto-prep/run.mjs`, reviewed, then `--record`; `pnpm account:crypto-prep` 6 passed): the hashes of the ten changed product files moved, and two domain sites moved line only: `done/account-ledger-reference-mismatch` (`accountReceive.ts` 971 to 975, the longer import) and `done/history-checkpoint-key/v1` (`historyCheckpoint.ts` 34 to 35, the new import). 528 sources, 201 labels or templates, 36 groups, 15 manual entrypoints, as before. Reviewed before recording: nothing new signs, hashes or derives; the verifier calls `sameDocState` once more.
- **Construction registry** (`docs/account-crypto/constructions.json`): the two moved lines in `remaining-coordination-names` and `history-maintenance`'s source sites; `test/account-first-authority/registry.test.mjs` 12 passed (it failed on those two lines before).
- **Authority map** (`docs/review/remediation/S0-2/authority-map.md`): the sentence added to `docs/TRD.md` §7.6 moved its pin for `checkpoint-manifest`, `checkpoint-admission` and `k-checkpoint` (95710d790858 to de4e36227072). Re-read: each entry still holds (`checkpoint-admission`, "that a checkpoint means the accepted snapshot it claims", is strengthened, not changed), so only the pins moved.
- **Planning inventory** (`node scripts/release-validation/check.mjs --record`): test files 779 to 780 and required 773 to 774 (`test/account-history/exact-snapshots.test.mjs`, 3 declarations); declarations moved in `historyCommandSteps` (18 to 19), `automaticServiceHistory` (24 to 27), `accountSessionBridge` (17 to 18), `checkpoint` (7 to 12), `source` (10 to 11), `automation` (6 to 7) and `account-recovery/history` (5 to 6); input hashes for every changed test and fixture, `release-checkpoint.ts` and `constructions.json`. `pnpm validation:inventory` 10 passed. Recorded again after the acceptance repairs (the four specs' and `devices.ts`'s hashes; counts unchanged), `pnpm validation:inventory` 10 passed.
- **Manifest** (`node scripts/release-validation/plan.mjs --record`): obligations 1,143 to 1,144 and unresolved 566 to 567, the new file's obligation, blocked until its review as every new file is.
- **Denominator** (the release execution adapters as CI runs them, with the registry test): 178 passed, 64 s; again after the repairs, 178 passed, 61 s. The CI security-contract checks (`pnpm vectors:check` through `pnpm wasm:verify`): pass, 17 s, after the pin update.
- `pnpm typecheck` passes; `oxlint --react-plugin` and `oxfmt --check` pass on the 34 changed code files. The three recorder-written JSON files are not oxfmt-clean, as at the base.
- `docs/decisions.md`: a 2026-11-28 entry for phase 571. It first opened with the never-paired finding; it now says that finding was reported, then withdrawn after 571j, and why.
- Contract documents: `docs/account-history-management.md` (a follow-up at the top and five sentences marked as before or since phase 571), `docs/TRD.md` §7.6 (one sentence), P-8 item 3 (its body).
- `docs/product-backlog.md`: AUTO-HIST-STAGES, HIST-SNAPSHOT-CONTRACT (built; first recorded as not shippable, withdrawn after 571j; the mixed-version refusal stated precisely), AUTO-HIST-LOCAL-PIN (closed), AUTO-HIST-LOCAL-UNREDUCED (closed for history commands), AUTO-HIST-PLAN-REVIEW (row 2.4 gone), TEST-HISTORY-SPEC-FAULT (repaired); new: HIST-RECOVERED-EPOCH2-RECEIVE (replacing HIST-NEVER-PAIRED-RECOVERY, whose premise was false), HIST-DELETED-CONTENT-GAP, AUTO-HIST-REFUSED-PARK-IDENTITY, TEST-ACCEPTANCE-WAITS, TEST-JOINED-SESSION-ENDS.
- Left to the coordinating session: `docs/progress.md`, this README's "At review", `coordinatorReview` in `evidence.json`.

## Decided without asking

- **The refusal is a second check after "omits".** A proposal that both omits and adds gets "omits"; a rewrite under accepted identifiers gets the new refusal (the merge in the first check keeps the proposal's content, so it passes "omits").
- **The code is thrown in `historyCheckpoint.ts`** as a `HistoryRefusal`, importing `src/account/historyFailure.ts` (as `historySource.ts` already does), rather than recognised later by its message.
- **The code's name and its place in the list**: `history-unaccepted-writing`, under "This device's own checks".
- **The deleted-content gap is filed, not closed** (section 2).
- **The scheduler parks only a Verify or a Resume**, only when the answer that started it named that pending state, at that answer's catalog state, without backoff; a new status reason `refused` rather than reusing `peer` or leaving none. It keeps phase 568's identity limit rather than adding a proposal identifier to the owner's answer and the bridge.
- **History case 2's fault moved to the producer.** The joined device's session ending after verification made a fault on the verifier unreliable; the producer's installation of its own admitted snapshot is the installation the brief's test 4 asks about.
- **The packaged probe is test code in `devices.ts`** (an IndexedDB patch evaluated in page Workers, reporting through the Worker console), not a product hook.
- **Recovery case 2 was left failing at the tip** in my first hand-back, asserting what the contract says a snapshot holds. After 571j it is repaired instead (its waits were wrong, not the rule).
- **How a text is tied to its upload** (after 571j): a test-only probe in page Workers reports the head of each ciphertext whose plaintext holds the text, and the service's decision row whose stored envelope contains it is that text's upload. No product hook; the alternatives were polling for "Sending: idle" (which also shows while a batch is waiting) or counting positions (batching varies).
- **History case 3's unsent edit** is checked by the joined device's ledger not growing, not by the seal probe: the device locks at once, and in the audit run the edit was never encrypted for sending.
- **The new verifier tests use the frozen release producer** to build their proposals, so they need no product test hook and are the same at the base.

## For the operator's review

The one product string in this phase. It appears in the History maintenance panel (the alert under the buttons) on the device that pressed Verify, or on a single device that pressed Resume, when the snapshot it checked holds writing the service never accepted:

> This snapshot holds writing the account service never accepted, so this device did not verify it. Your writing and saved progress are kept. On the device that made the snapshot, discard it, then create it again once that device's writing has been sent.

During the update, that is a snapshot made by a device still on the release while its own document held a change beyond the snapshot's cut: writing not yet sent, or sent only after the cut was chosen. Making the snapshot again once that writing is in is the remedy the sentence gives. Automatic maintenance shows no sentence.

**Reviewed.** The coordinating session showed the operator this sentence on 2026-11-28. The operator: "the wording is fine".

## Found and left

- **The recovered never-paired device stops receiving with an integrity refusal**, at the base and the tip, in the release too (HIST-RECOVERED-EPOCH2-RECEIVE; cause established by 571j). My first entry for this, HIST-NEVER-PAIRED-RECOVERY, claimed a loss of accepted writing; that premise was the test's timing and the entry is replaced.
- **Packaged waits that took a submit reply as acceptance** (TEST-ACCEPTANCE-WAITS): repaired in the five history files here; three other browser specs that refer to the submit route were not audited.
- **The joined device's session can end right after it verifies a snapshot** (TEST-JOINED-SESSION-ENDS): seen in some packaged runs of history case 2, not in others; once right after reopening too. The page's fallback for an unexpected storage closure (`AccountEnrollmentApp.tsx`) returns it to the account chooser.
- **The deleted-content gap** (HIST-DELETED-CONTENT-GAP) and **the scheduler's identity limit** (AUTO-HIST-REFUSED-PARK-IDENTITY).
- **`test/local-baseline/reader-rollout.ts` in "old" mode** pairs `membershipSource.ts` from `e2e5337a`, which has no `openNativeHistorySource`, with the current `historyOwner.ts`. That has been so since phase 569 and is part of the harness TEST-BROWSER-BASELINE already lists as failing; not run.
- **The second `sameDocState` in admission costs one more encoding of both documents**; not measured.
- **The phase 566 exact-limit case** ("a latest snapshot that needs exactly the limit is installable") failed once at the tip on `short % 3` (1, not 0) and passed in three runs right after and in the full rerun. Its fixture's document gets a random writer identity whose encoded length varies, which likely moves that remainder; not investigated, and this phase does not touch what it measures.
- **`test/account-recovery`**: besides TEST-RECOVERY-SCHEMA's two, a third schema-number case (`preparation.test.mjs`, "the offline schema upgrade is explicit…"), a port collision when two files use 4999 at once, and `read.test.mjs`'s `unavailable` where it expects `state-changed` fail at the base and the tip alike.
- **The recorder-written JSON files** (`census.json`, the planning graph and the manifest) are not oxfmt-clean, at the base too.

## Not established

- That the seal probe sees every envelope encryption: it patches `SubtleCrypto.prototype.encrypt` in page Workers, which the product reaches through `crypto.subtle` and a proxy of it; a code path holding an earlier reference would be missed, and then the acceptance waits time out (they cannot pass falsely).
- That an honest producer and verifier never hold deleted content differently in a way that would make a stricter comparison refuse honest snapshots.
- How often a released producer's snapshot would be refused in real use.
- The released build against this one in a browser (above).
- Local reduction on the producer with an unsent edit (it refuses by its own check; read, not run).

## At review

By the coordinating session, on 2026-11-28. `ps` before each run showed no other agent's test run on this Mac.

**How the review went, in order.** The building agent first handed back with one browser case failing on purpose and a reading of it that would have stopped the phase: that recovery lost writing the service had accepted. Before reviewing anything else the reviewer saved a copy of the uncommitted tree and had the cause investigated (571j, `investigation-571j-never-paired-recovery.md`); the operator separately gave Codex the same prompt (`investigation-571j-codex.md`). Both found the same thing: the test's waits caught automatic uploads, the two "accepted" edits never reached the service, and the exact snapshot was right to stop before them. The building agent was then sent back to repair that case, to audit every wait of the kind, and to correct the record while keeping what was first believed. The sections above are the corrected record. The reviewer confirmed the tree was byte for byte unchanged across the investigation.

**The change.** Read against `0976dd619`: ten product files, about 100 lines in and 85 out. The producer applies the accepted replay and nothing else. The verifier keeps its "omits accepted writing" check and then requires `sameDocState` between the proposal and its own freshly applied replay, refusing with a named code. The own-writing step, its pin and `readNativeHistoryLocal` are gone and the baseline comparison is back on the opened state; `source.local()` remains for the add-a-device handoff, untouched. The scheduler parks a refused Verify or Resume at the catalog state of the answer that started it and does not halt. The live wiring names only `history-unaccepted-writing` a refusal of this kind.

**The delivered tests, run again on the final tree.** Five unit files: 77 pass. `node --test test/account-history/*.test.mjs`: 180 pass in 206 s (`review-node-account-history.log.gz`). The five packaged browser files after `pnpm build`: 12 of 12 pass in 6.0 min (`review-packaged.log.gz`), the repaired never-paired case in 17.9 s, and the second case of `history.spec.ts` running to its end for the first time (TEST-HISTORY-SPEC-FAULT). Not run again at review: the base runs, the audit run, the account-recovery and ceremony node files.

**Four variants of the reviewer's own** (`review-controls.py.txt`, `review-controls.json`), each applied to one product file, the five unit files and three node files run, the file restored and its sha256 checked. All four were caught by the delivered tests:

| Variant | What | Caught by |
|---|---|---|
| X2 | the verifier compares the two state vectors only | two `checkpoint` node cases (extra deletion; rewritten text) |
| X4 | the two checks in the other order, so a snapshot that omits accepted writing is reported as holding unaccepted writing | the existing "missing insertions or deletions" node case |
| X5 | the scheduler parks a refused Verify but halts on a refused Resume | the scheduler's unit case |
| X8 | the live wiring calls every history refusal this one | the source-text case from phase 568, as extended |

No case was added at review.

**What the reviewer wants on the record.**
1. **The deleted-content gap is real and left open** (HIST-DELETED-CONTENT-GAP). The comparison cannot see a difference in content that both sides hold as deleted. The building agent showed the naive fix refuses an honest snapshot, and filed it. What can differ there is text nobody is shown; it is a gap in "exactly", not a way to change what a restorer reads.
2. **The scheduler's park cannot tell one pending snapshot from the next at the same sequence** (AUTO-HIST-REFUSED-PARK-IDENTITY). If the producer discards and creates again between two looks, the new snapshot waits for the next change or reopen. The flag is off.
3. **The repaired tests rest on a probe** that watches encryption in every page Worker and matches ciphertext to the service's rows. If the product stopped encrypting through `crypto.subtle` the waits would time out, not pass. Three other browser specs still use the old kind of wait (TEST-ACCEPTANCE-WAITS).
4. **Mixed versions.** A snapshot proposed by a device still on the release is refused if its local merge holds a change beyond the signed cut, even one that uploads before the other device verifies; the remedy is a fresh snapshot. Tested with a frozen copy of the release's two functions, not with the released build.
5. **Local reduction with an unsent edit was not driven.** By reading, reduction refuses while any of the device's positions is unaccepted; the browser case covers install, lock and reopen.

**Record edits at review:** the two 571j reports filed here; Codex's security review of phase 570 filed in that phase's record, with its outcome and the order of what follows in `docs/decisions.md` and AUTO-HIST-S1-REVIEW-FIXES in the backlog; the operator's "Yes, after service fixes" and their answer on the sentence ("the wording is fine") recorded; `docs/progress.md`. No gendered pronoun for the operator found in the delivered records.

**Limits, in the reviewer's words.** One process, one Mac, desktop Chromium. Nothing ran against the released build, on a phone or on the operator's account. The base results and the audit of the old waits are the building agent's runs. Nothing is deployed.

**After review:** counts as delivered (no case added). The checks run on the final tree are in `evidence.json` under `coordinatorReview`.

## Files

| File | What |
|---|---|
| `README.md`, `evidence.json` | this record |
| `investigation-571j-never-paired-recovery.md`, `investigation-571j-codex.md` | the two investigations of the first failing case, filed at review |
| `review-controls.py.txt`, `review-controls.json` | the reviewer's variants and their results |
| `review-node-account-history.log.gz`, `review-packaged.log.gz` | the reviewer's runs of the account-history node files and the five packaged files |
| `variants.py.txt`, `variants.json`, `variants.log.gz` | the variant driver, its results and its console output |
| `at-base.py.txt`, `runs.sh.txt`, `runs-summary.txt` | runs a command with the product files (or every changed tracked file) as at the base, then restores and checks them; the sequence of runs, with a `ps` check and load at each start and end |
| `node-account-history-base.log.gz`, `node-account-history-tip-first.log.gz`, `node-account-history-tip.log.gz` | the account-history node files at the base, the first tip run, and the tip after the size case's repair |
| `vitest-base.log.gz`, `vitest-tip.log.gz` | the five unit files |
| `node-recovery-base.log.gz`, `node-recovery-tip.log.gz`, `node-ceremony-base.log.gz`, `node-ceremony-tip.log.gz` | `test/account-recovery` and `content-transfer.test.mjs` |
| `packaged-tip.log.gz`, `packaged-base.log.gz` | the five packaged files at the tip, and against a base build, before 571j |
| `packaged-tip-after-571j.log.gz`, `packaged-base-after-571j.log.gz` | the same after the acceptance repairs |
| `audit-old-waits.py.txt`, `audit-old-waits.log.gz` | the temporary audit of the old waits and its observations (specs restored, sha256 checked) |
| `never-paired-base-sizes.log.gz`, `never-paired-tip-sizes.log.gz` | the never-paired recovery case before its repair, against a base build and at the tip, each with the stored snapshots' sizes and writers printed (a temporary print, removed after each run; the spec's sha256 checked). The tip's figures are 571j's cut at position 3 |
