# Investigation 571i: exact history snapshots — the report, filed ahead of its phase

Filed by the coordinating session at the review of phase 570. This is the investigating agent's final report of 2026-11-28 as it was handed back, unchanged below the line. A subagent's write of a report file is refused here, so the coordinating session files the text as the reviewer's own record-keeping. It is filed with phase 570, the commit in hand when it arrived, so that it does not live only in session scratch; the phase that builds it is the next one.

The investigation read code at `36b7c39d2` and ran two existing node test files. It wrote nothing in the repository and built nothing. The coordinating session checked three of its statements in the code and found them true: local reduction refuses unless every position this device allocated has been accepted (`src/crdt/localBaselineReplay.ts`), `sameDocState` compares snapshots, pending state and content (`src/crdt/yjs.ts`), and the enrollment handoff still merges the source device's local document (`src/crdt/replacementCheckpoint.ts`). Nothing else in it has been checked by anyone but the investigation.

The operator's decision it prepares, and what they decided about the enrollment handoff it describes as the one remaining path, are in `docs/decisions.md` under 2026-11-28.

---

# Investigation 571i: exact history snapshots (reversing the two 2026-11-28 "yes" decisions)

## Summary for the operator

- **The decision is safe and workable as stated.** I found nothing that depends on a snapshot carrying the device's own unsent writing in order to keep that writing safe on the device.
- **The product change is small.** About 60 lines come out of four files. One check in the verifier changes. The account service does not change, and no stored or wire format changes.
- **Most of the work is in tests.** Four packaged browser specs prove "this came through the snapshot" by blocking the producer's uploads. Under the new rule that writing is no longer in the snapshot, so those specs must be redesigned. About 25 node test call sites change mechanically.
- **Two kinds of writing lose a rescue they have today:**
  - A device that is removed, wiped or lost before its writing uploads. A removed device still shows the writing in its own detached local copy.
  - A device whose sending has stopped for good, for example on an oversized change.

  Today a snapshot made by that device carried this writing to the account. After the change it does not. This is exactly what the decision accepts.
- **What a person would notice:**
  - A snapshot no longer shows writing that has not reached the service yet. That writing arrives on other devices through ordinary sync, usually within seconds.
  - While devices update, a device still on the release that makes a snapshot with unsent writing has it refused by an updated device. The message is the generic "History maintenance could not finish…", unless a named message is added. The fix is to discard the snapshot on the device that made it and make a new one once its writing has gone out.
- **What could go wrong:**
  1. Producer and verifier rebuild different states for an honest snapshot, which would be a false refusal. I argue from the code that this cannot happen, including when one device starts from an enrollment or recovery baseline, but no test checks it yet.
  2. A test rewrite that keeps "block the producer's uploads" would quietly test nothing. Also, the second case of `history.spec.ts` has never got past line 136 (TEST-HISTORY-SPEC-FAULT), so its "unsent writing kept" checks have never run.

## Findings

### 1. The producer

**What merges own writing into a history snapshot today [code]:**
- `src/crdt/historyCheckpoint.ts:63`: the `local` parameter. Line 79 runs `requireComplete(local)` and line 86 runs `apply(doc, local)`.
- `src/crdt/historyCommand.ts:166-167`: `HistoryCommandStorage.local`. Lines 351-371: `prepare` reads `storage.local` in its own read step, passes it to `createHistoryCheckpoint` and destroys it.
- `src/crdt/historyOwner.ts:29-31,48`: the `pin` saved by the opening step. Lines 57-64: the `local` operation, which calls `readNativeHistoryLocal`.
- `src/crdt/membershipSource.ts`:
  - 70: `NativeSource.local`
  - 73-78: `NativeHistoryPin` and `NativeHistoryHold.pin`
  - 97-113: `readNativeHistoryLocal`
  - 118: the `pinned` parameter
  - 258-355: the `local()` body (`withRecoveryUnderPermit`, ledger and spool validation, `replayRecovery`). Lines 291-298 do the pin comparison.
  - 359-362: `pin()`

**Other callers of the same read [code]:**
- `prepareNativeReplacement` (`membershipSource.ts:438-460`) passes `source.local()` to `createReplacementCheckpoint`, which merges it at `replacementCheckpoint.ts:64-71`. This is the enrollment handoff snapshot. It is outside this decision.
- The other `withRecoveryUnderPermit` callers (`accountStartup.ts:195`, `joinedAccount.ts:1114`, `legacyCleanup.ts:61`, `localProtection.ts:226`, `promotionGenesis.ts:164`, `promotionPreparation.ts:120`) are startup, promotion, genesis and cleanup paths. None of them feeds a history snapshot.
- Verify, Resume and Prune never read own writing. The `admit` closure at `historyCommand.ts:373-392` uses only the replay.

**If Create builds from the accepted replay alone [code/inferred]:**
- Removed: the `local` parameter and its two lines; `HistoryCommandStorage.local` and the read step in `prepare`; the `local` operation and `pin` in `historyOwner.ts`; `readNativeHistoryLocal`, `NativeHistoryPin`, `hold.pin` and `pinned` in `membershipSource.ts`. The baseline check goes back to comparing against `state.marker`/`state.record`.
- `source.local()` stays, for the enrollment handoff.
- Create then needs only the opening step (generation keys, signing key and authority from the slot), the custody check, and loading and saving progress. It no longer touches the journal or content store at all.
- One storage step goes, out of 27 in a sole-device Create. It is the only step whose cost grows with local history.
- **AUTO-HIST-LOCAL-PIN closes.** Its refusal ("Baseline history authority changed" after a progress save) can only happen in this read.
- **AUTO-HIST-LOCAL-UNREDUCED closes for history commands.** The same unreduced read remains in the enrollment handoff, which is a manual ceremony and not automatic.

### 2. The verifier

**What "match" should mean [code]:** `sameDocState(doc, baseline)` (`yjs.ts:336`). It compares the state vector and delete set (`Y.equalSnapshots`), pending state, and the encoded content.
- `openHistoryCheckpoint` already requires the manifest's `sv`/`ds` to equal the decrypted document (`historyCheckpoint.ts:166-168`). Equality with the baseline therefore also means the manifest describes the accepted state.
- `requireComplete` stays on both documents, and `actors` already runs in both the open and the replay.
- Do not use equality of `genesisCoverageParts` (`sv`+`ds`) alone. It sees which operations exist, not what they contain.

**The old check also missed substituted content [code].** Yjs skips any incoming item whose clock is already below the document's state (`node_modules/yjs/src/utils/encoding.js:328-331`). So `apply(check, doc); apply(check, baseline)` keeps the snapshot's content for every accepted ID. A snapshot that rewrote accepted text under the same IDs passes today. `sameDocState` catches it.
- Residual [inferred]: when the exact bytes differ, `sameDocState` falls back to normalising through a `gc:true` document (`yjs.ts:184-192`, `createDoc` at 37). That drops deleted content, so changes to already-deleted text would not be seen. The impact is low, because deleted text is not shown.

**Smallest correct change (additive), in `admitHistoryCheckpoint` after line 201:**
```ts
if (!sameDocState(doc, baseline)) throw Error('History checkpoint holds writing that was not accepted');
```
- This keeps the "omits" refusal and its tests unchanged.
- It gives extra writing a message of its own, which a named code could map to.
- Equally valid: replace `check` with the single comparison.

**Sole device [code].** `finish` calls `owner.admit` for a single-member certificate (`historyMaintenance.ts:450-465`). That runs a second, separate replay, which must now be equal. This is a self-consistency check, recorded as self-admitted as before. The device's unsent writing stays in its own outbox only.

**Service [code].** The service checks signatures, eligibility, the parent, the cuts as authenticated prefixes, the source inventory, and the size computed from ciphertext length (`account-service/historyCheckpoint.ts:88,479-482` at the commit; `account-protocol/historyCheckpoint.ts:331-351`). It never decrypts. Nothing changes there.

### 3. Inherited baselines [code, ran]

- `readHistorySource` opens the previously admitted snapshot when the device holds its generation (`historySource.ts:164-179`). It then adds handoff sources not yet covered (309-404), then replays positions from the baseline's cuts up to the requested cuts (405-507).
- Producer and verifier both rebuild from the same parent, fetched with its admission verified (`historyCommand.ts:267-312`), with the same heads and sources (350, 374-378). An old snapshot P with extra writing E therefore gives E to both sides, and the new snapshot is P + sources + accepted suffix. E is inherited, not refused.
- A device starting from a replacement or recovery baseline instead (`historyReplayStart`, 75-86) gets the same union:
  - That baseline must name P (198-205, 225-257) and was built from a replay starting at P.
  - It is itself listed as a source for devices that start from P.
- [ran] `node --test test/account-history/checkpoint.test.mjs test/account-history/source.test.mjs`: 17 passed in 4.0 s. This includes "a certified replacement uses exact history…", which asserts `sameDocState(reopened, accepted)` across the two baselines, and the suffix-only replay. It overlapped another agent's `cache-scope.test.mjs` run.
- **Other places old extras live [code/inferred]:**
  - Every device that installed P holds E locally; installation adds P's content as a local record (`accountReceive.ts:2131`).
  - Handoff snapshots and recovery readings built from P carry it.
  - Nothing uploads E again. In service history, the chain of admitted baselines is the only carrier.
- Side benefit [inferred]: with exact snapshots no peer can build on writing that exists only inside a snapshot. Accepted history plus its baseline can then always be rebuilt with nothing missing.

### 4. Nothing depends on the snapshot carrying the producer's own writing

**Installing a snapshot [code].**
- `verifyHistoryInstall` checks the admission and its coverage, not its content against accepted history (`historyInstall.ts:104-174`).
- `installHistory` adds `{update, heads}` to the local records and does not touch the outbox (`accountReceive.ts:2023-2140`).
- Receive positions come only from the signed heads (`inboundLedger.ts:384-473`). The device's own stream is checked against its own saved send attempts (407-434).
- Its own accepted positions count as received from its own sources and acceptance decisions (`accountSyncState.ts:39-117`).

**Local reduction [code].**
- It refuses unless every allocated position has been accepted (`localBaselineReplay.ts:534-540`).
- The baseline snapshot is the device's whole local document (542).
- Unconsumed source capsules are kept (556-571; `localRetentionPlan.ts:519-526`).
- Content rows are deleted only when covered by that local snapshot (498-506), never by the service snapshot.
- The installed history only has to be covered by local content (`localBaselineReplay.ts:794-806`).

**Recovery and enrollment [code/doc].**
- Recovery reads the latest admitted snapshot and suffix and trusts the admission (`docs/account-history-management.md:227-232`).
- Replacement keeps its own local merge.
- No path assumes own writing is in a snapshot, by content or by position.

**Each case:**

| Case | What happens under the new rule | Existing tests |
|---|---|---|
| Producer's unsent edits | They stay in the outbox; installing its own snapshot adds less; reduction keeps the capsules; they upload later. This is identical to the non-producer case. | **None.** Today's tests assert the opposite. |
| Producer's edits accepted after the cuts | They are in the suffix, both for receivers and for recovery. | **None.** This case is impossible in the release, where the command holds the queue, and appears with running beside sync. |
| Non-producer's unsent edits (the model) | Kept as above. | `test/packaged-account/history.spec.ts:268-307` (passes); `history.spec.ts:80-82,137-152` (never reached, fails at 136); `test/account-history/install.test.mjs:51`; `test/localBaseline.test.ts:241,457`; `test/local-baseline/removal.native.mjs:706` (harness failing on main, TEST-BROWSER-BASELINE) |
| Device offline for the whole snapshot | Installs later; its own unsent writing is kept. | `history.spec.ts:200-315`; `test/local-baseline/reader-first.spec.ts:79-104` |

**Writing that could be lost to the account (never from its own device):**
- **Sequence A.** Device P types E while its uploads fail. P runs Create, and the snapshot leaves E out. Q verifies, and may prune. Then P is wiped or lost, or Q removes P, or a recovery elsewhere disconnects P. E never reaches the account; a removed P keeps it in its detached copy (`accountTransitionNotice.ts:12`). Under the old rule E survived. `recovery.spec.ts:184-256` and `312-373` assert that survival.
- **Sequence B.** P's sending stops for good (B under 5). E stays local while P keeps making snapshots.

### 5. Writing that can stay local indefinitely

| Case | What carries it today | Under the new rule |
|---|---|---|
| `envelope-size` [code] — unsigned; `accountDelivery.ts:104-122` halts the lane (`accountSyncDriver.ts:440`); "source writing is retained"; the sentence says an update may fix it. Reachable only for a capsule over 512 KiB [inferred: journal updates are ≤16 KiB, batches ≤64 KiB, capsules up to about 1 MiB]. | An old-rule snapshot from that device | Nothing |
| Integrity or conflict halts | Same as above, where history still runs | Nothing |
| Device removal (`removal-pending`: "no longer accepts its changes… kept") [code] | Only a snapshot that device made before removal | Only its detached copy |
| `retired-generation` refusals (the only signed refusal, `account-service/delivery.ts:719-729` at the commit) | Retried automatically (`accountDelivery.ts:356-378`) unless more than one refusal, a final position or a conflict closes the stream | Unchanged; in the closing cases, as removal |
| Recovery that disconnects old devices | Their unsent writing reaches nothing, except through an old-rule snapshot | Nothing |
| Enrollment handoff | The source device's unsent writing goes into the replacement snapshot (`replacementCheckpoint.ts:64-71`), which every later history snapshot must list | **Unchanged: the one remaining path** |

The service accepts nothing else that could end up stuck.

### 6. Mixed versions [code + inferred]

The release `dc6003f2d` has the same `historyCheckpoint.ts`, and its owner merges `source.local()`.

- **New producer, released verifier.** An exact snapshot equals the union the old check builds, so it is admitted.
- **Released producer, new verifier.**
  - Refused when the released producer had unsent writing at Create time, or typed during Create before its read of local writing.
  - Otherwise its local document is a subset of accepted history plus sources plus baseline, so the snapshot is exact and is admitted [inferred; not run].
  - What the person sees: a plain Error, which becomes `history-failed` (`historyFailure.ts:93-100`): "History maintenance could not finish. Your writing and saved progress are kept. Check history, then try again." (`historyFailureMessages.ts:43`). Retrying fails again.
  - The verifier cannot discard the proposal (`historyMaintenance.ts:425-428`). While it is pending it blocks new proposals (`checkpoint-busy`).
  - Recovery: discard on the producer, then Create again after its writing has gone out or after it updates.
- **Resume of an old-rule saved attempt.**
  - With no admission saved, it publishes the exact saved bytes (`historyMaintenance.ts:528`). A sole device then self-admits with the new check and is refused. Discard, then Create.
  - With an admission saved, it resends that admission without checking again (455-470). It is admitted under the old rule. This is consistent with the decision.
- **Pending at the moment of update.** As for a released producer. If the peer is still on the release, it admits the snapshot, and the extras are then inherited (finding 3).

### 7. Effect on running commands beside sync

- **Gone:** row 2.4, the own-writing merge and peers' writing entering early. Decision 2 is moot. The test owed for "the receipt of an early-included edit" is no longer needed. The "Product contract" High is answered: equality, with unsent writing kept separately as it already is for every non-producer. Codex's warning ("equality in isolation would break existing behavior") is the mixed-version case in finding 6. "Before enabling" item 3, measuring the remaining storage step, disappears for history.
- **Shrinks:**
  - 2.1: the read era that reduction retires no longer touches anything Create reads. The window while membership publishes its marker remains.
  - 2.6: one fewer document to destroy.
  - 2.7: no clash over the content store between reduction and a command. Exclusion between manual and automatic commands remains, and so does reduction reading saved history progress.
- **Unchanged:** the High about retrying after admission, 2.2, 2.3, 2.5, and the rest of the three-field fence.
- **Remaining storage steps:** open, custody, load (many), replace. All are about 20-35 ms each on a desktop, whatever the history size.

### 8. Tests a builder must write

Each test must fail on the code at `36b7c39d2`.

| Test | Harness and time | Wrong variant it catches |
|---|---|---|
| Extra deletion only (state vector unchanged), extra insertion only, and the reviewer's "before"→"after" with a second credential: all refused | `test/account-history/checkpoint.test.mjs`, under 1 s plus the bundle build | Today's containment check; comparing the state vector only |
| Same IDs with different content refused, with strings under and over 32 characters | Same | Comparing `sv`/`ds` only |
| Exact snapshot admitted, sole and second credential, where the proposal and the replay have different item split boundaries | Same | A byte-for-byte comparison that refuses honest snapshots |
| Snapshot built on an old-rule baseline: P = A∪E admitted; after a suffix, a new snapshot from `readHistorySource` is admitted and contains E; a producer that rebuilds from genesis (no E) is refused | `test/account-history/source.test.mjs` fixture, about 1-3 s | Replaying from genesis; stripping inherited extras |
| Create has no own-writing step; the published proposal opened equals the accepted replay; step count one lower | `test/historyCommandSteps.test.ts`, about 4 s | A producer still merging local writing |
| Producer's unsent edit: absent on the verifier after Verify and after reopen; present on the producer after lock/reopen (and after local reduction, if driven); after uploads are unblocked it reaches the peer | Rewrite `history.spec.ts` case 2 (packaged), about 40 s; fix or remove its page-side IndexedDB fault | The old producer (the text appears early); dropping or marking originals sent on install or reduction |
| Restore from an exact snapshot plus suffix equals the full accepted state; an unaccepted local edit is absent | `test/account-recovery/history.test.mjs`, built from an independent replay rather than `doc`, a few s | A producer merging local writing; recovery skipping the suffix |
| Mixed versions: (a) a released producer emulated as accepted∪extra is refused by the new verifier, nothing is admitted, discard then Create is admitted; (b) a released producer without extras is admitted; (c) a frozen copy of the release `admitHistoryCheckpoint` admits the new exact snapshot; (d) a sole device's old-rule saved attempt: Resume refused, discard, Create admitted | `test/account-history/devices-fixture.mjs` / `race.test.mjs`, about 1.5-6.5 s each | A verifier that still accepts containment; a false refusal of honest old snapshots |
| Redesign: `recovery.spec.ts` (both cases), `membership-connection.spec.ts:48-105`, `receiver-compatibility.spec.ts:85-129` | Packaged, about 15-60 s each | Use pruning, or blocking the receiver's ordinary reads, instead of blocking the producer's uploads. Flip the old "snapshot-only" assertions into negative checks. |

Mechanical signature updates are needed in `content-transfer.test.mjs`, `devices-fixture.mjs`, `service-fixture.mjs`, `install.test.mjs`, `source.test.mjs`, `replay-bound-source.test.mjs`, `test/account-recovery/*`, `historyInstallBound.test.ts` and `test/local-baseline/fixtures.mjs`. In `historyCommandSteps.test.ts`, cases 504-528, 605-643 and 943-967 change. Keep the primitive "snapshot-only" recovery and install tests, relabelled as covering snapshots an earlier build admitted.

### 9. Documents to amend

**`docs/account-history-management.md`:**
- 75-77: "contained in" becomes "equal to".
- 178-179 ("Owners will add those originals…") and 201 ("adds authenticated journal-inclusive local writing") become false.
- 221-222 and 231-232 ("Snapshot-only originals… survive loss of all devices") hold only for snapshots admitted before the change.
- 390 ("installation never… removes an unsent original") is still true and now load-bearing.
- 244-246, 306-307, 364-369 and 427 are historical evidence; add a note.

**`docs/TRD.md` 1453-1457:** admission now certifies equality through the heads, not only that the heads stop at the snapshot. Add one sentence.

**P-8 item 3** (line 121) becomes true and enforced for new history snapshots. "Accepted" includes the admitted baseline and the listed handoff sources. Edit the body only: `remediation:status` parses the header.

**`docs/decisions.md`:** a new entry reversing the 2026-11-28 "two decisions", their "Amends item 3", and the open question of who proves it.

**`docs/product-backlog.md`:**
- HIST-SNAPSHOT-CONTRACT: answered.
- AUTO-HIST-LOCAL-PIN: closed.
- AUTO-HIST-LOCAL-UNREDUCED: closed for history, with the enrollment note.
- AUTO-HIST-PLAN-REVIEW: strike 2.4.

**`docs/progress.md:181`:** its "a snapshot may also hold…" sentence becomes false.

**Newly fully true:** `docs/account-local-baseline-lifecycle-readers.md:25`.

**Optional:** `AccountHistory.tsx:163` ("…of your account's writing").

## Build plan (one phase)

1. **`src/crdt/historyCheckpoint.ts`.** Drop `local` from `createHistoryCheckpoint`. Add the exact check to `admitHistoryCheckpoint`. Then the `checkpoint.test.mjs` cases.
2. **`src/crdt/historyCommand.ts`, `historyOwner.ts`, `membershipSource.ts`.** Remove the own-writing step, the pin and `readNativeHistoryLocal`. Then `historyCommandSteps.test.ts` and `automaticServiceHistory.test.ts`.
3. **Node tests.** Mechanical updates, the old-baseline and restore tests, then the mixed-version tests in the devices fixture.
4. **Packaged specs.** Redesign the four specs listed in finding 8.
5. **Documents and release bookkeeping** (`docs/development.md`).

**Done means:**
- Every new test fails on `36b7c39d2`.
- `node --test test/account-history/*.test.mjs` passes (about 195 s), along with the recovery and ceremony node files and the vitest files.
- The five packaged history files plus `receiver-compatibility` pass after `pnpm build` (about 6-7 min).
- Full suite once before merge.

**Coordination:** another agent is editing `test/account-history/devices-fixture.mjs` and has added two new files there now. Land after that change, and before the step that runs commands beside sync.

## The operator's decisions, with my recommendation

1. **A named refusal and sentence for a snapshot holding unaccepted writing.** Recommend yes. One code, telling the person to discard on the device that made it.
2. **Enrollment handoff snapshots keep the source device's unsent writing.** Recommend keep for now, and record it as the one remaining path.
3. **One packaged run of the real released build against an updated device before release.** Recommend yes. It is the only check of finding 6's "no unsent writing means exact".
4. **History panel wording.** Optional. Leave it unless you want it said.
5. **Keep the old-rule primitive tests, relabelled.** Recommend yes.

## What I could not establish

- Whether any local Yjs content is never uploaded. If some is, released producers would always be refused. Argued unlikely from `spoolRecord.ts:249-261` and `admissionDocument.ts:20-24`; not run.
- Whether local reduction rewrites the custody record that progress saves compare against. This matters only for running beside sync.
- How often a released producer's snapshot would actually hold extras in real use.
- Whether `envelope-size` can be reached in practice.
- The deleted-content gap in `sameDocState`: inferred from Yjs behaviour, not run.
- No packaged or browser run was allowed.
