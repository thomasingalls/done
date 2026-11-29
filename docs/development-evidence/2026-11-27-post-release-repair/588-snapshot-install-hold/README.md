# Phase 588 — installing an admitted snapshot holds typing: measured, not built

Base: `b67fa9565` plus the three waiting patches (583-585-587 records, 584, 586). Worktree
`/Users/thomasingalls/Code/done/.claude/worktrees/agent-a667f19bc117cb8f8`. No product or test file
changed; this folder is the only change.

**Outcome.** Almost all of the hold is one step: after the commit, the device re-checks its whole
saved history from scratch (the full reference check) before it shows the snapshot. It grows with
the device's saved records: 0.44 s at 1,400, 0.9 s at 6,400, 2.1 s at 15,200, 3.2 s at 17,000. The
page's input queue waits for the whole install because the install uses the fenced handoff. Typing
gets through if the install uses the prepared handoff that receipts use since 2026-10-12, fenced only
for the fold; a lab-only prototype took the small-snapshot hold from 2,535 / 1,218 ms to 96 / 109 ms.
**Not built:** the 2026-10-12 design says "History installation retains the original fenced path"
(`docs/account-prepared-remote-handoff-design.md:14-15`). Changing that is the operator's call.

## 1. A cheap reproduction

Phase 583's harness and seed (`565i/lab/snap-2000`, two unreduced devices: A 14,402 rows, B 5,407),
in a short scenario (`lab-harness.ts.txt`): both devices open and type a card every 0.4 s; after
30 s of idle typing A presses Check history and Create, then B presses Check history and Verify,
which admits the snapshot; presses fall between two cards. A card is timed from its turn (slot) to
its showing in the page. About 1.5 minutes of typing per admission. Base, 0 ms, run `base-u0`, a
148 KB snapshot:

| Device | Idle cards, max | Cards in the 5 s after the Verify, max | Field read-only, max | Page input queue held |
|---|---:|---:|---:|---:|
| A (15,230 records at install) | 51 ms | **2,535 ms** | 2,127 ms | 2,783 ms |
| B (6,423 records) | 60 ms | **1,218 ms** | 794 ms | 1,159 ms |

Reduced devices (run `base-r0`: each device's automatic reduction finished first, about 30 s with no
typing, as in phase 579's lab; 1,392 to 1,403 records at install): cards up to 379 / 568 ms against
an idle maximum of 64 / 70 ms; queue held 642 / 627 ms, over the gate's bound (about 165 ms). The
page's main thread had no gap over 200 ms in any run: the page is idle, waiting for its queue.

## 2. What the install does, step by step (ms, Worker clock; `lab-steps.txt`)

Code: `receiveHistory` (`accountReceive.ts:3923-3944`) fetches outside both queues (`fetchHistory`,
`:1864-2003`), then calls `enqueue` with `installHistory` (`:2132-2274`), which is one storage task.

| Step (code) | Kind | Unreduced small A / B | Unreduced larger A / B | Reduced small A / B | Reduced larger A / B |
|---|---|---|---|---|---|
| Records at install; update bytes | | 15,230 / 6,423; 75 KB | 16,969 / 8,673; 678 KB | 1,403 / 1,392; 73 KB | 3,428 / 3,552; 780 KB |
| Fetch catalog and snapshot (`:1864-2003`) | network, outside | 190 / 172 | 631 / 609 | 219 / 145 | 640 / 655 |
| Page takes its queue head and flushes its journal (`admissionQueue.ts:1172-1184`) | wait | 35 / 4 | (prototype) | 38 / 2 | 76 / 68 |
| Fresh authority and inbound state (`:2144-2145`) | read | 56 / 39 | 49 / 36 | 28 / 10 | 78 / 92 |
| Decrypt, signatures, re-encode (`verifyHistoryInstall`, `:2164-2172`) | verify, pure | 26 / 32 | 219 / 272 | 25 / 32 | 245 / 327 |
| Retained-baseline cut check (`:2181-2187`) | read, reduced only | – | – | 8 / 6 | 10 / 11 |
| Load records and census (`:2188-2190`) | read | 70 / 51 | 96 / 69 | 11 / 12 | 29 / 26 |
| Apply cuts (rebuilds own stream), sync-state check (`:2191-2206`) | verify | 438 / 76 | 564 / 135 | 34 / 34 | 110 / 82 |
| Spool witness, seal, one transaction (`:2239-2258`) | **write** | 47 / 41 | 65 / 54 | 31 / 24 | 54 / 33 |
| **Readback: full reference check of every record** (`:2260`) | verify | **2,085 / 894** | **3,231 / 1,593** | **443 / 483** | **1,452 / 1,455** |
| Stream, page rebind (same key), apply and publish | write (page) | 21 / 17 | 110 / 93 (prototype) | 20 / 20 | 55 / 72 |
| Storage task in all | | 2,722 / 1,133 | 4,224 / 2,159 | 580 / 601 | 1,978 / 2,026 |

Larger snapshot: two 250,000-character cards first (checkpoint 1.36 MB, like phase 583's second);
unreduced from the prototype run (same `installHistory`, only the handoff differs), reduced from
`base-r0b` (cards up to 2,114 / 2,184 ms there). The readback is the full check because the
incremental ledger will not extend over a `heads` record (`incrementalAccountLedger.ts:351-368`), so
`verified.verify` falls back to `checkFull` (`accountReceive.ts:885-908`, `:739-882`), which also
re-runs `verifyHistoryInstall` and its coverage check (`inboundLedger.ts:868-903`). The storage
queue (sync, journal flushes) and the page's input queue are both held throughout. In size this
matches the 1.5 to 2.2 s moment accepted on 2026-11-28 (`decisions.md:8904, 8967`); not shown to be
the same (phase 575's lab not re-run).

## 3. What must not be interleaved with writing, and why

**Must have no write in between:**
- From the spool witness read to the commit (`:2239-2258`). A changed witness is treated as
  corruption and closes the session (`contentStore.ts:741-748, 790-796`). The storage queue keeps
  this exclusive: the install is one storage task, and page input never writes storage directly (it
  journals in the page, `windowAccountMirror.ts:141-146`; a later storage task flushes it,
  `accountCapture.ts:620-625`).
- The installed-history comparison just before the commit (`:2250-2256`) and the readback after it
  (`:2260`): same storage task. Order commit, readback, show is the 2026-10-09 contract
  (`docs/account-history-management.md:402-406`; TRD SC-01, "commit before canonical promotion").
- **Fold path only** (`:2207-2218`): an install that would make the next reduction due is committed
  only with no unsent writing (phase 550, `decisions.md:8553`). `foldBlocked` (`:2081-2127`) reads
  storage only, so the page's journal must be flushed and no new key admitted until the commit. That
  is the page fence. Unreduced devices never take this path (`foldDue` needs a retired frontier,
  `inboundLedger.ts:449-457`); none of my runs took it.

**Happen to run in the same task or fence:** verification (reads only the bytes, the authority and
the installed record), the retained-baseline check, loading and the cuts (storage work page input
cannot disturb); on the non-fold path the page fence itself and the same-key journal rebind
(`windowAccountMirror.ts:219-300`): an install changes no route, generation or era.

**Decisions read:** 2026-10-09 ordered editor installation (contract above); 2026-10-12 prepared
handoff design (`account-prepared-remote-handoff-design.md:12-38`, the fenced-path line at 15, no
reason given); 2026-10-13 immediate final authority (`decisions.md:4487-4515`); 2026-10-13 rule 3
(`:4542-4545`, era changes, not installs); 2026-10-29 rebind under the admission head and "Worker
history mutation reserved through Window acknowledgment" (`:5994-6011`, context changes); phase 550
(`:8553`); phase 569/570 (`:8904, 8940, 8967`); phase 575 (`:9078-9099`).

## 4. The smallest change, and what each option leaves

**P — install through the prepared handoff, fenced only for the fold** (recommended; not built).
In `receiveHistory`, call `prepare` with `installHistory(evidence, (u) => stage(u,
preparedPromotion()), …)`; in `installHistory`, an install that would set `foldDue` returns before
any write and the loop retries it fenced. About 20 lines; the lab transform has the exact edit
(`lab-vite.config.ts.txt`, `LAB588_PREPARED`). Same verification, same storage task, same witness
compare, commit and readback; the page applies the update in a short final job after a fresh
authority and context check (`:2438-2509`), as receipts do.
- *A write that lands in between* journals in the page under the unchanged route and era, is flushed
  by its own storage task after the install's, and is applied before the snapshot's update (Yjs
  updates commute; the snapshot holds accepted writing, phase 571). Nothing the non-fold checks read
  is in the page journal. A history save waits for the staged handoff (phase 575's
  `pendingPromotions`); a reduction commit or baseline change finds the one handoff slot busy, as
  with a receipt today (`workerWorkspaceQueues.ts:75`; `accountReceive.ts:4190-4200`); receive waits for the
  page apply before its next read (2026-10-12 design, item 4). Errors close the session on both
  handoffs alike (`workerWorkspaceQueues.ts:98-105`).
- *A crash:* before the commit nothing is written, as today. Between the commit and the page apply,
  the install is durable and the journal holds the typing; reopening replays both ("renderer death
  after remote commit and before promotion neither loses the remote update nor replays the local
  command twice", design lines 33-38). Today the same window exists between the commit and the
  fenced publish, where a failure closes the owner. After the apply, as today.
- *Measured* (`proto-u0`, 0 ms, unreduced): small snapshot, cards after the admission at most
  96 / 109 ms against idle 55 / 66 (bound 155 / 166): passes; the page waited 45 to 55 ms for the
  final apply. Larger snapshot: the page waited 92 to 110 ms; cards after it at most 289 / 300 ms,
  but after the two big cards every card took 95 to 145 ms at the median with nothing running, and
  up to 343 ms during the Verify before the admission, so this scenario cannot test the gate for the
  larger snapshot. Both devices installed both snapshots; nothing typed was lost. 50 ms: not run.
- *Left:* the storage queue is still held 0.6 to 4.2 s per install, so sync both ways and journal
  flushes wait as today; only typing is freed.
- *Amends* the 2026-10-12 design's scope line. The operator's call.

**I — let the readback extend incrementally over an installation.** Would shorten both holds, but
changes what the post-commit check verifies and needs `applyHistoryReceiveCuts` in the continuation:
a verification change for a security review. Not measured.

**R — let devices reduce under steady typing** (LOCAL-REDUCTION-NO-BOUNDED-START). Reduced installs
still hold 0.6 s (small) to 2.1 s (larger): not enough alone.

**C — input cuts the install before its commit** (phase 586's way). Under steady typing it never
installs, and the readback after the commit cannot be cut. Does not meet the gate.

## What ran, and what was only read

Ran, one at a time under the shared lock, released after each (`lab-index.txt`): four lab builds
(two failed on transform anchors; `base`, `proto`) and runs `base-u0`, `base-r0`, `proto-u0`,
`base-r0b` at 0 ms. Lab files are here as `lab-*.txt`; they sat in `scripts/performance/lab588/`
only during a build or run. Raw runs stay in the scratch folder (hashes in `evidence.json`). No
unit, node or packaged test ran: no product or test file changed. Read only: everything cited.

**Decided without asking:** the short scenario; Resume before the second Create (A's saved attempt
hides Create otherwise); the larger unreduced snapshot measured in the prototype run (same Worker
code) rather than a fourth base run; a lab-only prototype to put a number on option P.

**Found and left:** after a 500,000-character day every card shows about three times slower with
nothing running (median 95 to 145 ms against 35 to 38; rendering, not traced). Applying the cuts
rebuilds this device's own stream from every saved source (`inboundLedger.ts:418-433`), 438 to
564 ms on device A; P does not change it.

## Not established

A phone or a slow device; 50 ms and 150 ms; the fold path under P (no run reached it; it stays
fenced by construction); 30,000-record devices like phase 583's by snapshot 2 (5.2 s there);
whether the storage hold that P leaves matters to peer arrival; a second run of any scenario.
One compound shell command (writing and running an analysis script in one line) was refused by the
worktree isolation check; the script was then written with the Write tool and run as a plain
command, as the check asks. Nothing of this phase listens or runs.

## At review

By the coordinating session, 2026-11-29. Nothing was built. The builder's working copy has no product or test change beyond its base, and no lab file left in it (checked against the base tree).

**Recomputed** from the builder's four raw run files (their hashes are the record's) with two scripts of my own, not the builder's summarizer (`review-recompute.py.txt`, `review-around-install.py.txt` and their outputs). The findings hold:

| Run | Longest card after the admission, A / B | Readback, A / B | Storage task, A / B |
|---|---:|---:|---:|
| Base, unreduced, 148 KB | 2,535 / 1,218 ms | 2,085 / 894 ms | 2,722 / 1,133 ms |
| Base, reduced, 148 KB | 379 / 568 ms | 443 / 483 ms | 580 / 601 ms |
| Base, reduced, 1.36 MB | 2,114 / 2,184 ms | 1,452 / 1,455 ms | 1,978 / 2,026 ms |
| Prototype of P, unreduced, 148 KB | 77 / 76 ms | 2,071 / 904 ms | 2,721 / 1,158 ms |
| Prototype of P, unreduced, 1.36 MB | 289 / 300 ms | 3,231 / 1,593 ms | 4,224 / 2,159 ms |

The prototype's storage task is as long as the base's, and typing goes through it: on device A, 7 and 10 cards had their turn while the two installs' tasks ran, against 2 at the base, and every card showed.

**Two figures of mine differ from the record's; neither changes a finding.** The idle maximum over the whole 30 s is 76 ms on both devices in the first run; the record's 51 and 60 ms leave out the first 10 s. The prototype's longest card near the small install is 77 / 76 ms from one second before the task to five seconds after; the record's 96 / 109 ms is over a longer stretch (2 s before the Verify's end to 20 s after). Both are under either bound.

**Read.** The scope line is quoted exactly (`docs/account-prepared-remote-handoff-design.md:15`). I found no reason recorded for it in that design, in the experiment's protocol or in `docs/decisions.md`. The readback is the full check for the reason given: the incremental ledger returns without extending when an added row is an installation record, and its comment says so ("History installations and own-publisher receipts still take the full reference"). Both handoffs take their input through the same bound (`begin` in `workerWorkspaceQueues.ts`), so a snapshot the fenced path accepts the prepared path accepts. The prototype's edit in `lab-vite.config.ts.txt` is the edit section 4 describes.

**Not checked by me:** the list in section 3 of what must have no write in between, beyond reading `installHistory` once against it; the crash argument; the fold path, which no run reached. These are what a build of P has to prove with tests made to break them, and what the security review reads.

**Decided by the coordinating session, not by the operator:** to have option P built next, as a patch the operator signs or refuses. Why not wait: the operator's condition of 2026-11-27 is that work the app starts by itself must not hold up input; this is the one finding that keeps the lab gate from passing; the prototype puts a number on the fix; it uses the handoff that receipts have used since 2026-10-12 and removes no check; and the operator asked on 2026-11-29 for work to continue as patches while they are away. The build amends the scope line in place, with the reason written beside it, and joins the list for the operator's bulk Codex review. The operator has not ruled on the amendment; signing the patch is their ruling.

**For the operator.**

1. **Option P amends a recorded design line.** If you would rather keep installs fenced, refuse that patch; options I, R and C are in section 4.
2. **P frees typing only.** Sending and receiving still wait 0.6 to 4.2 s behind each install. Option I (extend the readback over an installation instead of re-checking every record) would shorten that too, and is a change to what is verified.
3. **The larger snapshot is not settled even with P.** In this scenario the two 250,000-character cards slow every card (95 to 145 ms at the median with nothing running), so the gate cannot be read there. The lab gate has to run again once P is built.
4. **One run per scenario, one desktop, no phone, no network delay.**

**Files added at review:** `review-sha.txt`, `review-recompute.py.txt`, `review-recompute.txt`, `review-around-install.py.txt`, `review-around-install.txt`. `for-backlog.md` and `for-decisions.md` are kept as the builder wrote them; the backlog text is merged into `docs/product-backlog.md`.
