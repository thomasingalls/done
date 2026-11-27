# Phase 567 — No history size takes the ledger index away

A device whose saved account ledger grew past 32,768 rows, 32 MiB of record bytes, 32,768 logical rows (each range receipt counted by its positions) or 32,768 indexed sources lost the continuation indexes of its verified ledger. From then on every ledger change ran the complete reference check: six complete checks for each sent position and two complete delivery checks for its proposals, so sending took tens of seconds and then minutes, and phase 539's hold also parked new writing while a reduction attempt ran. After this phase none of those sizes, alone, puts a device on that path. The same device keeps extending its verified view one change at a time; on a signed 44,900-row, 34 MB ledger a sent position runs no complete check and no proposal fallback, as on a small history. Every check on the rows themselves still runs, in the same order.

## The decision

An investigation on 2026-11-27 found that the bounds were chosen on 2026-10-10 as a precaution against "an additional unbounded cache", never measured, and take no part in the verification argument, and that the indexes cost about 2.5 MiB at 36,000 records. Its recommendation was option A: remove the cumulative bounds on the indexes (rows, raw bytes, logical rows, sources) and replace them with nothing. The investigation's report is filed here as [investigation.md](investigation.md), by the coordinating session at review (the investigating agent's own write of a report file was refused); its lab sources are filed beside it (see "Files").

The coordinating session wrote "I recommend A." The operator answered, verbatim:

> "i agree with this"

The operator's standing rule from the same day, verbatim:

> "i also don't want to get into a position again where critical work is impossible because we chose a relatively arbitrary cutoff point where there may not need to be one"

On the two tests the coordinating session proposed (one at real size, one showing that a hostile peer cannot use the missing limit to inflate memory), the operator answered, verbatim:

> "seems like a good idea. especially if there's a way to do it without it taking a really, really long time to run the tests"

Those are the operator's only words on this phase. The coordinating session set the scope (remove the four cumulative gates everywhere they are tested, search for hidden dependence on 2^15, show bounded work, keep every check and the structural conditions, no format, wire, service or scheduling change), the tests asked for and the test-time budget (at most about 20 s added to the everyday unit suite). Every other choice is this agent's and is listed under "Decided without asking".

**Base:** `49b41e631824e6be9474fb153f71a6e8ec4630fd` (phase 566 on main after PR 66; tree `5fa41f93a1d89cb7ea94eda7279a4d7f73cbb485`), branch `claude/history-size-and-sending`, worktree `l2-onboarding-863db1`. Nothing was staged, committed or pushed.

## What changed

Two product files.

### What no longer runs

Each removed line compared a count or a sum with a constant and, when it was exceeded, returned "no indexes". The caller then kept or rebuilt the same verified state by the complete reference check, which reads the same rows. None of them refused a row, decided validity or changed the verified state; that is why each is a size gate and not a check. The 2026-10-10 code said so itself (commit `4500d9b61`): "Large views use the reference, rather than accumulate an additional unbounded cache."

| Where | Removed | What it was |
|---|---|---|
| `incrementalAccountLedger.ts`, module | `INDEX_MAX_ROWS = 32768`, `INDEX_MAX_BYTES = 32 MiB` | the two constants |
| `accountLedgerIndexBounds` (now `accountLedgerLogicalRows`) | the two `logicalRows > INDEX_MAX_ROWS` early returns, and the `eligible` result | the logical-row gate (phase 401, alone since phase 554) |
| `indexVerifiedLedger` (the build after a complete check) | `records.length > INDEX_MAX_ROWS`; `records.reduce(bytes) > INDEX_MAX_BYTES` (the sum had no other use); `if (!…eligible) return` | physical-row, raw-byte and logical-row gates (2026-10-10, phase 401) |
| same | `if (sourceCount > INDEX_MAX_ROWS) return` | the source gate (2026-10-10) |
| `extendLedgerContinuation` (every append) | the same physical-row and raw-byte comparisons and sum; `if (!usage.eligible) return` | as above |
| same | `let logicalWork = …; logicalWork += inboundReceiptByteWork(…) - 1; if (logicalWork > INDEX_MAX_ROWS) return` (the accumulation and comparison only) | phase 405's cumulative expanded-work gate |
| same | `if (indexes.sourceCount > INDEX_MAX_ROWS) return` | the source gate on a new capsule |
| `accountReceive.ts`, the owner's step after replay | `if (!accountLedgerIndexBounds(…).eligible) delete result.indexes` (the comparison and the deletion) | phase 401's recheck, a logical-row gate since phase 554 |

### What still runs, unchanged and in the same place

- **Every call that ran before.** The former gate function is renamed `accountLedgerLogicalRows` and still runs at all three of its sites: at the build, at the start of every append and in the owner after replay. It still validates the ownership and proof-byte observations and every census entry's extent exactly as before (`captureError` on an unknown ownership, a non-integer or negative proof-byte figure, or an extent outside `READ_COUNT_LIMIT`), and returns the count, which nothing compares. `accountLedgerIndexUsage` (tests and diagnostics) reports the same count and retained bytes, now always both.
- **The fixed-header check of every appended receipt** (phase 405), before any request or page is expanded or decoded: `inboundReceiptByteWork` still runs on each added non-content row and still refuses a malformed or over-limit extent (count 0 or over 8, first plus count over 8, a position past the safe range, a record over `INBOUND_RECORD_LIMIT`, a receipt-version floor not set). Only its sum is no longer kept.
- **The structural conditions:** counter version 2; the proof-byte observation required for extents at the build; the memo's `ownedBytes` method required for binary appends; own-publisher and history-installation fallbacks; `LEDGER=reference` (the owner's `incremental` flag, untouched).
- **Every check on rows:** exact retained-prefix comparison (`appendedRecords`), content-replacement equivalence, signatures, chain links, witness, epochs, sources, delivery, inbound coverage, self receive. The per-receipt protocol limits (`READ_COUNT_LIMIT` = 8, `INBOUND_RECORD_LIMIT` = 4 MiB, `MAX_POSITION_SOURCES`, `MAX_CAPTURE_SOURCES`) are unchanged.
- The complete check at open, the background reference audit and its cadence (every 256 rows, 1,024 positions or 5 minutes), the send hold for a device on the complete check (`hold: ledgerFullCheck() && stable()`) and `ledgerHints`.

**Order.** No step moved. One difference in when the validation runs: before, a history past 32,768 rows returned from the continuation before reaching the validation and the device ran the complete check instead, which validates the same rows; now the validation runs there.

**Unchanged:** stored format, wire format, service messages, scheduling, every product string, every per-receipt and protocol limit. `AccountLedgerIndexes` keeps its fields; `sourceCount` is now only a count.

## Hidden dependence on the bound

32,768 is 2^15. Searched in the index structures and every module on their path (`incrementalAccountLedger.ts`, `accountReceive.ts`'s validate and proposal paths, `verifiedRecords.ts`, `verificationMemo.ts`, `verificationOwnership.ts`, `deliveryRecord.ts`, `spoolRecord.ts`, `inboundLedger.ts`, `accountSyncState.ts`, `localBaselineReuse.ts`, `ledgerHints.ts`, `accountDelivery.ts`, `accountLedgerMetrics.ts`), by text search and by reading:

- **16-bit typed arrays, `DataView` 16-bit accessors, bit packing, `| 0` truncation:** none on this path. Elsewhere in `src` and `account-protocol` the only 16-bit arrays are the hex routines' tables and buffers (`custodyCrypto.ts`, `recovery.ts`) and the only 16-bit reads are protocol length prefixes (`envelope.ts`, `submission.ts`), none sized by ledger counts; the only shift on this path is a 32-bit FNV hash in the inbound coverage cache (`>>> 0`).
- **Literals 32767, 32768, 65535, 65536, `0x7fff`, `0x8000`, `0xffff`, `1 << 15`, `2 ** 15`:** none on this path. `verifiedRecords.ts`'s 65,536-byte comparison stride is a chunk size over one row's bytes.
- **Preallocated buffers sized by a count:** none. The indexes are `Map`s and `Set`s keyed by capsule id, source reference and position, built by insertion.
- **Argument spreads** (a call's argument limit, about 50,000 in a WebKit Worker, phase 558): none on these paths except fixed-arity wrappers; the index build's `new Set([...a, ...b])` spreads into an array literal, which has no argument limit.
- **`Map`/`Set` size limits** (V8's 2^24 entries): the index's largest set, consumed source references, has the same members as the `used` set `inspectSpool` builds in every complete check, so the index adds no limit the complete check does not already have.
- **Loop caps and cache sizes:** the only fixed budgets on the path are the inbound coverage cache (4 MiB or 4,096 entries, then it clears and refills; exact byte comparison decides, the budget only affects speed; outside the index and unchanged), `accountLedgerMetrics`' 4,096 accepted-send samples (diagnostics) and the warm-audit force at 1,024 positions (cadence). None is reached because of the index or changes a result.
- **Number ranges:** sequence numbers, positions and counts are safe integers, checked as such where they are decoded.
- **The tests' fixtures and harnesses:** `vite/inboundIndexFixture.config.ts` and `test/sendPathFixture.ts` anchored on the removed code; both are restated (below). No other source anchor in the repository names the removed code (searched for every removed identifier and line).

Found nothing that depended on the bound. A variant that would be such a dependence (the prefix comparison stopping at row 32,768, H1 below) is caught by the refusal case.

## Work and memory stay bounded by what is stored

**What phase 405's check protected.** Phases 400 and 405 required a receipt's admitted extent to be counted from its fixed header before its entries are opened, so that a receipt's work is its extent and not a multiple of its page width (decisions, phase 400). Phase 405 then added the header counts of an append to the view's logical rows and refused the continuation past 32,768, before any decoding. The first part is a per-receipt bound and stays: one receipt is at most 8 positions in at most 4 MiB, refused from its header otherwise. The second part only kept the incremental path inside the cumulative bound; it was never what bounded a receipt.

**Index memory.** The indexes hold one entry per own source capsule (`sources`), per source in it (`sourceCount`, the `SourceIndex.sources` items), per consumed source (`used`) and per own position (`expected`, `envelopes`), plus a fixed witness and epoch, and no byte buffer. Received positions add nothing: a member's receipts appear in the census and the inbound state, which the complete check builds the same way. So index entries are at most 2 × (own sources) + (own capsules) + 2 × (own positions), each of which is a stored own row, and with one source per position exactly five per own position. Measured in Node by the investigation: 2.37 to 2.58 MiB at 36,000 records, 4.9 to 5.2 MiB at 72,000, 10.0 to 10.3 MiB at 144,000 (about 70 bytes per record); asserted here as exact entry counts and zero owned bytes.

**Work per append**, for a stored history of R rows and B bytes and an append of k rows:
- one pass of exact comparison over the retained prefix (at most R rows, B bytes);
- the validation walk over census entries (at most R) and a header read per added receipt (at most 239 bytes each);
- copies of the index maps and spool arrays, entries at most R;
- for each added receipt, capture and verification of at most 8 positions from at most 4 MiB: at most 2 + 2 × 8 signature checks (request, page, and each position's envelope and acceptance), one witness extension per physical row;
- for own rows, the touched positions only (each at most `MAX_POSITION_SOURCES` = 32 sources).

That is linear in what is stored plus a per-receipt amount set by the protocol limits, with or without the removed bounds. No sum of extents enters except through R. A malicious but authenticated member can only make receipts: each costs this device at most one stored row and at most the per-receipt work above, and none adds an index entry.

**The index build** is one pass over own capsules (one decode each), own ledger rows (one parse each), positions (one hash each) and records (one epoch read each): linear in stored rows and bytes, independent of extents.

**Asserted:** the hostile cases below, with the numbers stated there.

## Tests

### Everyday suite (`pnpm test`)

| Case | File | Kind | What it shows | Failed by |
|---|---|---|---|---|
| logical rows far past the old 32,768 through range extents are counted and keep the real index | `test/accountLedgerIndexBudget.test.ts` | restates "expanded logical rows hit32768…" (the logical-row refusal) | 6,000 extents of 8 (48,000 logical rows) keep the index; a malformed extent still throws at the count and at the build | L3, K2, C1, C2 |
| physical rows far past the old 32,768 keep the real index | same | new | 70,000 aliased content rows | L1, L3 |
| indexed sources far past the old 32,768 keep the real index, at the build and in the continuation | same | new | 520 genuine capsules of 64 sources (33,280), then one more genuine capture through the continuation (33,281) | L4, L9 |
| the real legacy index stays available when raw record bytes pass the old 32 MiB three times over | same | restates "…still falls back when raw record bytes pass32MiB" (the raw-byte refusal) | 100 MiB of record bytes | L2 |
| the index build still rejects an invalid proof-byte or ownership observation | same | new | the former gate's input checks stay at the build | K2, K5 |
| a member's receipts at the maximum extent add no index entries; the index keeps five per own position and no buffers | same | new, hostile | a signed 8-position own history (`sendHistory`): 8 capsules, 8 sources, 8 used, 8 expected, 8 envelopes = 40 entries ≤ 48 stored rows, 0 owned bytes; with 6,000 receipts of 8 positions added (42,048 logical rows in all) every size is identical | L3, C1, C2 |
| the verified view includes … in its byte charge; owned bytes past32MiB are reported … | same | restated (the `eligible` assertions removed; the logical count, the retained-byte figures and the observation refusals kept) | reporting only | C2; K5 |
| either mode counts logical rows past the old ceiling and keeps the real index | `test/accountLedgerCloneBudget.test.ts` | restates "…the same logical ceiling applies to either mode" | 32,776 logical rows, shared and cloned | L3, C1, C2 |
| an append past the old physical, byte and expanded-work bounds stays incremental and equals independent full replay | `test/inboundAppendIndex.test.ts` | restates "expanded work exceeding32768 falls back before any full signed-frame decode…" (phase 405's refusal) | 40,000 content rows (36 MB) and the genuine 7-position page past row 40,000; the index build and the next append both keep the index, zero complete checks, `sameAccountLedger` with a fresh full replay | L1, L2, L3, L5, L6, L7, L8, C1, C2 |
| past the old bounds, a changed, a removed and a reordered old row past index 32,768 are each refused | same | new | the old page row (row 40,008) changed, removed, or moved after the later receipt: the continuation refuses each and the full reference throws on each | H1 (and L1 to L3 through the shared fixture) |
| the continuation still rejects an invalid proof-byte observation | same | new | the former gate's input check stays at every append | K3, K5 |
| a malformed or over-limit page extent is still refused before any full signed-frame decode | same | new (phase 405's ordering, re-expressed for the per-receipt check) | header extents (0,9), (1,8), (0,0), (8,1): "Invalid inbound record" with no `TextDecoder` call | K1 |
| a received page costs the same signature checks and ledger decoding at 1 and at 40,000 history rows, at most 2 + 2 × 7 for its seven positions | same | new, hostile | 16 signature checks and the same decoded bytes (under 64 KiB) at both sizes | L1, L2, L3, L5, L6, L7, L8 |
| successful append keeps logical work, …; an appended interior page shares one parse … | `test/inboundAppendIndex.test.ts`, `test/inboundAppendTurn.test.ts` | restated (`eligible` → the exact logical count, rows + 6) | reporting only | C1, C2 |
| the live owner validates its continuation with no size gate and no retained-graph walk | `test/sendPathWalks.test.ts` | restates phase 554's F1 source check | the owner's step after replay is the validation call; no `eligible`, no `accountLedgerIndexBounds`, no `delete …indexes` | R1, K4 |

`test/sendPathFixture.ts` mirrors the owner's step after replay; it now resolves `accountLedgerLogicalRows` first (validation, never a drop) and still runs on the phase 553 and 554 to 566 sources by name.

**Variants** (`mutations.json`, driver `mutate.py.txt`): each applied to one product file, the five changed unit files run, the file restored and its sha256 checked (`3e19ca51…` for `incrementalAccountLedger.ts`, `e9783ca3…` for `accountReceive.ts`). All 18 failed at least one new or restated case, and every new or restated case was failed by at least one.

| Variant | File | What |
|---|---|---|
| L1 | ledger | build: physical-row bound back |
| L2 | ledger | build: raw-byte bound back |
| L3 | ledger | build: logical-row bound back |
| L4 | ledger | build: source bound back |
| L5 | ledger | append: physical-row bound back |
| L6 | ledger | append: raw-byte bound back |
| L7 | ledger | append: logical-row bound back |
| L8 | ledger | append: phase 405's cumulative expanded-work bound back |
| L9 | ledger | append: source bound back |
| R1 | owner | after replay: indexes dropped past 32,768 logical rows |
| K1 | ledger | kept check removed: the per-receipt header check |
| K2 | ledger | kept check removed: validation at the build |
| K3 | ledger | kept check removed: validation at the append |
| K4 | owner | kept check removed: validation after replay |
| K5 | ledger | kept check removed: the proof-byte observation check itself |
| C1 | ledger | logical count counts each receipt's own row twice (extent instead of extent less one) |
| C2 | ledger | the reporting call drops the logical count |
| H1 | ledger | hidden-dependence style: prefix comparison stops at row 32,768 |

### Real size (long-running, not in `pnpm test`)

- **Where:** `test/ledger-real-size/ledger.real-size.ts`, run by `test/ledger-real-size/real-size.test.mjs` through `vite/ledgerRealSize.config.ts` (the application's own Vite configuration and the unit suite's setup). Vitest's default include (`*.test.ts`) does not match it, so `pnpm test` does not pay for it. The release-validation planning inventory registers `real-size.test.mjs` as a required test obligation, as it does every test file (invocation `node --test --test-concurrency=1 test/ledger-real-size/real-size.test.mjs`).
- **One command:** `node --test test/ledger-real-size/real-size.test.mjs`. **47.5 s** on this Mac (about 2 GB peak), with another agent's 11 browser processes running.
- **What it builds:** 5,000 own positions written as the owner writes them (capture, position, attempt, envelope, submission, response: seven rows in six storage steps) and 1,100 binary range receipts of 8 peer positions each, all signed by the independent Node oracle of `test/local-baseline/fixtures.mjs` with the membership installation: **44,900 rows, 34,158,746 bytes, 52,600 logical rows**.
- **What it runs:** a replica of `accountReceive.ts`'s `validate` on a composed, incremental, shared-record owner (the same cache, memo and incremental coverage across calls; `checkFull` including the installed-successor check and memo retention; the continuation; the validation after replay) and of the proposal check of `accountDelivery.ts` and `verifyProposed`. Product code is imported unchanged; nothing is mocked. It follows the investigation's probe.
- **Asserted:** the open builds the indexes (5,000 entries each of capsules, sources, used, expected, envelopes); each of 2 sent positions: 6 continuations, **0 complete checks, 0 of 2 proposals fell back**; each of 2 received range receipts: **0 complete checks**; the extended view equals a fresh owner's complete replay (`sameAccountLedger`); a changed old envelope row (row 32,773), a removed old attempt row (32,772) and that attempt swapped with the row before it are each refused by the continuation and by the complete check ("Unreadable spool entry…", "Envelope lacks latest invocation grant", "Spool transition without open position").
- **As built:** open 16.4 s; a sent position's six validations 96 to 121 ms each (about 0.6 s; proposals not timed); a received receipt 173 ms; the fresh replay 16.5 s.
- **Old bounds put back** (variant OLD = L1 to L9 together): fails. Open without indexes; each sent position **6 complete checks** (2.47 to 2.54 s each, about 15 s) **and 2 proposal fallbacks**; each received receipt 1 complete check (2.5 s). The refusals and the replay equality still hold, as they should (`real-size-old-bounds.log.gz`).
- **Why not in the everyday suite:** at least 32,769 signed rows are needed to cross the row bound, and the case needs two independent complete checks of them (the open and the fresh replay, about 16 s each in Node here). That alone is past the 20 s budget. Smaller rows do not help: the row count, not the bytes, sets the cost. The cheap cases above cover every gate with synthetic or aliased rows.

### Browser

`test/inbound-index/past-index.spec.ts` built the receiver with a 1 MiB test index ceiling (phases 440 and 441) and required the index to drop. **At the base it could not run:** two of its fixture build's six source anchors no longer matched (`accountLedgerIndexUsage`'s return since phase 554, the complete check's end since phase 539), so `vite/inboundIndexFixture.config.ts` refused to build. Phase 538 had noted the spec was not run.

- **Restated config** (`vite/inboundIndexFixture.config.ts`): observation only. From the real Worker it reports each complete check (`full-verified`, with audit, counter version, indexed, rows and bytes) and each adopted continuation (`extended`), with the same byte-exact inverse proof. There is no ceiling to lower (`INBOUND_INDEX_MAX_BYTES` is refused). For the negative control only, `INBOUND_INDEX_CONTROL_BYTES=1048576` re-inserts the removed raw-byte refusal at the continuation, and the identity record says so.
- **Restated case:** "past the old test ceiling the receiver stays on the incremental path and continues exact native writing and ordinary cold". It catches up the same independently accepted backlog of more than 1 MiB. The opening complete check is indexed; every later change while catching up is an indexed continuation, at least one past 1 MiB of rows; there is no other complete check apart from audits; no non-audit complete check is unindexed. Then, as before, the writing, the native receipts against the accepted decisions, local Undo and ordinary offline cold are exact. The other two cases (build-record controls, backlog preparation) are unchanged but for the record's fields.
- **Run once,** with the release profile's compiled flags (`VITE_ACCOUNT_RETENTION_AUTO=1`, `VITE_ACCOUNT_RETENTION_RESUME=1`, `VITE_ACCOUNT_RANGE_RECEIVE=1`): **3 passed in 20.1 s** (runner 20.8 s), after the fixture build (about 5 s) and the three-device seed (`fairness.spec.ts` › prepare, 25.2 s). The receiver opened at 39 rows, then made 4 continuations, all indexed, 3 of them past 1 MiB (largest 429 rows, 3.36 MB). Receipt floor 1; Undo and cold exact. The fixture stays far below 32,768 rows, as asked.
- **Control build:** fails ("a continuation past the old 1 MiB test ceiling", none), in 34.1 s. Its events show one continuation at 63 rows, then complete checks at native sequences 216, 387 and 429, the pattern phase 441 recorded under its ceiling (`browser-events.txt`).
- **First attempt,** with default flags: the new index assertions passed (one indexed open, 6 indexed continuations, 5 past 1 MiB), but the native receipt inspection then threw "Expected authenticated current receipt floor", because range receiving was off in that build (`browser-first-attempt.log.gz`). The run above is with the release profile.
- **Recipe:** build with the config into a fresh directory, complete the identity record (served directory, asset count and digest) with `browser-seal.mjs.txt`, prepare the seed with `playwright.inbound-continuation.config.ts -g "prepare fictional three-device"`, then run `playwright.inbound-index.config.ts`, each with `INBOUND_CONTINUATION_ROOT` and `INBOUND_CONTINUATION_BUILD` set.

### Measured test time

Each changed unit file, its cases' time in two runs, at the base and as built (Vitest JSON reporter; another agent's 11 to 24 processes were running throughout):

| File | Base | As built | Change |
|---|---|---|---|
| `test/accountLedgerIndexBudget.test.ts` | 9 cases, 0.03 s | 13 cases, 0.19 to 0.20 s | +0.17 s |
| `test/accountLedgerCloneBudget.test.ts` | 7, 0.02 s | 7, 0.02 s | 0 |
| `test/inboundAppendIndex.test.ts` | 7, 2.44 to 2.64 s | 11, 6.26 to 6.82 s (12 cases, 6.5 s, with the case added at review) | +3.8 to +4.2 s |
| `test/inboundAppendTurn.test.ts` | 4, 1.36 to 1.39 s | 4, 1.28 s | 0 |
| `test/sendPathWalks.test.ts` | 5, 3.62 to 3.78 s | 5, 3.51 to 3.52 s | 0 |

The everyday suite gains about 4 s. Added files: `test/ledger-real-size/real-size.test.mjs` (47.5 s, outside `pnpm test`).

## Before and after, per sent position

Local work per sent position on a device that has not reduced.

| Records | Before (old bounds) | After | How |
|---|---|---|---|
| 14,402 (2,000 own positions), bound forced to 8,000 rows | 7.3 to 8.9 s (medians 8.3 and 8.5 in two builds), 6 complete checks; 8.6 to 9.3 s from edit to accepted | 0.88 to 1.07 s (medians 0.90 and 0.97); 1.2 to 1.5 s from edit to accepted | measured (browser, 14,402 records, bound forced) |
| 36,000 | 15.8 to 16.1 s, 6 complete checks | 0.85 to 0.87 s, none | measured (Node) |
| 72,000 | 33.2 to 34.5 s, 6 complete checks | 1.9 to 2.0 s, none | measured (Node) |
| 36,000, browser | about 30 s | about 3 s | estimated: Node × the browser/Node ratio of the medians at 14,402 (1.9 before, 3.4 to 3.6 after) |
| 72,000, browser | about 1 minute | about 7 s | estimated, as above |
| 44,900 (this phase's case) | about 15 s of validation and 2 proposal fallbacks | about 0.6 s of validation, no fallback | measured (Node), this phase |

The browser and Node figures for 14,402 to 72,000 records are the investigation's (`567i/browser/results`, `567i/node/r36k`, `s36k`, `r72k`, `s72k`, `c14k`). In the browser, before, a device on the complete check could also park a new card behind a reduction attempt (phase 539's hold): the investigation's "forced" run took 20.1 s for its first card until the reduction finished. "After" still grows with history (SEND-FURTHER): this phase removes the cliff, not the slope.

## Runs

| Command | Result |
|---|---|
| the 27 unit files that import `incrementalAccountLedger.ts`, `accountReceive.ts`, `sendPathFixture.ts` or `inbound-page/append-fixtures.ts`, directly or through `account-sync/scheduler-fixture.ts` or `incremental-ledger/entry.ts` | 27 files, **255 passed** (`unit-neighbours.json.gz`) |
| `node --test test/account-membership/generations.test.mjs test/incremental-ledger/controls.test.mjs` (Node files bundling the ledger) | generations 4 passed; `controls.test.mjs` **1 failed, already at the base**: its "late" fault anchor occurs twice in `verifiedRecords.ts`, which this phase does not touch (`git show HEAD:src/crdt/verifiedRecords.ts` has it twice) |
| `node --test test/ledger-real-size/real-size.test.mjs` | passed, 47.5 s |
| the 18 unit variants and the real-size OLD variant | every variant failed; every file restored with its hash checked |
| `pnpm exec playwright test --config playwright.inbound-index.config.ts` (restated, release profile) | 3 passed, 20.1 s; control build 1 failed as intended |
| `pnpm exec tsc -b --noEmit --force` | exit 0 |
| `pnpm exec oxfmt --check` and `pnpm exec oxlint --react-plugin` on the 13 changed or added source, test and config files | pass |
| `pnpm validation:inventory`; CI's release adapter files; the ten contract checks; `pnpm build`; `pnpm trace:check` | run last, after these records; results in `evidence.json` and the hand-back |

**Overlap.** Another agent of the coordinating session ran browser measurements in a different worktree (`agent-a9af4b1aa812e5a6a`) during every run of this phase: 11 to 24 Vitest or Playwright processes, recorded per variant in `mutations.json`. Results are pass or fail; the timings above may be high.

**Not run:** the full unit suite; any other browser suite; the change in the packaged application or on a device; `incremental-ledger/controls.test.mjs` with its pre-existing anchor repaired (out of scope).

## Bookkeeping

See `evidence.json` for the figures.
- **Runtime census** (`run.mjs --record`, then `pnpm account:crypto-prep`: 6 passed), after review: exactly the two changed sources' hashes moved, and nine domain-site line numbers in them (eight in `incrementalAccountLedger.ts`, one in `accountReceive.ts`) moved with the removed lines. No source, label, group or entrypoint was added or removed: 527 sources, 201 labels or templates, 36 groups, 15 manual entrypoints.
- **Construction registry** (`docs/account-crypto/constructions.json`): nine source-site line numbers moved to match the census, in `account-source-capsule`, `account-spool-capsule`, `account-delivery-capsule` and `remaining-coordination-names` (paths, labels and kinds unchanged); `test/account-first-authority/registry.test.mjs` failed on the stale lines before and passes after. As phase 554 did ("eight registry lines moved").
- **Planning inventory** (`check.mjs --record`, recorded again after the registry edit): test files 774 to 775 and required 768 to 769 (the new `test/ledger-real-size/real-size.test.mjs`); declarations `test/accountLedgerIndexBudget.test.ts` 9 to 13, `test/inboundAppendIndex.test.ts` 7 to 11; file hashes for the changed tests, fixtures, configs, census and registry.
- **Manifest** (`plan.mjs --record`): obligations 1,138 to 1,139 and unresolved 561 to 562, the new real-size obligation, blocked until its runtime denominator and process ownership are reviewed, as every new file is.
- **Denominator:** unchanged at 3,137; no changed file is a reviewed selection.

- `docs/decisions.md`: a 2026-11-27 entry for phase 567, naming each decision it amends.
- `docs/product-backlog.md`: SEND-ROW-BOUND resolved, with what remains.
- `docs/account-local-retention-reuse.md`: one sentence said "Current index limits remain 32,768 rows/sources and 32 MiB"; it now says there are none since phase 567.
- `docs/progress.md` and `docs/completed.md` are left to the coordinating session.

## Files

- `mutations.json`, `mutate.py.txt`: the variants, their failures and restored hashes; the driver.
- `real-size.log.gz`, `real-size-old-bounds.log.gz`: the real-size case as built and with the old bounds.
- `browser-run.log.gz`, `browser-control.log.gz`, `browser-first-attempt.log.gz`, `browser-events.txt`, `browser-seal.mjs.txt`: the browser build, seed and spec runs (release profile, control, first attempt), their Worker events, and the identity-record step of the recipe.
- `unit-neighbours.json.gz`: the 27-file run.
- `investigation.md`: the investigation's report, filed at review.
- `lab-ledger.probe.ts.txt`, `lab-fixture.mjs.txt`, `lab-vitest.config.ts.txt`, `lab-tracked-changes.diff.txt`: the investigation's lab sources (never committed as code; the diff is its bound knob).
- `review-controls.py.txt`, `review-realsize.py.txt`, `review-controls.json`, `review-real-size.log.gz`, `review-real-size-append-gate.log.gz`, `review-audit-probe.log.gz`: the reviewer's variants and runs (see "At review").

## Decided without asking

- **The former gate function is kept as validation at all three sites** (renamed `accountLedgerLogicalRows`), rather than removed: deleting only comparisons keeps every observation and extent refusal where it was. The count it returns is unused there.
- **The per-receipt header loop is kept** with only its sum removed, so a malformed or over-limit extent is refused before any decoding exactly as before (K1 shows the case depends on it).
- **`sourceCount` stays** as a field and count; nothing compares it.
- **The real-size case's home:** a Node test file that runs the case through a dedicated Vitest configuration. The repository's other long-running cases outside `pnpm test` are Node test files (for example `test/account-history/client.test.mjs`), and the planning inventory registers each as a required obligation. A Vite bundle as those files use could not carry the oracle's file-relative reads (it moved `import.meta.url`), so the case runs under Vitest instead. It is not added to CI's build job, which already reached its 20-minute limit at the release (`docs/account-release-repair-publication.md`); see "Limits".
- **The real-size shape:** 5,000 own positions and 1,100 range receipts, to cross 32 MiB with the fewest signed rows the existing fixture writes; two sends, two receipts.
- **Range receipts** are built from the fixture's own signed peer positions, eight at a time, as one binary receipt (`referenceBytes`), with the receiving owner's receipt-version floor set as activation sets it.
- **Soft assertions** for the counts in the real-size case, so a failing build still reports every count (that is how the OLD control shows six complete checks per position).
- **The browser case's negative control** is a test-only re-inserted 1 MiB gate, declared in the build record; and the browser run uses the release profile's flags.
- **One false sentence in `docs/account-local-retention-reuse.md`** corrected; historical records (`account-inbound-page-receipts.md`'s phase 440 amendment, `release-hardening-2026-11-02.md`, the 2026-10-10 experiment) are left as written and amended through the decisions entry.
- **The lab diff is filed too,** beside the three lab sources asked for, since it is the only way to read "bound forced" in the investigation's results.

## Limits

- Not seen on the affected account or in the packaged application. The real-size case is Node with a replica of the owner's validate path, not the Worker itself; the browser case exercises the real Worker but at 429 rows.
- The real-size case is registered only in the paused release-validation inventory; nothing runs it automatically. Options for the coordinating session: add it to CI's build job (about 50 s, 2 GB), to a pre-release checklist, or to the parallel product-test job once that exists.
- Per-send cost still grows with history (about 0.6 s at 44,900 rows in Node, 2 s at 72,000). The opening check is a complete check with nothing remembered (16 to 17 s at 44,900 rows in Node). Each background audit is a complete check that reuses the remembered signature results (9.1 to 9.5 s at 44,900 rows in Node, measured at review; every 256 rows, 1,024 positions or 5 minutes, yielding to input). A device past the old bounds ran no audits, because every change was already a complete check; it now runs them as every smaller device does.
- Index memory grows linearly with own history (about 70 bytes per record), unbounded by design, as the verified view it indexes already is.
- `incremental-ledger/controls.test.mjs` fails at the base for an unrelated anchor; not repaired.

## At review

By the coordinating session, on the delivered tree and then on the final tree. Another agent of this session ran browser measurements in a different worktree during the first of these runs; results are pass or fail and the timings may be high.

**The change.** Read line by line against `49b41e631`. Only comparisons with the four bounds, the two sums that fed them and the one index drop are gone. Every validation call runs where it ran. Nothing in either file names the old bounds any more.

**The delivered tests, run again:** the five changed unit files and two neighbours, 47 cases, pass (17.5 s). The real-size case passes in 50 s: 44,900 rows, open 17.2 s, each sent position 6 continuations and 0 complete checks, 0 of 2 proposal fallbacks, each received receipt 0 complete checks, equal to a fresh replay, the three refusals as recorded.

**Six variants of the reviewer's own** (`review-controls.py.txt`, `review-controls.json`), each applied to one product file, the five unit files run, the file restored and its sha256 checked:

| Variant | What | Delivered tests | Final tests |
|---|---|---|---|
| M1 | owner: indexes set to nothing past 32,768 logical rows, spelled without `delete` or `eligible` | **not caught** | caught |
| M2 | owner: a built index is not attached past 32,768 rows | **not caught** | caught |
| M5 | the logical count stops validating extents | caught (7 cases) | caught |
| M6 | the retained-prefix comparison looks only at the newest 32,768 rows | **not caught** | caught |
| M7 | the retained-prefix comparison compares bytes only for the newest 32,768 rows | **not caught** | caught |
| M8 | a different number at the append: no index past 36,000 rows | caught (2 cases) | caught |

For the four that were not caught, two additions:

- **`test/inboundAppendIndex.test.ts`, one new case** ("…a changed and a reordered row near the start of the history are not borrowed by the continuation"). The delivered refusal case changes rows near the end of the 40,008-row history, so a comparison that skipped the oldest rows still refused them. The new case changes row 5 and swaps rows 1 and 2, and requires the continuation to refuse each. It asks only the continuation: the complete check decides such a history, and it accepts reordered identical content. 25 ms. M6 and M7 fail it.
- **`test/sendPathWalks.test.ts`, the owner's source check extended.** It now also requires that the validation's count is unused on the owner path, that the owner's one assignment of a view's indexes is the unconditional adoption of a built index, and that neither product file names the old bounds. M1 and M2 fail it. These are checks of the source text, as phase 554's F1 check is: the owner's callback cannot be run outside a native owner. **Nothing runs the owner itself past 32,768 rows.** The real-size case runs a copy of its steps, and the browser case runs the real Worker at 429 rows. The first observation of the real owner at that size will be the affected desktop.

**A limit of these tests.** They trip the old sizes and go some way past them (70,000 rows at the build, 40,008 and 44,900 at the append). A new bound at a larger number would not be caught by any test; the source check catches only the old numbers.

**One gate back at the append, on the real-size case** (`review-real-size-append-gate.log.gz`; the delivered control put all nine back at once): the physical-row comparison alone, at the append only. The open still builds the indexes; each sent position then runs 6 complete checks (2.8 to 3.0 s each, about 17 s) and 2 proposal fallbacks, and each received receipt 1. The case fails, as it should.

**What a background audit costs at this size** (`review-audit-probe.log.gz`; a temporary copy of the real-size case, removed afterwards). The record said 16 s; that is the opening check, which starts with nothing remembered. An audit reuses the remembered signature results and builds its own coverage. Timed that way on the 44,900-row ledger: 9.5 and 9.1 s in Node. This record's "Limits" and the backlog are corrected. By the investigation's browser-to-Node ratio (about 1.8) that is perhaps 17 s in a browser at that size and 13 s at the affected desktop's 35,379 rows; those two figures are estimates and nothing here measured them.

**The browser case** was not run again at review. Its logs were read: as built, one indexed opening check and four indexed continuations, three past 1 MiB; with the control gate, complete checks at 216, 387 and 429 rows.

**Two things that were already broken at the base,** both found by the building agent and confirmed here:
- `test/inbound-index/past-index.spec.ts` could not build since phases 539 and 554 moved two of its fixture's anchors. This phase restates and repairs it.
- `test/incremental-ledger/controls.test.mjs` fails: its "late" anchor occurs twice in `src/crdt/verifiedRecords.ts` at `49b41e631` (lines 215 and 228). Nothing in CI or `package.json` runs it. Not repaired; filed as TEST-LEDGER-CONTROLS in the backlog.

**Record edits at review:** the investigation's report filed; the audit figure corrected here and in the backlog; the decisions entry's test paragraph brought up to date; no gendered pronoun for the operator found in the delivered records.

**After review:** `test/inboundAppendIndex.test.ts` 12 cases, `test/sendPathWalks.test.ts` 5; the five changed unit files pass 41 cases; the everyday suite gains about 4 s, as before. The planning inventory was recorded again for the two changed test files. The checks run on the final tree are in `evidence.json` under `coordinatorReview`.
