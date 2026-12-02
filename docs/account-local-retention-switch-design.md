# Reduction commit: a small switch inside the fence, retired rows deleted afterwards — design (phase 587)

**Codex's review of 2026-11-29 recommends deferring this design as written** ([phase 595](development-evidence/2026-11-27-post-release-repair/595-codex-review-2026-11-29/README.md)): a deleted block cannot be told from a lost one, typing would resume before the store is semantically reopened, there is a lock-order hazard at the fence's entry, and a 16-to-17-chunk case is unspecified. It asks for a phone measurement first. Nothing below is changed.

**Revised proposal, phase 658 (2026-11-30).** The [switch and reclamation design](development-evidence/2026-11-27-post-release-repair/658-retirement-switch-design/README.md) supersedes the proposed steps below for future work. It keeps semantic reopen before input release, records each authorized deletion durably, changes queue acquisition order, and specifies one compatible representation across the 16/17-chunk boundary. The timing gate and the operator decision on detecting untracked changes remain open.

**Release disposition, phase 661.** The current atomic writer stays in the release. The [operator decision](decisions.md#2026-11-30--keep-the-current-atomic-replacement-writer-for-this-release) records the deep-conversion exception. The single REDUCE-COMMIT-FENCE entry in the [product backlog](product-backlog.md) gathers the measurements, rollout costs and work needed to resume this design.

## For the reviewer — read this first

**DESIGN ONLY. NOTHING HERE IS BUILT.** It changes the stored format, the removal contract and what
readers accept; it needs a Codex security review, then the operator's approval. Tags: *(read)* in
the code or a doc at `b67fa9565`, *(measured: source)*, *(assumed)*. Paths are under `docs/` unless shown.

**Proposed.** Inside the input fence the commit writes only the new baseline chunks, pointer and
journal era, plus a small signed list of the retired rows, in a transaction that reads and deletes
no history row. The retired rows stay on disk, inert, until a background task deletes them in small
verified batches outside the fence, yielding to input. Preflight, reserve and seal move before the
fence; the replay verification moves after it.

**My judgement.** Sound in principle, and the only option found whose fence does not grow with the
rows in the store; but large, one-way for the released build, and unmeasured. Measure the switch in
Chromium (section 10) and the cheaper alternative E (section 11) before building it.

**It amends** (each needs a dated decision):
1. Removal step 4: "Inside one strict transaction ... compare the complete post-reservation inventory
   ... There is no range deletion or resumable partial cut." (`account-local-retention-removal.md:48-53`)
2. Same: "its physical suffix is empty immediately after commit" (`:59-60`); "Reappearing prefix rows are rejected." (`:63`)
3. Removal step 5: "verify the candidate again before releasing admission" (`:54-55`); "Readback
   authenticates the reduced result before admission can resume." (`completed.md:14161-14162`)
4. Removal step 1: "Hold the admission FIFO, exclusive slot Web Lock and owned storage task" (`:38-39`);
   "this design grants no new input-overtaking rule" (`account-local-retention-evidence.md:183-184`)
5. Evidence step 3: "compare ... exact retained/deleted record identities ... Commit baseline, successor
   era and eventual exact deletion set atomically" (`:185-188`); step 4: "Only after successful commit
   and verification publish the new era" (`:189-190`)
6. Decision 2026-10-13: "Change the era atomically with source retirement under the existing
   empty-journal/admission fence." (`decisions.md:4542-4544`): retirement becomes logical at the switch.
7. Decision 2026-10-29: "maintenance final effects require the actual admission head" (`decisions.md:6103`)
8. Resumption design: "The final cut remains a single strict atomic exchange" (`account-local-retention-resumption-design.md:13-14`);
   "delete only enumerated covered keys inside one strict transaction" (`:97-98`); "Do not weaken the
   existing v5 equality or reinterpret its meaning in place" (`:93`)
9. Code: "This proof must remain even if the planner later supports partial cuts or surviving rows."
   (`src/crdt/localRetentionStorage.ts:38-40`)

**Most likely wrong, most serious first.**
1. A reader I did not trace reads a retired row as live, and the 2026-10-13 counterexample returns:
   an accepted capsule treated as new. I checked the content-store chokepoints, not every consumer.
2. The fence estimate, 35 to 95 ms on a desktop, rests on two unmeasured Chromium numbers; about
   45 ms of fixed checks and key switch stay inside. A phone may still miss 100 ms.
3. Old-reader refusal is by reading only: one census counts metadata keys before parsing, and the
   released Account screen for "app-update-required" may mislead.
4. While deletion is pending, two partial restores that today's reader refuses go undetected.
5. Under steady typing the commit may never complete: it yields to every key.

**Questions.** (1) May the switch skip the row census because the reserve's census ran in the same
storage task? (2) May the replay move after the page key switch (section 7)? (3) Block digests over
keys only, or keys and ciphertext; must a mismatch refuse the workspace? (4) Is the weaker restore
detection while pending acceptable (section 9)? (5) Parser refusal only, or also the
application-upgrade interlock (`storage-compatibility.md:62-84`)? (6) May deletion run without the admission head?

**The coordinating session's review (2026-11-29).** The operator asked for this design to be recorded and called out for Codex: "record your design for the format change and call it out loudly for codex, and remind me about it before i pass work for review to codex". A delegated agent wrote it; the coordinating session read all of it, checked nine of its citations against the code and the documents (all hold), and adopts it as that design, with three additions.

- **Measure before anything else, and measure the ordinary case first.** The 598 ms fence was measured on a store of 14,435 rows, a first reduction; after that commit the store held 21 rows. The released build already reduces by itself once 1,024 records have accumulated (`LOCAL_RETENTION_MIN_RECORDS`, `src/crdt/automaticLocalRetention.ts`), so a device that keeps reducing commits a far smaller store. Nobody has measured the fence at that size. If it is near the gate there, this format change is needed only for a first reduction and for a device that could not reduce for a long time, and alternative E (section 11) covers the first of those with no format change. Slice 0 (section 12) changes no product code and can run before the review.
- **For the reviewer, the two places to look first** are risk 1 (a retired row read as live, which brings back the 2026-10-13 counterexample) and risk 4 (two partial restores that today's reader refuses and this design, while deletion is pending, does not). Those are the security regressions. The rest is cost and rollout.
- **Phase 586 is separate and does not depend on this.** It ends a commit attempt when input arrives before the switch begins, inside today's format.

**Measured since (phase 589, 2026-11-29).** The ordinary case is now measured, in a desktop browser, one run per size ([record](development-evidence/2026-11-27-post-release-repair/589-ordinary-reduction-fence/README.md)). The fence of a commit is 88 ms at 1,150 rows, 103 ms at 2,088 and 153 ms at 4,071, against 499 ms for a first reduction of 14,402 rows in the same lab. About 60 ms of it does not shrink with rows. With phase 586 a key waits about 12 ms before the switch and about 45 ms from it at 1,175 rows. So on a desktop the ordinary automatic commit is inside 100 ms, and this format change is needed only for a first reduction and for a device that could not reduce for hours of steady writing. No phone was measured; at three times slower the ordinary fence would be about a quarter of a second. The reviewer should weigh the design against the cheaper course in section 11 with these numbers in hand.

This design is not approved. It is the operator's to approve after Codex's review.

---

## 2. The problem and the numbers

From here, code files named without a folder are in `src/crdt/`.

The page holds the head of its input queue for the whole commit, so typed keys do not show until it
ends *(read `src/crdt/admissionQueue.ts:1172-1214`, `src/crdt/workerWorkspaceQueues.ts:138-177`,
`src/crdt/accountReceive.ts:4184-4203`)*. Phase 585 measured it (record:
[585-reduction-commit-fence](development-evidence/2026-11-27-post-release-repair/585-reduction-commit-fence/README.md),
pending merge). Desktop headless Chromium, phase 565's `snap-2000`, 14,435 rows, one run:

| Inside the fence today | ms |
|---|---:|
| Page head and flush; Worker fence entry, checks, flight retirement | ~26 |
| Preflight read and compare | 88 |
| Reserve exchange and seal | 115 |
| Era switch exchange (census, compare, clear, counter) | 176 |
| Readback, reload, replay, end authority | 166 |
| Cleanup; context copy and page key switch | ~27 |
| **Fence, page clock** | **598** |

*(measured: 585 `lab-base1-summary.txt`, `evidence.json`)*. Six keys pressed inside showed 73 to 600 ms
late; idle keys showed in 2 to 5 ms; nothing was lost. In the unit harness (Node, fake IndexedDB) the
commit went from 299 ms at 14,400 rows to 588 to 638 ms at 28,800 rows; every step that touches rows
doubled *(measured: 585 `probe-1600.json`, `probe-3200.json`)*. The gate is 100 ms per key. The
operator, 2026-11-27: "it's important to me that we don't create an unskippable pause on user input
if we're running maintenance tasks automatically" (`docs/decisions.md:8875`).

"History" here means rows present in the store. Every inventory reads every row *(read
`src/crdt/contentStore.ts:312-339`)*, and after the commit the store held 21 rows *(measured: 585)*.
So the large fence belongs to a first reduction, or to a long gap between reductions. Alternative E
(section 11) rests on this.

## 3. Today's commit, step by step

Times are 585's browser run at 2,000 positions.

| # | Step (code) | Reads | Writes | Proves | Crash here leaves |
|---|---|---|---|---|---|
| T1 | Page takes its head, drains a background flush, flushes the journal (`admissionQueue.ts:1172-1184`) | journal | flushed rows | nothing pending at the head | unreduced; flushed rows kept |
| T2 | Worker `withFence` pins its journal read (`accountWorkerRuntime.ts:118-125`); `retentionReady`: pending promotions, durable attempts (`accountReceive.ts:1165-1182`); retires flights, final-apply permissions (`:1246-1257`). ~25 ms | custody attempts | none | eligible | unreduced |
| T3 | Fresh authority; plan copy; preflight inventory and compare; a mismatch yields before any reservation (`contentStore.ts:1077-1094`). 88 ms | every row | none | store equals the verified plan | unreduced |
| T4 | `beforeMutation`: from here any failure closes the owner (`contentStore.ts:1098`; `accountReceive.ts:1264-1270`) | — | — | — | — |
| T5 | Reserve: counter and MAC (`localRetentionStorage.ts:219-228`), fresh authority (`:231`), strict four-store exchange: census, `verifyRetentionPlan`, `checkCommit`, put counter (`:234`, `:68-142`) | every row | counter (`next_seq` + chunks) | inventory still equals plan | range burned; old pointer and era; reopens unreduced |
| T6 | Seal chunks (`:241-268`); MAC the v5 counter (`:269-278`); fresh authority (`:281`). T5 and T6: 115 ms | plan | none | — | as T5 |
| T7 | Era switch exchange (`:284-287`): census compared with the reserved plan, `checkCommit` (journal pin empty), put chunks, delete obsolete chunk keys, `clear()` the three row stores, put the v5 counter with the new era. 176 ms | every row | every row deleted; meta | exact enumerated coverage (`completeRemovalStores`, `:41-65`) | reduced, new era, empty journal; lost reply retries as `already-removed` (`contentStore.ts:952-965`) |
| T8 | Readback inventory, exact compare (`contentStore.ts:1111-1117`) | all stores | none | committed bytes | as T7 |
| T9 | Reload and replay baseline plus suffix against the candidate (`:1118-1135`) | meta, suffix | none | the stored baseline replays to the verified candidate | as T7 |
| T10 | Fresh authority; remove preparation cache (`:1136-1141`). T8 to T10: 166 ms | — | cache removed | — | as T7 |
| T11 | Context copy under a fresh authority task (`accountReceive.ts:2464-2482`); `workspaceContext`; page rebind: monotone binding, key fingerprint, empty journal, new journal owner, swap (`windowAccountMirror.ts:219-300`). ~20 ms | — | page journal owner | page binding names the new era | as T7 |
| T12 | Fence released | — | — | — | — |

What must have no input in between (585 §2): the flush, the era switch and the page key switch. An
old-era key journaled before the switch is refused after it, and the device needs repair.

## 4. The proposed commit

### 4.1 Shape

- **Part P, prepare** (one Worker storage task, outside the page fence): checks, preflight, reserve,
  seal, signatures. Keys are journaled and shown throughout. Their flushes, and receives, wait for
  this storage task, as they wait for the fence today.
- **Part F, the fence**: from inside the same storage task, ask the page for its fence. The page takes
  its head only if its journal is empty and no flush is in flight; otherwise the attempt yields. The
  small switch and the page key switch run inside.
- **Part V, verify**: after the fence, in a new storage task.
- **Part D, delete**: later, in batches (section 5).

### 4.2 Stored format

| Item | Key in `meta` | Content | Bound by |
|---|---|---|---|
| Pointer | `'counter'` | Counter v5 and carrier draft-3 or draft-4 as today, same key set; `history` takes a new value, provisionally `baseline-plus-retired` | counter MAC (`localBaselineAnchor.ts:158-183`); every chunk's encrypted prefix binds `history` (`:185-210`, `:192-194`) |
| Chunks | `['local-baseline', i]` | as today | AES-GCM with that prefix |
| Retirement record (new) | `['local-retirement', 0]` | `v: 1`; the pointer's revision, commitment, era (current, previous, revision), `firstSequence` and chunk count; per-store row counts; blocks `[first key, last key, rows, SHA-256 digest]`; MAC | `crypt.sign` over a domain-separated canonical encoding, as the counter MAC is; no nonce |

A **block** is up to 1,024 retired rows in key order across `content`, `heads` and `outbound`. Its
digest covers each row's store, key and exact sealed record. Sequence numbers are unique across the
three stores, because one counter allocates every record *(read `contentStore.ts:770-778`,
`contentRecord.ts:69-70`)*. The record is about 1.5 KB at 14,400 rows and 3 KB at 28,800 *(assumed:
15 and 29 blocks of about 100 bytes)*. It is computed in part P from the plan's rows, which the
reserve census has just proved exact.

**States.** *Pending*: the new `history` value and the record present. *Complete*: the new value and
no record. In the complete state any row below `firstSequence` refuses, as v5 does today
(`localBaselineShadow.ts:162-168`). The change is one-way: the store never returns to plain v5,
because `history` is bound into every chunk.

**Why a new `history` value under v5, not counter v6.** A released reader sends any version outside
3 to 5 to the ordinary parser (`localBaselineMetadata.ts:35-37`), which refuses it as damaged,
repair-required (`contentRecord.ts:183-196`). Investigation 05 found the same
(`docs/development-evidence/2026-11-11-release-repair/investigations/05-reduction-size-limit.md:70`).
A new `history` value keeps the pointer's key set, passes the exact-key check
(`localBaselineAnchor.ts:91-101`) and then throws `StorageCompatibilityError`, app-update-required
(`:103-113`). Adding a pointer field instead would fail the exact-key check: repair-required.

**Metadata key count.** Chunks are at most 17 (`localBaselineAnchor.ts:23-29`,
`localBaselineRecord.ts:23-25`), and the released startup census refuses more than 18 metadata keys
before it parses the counter (`startupClassification.ts:124-132`). With the record, keys are
chunks + 2. So the writer uses the new commit only for baselines of at most 16 chunks, and today's
commit otherwise.

### 4.3 Steps

| # | Step | Reads | Writes | Proves |
|---|---|---|---|---|
| P1 | Flush the page journal and wait for durability, as today (`accountReceive.ts:1189`, `:4169`). Start only with an empty journal | journal | flushed rows | — |
| P2 | In one storage task: `retentionReady`, flight retirement, fresh authority, plan copy, preflight read and compare (T2, T3 without the fence) | every row | none | store equals plan |
| P3 | Reserve exchange, unchanged (T5) | every row | counter | inventory equals plan; range burned |
| P4 | Seal chunks; MAC the new counter; build the block digests and MAC the record | plan | none | — |
| P5 | Ask the page for a fence of a new kind, "refuse unless empty" | — | — | — |
| F1 | Page: take the head only if the journal is empty and no flush is in flight; otherwise refuse, and the attempt yields with its range burned | journal | none | no pending old-era input |
| F2 | Worker `withFence` pins the journal and checks it empty; cheap pending-promotion check; fresh authority | — | — | — |
| F3 | Switch, one strict transaction: counter equals the reserved counter exactly; metadata keys equal counter plus the old chunks; the last key of each row store is below `firstSequence` (one key cursor each); `checkCommit`; put chunks, delete obsolete chunk keys, put the record, put the counter. No row read by value, none deleted | counter, meta keys, 3 key cursors | meta only | the store is the one P3 proved |
| F4 | Readback of counter, chunks and record, exact bytes; `metadata.replaced()`; clear views | meta | none | the switch committed what was sealed |
| F5 | Context copy, `workspaceContext`, page rebind (T11, unchanged) | — | page journal owner | page binding names the new era |
| F6 | Fence released | — | — | — |
| V1 | New storage task: reload rows at or above `firstSequence`, replay baseline plus suffix against the candidate, fresh authority, remove the preparation cache. A failure closes the owner | meta, suffix | cache removed | as T9 |
| V2 | Schedule deletion (section 5) | — | — | — |

### 4.4 What keeps the switch atomic with the page key switch

The mechanism is today's. The page holds its head from F1 to F6. F3's `checkCommit` checks the
pinned journal empty synchronously before the mutation, and the rebind refuses a non-empty journal
(`windowAccountMirror.ts:258-263`). No append can occur between them (`account-local-retention-evidence.md:189-191`).
What is new: part P runs before the head is taken. A key typed during P is journaled under the old
era and makes F1 refuse, so no old-era entry exists at F3.

F1 must refuse, not flush. The flush needs the storage queue that part P holds (585 §3), so a flush
would deadlock. For the same reason it must not await an in-flight background flush
(`admissionQueue.ts:1181`) *(assumed, by the same reasoning)*. The switch relies on P3's census
because no other storage task runs between P3 and F3: the storage queue and the exclusive slot lock
exclude every conforming writer *(read: `account-local-retention-removal.md:38-39`; every row write
reserves and writes within one call on one task, `contentStore.ts:750-795`)*. Reviewer question 1.

### 4.5 What is left after the fence

V1 and the deletion. Typing is admitted from F6 on, under the new era. The History panel's existing
stages (`contentStore.ts:1099`, `:1111`) need no new sentence. Showing "cleanup pending" anywhere
would be a new product sentence for the operator; none is proposed.

## 5. Deleting the retired rows afterwards

- **Who and when.** The same Worker owner, as maintenance: after V1 succeeds, and after every verified
  open of a pending store. It needs the unlocked owner, to check the record's MAC.
- **One batch, one block,** in its own storage task: (1) a read-only transaction reads the block's rows
  by key range in the three stores; (2) outside it, compute the digest and compare it with the
  record; (3) a strict transaction reads the same keys again, compares exact bytes and deletes them.
- **Input priority.** A batch never takes the page fence. Between batches it yields to queued storage
  work and to activity, as preparation does (`accountReceive.ts:1218`). Typing never waits; a flush
  or a receive waits at most one batch *(assumed: a few ms; slice 0 measures it)*.
- **Resumable.** A block is deleted in one transaction, so a crash leaves it whole or gone. The
  deleter skips blocks already gone.
- **Completion.** With no block left, one strict transaction checks that no row exists below
  `firstSequence` (key cursor with an upper bound) and deletes the record.
- **What marks a row retired:** the new `history` value, the record bound to the pointer, and a
  sequence below `firstSequence`. **The rule:** while pending, no reader decrypts, replays,
  catalogues, publishes, rotates or counts such a row. Readers read rows from
  `IDBKeyRange.lowerBound(firstSequence)`. Only the deleter reads retired rows, and only as bytes.
- **The counterexample to defeat.** Decision 2026-10-13: "legacy source recovery treats an accepted
  capsule as new once its exact identity has been retired, despite unchanged Yjs state."
  (`docs/decisions.md:4550-4551`). The reduced catalogue does not keep retired capsule identities by
  design (`account-local-retention-evidence.md:166-168`). Any path that reads a retired row would see
  its capsules as new. The rule above and tests 1 and 12 in section 12 are the defence. The journal
  side is unchanged: the era fence still refuses old-era journal copies.
- **Mismatch.** A digest mismatch, or an unlisted key inside a block's range, is an integrity failure:
  stop, close the owner (repair-required), keep every byte, as "Preserve and refuse"
  (`account-local-retention-evidence.md:208-211`). Reviewer question 3.
- **If deletion never completes:** the disk is not reclaimed; the next reduction is skipped (a new
  skip reason) so rows grow again, though the fence stays flat; readers skip retired rows at no cost
  with ranged reads; the device stays unreadable by the released build, as it would anyway.
- **Compaction.** On baseline owners it only loads and retains (`contentStore.ts:1906-1923`); its load
  uses the ranged reader. No conflict.
- **A later reduction** waits for completion: the planner refuses while the record exists.
- **Rotation** waits for completion, or is refused and retried. It re-seals every opened row and
  compares its census with all rows (`contentRotation.ts:220-289`), and the record's MAC may depend on
  the content generation *(assumed)*. This can delay a rotation by the deletion's duration. Open.
- **Rollback and quarantine:** section 9. A refused or quarantined store never runs the deleter.

## 6. Readers

| Reader (code) | Today, v5 | Pending | Complete |
|---|---|---|---|
| `read(all)` → `openSnapshot` → `verifyCompleteLocalBaseline` (`contentStore.ts:271-309`, `:386-594`; `localBaselineShadow.ts:162-168`) | every row; any row below the cut refuses | rows from `firstSequence` only, ranged after the counter parse in the same transaction | as today |
| `retentionInventory` → planner, preflight, readback (`contentStore.ts:312-339`) | every row | planner refuses (new skip reason); readback reads `meta` only | as today |
| `metadataKeys` (`localBaselineMetadata.ts:53-61`) | exactly counter + chunks | + the record key | as today |
| Baseline snapshot count (`localBaselineStorage.ts:419-420`) | chunks + 1 | chunks + 2 | chunks + 1 |
| `reduced()` (`localBaselineMetadata.ts:28`) and its users (`contentStore.ts:478`, `:523`, `:567`, `:954`, `:1443`, `:1588`, `:1736`) | `history === 'baseline-plus-suffix'` | true for both reduced values | same |
| Warm shapes (`warmContent.ts:94-111`) | count, first and last key per store | ranged at `firstSequence`, so deletions do not change the shape | either |
| Rotation (`contentRotation.ts:220-289`) | census of all rows; re-seals | refuses until complete | as today |
| Compaction (`contentStore.ts:1906-1923`) | load and retain | via the first row | same |
| Full-history shadow, baseline install (`contentStore.ts:1443-1444`, `:1588-1589`) | refuse reduced | refuse | refuse |
| Startup and claim censuses (`startupClassification.ts:103-146`; `localGenesisStorage.ts:145`) | at most 18 metadata keys; counts rows | the 16-chunk rule keeps keys within 18; the row count includes retired rows (classification only) | as today |
| Preparation checkpoints (`retentionPreparationBinding.ts`; `contentStore.ts:992-1047`) | bind the prefix inventory | no preparation while pending | as today |
| `already-removed` retry (`contentStore.ts:952-965`) | v5 reduced at the expected revision | also pending; schedules deletion | as today |
| Logical consumers (`custody.ts:1208`, `rotationCapture.ts:26`, `accountCatchup.ts:91`, `accountCapture.ts:610`) | take the logical read built at `localBaselineShadow.ts:189-205` | unchanged if the first row filters | unchanged |
| The other consumers in `docs/account-local-retention-readers.md:56-82` | — | **not traced; risk 1** | — |

By grep, only these modules open the content stores directly: `contentStore`, `localBaselineStorage`,
`localRetentionStorage`, `localRetentionPlan`, `retentionPreparationBinding`, `warmContent`,
`contentRotation`, `contentCompaction`, `startupClassification`, `startupStorage`, and the Local-only
`windowLocalTrim`, `workerLocalTrim`, `localRecovery`, `legacySource` *(read)*.

**Old builds.** The reader files of the released build (`5d0705fc2`, and `60413e4c8`) are identical
to the base's (`git diff --stat`, empty). By reading, every Account path I found parses the counter
before it checks metadata keys or rows: `read` (`contentStore.ts:284-291`), the baseline snapshot
(`localBaselineStorage.ts:410-420`), rotation (`contentRotation.ts:263-269`), the planner
(`contentStore.ts:948-949`), warm checks (`warmContent.ts:76-86`; the counter request is issued first,
and IndexedDB answers in request order). The startup census counts keys first (`startupClassification.ts:126-132`);
the 16-chunk rule covers it. So the released build meets `StorageCompatibilityError`, code
`app-update-required` (`storageCompatibility.ts:4-10`), before it writes. That maps to the startup
kind `app-update-required` (`ownedStartup.ts:23-24`), shown as "This workspace needs a compatible
app ... Your saved data has been kept." (`src/ui/LocalApp.tsx:17-21`). I did not trace which screen
the released Account open shows. The 2026-10-13 reader-first record warns that a predecessor "can
report this refusal as a generic unlock failure" (`docs/account-local-retention-reader-rollout.md:63-65`).
Slice 1 must observe it with the frozen released image.

**What I would rely on, with two alpha users:** that both can update to a reader-first release before
any writer is enabled, following the published order (`account-local-retention-reader-rollout.md:33-47`);
and that one-way is acceptable: a converted device never opens in the released build again, and the
rollback image must carry the new reader. **What I would not rely on:** the released screen being
clear; old cached code never running (`docs/storage-compatibility.md:86-90`); the parse order on paths
I did not read. The application-upgrade interlock (`docs/storage-compatibility.md:62-84`) would refuse
at slot acquisition whatever the reader order, but it needs an authenticated intent and every
acquisition path to understand it. I would not use it here. Reviewer question 5.

## 7. Verification

| Check | Today | Proposed | Before input resumes? |
|---|---|---|---|
| Exact inventory at the reserve | T5, inside the fence | P3, before the fence | before the switch, yes; before the fence is taken |
| Exact inventory at the switch | T7, full census | counter exact, metadata keys exact, last row keys below the cut, same storage task since P3 | yes |
| Byte readback of what was written | T8, all four stores | F4, `meta` only | yes |
| Reload and replay against the candidate | T9, inside | V1, after | **no**: amends removal `:54-55`, `completed.md:14161-14162`, evidence `:189-190` |
| End fresh authority, cache removal | T10 | V1 | no |
| Retired rows are exactly the plan's | T7, `completeRemovalStores` (`localRetentionStorage.ts:41-65`) | D, each block's digest before its deletion | no; it gates deletion only |

**What a late V1 failure leaves.** The owner closes. Keys typed since F6 are in the new-era journal,
and some may already be suffix rows. Reopening runs the full cold verification. If that fails too,
the device needs repair; the new writing is kept but unreadable until then. Today the same failure
is found before any new-era input. V1 checks a candidate already verified in preparation, sealed in
P4 and byte-compared in F4, so a late failure needs corruption or a decryption fault *(assumed)*.

## 8. Crash states

| Crash at | Disk | Journal | Reopening |
|---|---|---|---|
| P1, P2 | unchanged | old era; keys typed meanwhile | unreduced; the journal replays |
| After P3 | range burned, old pointer and era | old era | unreduced (as today) |
| P4, P5; or F1 refuses | as after P3 | old era, maybe entries | as after P3; entries flush |
| F2, F3 before commit | as after P3 | empty | as after P3 |
| F3 committed, before F4 or F5 | pending: new pointer, era, record; every retired row present | empty | new reader: authenticated pending store; replays baseline plus suffix; deletion resumes; a lost reply retries as `already-removed` |
| F4 mismatch | as above, or damaged | empty | owner closed at once; reopening verifies; repair-required if damaged |
| After F5, during V1 | pending, maybe new suffix rows | new era, maybe entries | eras match; replay; full cold verification |
| V1 failed | as above | new-era entries | repair-required if cold verification fails; writing kept |
| During block *k* | blocks before *k* gone | any, new era | pending; resumes at *k* |
| Digest mismatch | block present | any | refused, repair-required; every byte kept |
| All blocks gone, before completion | record, no retired row | any | completion runs |
| Completion committed | no record | any | strict: any row below the cut refuses (today's rule) |
| Released build opens any state from F3 on | unchanged | unchanged | app-update-required at the counter parse; nothing written *(read; not observed)* |

## 9. Security analysis

The attacker can read and write this device's IndexedDB and journal storage but lacks the unlocked
keys *(assumed; matches the threat model in `account-local-retention-evidence.md:204-229`)*.

**Confidentiality.** Retired ciphertext stays logically present until deleted: seconds normally,
indefinitely if deletion stalls. Without keys that reveals nothing new. With the unlocked device it
reveals old writing a little longer. The reduction never promised erasure: it "does not remove
service history, keys, backups or arbitrary browser-profile residue" (`account-local-retention-removal.md:86-87`),
and deleted IndexedDB values persist on disk until the engine compacts *(assumed)*.

| The attacker does this while pending | Result | Today |
|---|---|---|
| Changes, adds or removes a row below the cut | never read; the deleter's digest fails; refused, bytes kept | an added row is refused at the next read |
| Deletes the record | complete-state rule: rows below the cut refuse | — |
| Replaces the record with an older one | binding to revision, era and commitment fails; refused | — |
| Restores the same record and rows after completion, from a copy taken while pending | read as pending; rows deleted again; **not detected** | refused |
| Restores only `meta` to before the switch | a consistent, unreduced, old-era store. With new-era journal entries: cross-era, refused (`account-local-retention-evidence.md:209`). With an empty journal: opens, **not detected**; the counter rewinds | an old pointer over rows that are gone: refused |

**Nonces and eras.** Chunks are sealed under a durable reservation (P3), as today. The record and the
digests use `crypt.sign` and no nonce. Deletion uses no key and no encryption invocation. Content
records use a random 12-byte nonce (`custody.ts:933`), so the rewound counter above reuses sequence
numbers, not AES-GCM nonces; it undercounts invocations, which the contract already disclaims for
rollback (`account-local-retention-evidence.md:212-219`). The era changes in F3 with the pointer, as
today. The journal wrapper is unchanged (`journalEra.ts:53-77`). Retired rows carry no era. Rows
sealed under older generations are never opened, so deletion needs no old opener.

**Rollback.** Whole-profile rollback stays undetectable, as today (`account-local-retention-evidence.md:212`).
The two partial restores above are the new weakness, and only while deletion is pending. A reviewer
may judge them inside "A same-era partial rollback that passes all remaining local checks is not
reliably distinguishable from a crash" (`:225-226`); I do not, because today's reader catches them.

## 10. How long the fence would be

| Inside the fence | Today (585, browser) | Proposed | Basis |
|---|---:|---:|---|
| Page head; flush or empty check | 0.6 | <1 | measured |
| `withFence` pin, checks, flight retirement | ~25 | 5 to 25 | measured as a total; the split is unknown, and `retentionReady` could move to P *(assumed)* |
| Fresh authority | ~10 (four checks) | ~3 (one) | measured, 1.6 to 3.7 ms per check |
| Preflight; reserve and seal | 88; 115 | 0 (in P) | measured |
| Switch transaction | 176 | 5 to 30 | **assumed**: Node's write step was 2.9 to 5.9 ms (585 probes); Chromium's commit of up to 16 chunks is unmeasured |
| Readback, reload, replay | 166 | 2 to 10 | **assumed**: `meta` only |
| Cleanup; context copy and page key switch | ~27 | ~21 to 27 | measured; flat by reading |
| **Total** | **598** | **about 35 to 95** | sum of the rows |

Flat in retired rows; it still grows with the baseline's size (chunks written in F3). Part P, about
205 ms at 2,000 positions and doubling with rows *(measured: 585's preflight, reserve and seal)*,
holds the storage queue (durability and sync), not input. On a phone it is unknown: if a phone runs
three times slower *(assumed)*, 105 to 285 ms, which would miss 100 ms.

**Why I did not run 585's probe.** It runs in Node on fake IndexedDB (585 `fence.probe.ts.txt:13`,
`:135`). There, a transaction that reads and writes no row does no row-sized work by construction,
so it would show the code's shape, not Chromium's commit cost, the number that decides. Its seeding
alone took 45 s and 265 s (585 `probe-1600.json`, `probe-3200.json`, `seedMs`).

**The builder's first measurement (slice 0),** on 585's scratch Chromium lab (`build-lab.sh.txt`,
`lab-run.sh.txt`) with `snap-2000` and, if seeding allows, about 28,800 rows: (1) a strict
transaction of F3's shape (get the counter, metadata keys, three key cursors, put up to 16 chunks of
256 KiB, a 3 KB record and the counter) and F4's readback, ten times; (2) the fixed part (`withFence`,
checks, context copy, key switch) from the profile timers; (3) one 1,024-row deletion batch, and a
ranged read after all deletions. **The design is dead** if F3 plus F4 has a median above 40 ms at
14,400 rows, or grows more than 25% from 14,400 to 28,800 rows, or if the fixed part exceeds 60 ms on
a desktop. Then choose E, or B.

## 11. The alternatives

- **A. Preflight, reserve and seal before the fence; the fence refuses a non-empty journal.** 370 to
  395 ms left at 2,000 positions; grows. It is this design's part P, with no format change. Not
  enough alone; it could be built first, but it already amends `account-local-retention-evidence.md:183-184`.
- **B. A, plus reload and replay after the key switch.** 255 to 280 ms; the 176 ms era switch stays and
  grows. Its verification move is part of this design.
- **D. The fence as today; input cuts the commit before the era switch.** About 370 ms worst case; no
  amendment; misses the gate. Phase 586 is a separate small fix; I did not read what it builds.
- **E (not in 585's list). Keep every commit small by cadence.** Reduce whenever rows since the last
  reduction pass a bound, say 1,000 to 2,000, so the census and clear cover only that suffix (section 2).
  The first reduction of a long history runs as an explicit action, which the decisions allow:
  "Explicit manual first conversion may occupy this fence" (`docs/decisions.md:6009-6010`). No format
  change. It fails for a device left closed or offline while history grows, and for an automatic first
  reduction. Not measured: the commit at a 1,000- and 2,000-row suffix. **I would measure E first.**
- **Doing nothing.** 598 ms at 2,000 positions and about twice that at 4,000 *(measured: 585 probe
  doubling)*, for automatic work. That breaks the operator's 2026-11-27 rule unless automatic local
  reduction stays off.

## 12. Build plan in slices

| Slice | Builds | Evidence before the next slice |
|---|---|---|
| 0. Measure | Section 10's three numbers; E's commit at 1,000- and 2,000-row suffixes | Under the kill lines, or stop and choose E or B |
| 1. Reader first, no writer | Parse the new `history` value; record parser; pending and complete rules; ranged reads; warm shapes; planner, preparation and rotation refusals; the deleter and completion; test-only fixtures | Every row of section 6 has a test that trips; the counterexample test on every recovery path; the frozen released image refuses before writing, and its screen is recorded; one wrong variant per test |
| 2. Release the reader | Publish; both users' devices update | The operator confirms both versions; the rollback image is recorded |
| 3. Writer behind a flag, off | Part P; the "refuse unless empty" fence; F3, F4; V after; deletion scheduling | Native crash at every row of section 8; a key at every step; lost reply; starvation under steady typing measured |
| 4. Browser timing | `snap-2000` and a grown fixture | Fence under the kill line; every key in the field within 100 ms on a desktop; deletion batches; reads after deletion |
| 5. Enable | The operator's approval; a phone when available | — |

**Tests, each designed to trip its condition,** at 14,400 and 28,800 rows (585's sizes), with the
wrong variant each must catch:

1. Pending store; take an accepted capsule from a retired row; present its exact bytes through every
   recovery and catalogue path (`accountCapture`, `sourceCapture.capturedRecovery`,
   `custody.attachJournal`). It must not come back as new. *Variant:* the reader passes rows below the cut to replay.
2. Copy a real sealed row below the cut at an unlisted key: the deleter refuses and keeps it.
   *Variant:* deletion by numeric range.
3. Change the ciphertext at a listed key: refused. *Variant:* a digest over keys only.
4. Delete the record while rows remain: refused. *Variant:* a missing record read as pending.
5. The released parser on the new pointer: app-update-required, no write. *Variant:* a new pointer
   field instead of a new `history` value (repair-required).
6. A key typed during part P: F1 refuses, no switch, the key flushes under the old era. *Variant:* F1
   flushes, or awaits the background flush (deadlock, caught by a deadline).
7. A journal entry present at the pin: refused. *Variant:* F3 without `checkCommit`.
8. A renderer kill at every boundary of section 8, then reopen.
9. Corrupt a chunk after F4: V1 closes the owner; reopening refuses; the new-era journal is kept.
   *Variant:* V1 failure that leaves the owner open.
10. Interrupt deletion at every block; resume; complete. *Variant:* completion without the
    no-row-below-the-cut check.
11. Rotation while pending: waits or refuses. *Variant:* rotation re-seals retired rows.
12. A second reduction while pending: skipped. *Variant:* the planner includes retired rows.
13. A 17-chunk baseline: today's commit is used. *Variant:* the new commit with 17 chunks (the
    released startup census says repair-required).

## 13. Open questions, and what I could not establish

- All of the reviewer's questions at the top.
- Whether the consumers in `docs/account-local-retention-readers.md:56-82` that I did not trace read
  rows other than through the content owner.
- Whether anything in the page's fence entry or `withFence` needs the storage queue that part P holds,
  beyond the flush 585 found.
- The Chromium cost of F3, F4 and the deletion batches; the split of the ~25 ms of checks; a phone.
- Whether the commit starves under steady typing. If it does, an alternative is to release the storage
  task after P4, let the fence flush as today, and let F3 accept rows appended above the reserved
  range. That keeps typing from cutting the commit, but amends more ("its physical suffix is empty
  immediately after commit") and needs F3 to re-sign the counter.
- Baselines above 16 chunks fall back to today's commit, and F3 still writes the chunks. Writing them
  before the fence under alternate keys would make F3 constant in the baseline's size too, but it is a
  further format change. Not designed.
- Rotation while pending: wait or proceed, and whether the record's MAC depends on the generation.
- The screen the released build shows for this refusal on an Account workspace.
- Progress saves still hold input (585 §4; REDUCE-SAVE-FENCE). This design does not change them.
