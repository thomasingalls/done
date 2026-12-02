# Phase 572 — The security review's fixes to the service change: quarantine checked at commit, the last proof compared, a continuation bound to its ledger, and a fallback

Phase 570 let a history publish, admit, discard or prune commit across another device's upload once it had proved it. Codex's security review of that change found one gap to fix before it is deployed and two smaller ones; the coordinating session added a fourth. **This phase fixes all four. The security review of these fixes is pending, and nothing is deployed.**

- **Quarantine is checked again at commit.** The service keeps a quarantine on a damaged ledger in memory until it restarts, even after the damaged bytes are put back. A mutation now checks it inside its final write transaction, after its comparison holds and before the seal, the grant and any write, for the original device's ledger and every publisher it verified, including one that never published. A quarantined ledger refuses `ledger-integrity`, and nothing is written.
- **The last proof can commit.** An attempt proves at most eight times and then compares once more. Before, the eighth proof was thrown away.
- **A continued census starts only from a complete census of the same ledger.** The type checker and a run-time check both refuse anything else, and a continuation is bound to its account, its stream and the exact authority object.
- **With no append view, the exact comparison.** As before phase 570. No capture can produce that case.
- **Security review of these fixes: pending.** Until they land, phase 570's change is not to be deployed.

## Why this step, and who decided

The operator, 2026-11-27, in their words:

> "we need automatic history reduction for synced devices to be a priority"

> "it's important to me that we don't create an unskippable pause on user input if we're running maintenance tasks automatically"

About reviewing phase 570, 2026-11-28:

> "i'll probably have codex take a look at this stage, remind me when we get there"

The coordinating session reminded them, and the operator pasted Codex's answer the same day with no words of their own. It is filed in the phase 570 record as `security-review-codex.md`.

**What Codex's review found.** Codex read commit `0976dd619` and its logs; it edited nothing and ran nothing. It found the missing-witness defect closed, and the four mutations preserving the captured rows, catalog, records and authority. It raised three points:

1. **Required:** quarantine is kept in the verification owner's memory and consulted when a mutation verifies a ledger, not when it commits. A prune that verified A and B can now commit after A is quarantined, A's bytes are restored and B appends, where the code before phase 570 restarted on B's append and met the quarantine. Re-check every publisher the mutation used, synchronously, inside the final transaction. Codex traced this ordering in the code and did not run it.
2. When the eighth round finds rows, it proves them and the loop ends, so that proof is discarded. Count the budget in proofs and allow one last comparison.
3. `census` also returns results that started from a verified tip, whose maps cover only the suffix, and the exported continuation accepts either, bound to no publisher or authority. Make the input obtainable only from a complete verification of that ledger.

It also noted, separately, that reads can still be starved by steady uploads. That is not part of these fixes (AUTO-HIST-PLAN-REVIEW).

**What the coordinating session added.** It read the code for each point and agreed with all three. From its own review of phase 570 it added a fourth: when the append view cannot be built, fall back to the exact comparison that was the rule before phase 570. It decided the fixes are the next phase (`docs/decisions.md`, "Codex's security review of the service change: one fix before rollout…") and set this phase's scope (the brief): all four fixes, their tests, recorded variants, a measurement of the proving round at size, and the record. Everything else here is this agent's choice, listed under "Decided without asking".

**Base:** `8e17c2dbefcadf0dfbfadac36d03c93614afad36` (phase 571; tree `7161d7590402abb381485277e5ab64de392b677c`), branch `claude/history-size-and-sending`, worktree `l2-onboarding-863db1`. Nothing was staged, committed or pushed.

## What changed

Three service files: `account-service/historyCheckpoint.ts` (HC), `account-service/delivery.ts` (DL) and `account-service/publisherTips.ts` (PT). Two test files: `test/account-history/proved-append.test.mjs` (one case added; the backstop case's numbers and name), and `test/account-history/proved-append-review.test.mjs` (new, 21 cases). No stored or wire format, message, route, schema, product string or device code changes. No logging, environment switch, test hook or counter was added. Line numbers are at the tip as handed back.

### 1. Quarantine is checked again inside the final write transaction (HC 786–793; PT 69–71, 444–452, 550)

**Where it sits.** In the mutation branch, after the round that holds the write transaction (opened at HC 777, or HC 771 on the fallback) has compared (HC 780, or HC 772) and `if (!held) continue` has passed (HC 786). Then, in this order, with no await anywhere from `BEGIN IMMEDIATE` to `COMMIT`:

1. the quarantine re-check (HC 792–793), new;
2. the issuer seal, `issuer.check(auth.seal, …)` (HC 807);
3. the grant, `issuer.authorize?.(…)` (HC 808–813);
4. every write: retired snapshot receipts, pruned rows, the record, the removal, the cancellation, the catalog (HC 814–856);
5. the `before-commit` hook, the request's lifetime (HC 858), the grant's completion (HC 859), `COMMIT` (HC 860).

**Which ledgers.** `before.original`, the original device's ledger, always captured, and every value of `publisherSnapshots` (filled at HC 558): each eligible publisher that is not pending and that this attempt verified, including a certified device that never published (its empty snapshot, HC 552–557). Every captured joined stream is among them: a stream with no eligible publisher is refused at HC 516–520, and a pending publisher with a stream at HC 529. A pending publisher has no delivery state and is not verified. Prune converts rows only from `before.original` and `before.streams` (HC 712), and cuts are checked against the verified ledgers, so these are all the ledgers a mutation decides on or writes.

**How.** `checkQuarantine(s)` (PT 448–452) calls the owner's existing `check(ledgerKey(s))`: it throws `LedgerIntegrityError` while that ledger is quarantined, or when the quarantine set is full (128 ledgers; the owner then fails closed, as a census already did), and an ordinary error if the owner is closed. It reads no storage. `ledgerKey` (PT 69–71) is the key every other path quarantines and checks under: account id and the publisher, or the original device's credential for its ledger. `prefix` and `failure` now use it too (PT 445, 550); their keys are unchanged. The attempt's existing `catch` rolls back and answers `ledger-integrity` (HC 866); the prune invalidation in `finally` still runs (HC 872).

Where the service keeps no verified tips there is no quarantine, and the check does nothing, as for a census. In production the core always keeps them.

**A deliberate tightening.** The ordering with no upload at all (A quarantined and its bytes restored while the mutation runs, nothing else changes) committed before phase 570 too, because the exact comparison reads storage. It is refused now.

**What reads do.** Unchanged, because they have no such gap. A `read` or `source` captures every ledger through the verified-tip cache, whose `capture` checks quarantine. At its commit (HC 795–805) each publisher's and cut's capture goes through `unchanged` → `tips.guard`, which checks quarantine before its own revision and version checks and throws `LedgerIntegrityError`; and `captureBytes(capture())` captures again through the cache, which checks again. A quarantine that lands during a read therefore refuses it `ledger-integrity`, in that attempt or the next, and never answers. A test pins this; it passes at the base and the tip.

### 2. The last proof is compared (HC 97–100, 775–785)

`APPEND_ROUNDS = 8` (looks) became `APPEND_PROOFS = 8` (proofs). Each round opens the write transaction and looks; when nothing is new it compares and can commit; when rows were added it rolls back and, if fewer than eight proofs were made, proves them. After the eighth proof, one more round looks and compares; if that round finds rows again, the attempt starts over.

**The budget now:** at most 8 proofs and 9 write transactions an attempt (it was 8 looks, of which at most 7 proofs could lead to a commit), and still at most 4 attempts: at most 32 proofs and 36 write transactions a request, then `state-changed`. On the fallback, one write transaction an attempt. Every check is the same code as before: the look, the complete comparison, the proof.

### 3. A continuation starts only from a complete census of the same ledger (DL 811–1077; HC 296, 358)

- **`CompleteLedgerCensus`** (DL 836–867), a class with a private field (`#state`), exported as a type only. Its constructor needs a symbol private to `delivery.ts`, so only `census` makes one. The private field makes it nominal: TypeScript refuses a census result, a spread copy or a look-alike object where one is expected, and at run time `#state in from` refuses the same.
- **Made only by a complete census** (DL 1036–1043): a census that started from no verified tip, so its first row had to be ordinal 1 and its count had to reach the witness, or one that continued a complete census. A census that started from a verified tip gets no `complete`.
- **Bound** (DL 856–865) to the account, the stream (`s.publisher ?? null`: the original device's ledger or a joined publisher's) and the exact authority object the census ran under. Another stream, another authority, or an equal authority object from a second verification throws `CensusContinuationError` (DL 830). So does a continuation of a capture that has a verified-tip prefix (DL 892–893).
- **Typed.** `census` and `verifiedCensus` have two signatures each (DL 868–878, 1048–1058): with `from: CompleteLedgerCensus` the result always carries the next `complete`; without, it is a `LedgerCensus` whose `complete` may be absent. A `LedgerCensus` or a `CompleteLedgerCensus | undefined` does not type-check as `from`. The result's maps are now typed read-only, since a complete census shares them.
- **A caller's mistake never quarantines** (DL 1066–1074). `verifiedCensus` quarantines a publisher whose census throws; a `CensusContinuationError` is excluded, because it says nothing about the ledger. At the base, passing another publisher's census continued from the wrong state, failed as if the ledger were damaged, and quarantined the healthy publisher (a test shows it).
- **The history caller** takes `ledgers.get(id)?.complete` (HC 296); a stream with none is not proved, so its growth starts the attempt over. A proof stores the next `complete` (HC 358).

Shown by a scratch type probe, kept here as `type-probe.ts.txt` (four `@ts-expect-error` lines: a `LedgerCensus`, an absent `complete`, a look-alike object and a spread copy; `tsc` exits 0; with the directives removed it reports TS2741, TS2345, TS2741, TS2739), and at run time by four test cases.

### 4. With no append view, the exact comparison (HC 255–272, 769–773)

When `appendView` returns null, the attempt opens the write transaction and compares the complete capture with `before` byte for byte (HC 771–773), the rule before phase 570; the quarantine re-check, seal, grant and writes follow as for any held round.

**Can that state exist? No.** `appendView` returns null only if two captured streams share a key (HC 284). That cannot happen:

- **No service write produces it.** Delivery inserts into `publisher_decisions` and `publisher_witnesses` only for a snapshot with a `publisher` (DL 1377), and `snapshot` sets `publisher` only for a credential other than the original device's (DL 317). The other five writers of `publisher_witnesses` (`lostDeviceRecovery.ts` 433–442, `membership.ts` 312–315, `membershipCancellation.ts` 214–217, `membershipTransfer.ts` 293–296, `rotation.ts` 206–214) skip the original device's credential (`auth.request.candidate.signer`, or `auth.credential` / `auth.anchor.credential`, which is `request.certification.members[0].id`, required equal to the signer by `account-protocol/admission.ts` 157).
- **No capture produces it.** The joined publishers come from a `UNION` (HC 181), so they are distinct; each maps to its own key, and `snapshot` returns the original device's ledger, without a `publisher`, for its credential (key `undefined`, never the original credential's key).
- **Damaged storage does not reach it.** A `publisher_witnesses` row under the original device's credential, written directly, yields a second copy of the original ledger with no `publisher`; no eligible publisher matches it, so the exchange throws at HC 516–520 and answers `unavailable` before any comparison, at the base and the tip. A test pins this, with the control that removing the row lets the same prune commit.

**What pins the branch,** since no test can reach it: two recorded drill variants. With `appendView` forced to return null and the fallback as built, every quiet mutation commits and the quarantine cases still refuse; only the cases that need a proved append fail (19 + 2). Forced null without the fallback (the code at the base), 46 cases fail, including every quiet publish and admit a fixture needs. The variant that removes the fallback alone is caught by nothing, as expected for an unreachable branch.

## Where the brief, the review and the code differ

Read at `8e17c2dbe`.

- **The append view's null case.** The brief describes it as an account whose joined publisher's stream carries the original device's credential. In the code, such a stream comes back from `snapshot` as the original ledger without a `publisher`, so its map key is `undefined`, not the original credential; the size check would not see it, and the eligibility check refuses the exchange first (section 4). The size check cannot be true for any capture.
- **"Made outside the final transaction (before it opens)."** A check run synchronously just before `BEGIN IMMEDIATE` has the same effect as one just after: no other code runs in between. The recorded variant Q-OUTSIDE places the check once after the reply is signed and before the rounds, where proofs (awaits) lie between it and the commit.
- **"When it is the one that grew."** A quarantine that lands before the grown ledger's proof is met at the base already, by the proof's own census (`prefix` checks quarantine first). The cases quarantine the grown ledger inside its proof, after that check; that ordering the base commits.
- **Reads.** The brief asked to change them only on finding the same gap; they have none (section 1).
- **The review's ordering** ("A is quarantined, A's bytes are restored, B appends") is test 1 below with A the joined device; Codex did not run it, this phase did: the base commits it.

## Tests

The operator's standard: a test is designed to trip the condition it guards, has a wrong variant it catches, and runs at real sizes where size matters. Each case below names what it trips and the variants that fail it (section Variants). "At the base" is the three service files as at `8e17c2dbe` with these tests, from the variant driver's BASE run and the base run of the account-history files.

### `test/account-history/proved-append-review.test.mjs` (new, 21 cases, about 12 s)

Two certified devices on the real in-process service: O, the original device, with 2 uploads, and J, joined, with 1. "Quarantined" means what the service does: row 1 of that ledger is damaged, the other device reads that ledger through the service and is refused `ledger-integrity` (the service's quarantine count rises by one, which the case asserts), and row 1 gets its bytes back. Publish runs as O's real `create` command; prune as O's real `prune` after two snapshots were created by O, verified by J and resumed. "During" is after the attempt was verified and its reply signed, before its write transaction; "inside its proof" is the first signature check after an upload landed, as phase 570's in-round cases do.

| # | Case | What it trips | At the base | Variants that fail it |
|---|---|---|---|---|
| 1–6 | publish verified O and J; then (1) J quarantined, O uploads; (2) O quarantined, J uploads; (3) J quarantined, nothing uploaded; (4) O quarantined, nothing uploaded; (5) J uploads, then is quarantined inside its proof; (6) O uploads, then is quarantined inside its proof | a quarantine that lands after verification, with the bytes restored; asserts `ledger-integrity`, the records, catalog, cancellations and every row of both ledgers unchanged, and the refusal in the attempt that verified | all six committed | BASE, Q-NONE; Q-GROWN 1–4; Q-ORIGINAL 2, 4, 6; Q-OUTSIDE 5–6 |
| 7–12 | prune, the same six orderings | the same; nothing converted | all six committed | the same as 1–6, and DRILL-NULL-NO-FALLBACK |
| 13 | publish verified O and a joined device that never published; that device is quarantined (a stray witness, then removed); O uploads | the re-check covers a verified publisher with no ledger | committed | BASE, Q-NONE, Q-GROWN, Q-CAPTURED |
| 14–15 | publish, prune with every ledger healthy commit on their first attempt across uploads by both devices | the control for 1–13: the same accounts and uploads commit, quarantine count 0 | pass | DRILL-NULL, DRILL-NULL-NO-FALLBACK |
| 16 | reads already refuse a quarantine that lands during them: a read of the pending snapshot | pins that reads re-check at commit (a read before the quarantine answers) | pass, by design | none |
| 17 | a census that started from a verified tip is not complete and cannot be continued; nothing quarantined; the complete census of the same ledger continues | a warm census on a connection with a verification owner (count 3, empty maps); the continuation of row 4 from it | failed: the base continued from the empty maps | BASE, WARM-COMPLETE, WARM-ACCEPTED |
| 18 | a complete census of another publisher cannot be continued, under either publisher's authority; nothing quarantined; J's own continues | O's complete census given for J's next row | failed: the base ran J's row from O's state, failed as damage, quarantined J | BASE, BIND-STREAM |
| 19 | a complete census cannot be continued under another authority: after a membership change, or a second verification of the same membership | the same ledger, its own census, another authority object | failed | BASE, BIND-AUTHORITY |
| 20 | nothing but a complete census continues: the census result, a spread copy, an object with its prototype, one built with its constructor | look-alikes and the constructor | failed | BASE, WARM-ACCEPTED |
| 21 | a joined-publisher row under the original device's own credential is refused before any comparison: publish and prune `unavailable`, nothing written; without that row the same prune commits | the state the brief describes for a missing append view, built by writing storage directly | pass, by design | DRILL-NULL-NO-FALLBACK (its control prune) |

### `test/account-history/proved-append.test.mjs` (46 cases, was 45, about 7 s)

- **New: "the last proof is compared"** (direct composition, as phase 570's in-round cases). An upload lands during the attempt, and one more inside each of the first seven proofs; none in the eighth. Asserts one attempt, eight write transactions rolled back and a ninth committed, nine decisions. At the base: two attempts (the eighth proof discarded, the second attempt committed). Fails under BASE and LAST.
- **Changed: the backstop's numbers** (uploads inside every proof, at most 48): still `state-changed` after four signed attempts, now 36 write transactions rolled back (four times nine) where it was 32; its name now says "eight proofs". Fails under BASE, LAST and UNBOUNDED.
- **The other 44 cases,** including the two added at phase 570's review, are unchanged and pass.

### The account-history node files

`node --test test/account-history/*.test.mjs`, 18 files. **Tip: 202 cases, all passed, 193 s** (`node-account-history-tip.log.gz`): the 180 before this phase, the new last-proof case and the 21 new cases. In that run the real-client case of phase 570 took 2.4 s while B typed 6 cards, every mutation on its first attempt. **With the base service** (the three service files as at `8e17c2dbe`, restored and checked afterwards): 202 cases, 183 passed, 19 failed, 193 s (`node-account-history-base.log.gz`). The 19 are exactly the designed controls: the 13 quarantine cases (each "missing expected rejection": the base committed), the 4 continuation cases, the last-proof case (2 attempts) and the backstop (32 write transactions, where 36 are asserted). Every case from before this phase passes against the base service except the backstop, whose numbers changed.

### Other node files that reach the changed modules

The 49 files phase 570 ran (its `other-node-files.txt`), and `test/release-validation/identity.test.mjs`, which names `deliveryVerification.ts` among its sources; 50 files, listed in `other-node-files.txt`. The files that import `publisherTips.ts` or `deliveryVerification.ts` directly are among them, apart from the account-history files run above.

**Tip: 519 cases, 513 passed, 6 failed, 140 s** (`node-other-tip.log.gz`). **With the base service: the same,** 519 cases, 513 passed, the same 6 failed, 139 s (`node-other-base.log.gz`). The six are the `test/account-liveness` cases known to fail at the base (TEST-LIVENESS-ANCHOR): five stop at "Unsupported function anchor", and `service-cache.test.mjs` counts 116 signature checks where it expects 105, at both.

### Browser

`pnpm build`, then `pnpm exec playwright test --config playwright.packaged-account.config.ts` on the five files, at the tip and with the three service files as at the base (the packaged service runs from source; no `src/` file changed, so one build serves both).

| Case | Base | Tip |
|---|---|---|
| automatic-history.spec.ts:117 experimental scoped owner creates once, coordinates manual work, prunes two snapshots and reopens offline | passed 25.4s | passed 25.5s |
| automatic-history.spec.ts:159 a multi-device proposal waits, then the independent native peer admits it automatically | passed 39.4s | passed 39.3s |
| history.spec.ts:24 sole device creates repeated native snapshots, retries lost publication and keeps editing | passed 7.0s | passed 7.2s |
| history.spec.ts:65 two native device owners independently admit snapshots and keep two-way delivery | passed 33.2s | passed 31.9s |
| history.spec.ts:203 a returning editor installs admitted cuts after service pruning and keeps its local writing | passed 29.4s | passed 29.1s |
| membership-connection.spec.ts:16 joined device invites a third through packaged UI; all three retain and exchange writing | passed 46.9s | passed 45.5s |
| membership-connection.spec.ts:252 pending connection cancellation recovers after losing its reply and reopening native custody | passed 30.3s | passed 30.4s |
| membership-connection.spec.ts:321 first joining device opens an admitted sole-device history baseline and reopens offline | passed 16.0s | passed 16.4s |
| receiver-compatibility.spec.ts:6 a legacy session host receives both ways across restart without requesting unsupported history | passed 19.3s | passed 18.9s |
| receiver-compatibility.spec.ts:71 a false capability hint and history outage cannot bypass cold retained history before ordinary receive | passed 20.1s | passed 19.5s |
| recovery.spec.ts:19 packaged recovery resumes, detaches old devices and supports enrollment, rotation and recovery again | passed 1.1m | passed 1.1m |
| recovery.spec.ts:358 a never-paired account recovers and admits its next device without an original handoff checkpoint | passed 17.6s | passed 18.2s |

**Base: 12 passed, 5.9 min; tip: 12 passed, 5.9 min** (`packaged-base.log.gz`, `packaged-tip.log.gz`). These files drive history at a few uploads with no concurrent typing and no quarantine, so they show the change breaks nothing they reach; they do not exercise a proved append, a quarantine or a continuation.

## Variants

Driver `variants.py.txt`, results `variants.json`, log `variants.log`. Each variant is an exact replacement in one service file (each anchor present exactly once), or for BASE the three service files as at `8e17c2dbe`. For each, the driver runs `proved-append.test.mjs` (46 cases) and `proved-append-review.test.mjs` (21), records every failing case, restores the three files and checks their sha256. One run, 19:02 to 19:07, about 19 s a variant; as built (NONE) both files pass, 46 and 21.

| Variant | File | What | Fails in `proved-append` | Fails in `proved-append-review` |
|---|---|---|---|---|
| BASE | all three | the code before this phase (`8e17c2dbe`) | 2: the last proof, the backstop (32 write transactions, not 36) | 17: the 13 quarantine cases, the 4 continuation cases |
| Q-NONE | HC | no quarantine re-check at commit | 0 | 13: every quarantine case |
| Q-GROWN | HC | the re-check only for ledgers that grew since the capture | 0 | 9: the orderings whose quarantined ledger did not grow (J or O quarantined, then the other device uploads or nothing does) and the device that never published |
| Q-ORIGINAL | HC | the re-check skips the original device's ledger | 0 | 6: every ordering where O is quarantined |
| Q-CAPTURED | HC | the re-check covers only captured streams, not a verified device that never published | 0 | 1: the never-published device |
| Q-OUTSIDE | HC | the re-check made outside the final transaction: once after the reply is signed, before the rounds | 0 | 4: the quarantine inside a proof, for J and O, publish and prune |
| LAST | HC | the last comparison removed again (after the eighth proof the attempt starts over, as at the base) | 2: the last proof, the backstop | 0 |
| UNBOUNDED | HC | no bound on proofs | 1: the backstop | 0 |
| WARM-COMPLETE | DL | a census that started from a verified tip is marked complete too | 0 | 1: the warm census |
| WARM-ACCEPTED | DL | the continuation accepts any census-shaped object, as at the base (no private-field check) | 0 | 2: the warm census, the look-alikes |
| BIND-STREAM | DL | the continuation is not bound to its account and stream | 0 | 1: another publisher's census |
| BIND-AUTHORITY | DL | the continuation is not bound to its authority | 0 | 1: another authority |
| NO-FALLBACK | HC | with no append view the attempt starts over (the base) | **0** | **0** |
| DRILL-NULL | HC | drill: the append view is never built; the fallback as built | 19: every case that needs a proved append (including the last proof and the backstop) | 2: the two healthy controls, which need a proved append to commit on the first attempt |
| DRILL-NULL-NO-FALLBACK | HC | drill: the append view is never built and there is no fallback (the base's handling of that case) | 37 | 9 |

**13 variants and 2 drills, besides NONE: 12 variants caught, each by the cases it should be; NO-FALLBACK not caught, as expected; the two drills behave as section 4 says.** Notes:

- **Every quarantine variant is caught, each by the cases it should be:** skipping ledgers that did not grow by the orderings with a quarantined ledger that did not grow; skipping the original device by the orderings that quarantine O; skipping a device that never published by that case alone; a check before the rounds by the quarantine inside a proof.
- **NO-FALLBACK is not caught,** because no test can reach a capture with no append view (section 4). The drills show what the fallback does when it is reached: with it, quiet mutations commit, the witness and quarantine cases still refuse, and only the proved-append cases fail; without it, every mutation is refused `state-changed`, including the quiet publish and admit each fixture needs.
- **BASE fails the 13 quarantine cases by committing,** and the 4 continuation cases by continuing (the warm, look-alike and other-authority inputs) or by quarantining the healthy publisher (another publisher's census).

## Measurements

On this Mac, in-process, by hand. "Held" is from `BEGIN IMMEDIATE` to `COMMIT` or `ROLLBACK` on the exchange's own connection; nothing else runs in that time, so it is also how long the event loop is blocked by it. A **proving round** is one look that found rows (a short write transaction, rolled back), then the proof of those rows and the building of the next round's expected bytes (from that rollback to the next `BEGIN IMMEDIATE`).

### At 2,207 covered uploads (`test/account-history/append-size.node.mjs`, unchanged; `size-tip.log.gz`)

| | Tip (this phase) | Phase 570 record, for comparison |
|---|---|---|
| Building each account (2,210 uploads, two snapshots published and admitted) | 13.0 s, 12.9 s | 12.8 s, 12.8 s |
| Prune with a card every 50 ms and one more after verifying: result | committed on the first attempt, 2.71 s, 26 cards landed | committed on the first attempt, 2.71 s, 26 cards |
| … its write transactions | a look that found rows 0.7 ms, another 0.6 ms, the commit 50.7 ms | 0.7 ms, 0.6 ms, 53.5 ms |
| … **one proving round**: look, then proof and next expected bytes | **0.7 + 42.9 ms, then 0.6 + 22.3 ms** | 0.7 + 46.6 ms, 0.6 + 24.4 ms |
| Prune with nothing landing: total; commit held | 2.30 s; 49.6 ms | 2.32 s; 47.9 ms |
| Publish or admit while building: total; commit held | 1.06 to 1.13 s; 19.0 to 27.0 ms | 1.05 to 1.14 s; 19.5 to 26.8 ms |

The quarantine re-check adds one key derivation and one set lookup per ledger inside the committing transaction; it is not separable from the noise here.

### At about 35,000 rows (a scratch copy of the harness; `size-35k.log.gz`, `append-size-scaled.node.mjs.txt`)

The same harness with 34,997 covered uploads and 3 more under the second snapshot (35,000 accepted rows), the prune case with uploads only, a card every 50 ms as at 2,207. The copy differs only in the number of uploads, the pump interval (unchanged, 50 ms), the pump's deadline (900 s, so the case can end) and its import paths. **Building the account took 227 s**, inside the ten minutes the brief allowed, so the run went ahead.

| At 35,000 rows | Tip |
|---|---|
| Building the account (35,000 uploads, two snapshots published and admitted) | 227 s |
| Publish or admit while building: total; commit held; first read | 16.8 to 17.0 s; 315 to 420 ms; 68 to 88 ms |
| Prune with a card every 50 ms and one more after verifying: result | **committed on the first attempt, after 65.4 s,** 402 cards landed; the size harness's own 10 s assertion failed, the only failure |
| … its write transactions | three looks that found rows (1.9, 0.7, 0.7 ms), then the commit, **held 866.6 ms** |
| … **one proving round**: look, then proof and next expected bytes | **1.9 + 595.3 ms, 0.7 + 385.8 ms, 0.7 + 391.6 ms** |
| … the first read | 72.2 ms |

What this shows, in the builder's reading:

- **A proving round grows with the history:** about 23 to 44 ms at 2,207 rows, about 0.39 to 0.60 s at 35,000. This run bears out the estimate in AUTO-HIST-APPEND-ROUNDS (0.4 to 0.75 s). Most of a round is synchronous: building the expected bytes serializes the whole history (a publish or admit's commit, which captures and serializes it once, held 315 to 420 ms), so the service's event loop is blocked for most of each round, and uploads can land only in the proof's short awaits. That is why the prune converged in four rounds with a card every 50 ms. It is a measurement of one run, not of how often the bound blocks.
- **The committing prune held the write transaction 0.87 s,** and a publish or admit 0.32 to 0.42 s; the event loop is blocked for that time.
- **The prune took 65 s.** At 2,207 it took 2.7 s. The time is the verification before the rounds (a full census of 35,000 rows while 402 uploads ran beside it on the same event loop), not the rounds. Through the real route the service's 10 s request timer, and the client's, would end it long before. Prune's time at size was already open before this phase (the investigation estimated 10 s near 9,000 covered uploads, unchecked); this run does not check that estimate either, it only shows 35,000 rows far past it. Not this phase's to fix; recorded under "Found and left".
- **Not measured at 35,000:** the prune with nothing landing, any base run, and typing at the operator's rate (a card every 0.4 s), where a round of 0.4 to 0.6 s would see about one card each.

## Runs

All on this Mac on 2026-11-28, between 18:52 and 19:40, at load averages of 2.4 to 6.6. Before every run `ps` was checked for Playwright, Chromium, vitest and `node --test` (`runs.sh` records it at each start and end); **no other agent's test run was seen at any point.** This agent's runs ran one at a time. Light work of its own overlapped two of them: the type probe (`tsc` on one file, about a second) during `other-tip`, and compressing finished logs (under a second) while the 35,000-row account was being built. While a service file was swapped for a variant or the base, nothing else of this agent's read it.

| Step | Start | End | Seconds | Exit | Load at start | Other test runs seen (start / end) |
|---|---|---|---|---|---|---|
| variants (15 and NONE) | 19:02:07 | 19:07:09 | 302 | 0 | 5.79 4.13 3.83 | none |
| history-tip | 19:07:33 | 19:10:46 | 193 | 0 | 2.89 3.77 3.78 | none |
| size-tip | 19:10:47 | 19:11:18 | 32 | 0 | 5.35 5.27 4.50 | none |
| history-base | 19:11:18 | 19:14:31 | 193 | 0 (inner 1: the 19 designed failures) | 5.68 5.33 4.54 | none |
| other-tip | 19:14:32 | 19:16:52 | 140 | 1 (the six liveness cases) | 4.71 5.70 4.93 | none |
| other-base | 19:16:52 | 19:19:11 | 139 | 0 (inner 1: the same six) | 5.43 6.63 5.50 | none |
| size-35k | 19:19:11 | 19:24:05 | 294 | 1 (the harness's 10 s assertion) | 4.58 6.56 5.70 | none |
| build | 19:24:45 | 19:24:51 | 6 | 0 | 2.82 4.55 5.08 | none |
| packaged-tip | 19:24:51 | 19:30:47 | 356 | 0 | 2.67 4.50 5.06 | none |
| packaged-base | 19:30:47 | 19:36:45 | 358 | 0 (inner 0) | 3.23 3.31 4.25 | none |
| bookkeeping: census, inventory and manifest checks, then recorded (see Bookkeeping); formatting, lint, types | 19:37:28 | 19:38:43 | about 75 | as in Bookkeeping | 3.17 2.95 3.70 | none (checked at 19:37 and 19:38) |
| release execution adapters | 19:38:50 | 19:39:51 | 61 | 0 | 2.43 2.74 3.55 | not checked again |
| CI security-contract checks | 19:39:51 | 19:40:07 | 16 | 0 | 4.26 3.24 3.68 | not checked again |

A step named `-base` ran under `at-base.py.txt`, whose own exit is 0 when it restored the files; the command's exit is noted.

**Wait loops.** Two waits of this agent's on the variant log had no deadline, against the brief: one in the background, which ended when the driver did (19:07), and one in the foreground, which the auto-mode classifier refused. It was not retried in that form; every later wait had a deadline.

Not run: the full unit suite (the operator's rule since 2026-11-27); the other node test files that reach the changed modules only through their imports (phase 570's `importers.txt` lists 195 that reach `delivery.ts` or `historyCheckpoint.ts`); a base run at 35,000 rows; a browser at size; anything on the operator's devices, a phone, a real browser profile or production.

## Bookkeeping

Following `docs/development.md`, "Release bookkeeping".

- **Runtime census** (`node scripts/account-crypto-prep/run.mjs`, reviewed, then `--record`, then `pnpm account:crypto-prep`: 6 passed): the hashes of `account-service/historyCheckpoint.ts`, `account-service/delivery.ts` and `account-service/publisherTips.ts` moved, and nothing else; 528 sources, 201 labels or templates, 36 groups, 15 manual entrypoints, as before. Reviewed before recording: none of the three changes signs, hashes, derives or labels anything; the new class holds a census's state and the new check calls the owner's existing quarantine check.
- **Construction registry:** unchanged; `test/account-first-authority/registry.test.mjs` 12 passed.
- **Planning inventory** (`node scripts/release-validation/check.mjs --record`): test files 780 to 781 and required 774 to 775 (`test/account-history/proved-append-review.test.mjs`, 9 declarations, two of them in loops that make 21 cases), and the declarations (26 to 27) and hash of `test/account-history/proved-append.test.mjs`. `pnpm validation:inventory`: 10 passed.
- **Manifest** (`node scripts/release-validation/plan.mjs --record`): obligations 1,144 to 1,145 and unresolved 567 to 568, the new file's obligation, blocked until its review as every new file is.
- **Denominator** (the release execution adapters, as CI runs them: `onboarding-gates`, `vitest`, `playwright`, `general-tests`, `generated-tests`, `account-fixtures`, `campaign-wrappers`, `manifest` under `test/release-validation/`, and the registry test): 178 passed, 62 s. The CI security-contract checks (`pnpm vectors:check` through `pnpm wasm:verify`, as in the workflow): pass, 16 s.
- **Formatting, lint, types** on the five code files: `pnpm exec oxfmt --check` and `pnpm exec oxlint --react-plugin` on the three service files and the two test files, and `pnpm typecheck`: all exit 0.
- `docs/decisions.md`: a 2026-11-28 entry for phase 572, with "Security review of these fixes: pending" stated first.
- Contract documents: `docs/account-service-delivery.md` (a paragraph after the quarantine paragraph; a paragraph in the continued-census subsection) and `docs/account-history-management.md` (a 2026-11-28 follow-up for phase 572, and "eight proving rounds" in the phase 570 follow-up now "eight proofs").
- `docs/product-backlog.md`: AUTO-HIST-S1-REVIEW-FIXES says the fixes are built, not deployed, their review pending; AUTO-HIST-APPEND-ROUNDS has the new budget and the measured rounds; AUTO-HIST-STAGES says the fixes are built.
- Left to the coordinating session: `docs/progress.md`, this README's "At review", `coordinatorReview` in `evidence.json`.

## Decided without asking

- **A named check, `checkQuarantine`, in `publisherTips.ts`,** rather than calling `prefix` for its side effect; `ledgerKey` is shared by `prefix`, `failure` and the new check, so all three derive the key one way.
- **One re-check, in the committing transaction,** after the comparison holds and before the seal, rather than in every round. A grown ledger is also checked by its proof's census.
- **The ledgers covered:** `before.original` and every verified publisher (`publisherSnapshots`), which includes every captured joined stream and every certified device that never published.
- **What the re-check refuses besides quarantine,** because it is the owner's existing `check`: a full quarantine set refuses every mutation `ledger-integrity` (the census already did), and a closed owner refuses `unavailable` where a mutation in flight at shutdown could commit before.
- **Eight proofs, not seven,** so the eighth proof keeps its comparison and an attempt opens its write transaction at most nine times, not eight. The backstop's numbers changed from 32 to 36 write transactions.
- **Binding by the authority object, not by its value.** The history caller passes the same object to the census and its continuation. A value comparison would have to name every field a census depends on (the key, the boundaries, the generation history); identity needs none, and refuses an equal object from a second verification.
- **A capture with a verified-tip prefix cannot be continued,** and a `CensusContinuationError` never quarantines.
- **The complete census shares its maps with the result** (typed read-only), rather than copying them on every complete census.
- **The null condition of `appendView` is left as it was** (dead, now documented), with the fallback added, rather than broadened.
- **Test method.** A quarantine is made the way the service makes one: a row is damaged, the other device's read of that ledger through the in-process service is refused `ledger-integrity`, and the row is restored. For a device that never published, a stray witness row is added and removed. A quarantine inside a proof runs in the first signature check after an upload landed, as phase 570's in-round cases do. The census cases pass `result.complete ?? result`, so they run at the base as the base offered its input.
- **A new test file** for the quarantine, continuation and reachability cases, so phase 570's file changes only by the last-proof case and the backstop's numbers.
- **The 35,000-row measurement used a scratch copy of the size harness** (only the number of uploads, the pump interval, its deadline and the import paths differ), so no switch was added to the harness in the repository.

## Found and left

- **The append view's null condition is dead code.** `streams.size !== before.streams.length + 1` (HC 284) cannot be true for any capture (section 4). It is left as it was, now documented, with the fallback behind it, because the brief keeps everything else as phase 570 left it.
- **Quarantine is per process.** It lives in one verification owner's memory. A second service process on the same database, if there ever is one, would neither see nor honour another's quarantine, and a restart lifts it by design ("until owner restart"). Not changed here; every run here is one process.
- **A read can meet a quarantine one attempt late.** At a read's commit the guards run in publisher order and stop at the first that fails; if an earlier capture fails its revision check first (a refusal elsewhere wipes the tip cache), the read starts over and meets the quarantine in its next capture. Same outcome, `ledger-integrity`; not a defect.
- **At 35,000 rows a prune takes about a minute and its commit blocks the service for 0.87 s.** Measured here with a card every 50 ms: 65 s from request to commit, almost all of it the verification before the rounds, and the committing write transaction held 866.6 ms (section Measurements). Through the real route the 10 s request timers would end it. Prune's time at the operator's size was open before this phase (the decision entry for phase 569: "Prune's 10 s deadline at the operator's account size was not asked and is still open"), and the commit's cost is SVC-PRUNE-COMMIT in the backlog. Not repaired; the numbers are new evidence for both.
- **Known failures at the base, not this phase's:** six `test/account-liveness` cases (TEST-LIVENESS-ANCHOR); the `test/account-recovery` schema-number cases (TEST-RECOVERY-SCHEMA, not run); `test/incremental-ledger/controls.test.mjs` (TEST-LEDGER-CONTROLS, not run; it does not reach these modules).

## Not established

- **That nothing else can quarantine between the re-check and `COMMIT`.** By reading: that span is synchronous, and every path that quarantines (a census or served-row failure, an audit's completion on a worker's exit event) runs on the same thread from an await or an event, so none can run inside it. Not tested; no test can interleave inside synchronous code.
- **Behaviour across processes** (above), on a phone, in a browser at size, or on the operator's account.
- **That the re-check never refuses what a fresh attempt would accept.** By reading: it refuses only a quarantined ledger, which the next attempt's census refuses too (`prefix` checks quarantine first) until the owner restarts. Not tested beyond the cases above.

## For the security review

Pending. In the builder's view, these three first:

1. **The re-check's coverage and placement** (HC 786–793, PT 69–71 and 448–452). That `before.original` and `publisherSnapshots` are every ledger a mutation decides on or writes; that `ledgerKey` matches the key `fail` quarantines under for each of them, including the original device's ledger and an empty one; and that nothing awaits between the check and `COMMIT`.
2. **The complete census** (DL 811–1077). That one is made only when no verified tip stood in for earlier rows (`!prefix`, including a capture by the tip cache that found no tip); that the private-field check and the module-private constructor key leave no way to build or forge one; that binding to the authority object is enough; and that a `CensusContinuationError`, which never quarantines, can only be raised before any row is read.
3. **The budget at size** (HC 775–785). That the comparison after the eighth proof is the same look and comparison as every other round; and that the bound can still block at the affected account's size, which the measurements above bear on (AUTO-HIST-APPEND-ROUNDS).

## At review

By the coordinating session, 2026-11-28, on the tree as handed back (the three service files at the sha256 values in `evidence.json`; they are unchanged at the commit). **This is not the security review, which is pending.** The operator, asked whether Codex should look at these fixes too: "i'll have codex look at this and the recovered device work together". So the recovered-device receiving fix is built next, and the operator is reminded once, when both are committed.

**The diff, read against `8e17c2dbe`.** What was checked by reading, each against the code and not the hand-back:

- **The re-check** (HC 786–793) runs after the round holds and before the seal, the grant and every write; from `BEGIN IMMEDIATE` to `COMMIT` there is no `await`. It covers `before.original` and every value of `publisherSnapshots`; every captured stream is one of those, or the attempt has already thrown (HC 516–520, 529). A mutation's captures are plain captures, never the verified-tip cache's (`fast` is undefined for the four mutations, HC 158), so a failed census quarantines under `ledgerKey(s)` (PT 550), the key the re-check reads; the cache's own captures build the same key (PT 348, 390).
- **The budget** (HC 775–785): the loop proves when `proofs` is 0 to 7 and breaks when it is 8, so eight proofs and at most nine write transactions; the round after the eighth proof runs the same `look`, `current` and comparison as every other.
- **`CompleteLedgerCensus`** is made in one place (DL 1036–1043), only when no verified tip stood in; `start` (DL 856–865) checks the private field, the account, the stream and the authority by identity before any row is read; the class is exported as a type only.
- **The fallback** (HC 769–773) is the comparison that was the rule before phase 570, and the re-check follows it too.

**Own variants.** Seven, none of them among the builder's (`review-controls.py.txt`, `review-controls.json`, `review-controls.log`). Each edits the service files, runs the two proved-append files, restores the files and checks their sha256.

| Variant | What | Delivered tests | After the added cases |
|---|---|---|---|
| R1 | quarantine is checked again only in an attempt that proved an append | caught: the four orderings with nothing uploaded | caught |
| R2 | one proof fewer (seven) | caught: the last proof, the backstop | caught |
| R3 | one proof more (nine) | caught: the backstop | caught |
| R4 | after the last proof the round commits on the look alone, without the complete comparison | **not caught** | caught |
| R5 | a continuation onto a capture that starts from a verified tip is not refused | **not caught** | caught |
| R6 | a refused continuation quarantines the ledger, as damage would | caught: the four continuation cases | caught |
| R8 | the commit check looks only for this ledger's own quarantine, not a closed owner or a full quarantine set | **not caught** | caught |

**Four cases added** for the three that got through. All four fail at the base.

- `proved-append.test.mjs`, "the comparison after the last proof is the complete one": uploads land inside the first seven proofs; inside the eighth, no upload lands but another publish does, of a different snapshot for the same cut. The ninth round must roll back, and the request ends `checkpoint-busy` with the other snapshot still pending. This is the question the builder put first for the security reviewer under "the budget at size". It is the same code today; a test now fails if it stops being.
- `proved-append-review.test.mjs`, "a complete census is not continued onto a capture that starts from a verified tip": refused, nothing quarantined; the same position in a plain capture continues and stays complete.
- `proved-append-review.test.mjs`, "a publish whose verification owner closes after it verified is refused unavailable at commit": the record claimed this and nothing ran it. With the owner open the same request commits.
- `proved-append-review.test.mjs`, "a quarantine set that fills after a publish verified refuses it ledger-integrity at commit": 128 ledgers of other accounts fail during the attempt; the owner fails closed, as the record claimed.

The counts in the sections above are as delivered. At the commit `proved-append.test.mjs` holds 47 cases and `proved-append-review.test.mjs` 24.

**Run again at review, on the final tree** (`review-node-account-history.log.gz`, `review-append-size.log.gz`, `review-packaged.log.gz`):

- `node --test test/account-history/*.test.mjs`: 206 cases, all passed, 192 s: the 202 delivered and the four added.
- the size case at 2,207 covered uploads: both cases passed. The prune with a card every 50 ms committed on its first attempt in 2.68 s with 26 cards landed, two proofs of 37.5 and 22 ms, and its commit held 49.7 ms; the prune alone took 2.36 s, its commit held 48.4 ms.
- `pnpm build`, then the five packaged browser files: 12 of 12 passed, 5.9 min; the never-paired recovery case took 17.0 s.

Not run again: the base runs (except the two proved-append files, which the variant driver ran at the base: 23 fail, the builder's 19 and the four added), the 50 other node files, the type probe, the 35,000-row run.

**On the record.**

- **The 35,000-row numbers say more than the record's summary does, and less about the affected account than they seem to.** In that run each publish and admit took about 17 s with nothing else running, and the prune 65 s with a card every 50 ms. The HTTP route ends a reply at 10 s (`account-service/scoped-http.ts` 245–248; by reading, the timer drops the connection and nothing cancels the work, which can still commit inside the request's 60 s lifetime). So at 35,000 service rows a manual Create, Verify or Prune would lose its reply. That is not this phase's doing or phase 570's: by reading, these four actions have always verified each ledger from its first row. **But 35,000 is not known to be the affected account's size on the service.** It is about what that account's desktop holds in saved records on the device (35,379). The coordinating session named it "the affected account's size" in AUTO-HIST-APPEND-ROUNDS at phase 570's review and asked for the measurement at it; that was its mistake. The operator pruned that account's service history on 2026-11-27, so its commands did finish then. How many rows the service holds for it has not been read, and the coordinating session will not read it. Filed as SVC-MUTATION-TIME, with the correction in AUTO-HIST-APPEND-ROUNDS.
- **Correction, 2026-11-29 (phase 576).** The item above says work cut off at 10 s "can still commit inside the request's 60 s lifetime". That is wrong, and the error is the coordinating session's. The packaged client signs an expiry 30 s ahead; 60 s is only how far ahead a verifier accepts one; the service checks the signed expiry again just before it commits. So a publish or admit of about 17 s can still commit after losing its reply, and the 65.4 s prune could not have committed with a packaged client: it did only because the size harness held the service clock still. That run shows the proofs converged under traffic, not that a prune of that size finishes. Found by Codex's review, which is filed beside this record as [`correctness-review-572-573.md`](./correctness-review-572-573.md); what was done about each of its findings is in [phase 576's record](../576-codex-review-of-572-573/README.md).
- **The owner's quarantine is per process and lifts at a restart**, by design. The re-check inherits both.
- **The fallback is unreachable** and is pinned only by the builder's drills. Nothing can be added for it short of a capture the service cannot produce.
- **The builder's two wait loops without a deadline** broke the brief; one was refused by the classifier and not retried. Nothing was routed through the coordinating session.

**Limits.** One process on one Mac. Nothing ran through the HTTP route at size, on a phone, on the operator's devices or against production. The base runs of the wider files, the type probe and every timing are the builder's. Nothing is deployed, and phase 570's change stays undeployed until Codex has looked at these fixes.

**Checks.** Formatting and lint on the five code files, `pnpm typecheck`, the ten contract checks, `pnpm build`, the release inventory and plan, the release adapters, the crypto-prep check and the trace check, on the final tree before the commit. The full unit suite was not run for this phase; by the operator's decision it runs once before merge.

## Files

| File | What |
|---|---|
| `README.md`, `evidence.json` | this record |
| `variants.py.txt`, `variants.json`, `variants.log` | the variant driver, its results (every case each variant fails, per file) and its console output |
| `at-base.py.txt`, `runs.sh.txt`, `runs-summary.txt` | runs one command with the three service files as at the base, then restores them and checks their sha256; the sequence of runs, with a `ps` check and the load at each start and end |
| `node-account-history-tip.log.gz`, `node-account-history-base.log.gz` | the account-history node files at the tip and with the base service |
| `node-other-tip.log.gz`, `node-other-base.log.gz`, `other-node-files.txt` | the other node files that reach the changed modules, and their list |
| `size-tip.log.gz`, `size-35k.log.gz`, `append-size-scaled.node.mjs.txt` | the size harness at 2,207 covered uploads, the scratch copy at about 35,000 rows, and that copy |
| `packaged-tip.log.gz`, `packaged-base.log.gz` | the five packaged browser files at the tip and with the base service |
| `type-probe.ts.txt`, `type-probe.log` | the scratch type probe for the continuation's input, and what `tsc` reported with and without its `@ts-expect-error` lines |
| `bookkeeping.sh.txt` | the bookkeeping and code checks as run (read-only; the three `--record` steps were run by hand after review) |
| `review-controls.py.txt`, `review-controls.json`, `review-controls.log` | the coordinating session's seven variants: the driver, every case each fails before and after the four added cases (and the base), and its console output |
| `review-node-account-history.log.gz`, `review-append-size.log.gz`, `review-packaged.log.gz` | the runs made again at review, on the final tree |
