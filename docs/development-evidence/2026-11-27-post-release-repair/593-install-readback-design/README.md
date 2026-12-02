# Phase 593 — the readback after a history installation can extend the verified view: designed and prototyped, not built

Base: `b67fa9565` plus the six waiting patches (583-590 records, 584, 586, 589, 590, 588). Worktree
`/Users/thomasingalls/Code/done/.claude/worktrees/agent-a47f69c291eb34d56`. No product or test
file changed. Added: [the design](../../../account-install-readback-design.md) and this folder.

**Outcome.** A design exists that meets the operator's bar in all the evidence gathered. The
readback after an installation extends the ledger continuation over the two new rows; while an
installation is among the added rows, any refusal falls back to the complete check, which then
gives the verdict and the error. In a generated comparison against the complete check
(438 cases on unreduced ledgers of 140 to 15,000 records and 11 on reduced devices) the two
agreed on every verdict, every error message and every adopted view, indexes included. All 13
wrong variants were caught, two of them the coordinating session's. Node readback, today against the prototype: 100 against 19 ms at 1,400 records, 460 against 88 ms at 6,400, 1,100 against 206 ms at 15,000; on a reduced device of 1,722 records 533 against 54 ms. **Not built, not approved**; it
amends four recorded lines (design section 4.7).

## Answers in brief (the design has the detail, with file and line)

1. **What the complete check verifies** (design section 1): fourteen checks in three groups; the
   group that can go wrong is how the installation changes older rows (conflict precondition,
   previous installed history, each cut against what the stream knows, the fold mark, and the
   self-receive projection re-checked against the moved cursor).
2. **The continuation's invariant** (section 2): a view equal to `checkFull`'s for the verified
   rows under the same context; appends re-read only added rows. No written equivalence argument
   existed; it rests on cold open, the audit (`accountReceive.ts:967-1000`) and tests.
3. **Why installations stayed on the complete check** (section 3). Set on 2026-10-10 in one
   sentence of the incremental-ledger record (`README.md:75-77` there); kept by patch 405 and
   phase 567 (`decisions.md:7288`, `:8849`). **No reason is recorded.** Mine: an installation, like
   an own-publisher receipt, changes this device's own receive state, which the self-receive
   projection also changes, and the continuation applies them in the other order.
4. **The design** (section 4): opt-in acceptance of an installation row, for the two verifying
   owners only; fall back on any refusal. Peer cuts read only peer state; every own-cut link the
   complete pass knows, the continuation knows and it is equal, so it can only refuse more, which
   falls back. Stays complete: cold open, the audit, every fallback, own-publisher receipts.

## What ran

Every run over a few seconds held the shared lock; eleven short smoke runs did not (`runs.txt`).
Prototype `vitest.config.ts.txt` (build-time rewrite of `incrementalAccountLedger.ts`,
`localBaselineReuse.ts`, and, for variants only, `inboundLedger.ts`); probes `readback.probe.ts.txt`
(a replica of `validate`, as in the real-size case) and `reduced.probe.ts.txt` (a real owner on fake
IndexedDB; reference: a forced full read). In `scripts/proto593/` only during runs. Node 26.

**The comparison.** Each case: open the ledger (a complete check), append the installation as
`installHistory` writes it (the derived update, then the record; one witness step), possibly
faulted, read back; reference: a fresh owner's complete check of the same rows. The counter is
recomputed over the faulted rows, so the complete check must find each fault in the rows
themselves. Case kinds (56 unreduced, one the existing-behaviour case; 11 reduced; names in the
logs): old rows changed (five kinds, three places), missing, duplicated, reordered; the new update
missing or changed; the record twice, before its update, filed as outbound; replayed, forged
(reader, baseline, head, epochs), regressed and forked installs; damaged ciphertext and signature;
own and peer cuts that do not match the rows; an uncertified publisher; content a snapshot lacks;
wrong witnesses; a refused own position; delivery conflicts; v1 installs; own-publisher receipts
before, with, after and without an install; peer and own stream conflicts; reduced frontiers.

| Set | Compared | Agree | Continued | Fell back | Complete check (old rows changed) | Both accept / both refuse, same error |
|---|---:|---:|---:|---:|---:|---|
| Unreduced, 140-260 records (4 ledger shapes) | 275 | 275 | 49 | 121 | 105 | 89 / 186 |
| Unreduced, 1,400 / 6,400 / 15,000 records | 163 | 163 | 26 | 62 | 75 | 46 / 117 |
| Reduced, 89-91 records | 11 | 11 | 6 | 5 | 0 | 6 / 5 |
| Control, prototype off (today; before the review cases) | 232 | 232 | 0 | 0 | 232 | |

The installation after a delivery conflict is the case the fallback exists for: the complete check
accepts it, the continuation refuses it, the fallback gives the complete check's verdict. The
small set was re-run after review (`review-compare-small.txt`); the real-size set was not, because
the cases added (own-publisher receipts, stream conflicts) depend on the order of rows, not on
history size.

**Own-publisher receipts** (added at review). In the history before an installation they take the
continuation path with the installation and agree (four ledgers). Among the added rows, with the
installation or alone, the prototype returns nothing (`incrementalAccountLedger.ts:362` unchanged)
and the complete check runs; an own receipt filed after the installation is refused by both
("Inbound verification refused: prefix": the cut moved the own cursor past it). The own-publisher
fallback stays exactly as it is.

**Wrong variants** (each carries over too much; one full pass on the review probes):

| Variant | Unreduced disagreements (of 275) | Reduced (of 11) | Caught by |
|---|---:|---:|---|
| `skip-install-event`: the installation is not processed | 142 | – | honest views differ; forged, damaged, duplicated installs accepted |
| `no-epoch-check`: no epoch rules for the record | 4 | – | an installation at the previous membership's epoch, after an adoption |
| `no-fallback`: refusals stay the continuation's | 20 | 0 | after a delivery conflict (complete check accepts); other messages for the witness and epoch faults |
| `no-final-self-receive`: no projection after the cut | 4 | 0 | own cut at a refused position accepted |
| `skip-cuts` | 76 | 7 | every cut's view differs; wrong own links accepted; fold mark missing |
| `skip-install-coverage` | 8 | 1 | a missing or changed update accepted |
| `no-install-chain`: no previous installed history | 14 | 1 | duplicated, forked, regressed and replayed installs accepted |
| `carry-witness`: the record does not extend the witness | 57 | – | indexes differ; a wrong witness accepted |
| `events-lack-install`: the record is not an event | 49 | – | census differs |
| `stale-index-epoch`: the last epoch is not updated | 4 | – | indexes differ after an adoption (the observable view alone would not show it) |
| `skip-own-stream-check` | 8 | – | own cut beyond what was sent, or with a wrong link at an unaccepted position, accepted |
| `skip-conflict-precondition` (review, coordinator's) | 8 | 0 | a v1 installation after a peer or own stream conflict accepted; a v2 one still falls back, at the per-cut conflict check (`inboundLedger.ts:402`) |
| `own-publisher-continues` (review, coordinator's) | 4 | 0 | an own-publisher receipt appended alone, lagging the decisions: the continuation refuses ("prefix") what the complete check accepts |

**Timing** (node, `final-timing.log`; the readback only, the same owner opened on the same rows; three runs each):

| Records | Own / peer positions | Today: complete check, ms | Prototype, ms |
|---:|---|---|---|
| 1,402 | 120 / 496 | 101, 100, 95 | 19, 18, 20 |
| 6,399 | 560 / 2,200 | 468, 451, 460 | 87, 88, 91 |
| 14,999 | 1,300 / 5,240 | 1,104, 1,079, 1,100 | 215, 206, 205 |
| 1,722, reduced (`review-reduced-prototype.txt`) | | 533 (forced full read: the baseline replay) | 54 |

"Today" is the complete check with the owner's warm memo, which is what the readback runs now; the
phase 588 browser figures for the same step were 0.44 s at 1,400 records, 0.9 s at 6,400 and 2.1 s
at 15,200. What remains grows by about 14 ms per 1,000 records: the census copies, the own-stream
rebuild for the own cut, and the pass over the retained map. The installation's own verification
is in both columns.

## Found and left (not part of the design)

- **The coverage proof accepts a saved update whose text differs under the same Yjs identifiers**
  (`coverage-note.probe.ts.txt`, `coverage-note.log`): "peer text" saved as "peer tdxt" is
  "covered". The same in both checks, so the comparison's changed old content rows are accepted by
  both. Storage seals every row with authenticated encryption, so the ledger check's input is
  already authenticated; I classed this as outside the ledger check's job, not a miss, and did not
  stop. The coordinating session should judge that classification first.
- **The existing continuation refuses a peer receipt after a delivery conflict that the complete
  check accepts** (`ordinary-receipt-after-delivery-conflict`, reproduced in all five ledgers that
  had it). Backlog text in `for-backlog.md`.
- A cut below a reduced frontier with a wrong link is accepted by both checks (fold due): the
  replay relies on the checks made before the commit, as phase 550 decided (`decisions.md:8553`).
- On a joined device without adopted membership `checkFull` applies no epoch boundary
  (`accountReceive.ts:776-795`) while the baseline replay does (`localBaselineReplay.ts:296-305`).
  Read only; not tested (the fixture is an original device).

## Decided without asking

The fallback on any refusal (rather than matching each error); counters recomputed over faulted
rows; the reduced comparison at small sizes plus one 1,722-record timing; the adoption cases to
give two variants a case that can see them; at review, v1 installations after a conflict and an own receipt appended alone, for the same reason; no browser lab run (phase 591 is changing the same
path, and the lock was busy with timed runs).

## Not established

A browser or phone timing; the readback inside the real owner (the unreduced comparison uses a
replica, as the real-size case does); reduced devices at real size beyond one timing; own-publisher
receipts as binary range receipts (only legacy single-position ones were written) and on reduced
devices; a joined device; a second rotation generation; what the storage hold becomes with phase
591 in place. Three fault forms were not built, the fixture refusing them, and are skipped in the
logs: an installation whose record epoch is below the tip, signed at that epoch, on a ledger
without an adoption ("History checkpoint publisher cut changed"; the same check is built after an
adoption, `adopted-install-at-old-epoch`); an own cut at zero on ledgers with an earlier
installation, built on one ledger of seven at small and none at real size ("coverage moved
backward": a checkpoint's cuts never move back); a wrong own link at the own-receipt prefix on one
ledger of four (same reason). The argument is read and generated-tested, not proved by a tool.

## Options for the operator

- **Nothing beyond phase 591.** Typing is freed; sending and receiving wait 0.6 to 4.2 s behind
  each install (phase 588), the readback's share of that growing with saved records.
- **Build this design** (about 45 lines, three files, tests from this comparison). In node the readback
  falls to about a fifth (a tenth on the reduced device); the installation's verification and the own-stream rebuild remain.
  Amends four recorded lines. Needs the operator's approval and a security review.
- **Build it with the audit marked due after each extended installation.** Same, plus one
  complete check soon after, in maintenance, off the input path.
- **Recommendation (mine):** build it with the audit marked due, after phase 591 lands, and add
  the delivery-conflict continuation repair as a separate small phase.

## At review

By the coordinating session, 2026-11-29. Nothing is built; no product or test file changed, and no prototype file is left in either working copy. **This is not a security review.** The design is for the operator and for their Codex review.

**The bar,** from the operator's words of 2026-11-29 ("I really don't want to interrupt typing *and* I don't want to give up security, integrity, correctness"): a cheaper check counts only if it accepts and refuses exactly what the complete check does.

**Recounted** from the builder's raw logs with a script of my own (`review-recount.py.txt`), not its summarizer. First hand-back: 232 small and 163 real-size cases agreeing, 11 reduced. Second: 275 small. In every log, no case where the prototype accepts and the complete check refuses; every case both accept has an equal view and equal indexes; every case both refuse has the same error. The only disagreement lines are the existing-behaviour case, which the builder reports and keeps out of the count.

**Own wrong variants,** three, run against the builder's small comparison in the main working copy (`review-own-variants-first.txt`):

| Variant | First comparison | After the builder added cases (`review-own-variants-second.txt`, my run) |
|---|---|---|
| An installation row continues whatever kind it was filed under | caught, 4 cases | not run again |
| The continuation does not refuse an installation after a receive-side stream conflict | **not caught**, 0 of 232 and 0 of 11 | caught, 8 of 275 |
| With installations on, the device's own receipts continue too | **not caught**, 0 of 232 | caught, 4 of 275 |

So the first comparison could not see two ways of carrying over too much. It had no installation after a conflicted incoming stream, and no history holding the device's own receipts. The builder added both; nothing new disagreed. What the second one showed is worth knowing: only an installation without cuts (the older v1 form) exposes a missing conflict check, because with cuts the per-cut check refuses first.

**Read:** the design; the owner's continuation closure and its audit (`accountReceive.ts:885-1000`); the installation's branch of `verifyInboundLedger`; the coverage check the first finding below points at. I followed the argument of section 4.2 and found no step I could break, but I did not re-derive it line by line. It is an argument read in code and tested by generation, as the design says.

**Two findings that exist today, apart from this design. Both go on the Codex list.**

1. **The complete check compares identifiers, not text.** A saved change counts as covering a received one when applying the received one to the saved document changes nothing, and Yjs ignores an item whose identifier it already holds. So a saved change whose text differs under the same identifiers passes (`inboundLedger.ts:631-664`; the builder's probe: "peer text" saved as "peer tdxt"). Saved rows are sealed with authenticated encryption, so this cannot come from the disk without the device's key. I agree with the builder that it is not a miss of the ledger check as designed, and that it is the same in both checks. It is the same property the coordinating session raised on 2026-10-31 about identifiers at admission. The operator should know it; whether the ledger should also compare bytes is theirs to decide (COVERAGE-SAME-IDENTITY).
2. **After the service refuses a position it had accepted, the quick check refuses a later incoming change that the complete check accepts,** and the owner closes where reopening would succeed (LEDGER-CONTINUATION-DELIVERY-CONFLICT). Reached only after a contradiction by the service.

**For the operator.**

1. **Nothing here is approved or built.** It is a design, with evidence, for a decision after the install fix (phase 591) is settled.
2. **What it would buy:** the re-check after an install at about a fifth of today's time in node (1,100 ms to 206 ms at 15,000 records), so sending and receiving wait that much less behind each install. The install's own verification and one pass over the device's own positions remain.
3. **What it would cost:** it changes four recorded lines about when the complete check runs. The complete check still runs at every cold open, in the periodic audit, and whenever the quick check refuses.
4. **What the evidence is not:** a proof checked by a tool; a browser or a phone; reduced devices at real size (one timing); a device that joined later; the real owner on the unreduced path (the comparison uses a replica of its check, as the existing real-size test does). Three fault forms could not be built by the fixture and are listed under "Not established".
5. **My recommendation, if you want it built:** as the builder says, after phase 591 is settled and with the complete check marked due soon after each such install; and the comparison becomes a permanent test first.

**Files added at review:** `review-sha.txt`, `review-recount.py.txt`, `review-own-variants-first.txt`, `review-own-variants-second.txt`. `for-backlog.md` and `for-decisions.md` are kept as the builder wrote them; the backlog text is merged into `docs/product-backlog.md`.

## After Codex's review (2026-11-29)

**The design needs revising before it is built.** Codex found a store the prototype refuses and the complete check accepts: compaction replaces old rows in the same change that adds an install, the store gets shorter, the prototype looks for the install past the old length, and the fallback never runs. The comparison here had no such case, and neither had the coordinating session's variants. Codex's correction: take the quick path only for an unchanged prefix followed by exactly the two expected rows; anything else goes to the complete check first. See [phase 595](../595-codex-review-2026-11-29/README.md).
