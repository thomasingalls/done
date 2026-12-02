# Readback after a history installation: extending the ledger continuation (phase 593)

**Status: not built and not approved. To be revised before any build:** Codex's review of 2026-11-29 found a store this design refuses and the complete check accepts (compaction and an install in one change; [phase 595](development-evidence/2026-11-27-post-release-repair/595-codex-review-2026-11-29/README.md)). The quick path must be limited to an unchanged prefix followed by exactly the two expected rows.

**Status as written below: not built and not approved.** This is a design with prototype evidence. No product,
stored format or wire format changes. The record is
[593-install-readback-design](development-evidence/2026-11-27-post-release-repair/593-install-readback-design/README.md).

## For the reviewer

**What is proposed.** After a device commits a history installation, it re-reads its saved
history to check the new state (the "readback", `accountReceive.ts:2260`). Today that re-check is
the complete reference check of every saved record, because the ledger continuation refuses to
extend over an installation record (`incrementalAccountLedger.ts:350-368`). The proposal lets the
continuation extend over the two rows an installation appends, on the two paths that verify a
saved view (the unreduced owner, `accountReceive.ts:891-959`, and the reduced owner's baseline
continuation, `localBaselineReuse.ts:197-269`), and nowhere else. While an installation is among
the added rows, any refusal on the continuation falls back to the complete check, which then
gives the verdict and the error.

**What is claimed.** For every stored state the device can be in, the readback accepts exactly
what the complete check accepts and refuses exactly what it refuses, with the same error, and the
view it adopts (census, delivery, inbound state and the continuation indexes) is equal to the one
the complete check builds. The claim has two halves. A fallback runs the complete check itself,
so its verdict and error are the reference's by construction. When the continuation returns a
view, section 4.2 argues, check by check, that the complete check accepts the same rows and
builds an equal view.

**What the evidence is.** A prototype applied at build time (the product files are unchanged on
disk), a generated comparison against the complete check as the reference, wrong variants that
the comparison must catch, and node timings. Numbers are in section 5.

**What the evidence is not.** The argument is read in code and tested by generation; it is not a
proof checked by a tool. The comparison runs on one fixture family (`memberFixture`, two members,
one membership history) in node with fake IndexedDB; no browser, no phone, no real account. The
reduced path is compared on small histories only. Faults are injected into the rows the check
reads, not into IndexedDB pages. Own-publisher receipts were written only as legacy
single-position receipts, and only on unreduced ledgers. The fixture refuses three fault forms,
which are not built: an installation below the tip signed at that epoch without a membership
adoption (built after an adoption instead), an own cut at zero after an earlier installation, and a
wrong own link at the own-receipt prefix on one ledger (a checkpoint's cuts never move back).

**What it amends** (section 4.7): the 2026-10-09 ordered installation contract ("cold-checks the
new state"), the 2026-10-10 eligibility rule of the incremental ledger ("history installation ...
falls back to full verification"), and the "own-publisher/history fallback" kept unchanged by the
2026-11-04 (patch 405) and 2026-11-27 (phase 567) decisions. It does not amend the verification
after resume (2026-10-12, phase 545) or phase 187's expiry rule; section 4.7 says why.

**Review by the coordinating session, 2026-11-29** (not a security review). The operator's bar for
this, in their words: "I really don't want to interrupt typing *and* I don't want to give up
security, integrity, correctness." I recounted the comparison from the raw logs and it holds. Of
three wrong variants of my own, the first comparison caught one and missed two (no refusal of an
installation after a receive-side stream conflict; own-publisher receipts continuing too); the
builder added cases for both, nothing new disagreed, and both are now caught. I read section 4.2
and found no step I could break, but did not re-derive it line by line. Two findings exist today,
apart from this design, and are for the same reviewer: the complete check compares a saved change
with a received one by Yjs identifiers, not by text; and after a delivery conflict the existing
continuation refuses a peer receipt that the complete check accepts. Both are in the record and
the backlog (COVERAGE-SAME-IDENTITY, LEDGER-CONTINUATION-DELIVERY-CONFLICT).

## 1. What the complete check verifies after an installation

The readback reads every saved row and calls the owner's `validate`, which runs
`verified.verify` (`verifiedRecords.ts:153-265`). The continuation refuses an installation row,
so `verify` runs `checkFull` (`accountReceive.ts:739-882`) on an unreduced device. On a reduced
device the baseline continuation refuses in the same place (`localBaselineReuse.ts:202-215`
returns nothing, `:193-195` throws `FullReplayRequired`), the load re-reads everything
(`contentStore.ts:640-645`) and runs the complete baseline replay (`replayLocalBaseline`,
`localBaselineReplay.ts:716-902`). The rows added are the derived update (kind `update`) and the
installation record (kind `heads`, tag `done/history-install/v2`), written in one transaction with
one witness step (`accountReceive.ts:2239-2258`).

Each check, sorted into the brief's three groups: **P**, depends only on rows saved and verified
before this installation; **N**, depends on the two new rows; **M**, depends on how the
installation changes the meaning of older rows.

| # | Check (file:line) | Reads, compares, refuses | Group |
|---|---|---|---|
| 1 | Coverage view built over all content rows (`accountReceive.ts:747`, `inboundLedger.ts:691-727`) | Decodes and applies every `update`/`state` row; a malformed row throws | P, N (the derived update is appended) |
| 2 | Census (`inboundLedger.ts:198-266`) | Classifies each row; an installation row must be `heads` ("History installation misplaced", `:244`) and decode (`decodeHistoryInstall`, `historyInstall.ts:75-96`); spool and delivery transitions (`spoolRecord.ts:242-396`, `deliveryRecord.ts:157-195`) | P, N |
| 3 | Event epochs never decrease, with membership history (`inboundLedger.ts:255-263`, "Account ledger authority regressed") | Every spool, delivery, receipt and installation event in sequence order | P, N (the record's epoch, position 5) |
| 4 | Witness (`spoolRecord.ts:514-540`) | Event count and hash chain over every event equal the signed counter | P, N |
| 5 | Membership boundary (`accountSuccessor.ts:165-207`, `accountMembership.ts:105-145`) | Every event after the last adoption cut carries the current epoch ("Ledger crosses installed authority boundary" / "membership adoption"); witness at each cut; admission prefix of own envelopes | P, N |
| 6 | Own spool (`spoolRecord.ts:397+`) and delivery (`deliveryRecord.ts:220+`) | Position envelopes, signatures, submissions, decisions | P only (an installation adds no position or decision) |
| 7 | Receipts (`inboundLedger.ts:906-967`) | Each receipt under the state its predecessors left; coverage of its updates | P (the state before each receipt is unchanged by a later row); coverage **M** (more content) |
| 8 | Installation: conflict precondition (`inboundLedger.ts:869-870`) | No receive-side stream conflict before the installation | **M** |
| 9 | Installation: authority, scope, chain, size (`verifyHistoryInstall`, `historyInstall.ts:104-174`) | Scope fields against the context; admission signatures; sequence and parent against the previously installed history; decryption and coverage parts | N, and **M** through the previous installed history |
| 10 | Installation: coverage of the derived update (`inboundLedger.ts:888-890`) | Against every content row | N |
| 11 | Installation: cuts (`applyHistoryReceiveCuts`, `inboundLedger.ts:384-473`) | Per stream: no conflict (`:402`); own cut against the own stream rebuilt from rows before the record (`:407-435`); the cut link against what the stream already knows (prefix, starting point, retained receipt, earlier cut; `:436-459`); a cut below a reduced frontier marks the fold (`:449-457`); moves the starting point and the receive cursor (`:460-467`); replaces the checkpoint cuts (`:470-472`) | **M** |
| 12 | Self-receive projection (`accountSyncState.ts:39-117`, after all events, `accountReceive.ts:831-843`) | Sync state: every retained position has the own envelope, the observed cursor contradicts no refusal or final decision (`:17-31`); each accepted own position against the cursor and starting point the cuts may have moved (`:83-86`); coverage of own updates; raises the own cursor | **M** |
| 13 | Indexes (`incrementalAccountLedger.ts:207-298`) | Sources, consumed sources, acceptance links, envelopes, witness, last event epoch | P, N (witness and epoch) |
| 14 | Memo retention (`accountReceive.ts:844-856`) | Which crypto results stay cached | none (no verdict) |

The **M** group, exhaustively: (a) the conflict precondition reads the receive-side state the
older receipts left (8); (b) the previous installed history decides the chain check (9); (c) each
cut is compared with what older receipts, the starting point, earlier cuts and the self stream
already established, may mark the fold below a reduced frontier, and moves cursors (11);
(d) after the cut, the self-receive projection re-checks every accepted own position against the
moved cursor and starting point, and the moved observed cursor against every older delivery
refusal and final decision ("receipts a snapshot now covers", 12); (e) older receipts' and own
updates' coverage is now judged against more content (7, 12); (f) the census, witness, epoch order
and membership boundary now include one more event (2-5). Nothing else in the complete check reads
the installation; the sync-state check `installHistory` runs before its commit
(`accountReceive.ts:2199-2203`) is not part of the readback.

## 2. What the continuation guarantees today

**Invariant.** After any adopted check, the owner holds the rows it verified and a view equal to
what `checkFull` builds for them under the same context (`base`, route, signer, installation
evidence). The view keeps the census, the delivery state, the inbound state after the
self-receive projection, and the indexes (`incrementalAccountLedger.ts:73-91`). A later check with
rows that start byte-for-byte with the verified rows (`appendedRecords`, `:146-162`) re-reads only
the added rows: their census entries, witness steps, epochs, new positions and decisions
(`:400-559`), new receipts under the carried state (`verifyInboundLedger` with a continuation,
`inboundLedger.ts:847-856`), and the self-receive projection from the last accepted position
(`accountReceive.ts:930-938`). A changed, missing or reordered old row fails the prefix comparison
and runs the complete check. A context change clears the view (successor and membership adoption,
`accountReceive.ts:2863`, `:3071`); a refusal clears it (`:1007-1012`).

**What makes the result equal.** Every carried part depends only on the verified rows, and every
check of the complete pass over those rows gives the same answer when rows are appended, because
(i) the complete pass processes events in sequence order, so the state before an old event does
not depend on later rows; (ii) coverage only grows with content (the argument of phase 557,
`inboundLedger.ts:511-519`); (iii) the witness is a hash chain that extends one step per event.
The continuation refuses to extend own-publisher receipts and installations
(`incrementalAccountLedger.ts:350-368`): the only two kinds of event that change this device's own
receive state, which the self-receive projection also changes. Peer receipts change only peer
state, which the projection never touches, so their order relative to the projection does not
matter.

**Where it is argued or tested.** No written equivalence argument exists for the ledger
continuation itself. The 2026-10-10 record states eligibility (`docs/performance-experiments/
2026-10-10-incremental-account-ledger/README.md:72-86`) and relies on a periodic reference audit
that compares the observable view and closes the owner on a mismatch (`accountReceive.ts:967-1000`,
`sameAccountLedger`, `incrementalAccountLedger.ts:577-597`), on cold open always being complete,
and on focused and generated tests. The real-size case (`test/ledger-real-size/ledger.real-size.ts`)
compares an extended view with a fresh complete check. The model this design follows is phase
545's (2026-11-11): an item-by-item equivalence argument, the per-call path kept as the reference,
a generated comparison of results and refusals, and a mutation control
(`docs/development-evidence/2026-11-11-release-repair/545-replay-coverage-view/README.md:13-34`).

## 3. Why installations were left on the complete check

The 2026-10-10 record set it in one sentence: "An old-row change, insertion below the tail,
noncontent deletion, history installation or unsupported transition falls back to full
verification." (`docs/performance-experiments/2026-10-10-incremental-account-ledger/README.md:75-77`).
The code comment says only "History installations and own-publisher receipts still take the full
reference." (`incrementalAccountLedger.ts:351`). Patch 405 (2026-11-04) and phase 567 (2026-11-27)
kept the fallback unchanged without a reason (`decisions.md:7288`, `:8849`). **No reason is
recorded.** The likely one, mine: an installation changes this device's own receive state (its
own cut), which the self-receive projection also changes, and the continuation applies the two
in the other order. Section 4.2 shows that order does not change any accepted result.

## 4. The design

### 4.1 The change

Three places, about 45 lines; the exact edits are the prototype's
(`vitest.config.ts.txt` in the record, functions `ledger` and `reuse`).

1. `extendLedgerContinuation` (`incrementalAccountLedger.ts:308-574`) takes an opt-in
   `installations` argument, default off. When on, an added row whose tag is a history
   installation is accepted instead of returning (`:363-368`) if it is a `heads` row and decodes;
   it extends the witness and the event list like any event (`:432-435`), the census epoch order
   is checked against the last event (`base.history && epoch < indexes.epoch` returns nothing),
   the existing epoch rule applies (`:430-431`), and the row joins `census.installations`
   instead of the delivery ledger. Nothing else in the function changes.
2. The unreduced owner's continuation closure (`accountReceive.ts:891-959`) passes
   `installations: true`, and, when an installation is among the added rows, turns any refusal
   except an interruption into "no result", so `verify` runs `checkFull`.
3. The reduced continuation (`localBaselineReuse.ts:197-269`) does the same, so a refusal becomes
   `FullReplayRequired` and the load runs the complete baseline replay.

The delivery proposal check (`accountReceive.ts:3490-3500`) does not opt in: it runs no inbound
verification, so an installation there must keep returning nothing.

The installation's own checks need no new code: `verifyInboundLedger` already processes
installation events in a continuation (`inboundLedger.ts:847-905`), and the self-receive
projection already runs after it.

### 4.2 Why an accepted result equals the complete check's

Let the verified rows be r₁…rₙ with view V, equal to `checkFull(r₁…rₙ)` (the invariant). Let R be
the receive state the complete pass holds after rₙ *before* its self-receive projection, and
S = project(R) the state V keeps. The readback adds u (update) and h (installation). The complete
pass computes project(cut(R)); the continuation computes project_A(cut(S)), where A is the last
accepted own position (unchanged: an installation adds no decision). If the continuation returns
a view, every step below passed on it; each item shows the complete pass then passes too and ends
in the same state.

1. **Census, witness, epochs, boundary (checks 2-5).** Old rows were accepted in V; their
   classification is row-local. For h the continuation runs the census's own placement and
   decoding, the witness step and comparison with the counter, the epoch-order comparison with the
   last event (`indexes.epoch`, which `indexVerifiedLedger` and the continuation keep as the last
   event's epoch, `:262-285`, `:432`), and the existing rule that an appended event carries the
   route's epoch (`:430-431`), the same rule the continuation already applies to every appended
   event. The route's epoch is the membership boundary's last epoch: the route is built with
   `history.current.tip` (certified, membership) or 2 (`accountSuccessor.ts:100-104`, `:116`), and
   the boundary check requires the last cut at that tip (`accountMembership.ts:113-118`). Adoption
   clears the view (section 2). If any of these differs, the continuation refuses and falls back.
   On a joined device without adopted membership the complete check has no boundary at all
   (`accountReceive.ts:776-795`); the continuation's rule is then stricter, which only causes a
   fallback.
2. **Spool, delivery, receipts (6, 7).** Unchanged inputs; coverage grows with u (ii above).
3. **Conflict precondition (8).** The continuation checks S's conflict flags; S.conflict is
   R.conflict or the delivery conflict (`accountSyncState.ts:52`, `:113`); peer flags are equal
   in R and S. So the continuation refuses whenever the complete pass does, and also after a
   delivery conflict, where the complete pass accepts. That refusal falls back.
4. **Installation authority and chain (9).** Same function, same context, same bytes, same
   previous installed history (the projection does not touch it).
5. **Coverage of the derived update (10).** Same coverage view kind (`coverage.bind`, incremental,
   direct proofs), as `checkFull` uses (`accountReceive.ts:747`); in practice u is byte-equal to the
   derived update, an exact original.
6. **Cuts (11).** Peer cuts read peer state, equal in R and S, and the same census: identical. For
   the own cut (position p, link l): the conflict check is (3); the self-stream comparison reads
   only the census and the earlier checkpoint cuts, identical; the fold mark is computed from the
   same `known` (below). For `known`: every source the complete pass can consult (prefix,
   starting point, retained receipt, earlier cut) is also in S, with the same link, because V's
   own complete check compared each with the accepted chain (`accountSyncState.ts:81-86`) and the
   self stream check fixes an earlier own cut to the chain link (`inboundLedger.ts:417-433`). S adds
   only links of accepted positions after the origin, which equal the chain link: an accepted
   head's link is recomputed from its subject and predecessor (`positionDecision.ts:262-263`), and
   the retained envelope must be this device's own (`accountSyncState.ts:9-16`, `:23-24`). So where the
   complete pass knows a link, the continuation knows the same; where the continuation knows more,
   it can only refuse more (and fall back). On a reduced device the own frontier is the origin
   (`localBaselineReplay.ts:817-832`); S adds nothing at or below it, so the fold mark is equal.
7. **Projection after the cut (12).** Final cursor, starting point, retained map and conflict flag
   are equal (max and set operations commute; worked through in the record's README). The
   complete pass re-checks each accepted own position at or below A against a cursor or starting
   point the cut moved to p ≤ A; the continuation checked the same link through `known` in (6).
   For p > A neither checks a position. The sync-state check: the continuation's observed cursor
   is never lower than the complete pass's, and the check only refuses more as the cursor rises;
   retained positions at or below A were checked in V with the same envelopes.
8. **Indexes (13).** Witness and last epoch extended by h; nothing else changes.

### 4.3 What is re-read, what is carried, and the cost

Re-read: the two new rows; the installation's decryption, signatures and re-encoding (the same
work `installHistory` did just before the commit, `accountReceive.ts:2164-2172`); the derived
update's coverage (an exact original); the cuts, including the own stream rebuilt from every own
spool and delivery row (`inboundLedger.ts:419-427`); the sync-state check over the retained map.
Carried: every old row's verification, every receipt, every own position's signatures and
coverage. Cost in new rows: constant. Cost in history size: linear but cheap (array copies of the
census, the own-stream rebuild, one SHA-256 per own position up to the cut, a pass over the
retained map); no signature or coverage proof per old row. Measured in section 5.

### 4.4 What stays on the complete check

Cold open (no verified view); the periodic reference audit (`accountReceive.ts:967-1000`), which
compares the extended view with a complete check and closes the owner on a mismatch; every
fallback (a refusal while an installation was added, a changed or reordered old row, a context
change); own-publisher receipts; the delivery proposal check. After a resume the first load is a
complete physical read of every sealed row (phase 545, `contentStore.ts:687-712`); the semantic
check that follows extends the verified view today for any appended row, and would for an
installation too. Optional, not required for the equality: mark the audit due after an extended
installation so a complete check runs soon in maintenance, off the input path.

### 4.5 Crash and concurrency at each point

Before the commit nothing changes. The commit is one transaction (`accountReceive.ts:2241-2258`).
Between the commit and the readback, a crash leaves the installation durable; reopening is a cold
open, a complete check, as today. During the readback the storage queue is held and
`verified.verify` refuses a concurrent call (`verifiedRecords.ts:167`); an interruption propagates
(it is not turned into a fallback). A refusal on the continuation falls back inside the same task;
a refusal of the complete check closes the owner (`accountReceive.ts:2268`), as today. Phase 591's
prepared handoff changes only when the page applies the update, after the readback.

### 4.6 What a failure of the argument would look like

A wrong carried value shows as an accepted readback whose view differs from a complete check.
The periodic audit compares the observable view (not the indexes) and closes the owner on a
mismatch; cold open re-checks everything. The prototype's comparison is stricter: it also compares
the indexes and every error message.

### 4.7 Recorded decisions this would amend

- 2026-10-09, ordered editor installation (`docs/account-history-management.md:402-404`): "The
  native owner decrypts/validates it, commits its update, evidence and completeness witness in one
  strict IndexedDB transaction, cold-checks the new state, then promotes the update into the
  editor." The order (commit, check, promote) stays; "cold-checks" would become "checks the new
  state, extending the verified view or, on any refusal, cold-checking it".
- 2026-10-10, incremental ledger eligibility (`docs/performance-experiments/2026-10-10-incremental-account-ledger/README.md:75-77`):
  "An old-row change, insertion below the tail, noncontent deletion, history installation or
  unsupported transition falls back to full verification." "history installation" would be
  removed for the two verifying owners.
- 2026-11-04, patch 405 (`decisions.md:7288`): "Reuse the same raw capture, preserve
  own-publisher/history fallback, and count the fixed-header extent before expansion." and
  2026-11-27, phase 567 (`decisions.md:8849`): "**Unchanged:** ... own-publisher and history
  fallbacks, ...". The history fallback would end for an appended installation; the own-publisher
  fallback stays.
- Not amended: 2026-10-12 warm-load window (`decisions.md:4472-4485`, "Full verification remains
  mandatory at acquisition and before reuse after hidden/frozen-page resumption"), as implemented
  by phase 545 (`decisions.md:8526-8528`), because the readback after a resume still begins with
  the complete physical read; 2026-10-13 immediate final authority (`decisions.md:4499`, "all
  receive-commit/readback checks"), because every check still runs on the new rows or through the
  carried view under the invariant; phase 187 (`decisions.md:6042-6049`, "an old observation
  callback expires"), because the carried view is the owner's adopted verified view, not a
  preparation observation; phase 550 (`decisions.md:8553`, "the replay of a committed installation
  relies on the checks made at installation"), unchanged.

## 5. Evidence

The prototype is the change in 4.1, applied at build time to the product files by a Vite plugin
(the record's `vitest.config.ts.txt`); nothing on disk changed. Two probes compare it with the
complete check as the reference.

- **Unreduced** (`readback.probe.ts.txt`): a replica of `validate`'s `checkFull` and continuation
  (as `test/ledger-real-size/ledger.real-size.ts` replicates them), on ledgers generated with the
  real-crypto membership fixture: own positions, binary range receipts, legacy receipts and earlier
  installations interleaved. Each case opens the ledger, appends an installation as
  `installHistory` writes it, possibly faulted, and reads back; the reference is a fresh owner's
  complete check of the same rows. 275 cases on ledgers of 140 to 260 records (four shapes) and
  163 on ledgers of 1,400, 6,400 and 15,000 records: **438 agree, 0 disagree**, comparing the
  verdict, the error class and message, the observable view and the continuation indexes. 75
  continued, 183 fell back, 180 took the complete check (an old row changed, or an own-publisher
  receipt was among the added rows).
- **Own-publisher receipts** (added at review): in the history before an installation they
  continue with it and agree; among the added rows (with the installation or alone) the
  continuation still returns nothing and the complete check runs, so that fallback is unchanged.
- **Receive-side stream conflicts** (added at review): a peer's or this device's own stream in
  conflict before a v2 or v1 installation; both checks refuse with the same error.
- **Reduced** (`reduced.probe.ts.txt`): a real content owner on fake IndexedDB, reduced by the
  product's removal, warm loads; the installation committed by `appendInbound`; the reference is a
  forced full read (the complete baseline replay). **11 agree, 0 disagree**, including three
  installations that make the fold due.
- **Faults** (56 kinds unreduced, 11 reduced): every kind the brief lists, at the positions that
  matter; the list is in the record. The counter is recomputed over faulted rows, so the
  complete check must find each fault in the rows.
- **Wrong variants**: 13, each carrying over too much (the installation not processed, its epoch
  rules, the fallback, the projection after the cut, the cuts, the update's coverage, the
  installed-history chain, the witness step, the event list, the index epoch, the own-stream
  check, and two from the coordinating session's review: no conflict precondition, own-publisher
  receipts continuing). **All 13 are caught**, each by at least four cases. Without the
  precondition, a v2 installation after a conflict is still refused by the per-cut conflict check
  (`inboundLedger.ts:402`) and falls back; only a v1 installation, which has no cuts, shows the
  precondition missing.
- **Timing** (node, readback only): 100 against 19 ms at 1,400 records, 460 against 88 ms at 6,400,
  1,100 against 206 ms at 15,000; on a reduced device of 1,722 records 533 against 54 ms.

## 6. Options

1. Nothing beyond phase 591: typing is freed; sync waits behind each install's storage task.
2. Build this design: about a fifth of the readback in node remains; four recorded lines amended;
   needs a security review.
3. Build it and mark the reference audit due after each extended installation.

My recommendation (the builder's, not a decision): option 3, after phase 591 lands.
