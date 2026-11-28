# Phase 570 — Publish, admit, discard and prune commit across an upload only once they have proved it

Before this phase, one upload from any device while the service was checking a publish, admit, discard or prune made it start over, and after four tries it gave up with `state-changed`. In the lab, with a card typed every 0.4 s, that refused publish and admit; with one every 1.5 s, prune timed out six times of six. **Now the service lets the work finish across such an upload, but only after it has checked that the upload is a genuine, signed extension of the history it already verified.** Anything else still starts the work over, exactly as before.

- **What is allowed.** An upload adds rows to one device's decision log and moves that log's witness (the service's signed count and hash of the log). The service now checks the new rows by continuing its earlier verification of that log, under the same account authority, all the way to the current witness. Then, inside its write transaction, everything it read must be exactly what it checked, plus those rows and that witness.
- **What still starts over:** a device's first upload (a new log), any change to the account's authority, the snapshot catalog, the stored snapshots, the cancellation record or the handoff sources, any earlier row, any witness of a log that did not grow, and a log that keeps moving for eight checking rounds. Four tries stay the limit.
- **What is refused:** a missing, stale, foreign or mismatched witness, or a row that does not check. That is what the next try's full check would have refused.
- **Reads do not change.** A read of the catalog, a snapshot or a source still starts over on any upload.
- **Security review: pending.** The operator said they would probably have Codex look at this stage. Nothing is deployed.

## Why this step, and who decided

The operator, 2026-11-27, in their words:

> "we need automatic history reduction for synced devices to be a priority"

> "it's important to me that we don't create an unskippable pause on user input if we're running maintenance tasks automatically"

On 2026-11-28 the coordinating session asked "Change the service so new uploads stop restarting this work? It needs a security review and a service rollout." and recommended yes. The operator answered:

> "i'm happy to adopt these recommendations"

About the order, with this change first:

> "looks good to me"

About reviewing the built change:

> "i'll probably have codex take a look at this stage, remind me when we get there"

So this record says the security review is **pending**. It has not been done.

**What the investigation proposed.** Investigation 569i (filed in the phase 569 record as `investigation.md`, section 5) found the restarts, measured them (a card every 0.4 s refused publish and admit; a card every 1.5 s timed prune out six times of six), and tried a narrowed comparison in a lab prototype (`plan-review-evidence/prototype-service-narrowed-check.diff.txt` there).

**What Codex's review found.** The operator asked for a review of the plan before coding; Codex answered on 2026-11-28 (`plan-review-codex.md` in the phase 569 record). It found that a real upload arriving mid-way is compatible with the work, and that the released client is unaffected by a reply carrying the earlier heads. It also found the prototype unsafe: it removed the witnesses from both sides of the comparison and dropped every row past the old length, so with a witness missing from the database it published and pruned where the code before refuses. Old-row equality proves neither that the new rows are authentic nor that they match the witness. The review set out the repair: the exact witness for every unchanged stream, a proof of a valid extension for every stream that grew, the relaxed rule for the four mutations only, streams compared by publisher, and controls for both missing-witness cases, a joined publisher, an appended refusal, a competing prune and the grant at commit.

**What the coordinating session chose.** To build to the review, not to the prototype, and set this phase's scope (the brief): the rule, its tests, the measurement of the write transaction at size, and the record. Every other choice here is this agent's, listed under "Decided without asking".

**Base:** `36b7c39d24099b6b5391cfb32d4516ff4ed6393b` (phase 569; tree `63b4e7c334f5165ceea1539c37fd827b2bfffc46`), branch `claude/history-size-and-sending`, worktree `l2-onboarding-863db1`. Nothing was staged, committed or pushed.

## What changed

Two service files: `account-service/historyCheckpoint.ts` (the rule) and `account-service/delivery.ts` (a census can continue from another). Test files: `test/account-history/proved-append.test.mjs` (new), `test/account-history/append-size.node.mjs` (new, by hand), and `test/account-history/devices-fixture.mjs` (it now also returns each device's credential and key, so a test can upload as the second device). No product string, stored or wire format, message, route or schema changes. Nothing on the device changes.

Line numbers below are at the tip as handed back. HC is `account-service/historyCheckpoint.ts`, DL is `account-service/delivery.ts`.

### 1. The rule (HC 95–110, 157–162, 246–354, 753–771)

`exchangeHistoryCheckpoint` still captures the account (HC 358–360) and verifies everything against that capture, `before` (HC 363–738), then signs the catalog and the reply page (HC 739–752). What happens next depends on the action:

- **`read` and `source`** (HC 772–783): exactly the code before this phase. One write transaction, the complete capture compared byte for byte, any difference starts over.
- **`publish`, `admit`, `discard`, `prune`** (`mutation`, HC 157–162; the loop HC 754–771): up to eight rounds (`APPEND_ROUNDS`, HC 98). Each round:
  1. computes the expected capture outside any transaction: `before` with every proved suffix and witness, streams in publisher order (`expected()`, HC 321–339);
  2. opens the write transaction and looks past what is proved (`look()`, HC 296–319): the joined publishers must be exactly `before`'s (sorted list, HC 297–304); for each stream, its authority header (everything but rows and the two live witnesses, `headerBytes`, HC 102–108) must equal `before`'s; a stream with no new rows must have exactly the witness it had (or was proved to); a stream with new rows must be one whose ledger this attempt verified to its end;
  3. if nothing was added, takes the complete capture there (`current()`, HC 341–344) and compares it with the expected bytes. Equal: the round holds the transaction and the code goes on to commit with no await in between (HC 765–766, then HC 785–838). Not equal: roll back and start over;
  4. if rows were added: roll back, then prove them outside the transaction (`prove()`, HC 346–353) and go to the next round;
  5. anything else (`look()` returned null, or the rounds ran out): roll back and start over.

From `BEGIN IMMEDIATE` to `COMMIT` or `ROLLBACK` there is no await. The first draft of this phase had one (the round loop was an async function that returned while holding the transaction); a microtask queued as the transaction opened then ran inside it. Every result recorded here is from the final code; the first draft's runs (one size run and one variant run, stopped part way) were discarded. The test "nothing else runs while the write transaction is held" (variant A1) now catches it.

### 2. A census that continues another (DL 811–991)

`census(s, auth, reuse, from)` gains `from`: a complete census of a ledger's rows before `s.rows`, with its four maps (accepted positions, refusals, issued refusal ids, closed positions). With it, `s.rows` holds only the rows after those, and the census starts from `from`'s count, chain hash, accepted tip and link, and copies of its maps (DL 832–842). Every later step is the same code as for a whole ledger: contiguous ordinals, the device's signatures, the service's response, the issued-parent and closed-position rules, contiguous acceptance, the chain extension (DL 892–963), the successor boundaries (DL 873–891, 962–964), and last the witness that `s` carries, against the count and chain hash (DL 965, `verifyLedgerWitness` DL 784–810). A continued census is never remembered as a verified tip (DL 977), and the quarantine check in `reuse.tips.prefix` still runs (DL 833). `verifiedCensus` passes `from` through and keeps its quarantine-on-failure (DL 980–991). Without `from` the census is the one before this phase.

Why a continued census checks exactly what one census of the whole ledger would: the state it starts from is the state the whole-ledger census reaches after the earlier rows (the same count, hash, tip, link and maps), and each later step is a function of that state and the row. Boundaries: the earlier census only passed if every boundary had been checked at a count at or below its end (DL 964), so the continued census marks those below its start as checked (DL 873–875), checks again any at exactly its start (DL 891), and no boundary lies beyond. It is stronger in one way: the earlier census also checked the earlier witness at the earlier end.

### 3. What consumes an attempt now

The four-attempt bound (HC 356, 853) stays as the backstop.

- **Consumes an attempt, as before:** a change to the authority header, the joined publishers (including a publisher's first decision), the catalog, the retained records, the discard row, the sources or any earlier row; a witness that moved on a stream that did not grow; growth of a stream this attempt did not verify to its end; a capture that is gone (the account no longer active); the eighth round still finding new rows.
- **Does not consume an attempt:** a proved append, of any number of rows on any number of verified streams, including rows that land while an earlier suffix is being proved (up to eight rounds an attempt).
- **Refuses at once:** a suffix the continued census rejects (a missing, stale, foreign, miscounted or wrongly committed witness, or a bad row). Where the service keeps verified tips, as in production, the refusal is `ledger-integrity` and the publisher is quarantined, as the next attempt's full census would have done; without them it is `unavailable`.

Why eight rounds: each round after the first proves only what landed while the last one was being proved, so a round is cut short only if another upload lands during that proof. In the 2,207-row prune below, from a round rolling back to the next one opening took 46.6 ms (proving what landed during the 2.3 s verification, most of the 26 uploads) and then 24.4 ms (proving what landed during the first proof). That gap includes building the next round's expected bytes, which is synchronous, so an upload can land only during the proof part of it. Uploads are limited: the service admits at most 64 requests a second for the whole process, after a burst of 480 (`REQUEST_LIMITS`, `account-service/requestBudget.ts` 4–12), on average one every 16 ms or so at most. So at the operator's typing rates (a card every 0.4 s or slower per device) a round is rarely cut short, while uploads at the process limit could land in many windows of this size. With a card every 50 ms during that prune (26 in all), the commit came in the third round of the first attempt. Eight is a judgement with margin, not a measured limit. Uploads landing during every proof end the attempt after eight rounds, and the request after four attempts (32 rounds), with `state-changed`; a test pins that.

### 4. Where the reply's heads come from

The page is signed before the commit (HC 741–752) with `heads: currentHeads` (HC 517–560): each publisher's verified tip from `before`'s census (`through`, `previous`), or the roster's cut for a pending publisher. That is unchanged. What is new is that a mutation can now commit after proved uploads, so its reply can name tips older than the account's tips at commit, by exactly those uploads.

Why that is safe for the released client (`git show dc6003f2d:src/account/historyMaintenance.ts`):

- Every reply is authenticated (`verifyHistoryCheckpointPage`) and its heads are checked by `verifyHistoryHeads(page.heads, authority)` (release line 313; `account-protocol/historyCheckpoint.ts` 179–201, unchanged since the release). That check requires exactly the roster's publishers, each at or above the roster's cut, exact for finalized and pending ones. Tips verified under the same membership pass it; the test "an ordinary upload landing during publish…" runs it on such a reply.
- After that, a publish reply goes to `finish(page)` (release 419–460: `page.admission`, `page.checkpoint`, `page.sources`, `page.catalog`; `describe(page)` with no latest snapshot, so no `positions`); an admit reply gives only `admitted.catalog` (452–459); a discard reply `page.catalog.sequence` (469–471); a prune reply `page.catalog.sequence` (548–552). Replay counts come from the checkpoint's signed heads (`cp.heads`, 438) and the device's own start.
- `page.heads` is otherwise read only from read replies: `describe(pending, latest.checkpoint)` (522, 571, 574 → 387) and `pending.heads` for a new snapshot's cut (607, 613), where `pending` is a `read pending` reply, which keeps the exact rule.
- The current client has the same uses (lines 330, 407, 459, 631, 637, 648); since the release it changed only the latest-size report, the account-moved refusal and prune's catalog check. The other page readers (`src/crdt/membershipSource.ts` 411, `src/crdt/handoffHistory.ts` 83, `src/account/historyHttp.ts` 191) read `read latest` replies or only authenticate.

So a mutation reply's heads are used only to check them against the roster, which earlier genuine tips pass. They never set a replay start, a receive cut or a pruning floor.

## The argument, action by action

Each mutation was decided on `before`. It commits only when the round's comparison holds (HC 765). Below, "V" is `before` and "C" the capture in the committing write transaction.

### What the comparison gives (all four)

1. **C equals V plus proved suffixes, byte for byte** (HC 765 with `expected()` HC 321–339 and `current()` HC 341–344, both through `captureBytes` HC 238–245 and `snapshotBytes` DL 348–358). So in C: the authority header of every stream is V's; the joined publishers are V's, compared by identity; every row of V is present at the same place with the same columns and bytes; the handoffs (sources and source), the catalog, the discard row and every retained record are V's; every stream that did not grow has V's witness; every stream that grew has exactly V's rows followed by the proved rows, and the proved witness. The `look()` in the same transaction (HC 763) showed nothing past the proved counts, so C has no rows beyond them.
2. **Every stream in C is verified to its end under the authority of C.** V's streams were verified in full, from their first row, under `selectPublisher(auth, id)` (HC 551–552): mutations capture with `snapshot()`, not the verified-tip cache (`fast` is undefined, HC 156, 171–187), so the cache has no prefix for them. Each proved suffix was checked by continuing that census under the same authority (HC 346–353, DL above), ending at the witness read with it (DL 965). C's header is V's (point 1), and `auth` and the membership are a deterministic verification of that header (HC 363–369), so the authority of C is the authority the proofs used. A stream not verified to its end in V cannot grow without starting over (HC 315).
3. **The request is still allowed.** It was verified under that membership (HC 369). The issuer seal (HC 785), the workspace grant (HC 786–791, completed at HC 837) and the request's lifetime (HC 836) are checked in the final transaction, as before.
4. **What an upload can change.** A delivery decision inserts one row into its publisher's ledger and replaces that ledger's witness, in one transaction (DL 1294–1306, under the comparison at DL 1256), and nothing else that `capture()` reads. Every other writer of a witness changes the authority header in the same transaction, read here again rather than taken from the review: `contentTransfer.ts` 166–175 (a content transfer row, `successor_head`), `successor.ts` 211–218 (a successor row, `successor_head`), `membership.ts` 293–315, `membershipCancellation.ts` 192–217 and `membershipTransfer.ts` 259–296 (their membership rows, `successor_head`), `rotation.ts` 189–214 (a rotation row, `successor_head` and `removal_parent`), `lostDeviceRecovery.ts` 413–441 (a recovery successor row, `successor_head`). Each of those rows and columns is in the header (`snapshotWorkspaceAuthority`, DL 218–307), so `look()` returns null and the attempt starts over.

### Checks shared by the four

- **Catalog and retained snapshots** (HC 404–499: `verifyHistoryCatalog`, `get` 424–483, the admission and parent checks 484–499): read only the catalog and records, which are V's in C.
- **Publishers** (HC 500–512): from the membership (point 3) and V's joined publishers, which are C's.
- **Accepted cuts** (`verifyCuts`, HC 561–590, run for every retained snapshot at HC 593): a cut must be an accepted response at its position with its link. In C every accepted position at or below V's tip is V's row, unchanged; proved rows add accepted positions only above the tip (an accepted row must be at `through + 1` and moves `through`, DL 926, 946–948; a refusal adds none). So every cut that was an accepted prefix in V is one in C.
- **The cancellation record** (HC 387–403): V's discard row, which is C's, verified against historical authority.

### Publish (HC 608–624; writes HC 806–819, 831–834)

- Checks: an already retained proposal (`get`, records); `before.discard` (`checkpoint-cancelled`); a pending proposal (`checkpoint-busy`, catalog); `verifyHistoryCheckpoint(r.payload, membership)` (point 3); the producer is the requester; the install bound (the payload); `verifyHistoryCheckpointParent` against the latest snapshot (records); `verifyCuts` on the new snapshot (above); `same(checkpoint.sources, before.handoffs.sources)` (sources are V's). All hold at commit.
- Writes: insert the proposal record (from the payload and its hash) and the signed catalog with `pending` set (from V's catalog). Computed at commit, they are the same.

### Admit (HC 625–654; writes HC 806–819, 831–834)

- Checks: the record (`get`), a retired completion receipt (`retired`, records), an existing admission, `next.pending === requestedHash` (catalog), the install bound, `verifyHistoryCheckpointAdmission(r.payload, old.checkpoint, membership)`, the admitting credential, `verifyCuts`, the sources, the parent against the latest snapshot. All read the catalog, records, membership, sources or cuts, which hold at commit.
- Writes: the admission on the existing record and the signed catalog advanced from V's. The same at commit.

### Discard (HC 655–667, 387–403; writes HC 820–834)

- Checks: the pending proposal and its hash against the request (catalog, records); the producer or a stale epoch head (membership); a retained cancellation (V's discard row, verified under historical authority).
- Writes: if the named proposal is pending, delete its record and clear `pending` in the signed catalog; record the cancellation if it is not recorded yet (V's discard row). Computed from V's catalog, records and discard row, the same at commit.

### Prune (HC 670–738; writes HC 792–805, 831–834)

- Checks: two admitted snapshots that are exactly the request's pair (catalog, records); the install bound on the latest; each older admitted record turned into a signed completion receipt and verified (records, HC 679–703).
- The rows it converts (HC 704–737): for every stream of V, the accepted rows at or below the older snapshot's cut (`floor`) that are not already converted. In C, V's rows are unchanged, so the same rows qualify. A proved row qualifies only if it is accepted at or below `floor`. But `floor` is a cut of an admitted snapshot, which `verifyCuts` proved accepted in V, so it is at or below V's tip, and every accepted row an upload adds is above V's tip. A proved refusal is skipped by its kind. So the set of rows a prune computed at commit would convert is exactly `pruned`.
- Writes: each conversion names the account, the publisher for a joined stream, the ordinal and `kind='accepted'` (HC 796–805), and each names one of V's rows, unchanged in C. The conversion keeps the original submission hash in the chain hash, so the witness and every later proof are unaffected. The record receipts and the catalog are from V's records and catalog.
- The verified-tip invalidation for the pruned account still runs after every attempt, including one that committed and lost its reply (HC 847–851).

### What is not the same at commit

Only the reply's heads, which name the tips as verified (section 4).

## Where the brief, the review and the code differ

Read at `36b7c39d2`.

- **The service's 10 s request timer** is at `account-service/scoped-http.ts` 248, not 245; the client's is at `src/account/historyHttp.ts` 106 as stated.
- **The `after-verify` hook is synchronous** (`DeliveryHook` returns `void`), so a test cannot await an upload in it. The tests interleave in the reply signer, which is awaited immediately before that hook in every attempt, as Codex's probes did; the hook is used only to count attempts.
- **"Existing evidence may supply the proof."** For the four mutations the service uses no verified-tip evidence: it captures with `snapshot()` and runs a full census (`fast` is undefined), so `reuse.tips.prefix` finds nothing and `remember` keeps nothing. The proof here starts from that attempt's own complete census instead, which binds the start to the exact rows captured; no cached evidence is involved, so the tip cache's commit-time invalidation does not bear on it.
- **Refusal codes.** Codex's probes called the exchange without verified tips and saw `unavailable`; through the real core, which keeps them, the same damaged witness gives `ledger-integrity` and quarantines the publisher, at the base and at the tip.

## Tests

The operator's standard: a test is designed to trip the condition it guards, has a wrong variant it catches, and runs at real sizes where size matters. Each case below names what it trips and the variant that fails it (section Variants).

### `test/account-history/proved-append.test.mjs` (new, 43 cases, about 7 s)

The real in-process service and the signed protocol, on the `test/account-history` fixtures. "During" means: once the service has verified an attempt and signed its reply, and before its write transaction. A test wraps the issuer's reply signer for that (the last await of each attempt), as Codex's probes did; the existing `after-verify` hook is synchronous and cannot await an upload. Cases that need to act *inside* a later round, or to read the service's own transaction statements, call the exchange directly on a connection of their own, composed as `AccountCore` composes it (the service's issuer and a `createDeliveryVerification` with verified tips), and trigger the action on the next signature check after a round rolled back.

| # | Case | What it trips | Wrong variants it fails |
|---|---|---|---|
| 1–4 | an ordinary upload landing during publish / admit / discard / prune is proved, and it commits on its first attempt | one real upload after verification and before commit; asserts one attempt, the effect (the pending record, the admission and catalog, the cancellation, position 1 converted), that the upload landed, and that the reply names the tip as verified and passes the device's `verifyHistoryHeads` | BASE, P3, B1 |
| 5–8 | uploads landing during every attempt of each: it commits on its first | an upload in every attempt; before this phase, four restarts and `state-changed` | BASE, P3, B1 |
| 9–12 | a ledger witness that disappears during each, with no upload, is refused; nothing stored or converted | the witness removed from storage (a damaged database), no new row: `ledger-integrity`, the stored records, catalog, cancellations and every decision row unchanged | PROTO, PROTO-M, W1 |
| 13–16 | a valid upload during each whose witness then disappears is refused | Codex's case: a real upload, then its witness removed | PROTO, PROTO-M, P1, P2 |
| 17–24 | a valid upload during publish / prune under a stale, foreign, wrong-count or wrong-commitment witness is refused | the witness replaced by the one before the upload; another account's with the same count; the real one with its count raised; one the service's own key signs with the right count over another chain hash (the case re-signs the real value first and checks it reproduces the stored witness exactly) | PROTO, PROTO-M, P1, P2 |
| 25 | a refusal decision appended during publish is proved; the ordinal advances, the accepted position does not | a wrong-generation upload, which the service records as a refusal | BASE, P3, B1 |
| 26 | an upload during publish that answers a refusal from before the capture is proved with that refusal's issue | the verified ledger ends in a refusal; the upload is the retry naming it as parent, which needs the verified census's issued refusals | BASE, P3, M1, B1 |
| 27 | an earlier row changed during publish, beside a valid upload, is never committed against | the upload, then row 1's submission overwritten: starts over, then refused, nothing stored | R1 |
| 28 | a competing prune rewrites an earlier row in place during prune, beside a valid upload | a second prune of the same pair commits in the middle of the first; the first must start over (two attempts) and change nothing more | P3, R1 |
| 29 | a joined publisher's first upload during publish is a new stream, not an append | two real devices; B's first upload during A's publish: one restart, then commit, and the reply names B's first position; B then verifies | S1, READ |
| 30 | uploads by both devices during publish, on the original stream and a joined one, are proved together | A's and B's uploads in the same attempt: both streams grow, one attempt, and the reply names both tips as verified | BASE, P3, B1, READ |
| 31 | a membership change during publish, beside a valid upload, is refused as before | a real enrollment advances the membership during the publish | H1 |
| 32 | a grant lost at commit, beside a valid upload, refuses publish as before | the grant's completion throws at commit | P3 |
| 33 | reads are unchanged: an upload during a read of the latest, pending, previous snapshot or the catalog starts it over | each read takes two attempts and names the new tip | PROTO, READ |
| 34 | reads are unchanged on a freshly started service too | after a restart there are no verified tips, so the read captures every row; an upload during it must still start it over | PROTO, READ |
| 35 | reads are unchanged: an upload during a source read starts it over | a three-device account with a handoff source | PROTO, READ |
| 36 | nothing else runs while the write transaction is held | a microtask queued as each write transaction opens must find it closed | BASE, PROTO, PROTO-M, P3, B1, A1 |
| 37 | an upload landing while the first append is proved is proved in a second round of the same attempt | an upload in the window between two rounds: three write transactions (roll back, roll back, commit), one attempt | BASE, PROTO, PROTO-M, P1, P3, B1, B1b |
| 38 | a refusal proved in one round is the parent of a retry proved in the next | the issued refusal must carry from one round's proof to the next | BASE, PROTO, PROTO-M, P1, P3, M1, B1, B1b |
| 39 | a witness that disappears once its append is proved, before the commit, is refused | the witness removed inside the proof: the next round must compare with the endpoint proved, and refuse | BASE, PROTO, PROTO-M, W1, P1, P3, B1 |
| 40 | the backstop: uploads landing while every round is proved end in `state-changed` after four attempts of eight rounds | an upload in every window, at most 48: 32 write transactions, all rolled back | BASE, PROTO, PROTO-M, P1, P3, B1, B2, B1b |
| 41 | a grant lost while an append is being proved refuses at commit | the grant revoked inside the proof: it must be checked in the final transaction | BASE, PROTO, PROTO-M, P1, P3, B1, G1 |
| 42 | a request that expires while an append is being proved is refused at commit | the clock passes the request's expiry inside the proof | PROTO, PROTO-M, P1, P3, L1 |
| 43 | through the real client and HTTP route: while B uploads steadily, A creates, B verifies and A resumes, twice, then A prunes; nothing is refused | the real `runHistoryMaintenance` on two devices through the real transports and scoped HTTP route; B uploads a card every 0.4 s, and A uploads once in every attempt of every publish, admit, discard and prune; asserts no refusal, every mutation on its first attempt, and a pruned row | BASE, P3, B1, G1, READ |

**Against the base service** (both service files swapped in by `at-base.py.txt`, restored, sha256 checked; `proved-append-base.log.gz`): 25 passed and 18 failed. The eight "commits on its first attempt" cases took two attempts (`[[action, 2]]`); the four "every attempt" cases were refused `{"ok":false,"refusal":"state-changed"}`; the real-client case was refused `history-state-changed`; the others are the appended refusal, the retry answering a refusal, both devices' uploads, and the in-round cases, which need rounds the base does not have. The witness, changed-row, competing-prune, joined-publisher, membership, grant, expiry and read cases pass at the base too: they guard what the base already did.

### `test/account-history/append-size.node.mjs` (new, by hand, 2 cases, about 35 s)

Run by hand (`node --test test/account-history/append-size.node.mjs`); a `.node.mjs` file is not matched by `test/account-history/*.test.mjs`, and building each account through the real service takes about 13 to 15 s. Each case builds an account with 2,207 accepted uploads under one admitted snapshot and 3 more under a second, so a prune converts 2,207 covered uploads, the size of the lab account. The exchange runs on its own connection as `AccountCore` composes it, and the time each transaction is held is read from that connection's own `BEGIN`, `BEGIN IMMEDIATE`, `COMMIT` and `ROLLBACK`. Each case prints one line of measurements.

- **Prune with uploads landing all through it.** A card every 50 ms while the prune runs, and one more in every attempt after the service has verified it and before it commits. Asserts: committed, on its first attempt, uploads landed, under 10 s, exactly 2,207 rows converted, the later uploads kept, the last write transaction a commit. Before this phase every attempt met an upload; see Measurements for what the base did.
- **Prune with nothing landing.** The time the write transaction is held when nothing moves, at the base and the tip.

Both cases also record each publish and admit that built the account.

### The account-history node files

`node --test test/account-history/*.test.mjs`: at the base, 15 files and 125 cases (with subcases), all passed in 194 s (`node-account-history-base.log.gz`); at the tip, 16 files and 168 cases (the 125 and the new 43), all passed in 196 s (`node-account-history-tip.log.gz`). In that tip run the real-client case took 2.4 s while B typed 6 cards, and every publish, admit and prune committed on its first attempt; run alone it took 1.2 s with 3 cards.

### Other node files that reach the changed modules

`delivery.ts` is reached by almost every service test (195 node test files reach it through their imports, `importers.txt`). Run at the base and the tip: every file that imports `delivery.ts` or `historyCheckpoint.ts` directly or reaches the checkpoint route, and the census-heavy suites around them. The 49 files are in `other-node-files.txt`: `test/account-ceremony/content-transfer.test.mjs`; every file in `test/account-service-delivery/` (9), `test/account-service-inbound/` (6), `test/account-liveness/` (6), `test/account-transport-contract/` (2) and `test/account-successor/` (18); `test/account-sessions/` `inbound-authority-cache`, `inbound-authority-reuse`, `scoped-http`, `inbound-batch`; `test/account-recovery/history.test.mjs` and `install-native.test.mjs`; `test/account-membership/handoff.test.mjs`. The two `test/account-recovery` cases known to fail on the schema number (TEST-RECOVERY-SCHEMA) are in other files of that folder and were not run; `test/incremental-ledger/controls.test.mjs` (TEST-LEDGER-CONTROLS) does not reach these modules.

At the tip: 514 cases, 508 passed and 6 failed, 141 s (`node-other-tip.log.gz`). All six failures are in `test/account-liveness/`. Five (`controlled`, `instrument`, `native`, `view`, `workload`) stop at "Unsupported function anchor" in `src/crdt/accountReceive.ts`: the liveness instrumentation finds a variable named `state` that is not a function, a file this phase does not touch (the same declarations are in it at phase 568). The sixth, `service-cache.test.mjs` "service cache retains reuse with 65536-byte checkpoint and 35 larger rows", counts signature checks on an inbound read (116 where it expects 105) and failed the same way twice more when run alone at the tip. **At the base the result is the same:** 514 cases, 508 passed, the same six failures, the service-cache one with the same 116 against 105, 141 s (`node-other-base.log.gz`). None of the six is this phase's (see "Found and left").

### Browser

`pnpm build`, then `pnpm exec playwright test --config playwright.packaged-account.config.ts` on the five files, at the tip and with both service files as at the base (the packaged service runs from source, `scripts/serve-account-service.mjs`; no `src/` file changed, so one build serves both).

| Case | Base | Tip |
|---|---|---|
| automatic-history.spec.ts:117 experimental scoped owner creates once, coordinates manual work, prunes two snapshots and reopens offline | passed 25.4 s | passed 26.5 s |
| automatic-history.spec.ts:159 a multi-device proposal waits, then the independent native peer admits it automatically | passed 39.4 s | passed 38.7 s |
| history.spec.ts:15 sole device creates repeated native snapshots, retries lost publication and keeps editing | passed 7.3 s | passed 7.0 s |
| history.spec.ts:56 two native device owners independently admit snapshots and keep two-way delivery | failed 35.2 s | failed 38.0 s |
| history.spec.ts:200 a returning editor installs admitted cuts after service pruning and keeps its local writing | passed 29.6 s | passed 29.9 s |
| membership-connection.spec.ts:7 joined device invites a third through packaged UI; all three retain and exchange writing | passed 42.3 s | passed 42.2 s |
| membership-connection.spec.ts:167 pending connection cancellation recovers after losing its reply and reopening native custody | passed 30.4 s | passed 29.6 s |
| membership-connection.spec.ts:236 first joining device opens an admitted sole-device history baseline and reopens offline | passed 16.4 s | passed 15.7 s |
| receiver-compatibility.spec.ts:6 a legacy session host receives both ways across restart without requesting unsupported history | passed 19.4 s | passed 18.7 s |
| receiver-compatibility.spec.ts:71 a false capability hint and history outage cannot bypass cold retained history before ordinary receive | passed 20.2 s | passed 20.2 s |
| recovery.spec.ts:8 packaged recovery resumes, detaches old devices and supports enrollment, rotation and recovery again | passed 60.0 s | passed 60.0 s |
| recovery.spec.ts:275 a never-paired account recovers and admits its next device without an original handoff checkpoint | passed 16.7 s | passed 15.7 s |

**Base: 11 passed, 1 failed, 5.8 min; tip: 11 passed, 1 failed, 5.8 min** (`packaged-base.log.gz`, `packaged-tip.log.gz`). The failure is `history.spec.ts:56` at line 136 at both (TEST-HISTORY-SPEC-FAULT). These files drive history at a few uploads with no concurrent typing, so they show the change breaks nothing they reach; they do not exercise a proved append.

## Variants

Driver `variants.py.txt`, results `variants.json`, log `variants.log`, case numbers per variant `case-map.json`. Each variant is an exact replacement in one service file (each anchor present exactly once), or for BASE both service files as at `36b7c39d2`. The driver runs node files, records every failing case, restores both files and checks their sha256. It ran twice:

- **On six files** (`proved-append`, `service`, `pruning`, `cache-scope`, `checkpoint`, `race` under `test/account-history/`; `variants.json`) for BASE, PROTO, PROTO-M, W1, P1, P2, P3, M1, R1, S1, and then F1, T1, S2 and NONE. The five existing files (44 cases) caught none of the first ten, so the run was stopped there to save about 20 minutes and finished with the three variants the new file did not catch, and NONE.
- **On the new file alone** (`variants-final.json`, `variants-final.log`), every variant, after its last two cases (30 and 34 below) were added. The "new file" column is this pass, numbered as in the table above.

| Variant | File | What | New file, cases | Existing files |
|---|---|---|---|---|
| BASE | `both` | both service files as at 36b7c39d2 (the code before this phase) | 1–8, 25–26, 30, 36–41, 43 | none of 44 |
| PROTO | `historyCheckpoint.ts` | the lab prototype's comparator, for every action as its toggle did: appended rows and both witnesses ignored, streams by position | 9–24, 33–42 | none of 44 |
| PROTO-M | `historyCheckpoint.ts` | the lab prototype's comparator for the four mutations only; reads exact | 9–24, 36–42 | none of 44 |
| W1 | `historyCheckpoint.ts` | witnesses ignored where a stream did not grow: no witness check in the look, none in the final comparison | 9–12, 39 | none of 44 |
| P1 | `historyCheckpoint.ts` | a grown stream is trusted without proof (an "extendable" flag): its rows and witness taken as read | 13–24, 37–42 | none of 44 |
| P2 | `delivery.ts` | the proof checks the appended rows but not the witness they end at | 13–24 | none of 44 |
| P3 | `delivery.ts` | the proof ignores the verified census and starts from nothing | 1–8, 25–26, 28, 30, 32, 36–43 | none of 44 |
| M1 | `delivery.ts` | the proof starts with the verified end but empty maps (no issued refusals or closed positions) | 26, 38 | none of 44 |
| R1 | `historyCheckpoint.ts` | earlier rows not compared at commit: only what was appended is | 27–28 | none of 44 |
| S1 | `historyCheckpoint.ts` | a new publisher stream is tolerated: no set check, and streams the attempt did not capture are left out of the comparison | 29 | none of 44 |
| S2 | `historyCheckpoint.ts` | streams compared by query position, not by publisher | **none** | none of 44 |
| H1 | `historyCheckpoint.ts` | the authority header is not compared: neither in the look nor in the final comparison (only rows, witnesses, catalog, records, discard, sources) | 31 | not run |
| B1 | `historyCheckpoint.ts` | one round only: the look that finds an append is the only round, so every append starts the attempt over | 1–8, 25–26, 30, 36–41, 43 | not run |
| B2 | `historyCheckpoint.ts` | no bound on rounds | 40 | not run |
| A1 | `historyCheckpoint.ts` | the write transaction is held across an await before the commit (as the first draft of this phase did) | 36 | not run |
| G1 | `historyCheckpoint.ts` | the grant is checked once the reply is signed, before the rounds, not in the final transaction | 41, 43 | not run |
| L1 | `historyCheckpoint.ts` | the request's lifetime is checked before the rounds, not in the final transaction | 42 | not run |
| READ | `historyCheckpoint.ts` | reads and sources take the relaxed rule too | 29–30, 33–35, 43 | not run |
| F1 | `historyCheckpoint.ts` | the prune invalidation is not run after every attempt (only after a commit that answered) | **none** | cache-scope 1 |
| T1 | `delivery.ts` | a continued census is remembered as a verified tip (no guard) | **none** | none of 44 |
| B1b | `historyCheckpoint.ts` | two rounds only: an upload landing while the first append is proved starts the attempt over | 37–38, 40 | not run |

**21 variants; 19 caught.** As built (NONE), the six files pass: 43, 17, 8, 6, 7 and 6 cases. Notes:

- **The prototype's own mistake** (PROTO, and PROTO-M for the mutations alone) fails 16 cases on witnesses (9–24): a missing witness with and without an upload, and a stale, foreign, miscounted or wrongly committed one. PROTO also fails the read cases, because its toggle changed reads too. Both fail the in-round cases (36–42), which need rounds the prototype does not have.
- **P1 and the in-round cases (37–42).** With no proof, nothing is checked between rounds, so the signature check those cases act on never comes; that is how they fail, and it is the point: a grown stream is accepted with no check at all.
- **B1 (one round)** behaves like the base: the look that finds an append is its only round. **B1b (two rounds)** is the targeted one: it fails only the cases where a further upload lands during a proof (37, 38, 40).
- **F1** (the prune invalidation only after a commit that answered) is caught by an existing case, `cache-scope.test.mjs` "a prune that commits and then fails to answer still retires its account's tips, and only those".
- **Not caught: S2** (streams compared by query position). The joined publishers come from a `UNION … LIMIT` with no `ORDER BY`; SQLite returns it in a stable order here, so both captures agree, and no test can reorder it without changing the query. The rule compares by identity anyway, because nothing promises that order.
- **Not caught: T1** (a continued census remembered as a verified tip). `remember` keeps nothing for a snapshot the tip cache did not capture, and the continued census is only ever given such snapshots, so the guard is defensive; it keeps a later caller from turning a partial census into a tip.

## Measurements

On this Mac, in-process (`append-size.node.mjs`, `size-base.log.gz`, `size-tip.log.gz`). "Held" is from `BEGIN IMMEDIATE` to `COMMIT` or `ROLLBACK` on the exchange's own connection; nothing else runs in that time (it is synchronous), so it is also how long the service's event loop is blocked by it. "Read" is the capture each attempt starts with, from `BEGIN` to `ROLLBACK`.

| At 2,207 covered uploads | Base | Tip |
|---|---|---|
| Building each account through the service (2,210 uploads, two snapshots published and admitted) | 12.8 s, 12.9 s | 12.8 s, 12.8 s |
| Publish or admit while building: total; write transaction held; first read | 1.06 to 1.14 s; 32.5 to 49.2 ms; 3.7 to 5.7 ms | 1.05 to 1.14 s; 19.5 to 26.8 ms; 3.3 to 5.2 ms |
| Prune, nothing landing: total; write transaction held; first read | 2.33 s; 75.1 ms (one, committed); 3.2 ms | 2.32 s; 47.9 ms (one, committed); 3.3 ms |
| Prune, a card every 50 ms and one more in each attempt: result | refused `state-changed` after four attempts, 10.08 s, 163 cards landed | committed on the first attempt, 2.71 s, 26 cards landed |
| … its write transactions | four, each rolled back: 46.5, 47.9, 47.8, 51.4 ms | three: a look that found rows (0.7 ms), another (0.6 ms), the commit (53.5 ms) |
| … from each look's rollback to the next round | – | 46.6 ms, 24.4 ms |

- **The write transaction.** At the tip, a prune at this size holds it 47.9 ms when nothing lands and 53.5 ms when it commits after proved uploads; a publish or admit 19.5 to 26.8 ms; a look that finds new rows 0.6 to 0.7 ms. At the base the same prune held it 75.1 ms and a publish or admit 32.5 to 49.2 ms: the base serialised both captures inside the transaction, the tip builds the expected bytes before it opens. So the transaction is not the 1.5 to 2.2 s moment the lab saw (the operator adopted the recommendation to accept that moment for now); the verification before it is where a publish, admit or prune spends its 1 to 2.7 s, and that awaits between signature checks. What blocks a typed card for 1.5 to 2.2 s is still not established.
- **Prune inside the 10 s limits.** Prune of 2,207 covered uploads took 2.3 s alone and 2.7 s with a card every 50 ms, committing on its first attempt. At the base, the same prune met an upload in every attempt and was refused `state-changed` after four, at 10.08 s, already past the client's 10 s limit.
- **The steady-typing client case** (case 43): its seven commands (Create, Verify and Resume twice, then Prune) took 1.2 s alone (B typed 3 cards) and 2.4 s in the full account-history run (6 cards), with every publish, admit and prune on its first attempt.
- **Not measured:** the browser, a phone, the operator's account, more than one process, and anything above 2,207 covered uploads. The investigation's estimate that prune reaches the 10 s limit at roughly 9,000 covered uploads without contention was not checked.

## Runs

All on this Mac on 2026-11-28, between 12:53 and 14:18, at load averages of 2.4 to 7.2. Before every run `ps` was checked for Playwright, Chromium, vitest and `node --test` (`runs.sh` records it at each start and end); **no other agent's test run was seen at any point.** The only browser processes were the operator's own Chrome and the Claude app. This agent's runs ran one at a time, with two exceptions, both its own and light: the runtime census, the inventory and the manifest were recorded while the tip account-history files ran, and two read-only bookkeeping checks ran during the variant runs (their results were discarded and run again on the final files). While a service file was swapped for a variant or the base, nothing else of this agent's ran.

| Run | When | Result |
|---|---|---|
| `node --test test/account-history/*.test.mjs` at the base | 12:53 to 12:56 | 125 passed, 194 s |
| On the first draft: one size run and one variant run (stopped); then a variant run on the final code, stopped after its first variant to tighten four cases | before 13:24 | discarded |
| Variants, six files: BASE to S1 (10 variants) | 13:24 to 13:44 | `variants.json`; stopped after S1 (see Variants) |
| Variants, the new file alone: all 22 | 13:45 to 13:48 | `variants-final.json`, about 7 s each |
| Variants, six files: F1, T1, S2, NONE | 13:48 to 13:55 | `variants-tail.log` |
| Runtime census, inventory and manifest recorded; registry and crypto-prep checks | 13:57 to 13:59 | as in Bookkeeping |
| `pnpm typecheck`; `oxfmt --check` and `oxlint --react-plugin` on the five code files | 14:16 to 14:17 | all exit 0 |
| Release execution adapters (Bookkeeping, Denominator) | 14:17 to 14:18 | 178 passed, 62 s |
| CI security-contract checks | 14:18 | pass, 16 s |

The steps after the variants (`runs.sh.txt`; a step named `-base` ran under `at-base.py.txt`, whose own exit is 0 when it restored the files, so the command's exit is noted):

| Step | Start | End | Seconds | Exit | Load at start | Other test runs seen (start / end) |
|---|---|---|---|---|---|---|
| size-tip | 13:55:20 | 13:55:51 | 31 | 0 | 2.41 2.81 3.10 | none |
| history-tip | 13:55:51 | 13:59:07 | 196 | 0 | 3.01 2.90 3.12 | none |
| other-tip | 13:59:07 | 14:01:29 | 142 | 1 (the six liveness cases) | 4.99 4.69 3.92 | none |
| build | 14:01:29 | 14:01:36 | 7 | 0 | 6.15 6.06 4.65 | none |
| packaged-tip | 14:01:36 | 14:07:25 | 349 | 1 (history.spec.ts:56) | 5.90 6.00 4.64 | none |
| proved-base | 14:07:28 | 14:07:34 | 6 | 1 (inner; 18 failed, as expected) | 6.28 5.80 4.98 | none |
| size-base | 14:07:34 | 14:08:13 | 39 | 1 (inner; the uploads case failed, as expected) | 6.34 5.82 4.99 | none |
| other-base | 14:08:13 | 14:10:35 | 142 | 1 (inner; the six liveness cases) | 5.96 5.76 5.00 | none |
| packaged-base | 14:10:35 | 14:16:25 | 350 | 1 (inner; history.spec.ts:56) | 6.40 7.18 5.78 | none |

One tool call was refused: this agent mistakenly tried to write a throwaway placeholder file under the base repository checkout (`/Users/thomasingalls/Code/done/docs/`) instead of the worktree; the worktree hook refused it, and nothing was written there (checked).

Not run: the full unit suite (the operator's rule since 2026-11-27); the 145 other node test files that reach the changed modules only through their imports (`importers.txt`); a scheduler-driven form of the steady-typing case (case 43 runs the real `runHistoryMaintenance` through the HTTP route, not `createAutomaticServiceHistory`); a browser at 2,207 uploads; anything on the operator's devices, a phone, a real browser profile or production.

## Bookkeeping

Following `docs/development.md`, "Release bookkeeping".

- **Runtime census** (`node scripts/account-crypto-prep/run.mjs`, then `--record`, then `pnpm account:crypto-prep`: 6 passed): the hashes of `account-service/historyCheckpoint.ts` and `account-service/delivery.ts` moved, and nothing else. The one domain label in `delivery.ts` (`done/service-delivery-chain/v1`, line 781) did not move, and `historyCheckpoint.ts` has none; 528 sources, 201 labels or templates, 36 groups, 15 manual entrypoints, as before. Reviewed before recording: neither change signs, hashes or derives anything new; the continued census calls the same verification code.
- **Construction registry:** unchanged; `test/account-first-authority/registry.test.mjs` 12 passed.
- **Planning inventory** (`node scripts/release-validation/check.mjs --record`): test files 777 to 779 and required 771 to 773 (`test/account-history/proved-append.test.mjs`, 24 declarations, five of them in loops that make 24 cases; `test/account-history/append-size.node.mjs`, 2), and the hash of `test/account-history/devices-fixture.mjs`. `pnpm validation:inventory`: 10 passed.
- **Manifest** (`node scripts/release-validation/plan.mjs --record`): obligations 1,141 to 1,143 and unresolved 564 to 566, the two new files' obligations, blocked until their review as every new file is.
- **Denominator** (the release execution adapters, as CI runs them: `onboarding-gates`, `vitest`, `playwright`, `general-tests`, `generated-tests`, `account-fixtures`, `campaign-wrappers`, `manifest` under `test/release-validation/`, and the registry test): 178 passed, 62 s. The CI security-contract checks (`pnpm vectors:check` through `pnpm wasm:verify`, as in the workflow) also pass, 16 s.
- `docs/decisions.md`: a 2026-11-28 entry for phase 570, with "Security review: pending" stated first. It amends, in the builder's reading, the commit rule for the four actions in `docs/account-history-management.md`.
- Contract documents: `docs/account-history-management.md` (a 2026-11-28 follow-up at the top, a sentence in "Durable service exchange checkpoint", a parenthesis in "Explicit covered service-history pruning") and `docs/account-service-delivery.md` (a subsection on the continued census before "Evidence and following boundary").
- `docs/product-backlog.md`: AUTO-HIST-STAGES says S1 is built, not deployed, its review pending; AUTO-HIST-PLAN-REVIEW's service part says what was built and what of the review's service part is still open (reads, and the final transaction's reads); TEST-LIVENESS-ANCHOR is new (found and left).
- Left to the coordinating session: `docs/progress.md`, this README's "At review", `coordinatorReview` in `evidence.json`, and the reminder to the operator about Codex's review.

## Decided without asking

- **A census that continues another, in `delivery.ts`**, rather than a second copy of the census rules in the history service, or a full census of each grown ledger in every round. A full census is about 1 s at 2,207 rows here and would widen the window in which the next upload lands.
- **Its maps are copied from the verified census.** A ledger whose verified end is a refusal needs the issued refusal ids and closed positions to check the next row; the verified-tip cache's prefix carries none and is used only when the last row is accepted. A test pins this (an upload answering a refusal from before the capture).
- **The look happens inside a short write transaction,** so a round that finds nothing new compares the complete capture in the same transaction, with nothing in between. It reads, per stream, the authority header and the rows past the proved count, plus the joined publishers. In the measured runs a look that found rows held the transaction 0.6 to 0.7 ms.
- **The expected bytes are built before the write transaction opens.** Before this phase both captures were serialised inside it; now only the current one is. What the final transaction reads is unchanged. A side effect, measured: at 2,207 uploads the committing transaction is held 47.9 ms for a prune where the base held 75.1 ms, and 19.5 to 26.8 ms for a publish or admit where the base held 32.5 to 49.2 ms. The time is not saved, only moved out of the transaction: the serialisation is synchronous either way.
- **A suffix that fails its proof refuses at once,** with the error the census throws, rather than starting over: the next attempt's full census would refuse it the same way, and where verified tips are kept the publisher is quarantined either way. **A witness that moved on a stream that did not grow starts over,** as before, and the next attempt's census refuses it.
- **Eight rounds an attempt** (section 3). A judgement, kept with the four attempts as the backstop. An alternative not taken: no count of rounds, only the request's own lifetime, which the commit checks anyway; it would end only when the request could no longer commit, but it can hold the request past the client's 10 s limit. That choice is the operator's under their rule that a limit may slow critical work but never block it.
- **The reply is not signed again after a proof.** It keeps the tips as verified, as Codex's review found the released client accepts; signing it again would add work to the window between the look and the write transaction.
- **The four actions are named explicitly** (`mutation`), so a later action has to opt in.
- **A stream whose ledger this attempt did not verify to its end may not grow.** Every captured stream is verified today; the rule keeps it so if that changes.
- **Test method.** Uploads land through the service's own reply signer, the last await of an attempt, as Codex's probes did; the synchronous `after-verify` hook cannot await an upload. Cases inside a later round call the exchange directly as `AccountCore` composes it and act on the next signature check after a round rolled back. The size cases are a `.node.mjs` file run by hand. The real-client case types a card every 0.4 s, the lab's constant-typing rate: much faster, its reads were refused (see "Found and left").
- **`devices-fixture.mjs` returns `roles`,** so a case can upload as the second device. Nothing else in it changed.

## Found and left

- **Reads still start over on every upload,** as this phase was told to keep them. A probe of the real-client case with the second device uploading back to back (an upload about every 20 ms in-process) had A's first `read` refused `state-changed` after four attempts (`read-starvation.txt`). At a card every 0.4 s, in three runs, nothing was refused. This is item 4 of Codex's "Before enabling automatic starts during typing". Not repaired.
- **The 1.5 to 2.2 s moment the lab saw at publish, admit and prune is not the write transaction** in this composition: at 2,207 uploads on this Mac the committing transaction is held 19.5 to 53.5 ms at the tip (section Measurements). The verification before it takes 1 to 2.7 s, but it awaits between signature checks. The cause is not established.
- **The first draft of this phase held the write transaction across an await** (the rounds were an async function that returned while holding it). With the service's single shared connection, another request's code could then have run inside the transaction, and a failing `BEGIN IMMEDIATE` there rolls the transaction back, leaving later writes to commit one by one. Found by reading, before any measurement was kept; replaced by the inline loop, and caught by a test (variant A1). Recorded because the reviewer should know that this property is load-bearing.
- **Six `test/account-liveness` cases fail at the base and at the tip** (TEST-LIVENESS-ANCHOR, new in the backlog). Five stop at "Unsupported function anchor": the liveness instrumentation (`test/account-liveness/instrument.mjs` 47) treats every variable named `state` in `src/crdt/accountReceive.ts` as a function to measure, and that file has non-function ones (for example `const state = current as …`). The sixth, `service-cache.test.mjs` with a 64 KiB checkpoint, counts 116 signature checks between a cold and a warm inbound read where it expects 105 (35 rows times 3); the 1 MiB case passes. Not investigated further. CI does not run these files; the `pnpm account:liveness` campaign does.
- **A failed proof quarantines the publisher's verified tips until the service restarts,** through `verifiedCensus`'s existing failure path. That was already what the next attempt's full census did.

## Not established

- **That eight rounds is the right bound.** It was not measured beyond the runs here; uploads landing during every proof end the request with `state-changed` after 32 rounds. A device uploading as fast as the service admits could in principle keep a prune from committing that way; it would need an upload inside each of 32 proof windows, tens of milliseconds each at this size; at the process limit that is not far-fetched. Not tried.
- **That SQLite never returns the joined publishers in another order.** The rule compares them by identity, so a different order changes nothing; but no test can make SQLite reorder this `UNION`, so the variant that compares by position (S2) is not caught.
- **Behaviour across processes.** Every run here is one process; the measured lock times are on one desktop.
- **The released client against this service end to end.** The argument for the reply's heads is from reading `dc6003f2d` and the unchanged `verifyHistoryHeads`; the tests run the current client, whose handling of mutation replies is the same code.

## For the security review

Pending. In the builder's view, these three first:

1. **The continued census** (DL 811–991). That starting from a complete census's state and maps checks every later row exactly as one census of the whole ledger would, including the successor boundaries (`checkedBoundaries` and the `checkBoundary` at the start), the verified-tip cache's two hooks (`prefix` still checked, `remember` skipped), and the per-row memo used when there is no tip cache (`reuse.check`, keyed by ordinal and the previous link).
2. **That the comparison covers everything the four decide on** (HC 246–354, 753–771). That `captureBytes` of the expected view, built only from `before` and proved rows and witnesses, can equal the current capture only if every other captured byte is unchanged; that nothing a mutation decides on is read outside `capture()` (the request's lifetime, the grant and the seal are checked in the final transaction); and that nothing awaits between `BEGIN IMMEDIATE` and `COMMIT`.
3. **The reply's heads and the refusals.** That a mutation reply naming tips older than at commit is harmless to the released client (section 4), and that refusing at once on a failed proof, rather than starting over, never refuses something a fresh attempt would have accepted.

## At review

By the coordinating session, on 2026-11-28, on the delivered tree and then on the final tree. `ps` before each run showed no other agent's test run on this Mac. The reviewer's variants ran before the long test run began, so no changed source reached it. **The security review is still pending:** this is the reviewer's own reading and controls, not the look the operator asked Codex for.

**The change.** Read line by line against `36b7c39d2`: about 180 lines in `account-service/historyCheckpoint.ts` and about 50 in `account-service/delivery.ts`. What the reviewer checked in the code:
- The round loop commits only when `look()` finds nothing new and the complete capture read inside that same write transaction equals the expected bytes, which are built from `before` and the proved rows and witnesses only. `look()` is a filter before that comparison, not the guard.
- A proof runs with the transaction rolled back. A round that holds the transaction goes straight on to the seal, the grant, the writes, the lifetime check and `COMMIT` with no await, as the code before did.
- A proof that throws leaves through the attempt's existing `catch`, which rolls back and refuses.
- The continued census starts from the earlier census's count, commitment, tip and maps, and its first row must be the next ordinal (`row.ordinal !== count + 1`), so no row can be skipped. Successor boundaries behave as they do for the existing verified-tip prefix: those before the start are taken as checked, one exactly at the start is checked again there, and one never reached still throws.
- Reads take the code they took before, unchanged.

**The delivered tests, run again.** `node --test --test-concurrency=1 test/account-history/*.test.mjs`: 170 passed (168 delivered and the 2 added below), 381 s one file at a time (`review-node-account-history.log.gz`). The size case by hand, 2 passed in 31 s: at 2,207 covered uploads a prune with 25 uploads arriving during it committed on its first attempt in 2.6 s, its final write transaction held 49.6 ms; a prune alone took 2.3 s (`review-append-size.log.gz`). The five packaged browser files after `pnpm build`: 11 passed and 1 failed in 5.9 min, the failure being `history.spec.ts:56` at line 136 as before this phase (`review-packaged.log.gz`). Not run again at review: the 49 other node files, the base runs.

**Seven variants of the reviewer's own** (`review-controls.py.txt`, `review-controls.json`), each applied to `historyCheckpoint.ts`, the new test file run, the file restored and its sha256 checked:

| Variant | What | Delivered tests | Final tests |
|---|---|---|---|
| Q2 | the round commits on the look alone; the complete capture is never compared | caught (2 cases) | caught |
| Q3 | the original device's proved witness is not carried into the expected capture | caught (16) | caught |
| Q4 | a proved suffix keeps the witness from before it | caught (16) | caught |
| Q5 | every round is proved from the attempt's first census, not from the last proved end | caught (3) | caught |
| Q6 | the look reads past the captured rows, not past what is proved | caught (20) | caught |
| Q9 | every stream's suffix is proved under the original device's authority | caught (1) | caught |
| Q22 | the complete comparison ignores the catalog, the retained snapshots, the discard row and the sources | **not caught**, by the new file or by `service`, `pruning`, `race` and `cache-scope` (80 cases) | caught (2) |

Q22 is the one that matters. Before this phase, any change at all started a mutation over, so nothing needed to pin that another device's history mutation landing mid-way does. Now that some changes are tolerated, the comparison of everything else is what keeps two mutations from committing over each other, and no test would have noticed it being narrowed. Two cases added to `proved-append.test.mjs` (43 to 45), each named "(phase 570, at review)":

- **Another publish landing during publish, beside a valid upload, is not overwritten.** The upload is a proved append; the catalog and records are not what this publish was decided on. It starts over and is refused `checkpoint-busy`; the other proposal is still the pending one. Under Q22 it committed its own snapshot as pending over the other.
- **A discard of the pending snapshot landing during its admit, beside a valid upload, admits nothing.** Under Q22 the admit committed and left the catalog naming a snapshot whose record was gone.

A change to the source inventory mid-way has no case: it needs an enrollment or recovery in the fixture. The same comparison covers it.

**What the reviewer wants the security review to see, beyond the building agent's three points.**
1. **The round bound can still block.** An attempt gives up only if an upload lands in every one of its 8 rounds, 4 attempts. A round took 24 to 47 ms at 2,207 uploads. But each round serializes the whole history again (`expected()`, and the full capture when nothing is new), so a round grows with the ledger: perhaps 0.4 to 0.75 s at 35,000 rows, an estimate by proportion and not a run, which a card every 0.4 s could keep up with. The operator's rule is that a limit comes from measurement and may slow this work but never block it. Filed as AUTO-HIST-APPEND-ROUNDS.
2. **If the view cannot be built, the mutation never commits.** `appendView` returns nothing when a joined publisher's stream has the original device's credential, and then every attempt starts over until `state-changed`, where the code before would commit on a quiet account. The reviewer found no way for such an account to arise and did not establish that there is none. Falling back to the exact comparison there would be no weaker than before.
3. **A failed proof refuses at once** where the code before started over and let the next attempt's full check decide. The reviewer agrees with the building agent that the next attempt would have refused the same ledger, and did not find a case where it would not.

**Record edits at review:** the operator's decision of 2026-11-28 to reverse the two snapshot decisions, and what they said about the add-a-device handoff, recorded in `docs/decisions.md`; HIST-SNAPSHOT-CONTRACT rewritten, HIST-HANDOFF-UNSENT and AUTO-HIST-APPEND-ROUNDS filed, and notes on AUTO-HIST-LOCAL-PIN, AUTO-HIST-LOCAL-UNREDUCED and AUTO-HIST-STAGES in the backlog; investigation 571i's report filed here as `investigation-571i-exact-snapshots.md`, ahead of the phase that builds it; `docs/progress.md`. No gendered pronoun for the operator found in the delivered records.

**Limits, in the reviewer's words.** Everything ran in one process on one Mac. Nothing ran above 2,207 uploads, in a browser at size, on a phone or on the operator's account. The released client was argued from its code and tested with the current client. The base results are the building agent's runs. Nothing is deployed.

**After review:** `test/account-history/proved-append.test.mjs` 45 cases; the account-history node files pass 170. The planning inventory was recorded again for that file. The checks run on the final tree are in `evidence.json` under `coordinatorReview`.

## Files

| File | What |
|---|---|
| `README.md`, `evidence.json` | this record |
| `review-controls.py.txt`, `review-controls.json` | the reviewer's variants and their results on the delivered and the final tests |
| `review-node-account-history.log.gz`, `review-append-size.log.gz`, `review-packaged.log.gz` | the reviewer's runs of the account-history node files, the size case and the five packaged files |
| `investigation-571i-exact-snapshots.md` | investigation 571i's report on exact snapshots, filed here ahead of the phase that builds it |
| `variants.py.txt`, `variants.json`, `variants.log`, `case-map.json` | the variant driver, its results (every variant on the six node files), its console output, and which numbered cases each variant fails |
| `variants-final.py.txt`, `variants-final.json`, `variants-final.log` | the second pass: every variant on `proved-append.test.mjs` alone, after its last two cases were added |
| `variants-tail.log` | the console output of the six-file run's last four variants |
| `at-base.py.txt`, `runs.sh.txt`, `runs-summary.txt` | runs one command with both service files as at the base, then restores them and checks their sha256; the sequence of runs after the variants, with a `ps` check and load at each start and end |
| `node-account-history-base.log.gz`, `node-account-history-tip.log.gz` | the fifteen (base) and sixteen (tip) account-history node files |
| `node-other-base.log.gz`, `node-other-tip.log.gz`, `other-node-files.txt`, `importers.txt` | the other node files that reach the changed modules, their list, and every node test file that reaches `delivery.ts` or `historyCheckpoint.ts` through its imports |
| `proved-append-base.log.gz` | the new file run against the base service, for the base's own refusals |
| `size-base.log.gz`, `size-tip.log.gz` | the two size cases at the base and the tip |
| `packaged-base.log.gz`, `packaged-tip.log.gz` | the five packaged browser files at the base and the tip |
| `read-starvation.txt` | the probe that found reads refused under uploads about every 20 ms |
