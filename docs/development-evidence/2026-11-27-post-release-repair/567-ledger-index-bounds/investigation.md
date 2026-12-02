# Phase 567 — the sending investigation's report (567i)

Filed by the coordinating session at review, on 2026-11-27. This is the investigating agent's final report as it was handed back, unchanged below the line. The agent could not save it itself: a subagent's write of a report file is refused here. The agent then asked the coordinating session to save the file for it; the coordinating session did not do that at the agent's request, told the operator, and files the text here as the reviewer's own record-keeping, as it did with the reduction diagnosis in phase 564.

The investigation ran in its own worktree at `49b41e631`, on generated test accounts only, and changed no product code. Its recommendation (option A) was put to the operator, who answered "i agree with this"; phase 567 builds it. Its lab sources are filed beside this file (`lab-*.txt`). The scratch paths it names are on the Mac it ran on and are not kept.

---

## Summary for a non-specialist

**What is slow.** A device verifies its saved history in one of two ways:
- **Normally**, it keeps a small set of indexes and checks only the records each change adds.
- **Past a fixed size**, it drops the indexes. That happens past 32,768 saved records, past 32 MiB of them, or past 32,768 received positions or source frames. From then on, every change re-checks the entire history.

Each sent card makes six separate storage changes. In this mode each one is a full re-check, and two more full re-checks of the delivery records run before writing. That is eight passes over the whole history per card.
- **Measured in the real app** (14,402-record test device, limit forced down to 8,000): a card took 8.6 s to be accepted instead of 1.2 s. That is exactly six full checks of about 1.04 s each, plus two delivery re-checks of about 0.65 s each.
- **Each pass grows with history.** In a Node copy of the same verification code, a card cost 16 s of verification at 36,000 records and 34 s at 72,000, against 0.9 s and 2 s with the indexes.
- **The browser runs this part about 1.8 times slower than Node**, so on this Mac I estimate about 30 s per card at 36,000 records and about a minute at 72,000.
- **A second delay on top:** in this mode the device also stops sending new cards whenever a history reduction attempt runs, until the attempt saves or finishes. In my lab run one card waited 20.1 s for this.

**Why the limit exists.** It was chosen on 2026-10-10 as a precaution, so that "an additional unbounded cache" would not grow without limit. It was never measured.
- It plays no part in whether verification is sound. The indexes are a cache of what a full check already proved.
- Every open still runs the full check, and a background full re-check still compares the result every 256 new records or every 5 minutes.

**What it protects: almost nothing (measured).**
- The indexes take about 0.65 KB per own sent position: 2.4–2.6 MiB at 36k records, 5 MiB at 72k, 10 MiB at 144k.
- That is about 1% of the memory the device already holds to verify its history (about 280 MiB at 36k in the Node copy).
- Building them at open takes 3–6% of the open's check.

**Where real limits sit (measured, Node).** None of these depends on the index limit, and only local reduction brings any of them down:
- **Memory held to verify the history:** about 8 KB per record, 1.1 GB at 144k.
- **The check at open:** 8 s at 36k, 17 s at 72k, 35 s at 144k.
- **The remaining per-card cost with indexes:** it also grows with history.

**Second cliff right behind the first.** The live desktop's records average about 900 B (phase 564's figure), so 35,379 records is about 31.8 MB, just under the 32 MiB byte limit. Raising only the record count would buy about 2,000 records.

**Options**

| Option | Per card at 36k records | Per card at 72k records | Memory cost | Verification risk | Change size |
|---|---|---|---|---|---|
| **A. Remove the limit and its byte, source and logical-row twins; replace with nothing** | 0.84–0.98 s (Node); est. 2.2–3.0 s in the browser | 1.94–2.06 s (Node); est. 4.5–6.7 s | +2.4–2.6 MiB / +4.9–5.2 MiB | None: no check is removed | Small: ~20 lines, 4 tests restated, 5 decisions amended |
| **B. Keep the limit; one full check per card and no pausing** | est. 6–7 s | est. 12–14 s | none | Either a protocol change, or skipping re-verification of the device's own writes (a real weakening) | Large |
| **C. Partial or lazy indexes** | no better than A | no better than A | at most a few MiB saved | none | Moderate, no benefit |
| **D. Fewer records per sent position** (7 today, envelope stored twice) | constant-factor gain only | constant-factor gain only | — | Stored and wire format | Large |

Under A, the pause-sending behaviour stops on these devices automatically, because it only engages in the full-check mode.

**Recommendation:** A first. Then re-observe the desktop. Then the queued send-path work (SEND-FURTHER) to trim the cost that still grows with history. Local reduction stays the real bound on memory and open time.

---

## 1. Mechanism (read from code, then measured)

**Gate** (`src/crdt/incrementalAccountLedger.ts` at `60413e4c8`):
- Constants: `INDEX_MAX_ROWS = 32768` and `INDEX_MAX_BYTES = 32 MiB`, lines 94–95.
- `accountLedgerIndexBounds` (lines 100–117) counts physical rows plus each receipt's extent − 1. Range receipts therefore count each received position. The phone's 32,644 physical rows may be closer to the bound than 124 rows, or already past it; not observed.
- `indexVerifiedLedger` refuses at lines 223–230 (extents without a proof-byte observation, counter v ≠ 2, rows, raw bytes) and at 239 (sources over 32,768).
- The continuation refuses at 331–363 (the same checks, plus cumulative logical work of the added rows) and at 438.

**Drop and fallback:**
- `checkFull` (`accountReceive.ts` 727–869) builds indexes at 846–858 or leaves them out, and sets `adoptedIndexes` at 862.
- The extension closure (878–950) gets `undefined` from `extendAccountLedger` when `previous.indexes` is absent. `verified.verify` (`verifiedRecords.ts` 222–226) then runs `checkFull`.
- After an extension, 929–933 re-checks the bound and deletes the indexes if it is exceeded.
- `ledgerHints.settle(..., !adoptedIndexes)` (1005–1008) publishes `fullCheck` (`ledgerHints.ts`).

**Why six per sent position** (read from code; the count is measured):
- Every carrier load whose rows changed calls `validate`: `contentStore.ts` 545–548 (full read) and 644–655 (warm path), wired through `accountCapture.ts` 247–258.
- A sent position commits 7 rows in 6 storage steps. The browser trace in r12 shows 14402 → 14404 → 14405 → … → 14409:
  1. Admission: update and source capsule.
  2. Position.
  3. Attempt.
  4. Envelope (`accountEnvelopePreparation.ts` 131–150).
  5. Submission (`accountDelivery.ts` `persist` 200–257, called from `prepareSubmission` 394–449).
  6. Response (`record` 258–296).
- The next load after each step validates the new rows. With no indexes, that is a full check each time.

**Two more passes per position** (read from code, measured):
- `persist`'s `beforeCommit` (`accountDelivery.ts` 219–244) runs `verifyProposed` (`accountReceive.ts` 3320–3392). That clones the whole verified view (3328) and tries `extendAccountLedger` (3374).
- Without indexes the extension is refused, and the fallback is a fresh census of every row plus a complete `verifyDelivery` (235–243). This happens for the submission and again for the response.

**What a full check costs** (measured, Node, 36k records, warm memo; per check about 2.05 s):

| Stage | Time |
|---|---|
| Census (parsing every row) | 0.86 s |
| `verifyDelivery` | 0.55 s |
| Inbound | 0.18 s |
| Self-receive | 0.17 s |
| Witness | 0.06 s |
| Successor and spool (memoised signatures) | about 0.06 s |

- **Proposal fallback**, each: census 1.06 s plus delivery 0.55 s.
- **Cold check at open:** about 8.4 s, of which inbound (signature checks of 4,000 receipts) 3.0 s and delivery 2.4 s.
- **Growth:** linear in record bytes from 14k to 144k records.

**Why a reduction attempt parks a card:**
- The owner reports `hold: ledgerFullCheck() && stable()` (`accountReceive.ts` 4220–4222). The hold is read by the sync scheduler (4376).
- `automaticLocalRetention.ts` sets `holdSince` when a due attempt starts (459–476) and exposes `{send: true}` (681–691).
- The send lane then returns `held` before allocating a new envelope (`accountSyncDriver.ts` 320–324, 644). Persisted submissions still go out.
- The hold lasts until one of these:
  - the reduction completes;
  - the budget lapses: max(5 min, measured need) (lines 37, 322–328). Since phase 564 it grows without a ceiling before the first save for an attempt nothing has cut (424–441);
  - an outcome closes the window.
- Input that cuts the attempt keeps the window, with a non-growing budget (592–623).
- The window can re-engage after a 60 s yield on any new history key. The key includes the record count, so every sent card makes a new key.
- **Measured:** in the release-build lab run with the bound forced, the first measured card took 20.1 s while reduction attempt 1 ran and completed (9.7 s). That run overlapped another agent's tests. Afterwards the reduced device sent in 0.6 s. Phase 564's p13 measured 23.8 s.
- **Not reproduced:** in a second run that sent continuously, no attempt started, so nothing was parked.

## 2. Origin of the bound (git, decisions, records)

- **Introduced 2026-10-10**, commit `4500d9b61`, `docs/performance-experiments/2026-10-10-incremental-account-ledger/`.
  - `README.md` 105–110: "Additional indexes are limited to 32,768 rows, 32,768 source frames and 32 MiB of input… not a bound on total application memory".
  - `protocol.md` 65–66: "avoid adding another unbounded store-sized byte cache".
  - Chosen, not measured. The experiment ran to 2,320 edits and says index heap and retained-cache bytes "were not measured".
- **Phase 401** (decision 2026-11-04, `decisions.md` 7257): kept the "existing ceilings" and added logical-work and owned-byte checks at the same numbers. Its record says "there is no RAM claim".
- **Phase 405:** added the cumulative expanded-work check before decoding.
- **Phase 515** (2026-11-07, line 8366): "do not lower the bound". **Phase 516:** no fallback through a 3,072-position workload.
- **Phase 538** (2026-11-11, line 8493): removed the retained-byte refusal. That refusal had caused the earlier 4–5 min per position. It kept the row, logical and raw-byte bounds "exactly as they are", and noted that it would not help a device past 32,768 rows.
- **Phase 554** (line 8579): the gate became the row bounds alone.
- **Role in verification:** none. Decision 401 says "Overflow removes only semantic indexes; exact full-reference validation remains."

## 3. Measurements

**Node replica (measured).**
- **Method:** a vitest probe that reproduces `validate` for the composed worker owner with incremental ledger and shared record ownership. It uses the same verified-records cache, memo and coverage, the same `checkFull` stages and index build, the same continuation, and the `verifyProposed` path with its fallback for submissions and responses.
- **Data:** real signed rows from a copy of `memberFixture`, one persistent Yjs document per device. An own position is 7 rows of about 3,990 B; a received position is 2 rows of about 4,960 B, legacy v1 receipts.
- **Modes in one process:** bound lifted ("indexed") or forced to 0 ("full").
- **Host:** this Mac, Node 26.13.1.

| Records (own / received) | Raw MB | Open: full check incl. index build | Index build at open | Index memory | Retained owner state after open | Per sent position, indexed | Per sent position, full | Per full validation (median) | Repeats |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| 14.4k (2,000 / 201) | 9.0 | 2.3–2.6 s | 0.16 s | 1.35 MiB | 79 MiB | 0.25–0.28 s | 4.3–4.8 s | 0.58 s | 1 process × 3 sends |
| 36k (4,000 / 4,000) | 35.9 | 8.3–8.8 s | 0.33–0.35 s | 2.36–2.58 MiB | 281 MiB (278 without indexes) | 0.84–0.98 s | 15.8–16.7 s | 2.04–2.19 s | 4 processes |
| 72k (8,000 / 8,000) | 71.8 | 16.2–17.2 s | 0.64–0.65 s | 4.92–5.18 MiB | 564 MiB | 1.94–2.06 s | 32.7–35.1 s | 4.2–4.5 s | 2 processes × 2 sends |
| 144k (16,000 / 16,000) | 144.0 | 33.4–39.3 s | 1.19–1.21 s | 9.99–10.27 MiB | 1,128 MiB | 4.9–6.1 s | 78.0–80.8 s | about 10 s | 2 processes × 2 sends |

- **Per-position figures** are verification work only. They exclude network, warm loads and the other unchanged-load work.
- **Index build** measured separately with a fresh rebuild came to 0.17 / 0.55 / 1.03 / 2.05–2.12 s.
- **Correctness at size**, indexed path past every bound (`CHECK=1`; 36k with 2 received pages added incrementally, 72k, 144k):
  - the extended view equals a fresh full replay (`sameAccountLedger`);
  - received pages extend with 0 full checks, at 160 ms each at 36k;
  - a changed old envelope row is refused through one full check, not skipped.
- **Overlaps** with another agent's short vitest batches (the "others" counts are in `index.txt`):
  - `r36k` overlapped a batch throughout; its results are within 3% of the clean `s36k`;
  - `f36k` overlapped at its start;
  - `r72k` and `s144k` overlapped near their ends;
  - `r144k` overlapped at start and end;
  - repeats agree within the ranges shown.

**Packaged browser app (measured).**
- **Method:** the phase 554 send-cost harness in its measure step, on a copy of the 565i seed `snap-2000` (14,402 rows). Build flags as released plus `VITE_ACCOUNT_LEDGER_PROFILE=1`; the bound was forced through a lab knob set in the Worker. 1 warm-up and 5 sends per run.

| Run | Edit to accepted | Local time per send | Full checks per send | Proposal checks per send |
|---|---|---|---|---|
| Indexed, release build | 1.29–1.50 s | median 0.97 s | 0 | 2, 194 ms total |
| Indexed, reduction off | 1.23–1.24 s | 0.90 s | 0 | 2, 168 ms total |
| Forced to 8,000, reduction off | 8.58–8.93 s | 8.26 s | 6 (6,236 ms) | 2, 1,281 ms total |
| Forced, release build, repeat | 8.77–9.30 s | — | 6 | — |
| Forced, release build, first run | first card 20.1 s (parked while reduction ran) | then 0.6 s, reduced | — | — |

- The indexed runs adopted 6 extensions per send.
- The two forced release-build runs overlapped another agent's batch; load reached 12 in the first.
- **Calibration at 14.4k:** browser and Node cold opens are equal (2.4 s in r11 against 2.3–2.6 s). The browser is about 1.8 times Node for warm full checks (1.04–1.25 s against 0.58 s) and about 1.86 times for the full-mode verification total.
- **Browser figures at 36k and 72k in this report are estimated:** Node × 1.8–1.9 for the full mode. For the indexed mode, the 14.4k browser figure scaled by record count (low end) and by the Node verification growth (high end).
- **Why not a browser seed at 36k:** growing one would take more than 70 minutes at 1.3–3 s per position, so per your rule I used Node scaling.

**Prototype of A on the existing unit cases** (not a timing): with the bounds lifted, 4 of 48 cases in 8 ledger test files fail, exactly the 4 that pin 32,768 or 32 MiB:
- two in `accountLedgerIndexBudget`;
- one in `accountLedgerCloneBudget`;
- `inboundAppendIndex`'s "expanded work exceeding 32768".

With the bounds restored, those 3 files pass 23 of 23.

## 4. Options in detail

**A. Remove the cumulative bounds on the indexes.** That means rows, raw bytes, logical rows and sources.
- **Keep:**
  - the structural conditions: counter v2, the proof-byte observation for extents, `LEDGER=reference`;
  - the per-receipt limits that already bound the work of each append: `READ_COUNT_LIMIT` = 8 entries checked from the header in `inboundRecord.ts` 189–208, and `INBOUND_RECORD_LIMIT`.
- **Replacement:** none needed. The indexes are about 1% of the state, and building them is 3–6% of a check the device already runs at open. Any device that can hold its verified view can hold its indexes. If a guard is wanted anyway, the only honest form is "if building them throws, use the full check this turn and retry next turn", which is already the behaviour.
- **Figures:** as in the table above.
- **Effects:**
  - The hold stops engaging on these devices, since `fullCheck` becomes false.
  - The background reference audit still runs every 256 appended rows or 5 min. At 36k it is about 2 s in Node, about 55 ms per position when spread out.
- **Verification:** nothing is weakened.
  - Every appended row still gets the signature, chain, witness, epoch and source checks and the exact retained-prefix byte comparison.
  - Opens and audits run the full reference check.
  - What is lost is an unmeasured memory guardrail, plus phase 405's cumulative expanded-work check. Per-append work stays bounded by the protocol limits above.
- **Amends:**
  - the 2026-10-10 bound;
  - decision 401 ("Preserve old physical/visible ceilings…");
  - 515 ("Keep the production ceiling");
  - 538 ("Keep the logical-row bound, the physical-row bound and the raw record byte bound exactly as they are");
  - 554 ("gated on its logical and physical row bounds alone").
- **Tests to restate:** the 4 cases above, and the premise of the browser test `test/inbound-index/past-index.spec.ts`.
- **No change to:** stored format, wire format or migration. An older build simply re-enters full-check mode.
- **Failure-seeking test at real size** (Node, about 1–2 min):
  - a signed ledger of at least 40k rows and over 32 MiB, including range receipts whose extents take logical rows past 32,768;
  - assert 0 full checks and 0 proposal fallbacks per sent position, and per received page;
  - assert `sameAccountLedger` against a fresh replay after sends and receipts;
  - negative controls: a changed, removed or reordered old row past index 32,768 is refused;
  - control: with the old bounds restored, the same test must fail with 6 full checks per position.

**B. Keep the limit; one check per card and no parking.**
- **Figure:** about one full check plus the indexed overhead: est. 6–7 s at 36k and 12–14 s at 72k in the browser. Still linear, and steeper than A.
- **Why six cannot simply become one:**
  - Merging storage steps changes the spool's per-entry commits. For example, the attempt must be durable before the envelope is sealed, so the best case is about 4 steps.
  - Skipping re-validation of the device's own appends weakens the "every load re-verifies" property for own rows until the next full check.
  - Dropping the 2 proposal fallbacks moves an invalid delivery row from "refused before commit" to "committed, then the ledger refuses".
- **No parking:** this means changing phase 539's hold to never set `send: true`. It amends the decisions of phases 539 and 546 and phase 564's hold clause, and the cases in `retentionReductionHold`. Unmeasured: whether reduction now finishes under sending without the hold, thanks to sliced saves.
- **After A,** only devices still on the full check for structural reasons would need this.

**C. Partial or lazy indexes.**
- A prefix index with the remainder checked costs a pass over the remainder on every change, to save at most 1% of memory.
- Lazy building moves 0.33–0.55 s at 36k (Node) from open to the first send.
- It amends the same decisions as A, adds code, and buys nothing measurable. Not recommended.

**D. Other things found.**
- **Rows per position.**
  - An own position is 7 rows of about 3,990 B in the fixture (update about 40 B, capsule about 310, position about 255, attempt about 155, envelope about 850, submission about 1,335, response about 1,075).
  - The submission embeds the envelope (`account-protocol/submission.ts` 106–131), and the update bytes appear three times.
  - Deduplicating would save about 20–30% of bytes and 1–2 rows per position. That is a stored-format and wire-format change with vectors and census bookkeeping, for a constant-factor gain. Not now.
- **After A, the next costs are SEND-FURTHER's.**
  - The proposal's whole-view clone is about 30% of the indexed verification time at 36k–144k (0.25 s of 0.86 s at 36k, Node).
  - Each step's prefix compare, copy and erase is about 85 ms at 36k.
- **Reduced devices send at a constant about 190 ms** (phase 554), so reduction remains the real exit for the linear costs, the memory and the open time.
- **Fixed bounds remaining on this path after A,** none of which makes sending impossible: the 4,096-entry / 4 MiB self-clearing positive coverage cache (`inboundLedger.ts` 474–507; a time cost on full checks of compacted content) and the audit cadence of 256 rows or 5 min.

## 5. Recommendation, order and stopping point

1. **A**, with the real-size test above.
2. **After shipping, observe the desktop:** time per card, and whether the hold ever engages (expected: never).
3. **SEND-FURTHER items** for the remaining linear indexed cost, measured as phase 554 did.
4. **Keep reduction** as the bound on memory and open time.
5. **Optionally**, decide B's no-parking change for devices that remain on the full check.

**Stopping point:** no further measurement can change the ranking.
- Index memory and build time are a small fixed fraction of the retained state and of the open at every size measured, from 14k to 144k.
- The one unexplained item is why the desktop took "minutes" rather than the estimated 30 s. Candidates, none measured:
  - the hold parking cards, in up to 5-min windows that re-engage;
  - a costlier live shape: 3,999 range-received positions, installed snapshots, possibly compacted content thrashing the coverage cache;
  - slower hardware.
- A removes both the full checks and the hold from that device, so this affects the explanation, not the choice.

## Not measured, and why
- No browser seed past 32,768 rows (more than 70 minutes to grow, per your rule).
- No phone, and not the live shape: range receipts, installed snapshots, compacted content. The fixture uses legacy single-position receipts.
- No source-count past 32,768 (it needs about 230k rows).
- No unchanged-load and non-ledger browser costs at 36k or 72k, so those are estimated.
- B, C and D were not prototyped; their figures are bounded from the measured per-check costs.

## Files (scratch, all under `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/`)
- Node results:
  - `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/node/` — `c14k`, `s36k`, `r36k`, `f36k`, `k36k`, `s72k`, `r72k`, `s144k`, `r144k` as `.json` and `.log`, with `.others-start.txt` and `.others-end.txt` for each;
  - `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/node/index.txt` (start and end times, load, overlaps);
  - `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/node/run.sh`;
  - `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/node/summarize.py`.
- Browser results:
  - `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/browser/results/{lifted,lifted-noauto,forced,forced-noauto,forced-release2}/unreduced-2000-idle-r1.json`;
  - `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/browser/index.txt`;
  - `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/browser/summarize.py`;
  - the run logs.
- Option A unit logs:
  - `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/optionA-unit.log` (bounds lifted);
  - `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/optionA-unit-control.log` (bounds restored).
- Lab source:
  - `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/lab-source/ledger.probe.ts`;
  - `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/lab-source/fixture.mjs`;
  - `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/lab-source/vitest.config.ts`;
  - `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/567i/lab-source/tracked-changes.diff` — the index-bound knob in `incrementalAccountLedger.ts` and the Worker knob hook in the send-cost harness.
- To re-run the probe, copy the first three files into `scripts/performance/ledger-bound/` in a worktree and `git apply` the diff.
- **Cleanup:** my worktree is back to clean `60413e4c8`. Nothing was committed or pushed, and no other worktree was touched. The seed copy and the builds were deleted; the scratch folder is 500 KB and the disk still has 19 GiB free.
