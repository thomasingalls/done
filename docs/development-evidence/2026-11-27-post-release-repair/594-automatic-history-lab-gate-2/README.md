# Phase 594: the lab gate for automatic history again, on the code with the install fix

A measurement with gates. No product, test, service or bookkeeping file changed. Base: `b67fa9565`
plus the eight waiting patches (phases 583 to 592), in the working tree of
`/Users/thomasingalls/Code/done/.claude/worktrees/agent-ae7fc98ca6a663ef3`. Phase 583's seed
(`565i/lab/snap-2000`) and scenario; `VITE_ACCOUNT_HISTORY_AUTO=1` in the lab build only.

**Cut short.** The third short run (B3) and the larger-snapshot run (part C) were not made, by the
coordinating session's decision of 2026-11-29, so that other work on the machine was not held up.
B3 was stopped while it waited for a quiet machine, before it started.

## Part A: the full gate

| Gate | A0: 0 ms, threshold 1,024 | A50: 50 ms, threshold 256 (lab) | Verdict |
|---|---|---|---|
| 1 It starts (bound 60,400 ms from due) | 10 of 24 late; longest 61,926 ms | 8 of 25 late; longest 65,195 ms | **fail**, both |
| 2 It finishes | Create, Verify, Resume ended; **no Prune** (never came due in 40 min) | 2 Create, 2 Verify, 2 Resume, 2 Prune ended | A0 **fail** (not reached); A50 pass |
| 3 Typing (brief's rule) | idle max 9,386 / 7,411 ms, bound 18,772 / 14,822; gated max 5,275 / 4,821; 0 over | idle max 2,625 / 5,225, bound 5,250 / 10,450; gated max 2,405 / 2,008; 0 over | pass, both (weak; see below) |
| 3 After each admission (20 s) | cards ≤ 397 / 315 ms; field never read-only | ≤ 342 / 330 ms, then ≤ 1,405 / 1,677 ms; field never read-only | inside the bounds |
| 4 Cards arrive | max 28.3 s during commands, 44.9 s idle; bound 89.9 s (583's: 77.7 s) | 31.6 s / 23.5 s; bound 47.0 s (583's: 69.4 s) | pass, both |
| 5 No 429 outside history | 0 of 4,573 requests | 0 of 3,135 | pass, both |

Values are device A / device B. A card is timed from its turn (slot) to its insertion in the page.

- **Gate 1.** Every late start but one waited only for `durable` (`sync` is waived), up to 1,926 ms
  (A0) and 3,242 ms (A50) over, as in phase 583. The other: B's paused Prune in A50, whose recheck
  (phase 592) ran at its minute and took 5.2 s. Within a fifth of the bound; not repeated (same
  reason in both runs, and runs were stopped).
- **Gate 3 is weak late in a run.** Idle typing slows as the active day fills: in A0 the median card
  went from 31 ms (minutes 0 to 2) to 291 ms (6), about 1 s (24) and 1.9 s (38), 5,900 cards on the
  day by the end; A50 alike. Twice the idle maximum grows to seconds. A local reading (bound from
  idle cards 120 s either side of each command and admission) passes in A0; in A50 one card is over:
  A, 513 against 478 ms at the first Create's start, behind a 441 ms ordinary storage task that ended
  before the Create's first history step (`atA.py`).
- **Load.** 1-minute load 3.1 to 23.0, mostly the two pages; no other test process in any 30 s
  sample. The harness's process (also running the service, gateway and relay) stalled over 100 ms
  417 times in A0 (longest 1,973 ms); 27 of 30 and 28 of 28 of each device's slowest cards overlap one.

**Installs** (all `installed` through the prepared handoff, both devices; at each run's end nothing
typed was missing on either device and no card showed twice; the field was never read-only, against
up to 5.8 s in phase 583):

| Run, snapshot | Update | A: saved records, storage task, page wait for final step | B: the same |
|---|---:|---|---|
| A0, 1 | 337 KB | 17,897; 3,632 ms; 121 ms | 8,924; 1,941 ms; 109 ms |
| A50, 1 | 312 KB | 18,118; 3,756 ms; 143 ms | 9,140; 1,922 ms; 119 ms |
| A50, 2 | 1.24 MB | 22,125; 6,240 ms; 413 ms | 13,455; 4,027 ms; 722 ms |

**Hints (phase 592).** A0: 19 hints per device; one met a paused sequence (B's Create) and its
recheck found the catalog changed (A's snapshot pending), so B verified instead: 1 ended, 0 left in
place. A50: 12 per device; B's three rechecks found the catalog changed twice (Verify instead of
Create, needed) and unchanged once (the Prune went on in place): 2 ended, 1 left in place. No
needless restart in either run (phase 583: two a run).

## How work became due

Phase 584's trigger, untouched in A0: a Create is due once an inspection shows 1,024 uploads since
the latest verified snapshot. Both devices' first inspections showed the seed's 2,257 and 2,373, so
both decided, with random delays of 18.4 s (A) and 2.0 s (B) in A0 and 16.6 and 24.4 s in A50. A's
look then chose Create (A0 200.8 s, A50 198.8 s after A began typing); B's look also chose Create,
which waited its minute; A's publish hinted B, B's recheck saw A's snapshot pending and B verified
instead (admitted at 337 s and 374 s). After that, in A0, the count since snapshot 1 grew from 162
to 996 by the last inspection at 2,397 s: under a card every 0.4 s on both devices it never reached
1,024, so no second Create, no Prune, and the run stopped at its 40-minute cap. **A50 therefore used
a second lab build (`auto256`), whose transform lowers the threshold to 256 and changes nothing
else**: A decided at 647 s (364 uploads) and created at 776 s, B verified at 908 s (admitted 929 s),
then pruned after an unchanged recheck (994 s); A resumed and pruned (1,073 s); the run stopped
pruned and quiet at 1,158 s.

## Part B: the 189 ms card (phase 591's short scenario, reduced devices, 0 ms)

| Run | Machine | Device | Idle max / bound | 2 s before install | 20 s after | Storage task / page wait |
|---|---|---|---|---:|---:|---|
| B1 | quiet: load 2.8 to 4.4, no other test | A / B | 53 / 153; 56 / 156 | **201 / 206** | 112 / 101 | 600 / 37; 602 / 34 ms |
| B2 | **loaded**: quiet wait gave up after 900 s; load 6.7 to 11.6, fseventsd 130 to 160 % CPU | A / B | 69 / 169; 86 / 186 | 116 / 110 | 140 / 127 | 573 / 36; 578 / 36 ms |

It recurred in B1, on a quiet machine, on both devices at once: each card's turn came 0.53 s before
the Verify ended and 0.24 s before the service answered the Verify's last history request (its
admission), before either install began. The time went before Enter (167 and 169 ms from turn to
Enter, against about 37), not in the page: Enter to showing took 34 and 37 ms, as usual, and neither
page nor Worker stalled more than its usual 40 to 140 ms. So the keys reached both pages late at
once. In B2 the harness's process stalled 29, 31 and 70 ms in the 140 ms before the service answered
the same request; no card's turn fell inside it. Reading, not established: the account service runs
in the harness's Node process, which also drives both browsers, and its handling of the admission
delays key delivery. B1 had no stall recorder (added from A0 on), so no direct overlap is recorded.

## What failed, and what I would look at next (not built)

1. Gate 1: still phase 583's open decision ("one minute, then the next moment with nothing unsaved",
   or start without `durable`); and whether a command after a recheck is timed from the recheck.
2. Gate 2 at 1,024: under typing far heavier than a person's, the second Create was not due 34
   minutes after the first snapshot. Whether 1,024 suits real sessions is the operator's call.
3. Gate 3 is unreadable past the first minutes (CARD-RENDER-LARGE-DAY with short cards). Before the
   next gate: run the service outside the harness's process, and type on a fresh day now and then.
4. The 1.24 MB install's final step held the page 413 and 722 ms; measure it on a page not already slow.

## What ran, and what I decided without asking

Builds `auto`, `manual`, `auto256` and runs B1, A0, B2, A50, one per hold of the shared lock, each
released (`lab-index.txt`: 7 holds, 7 releases, no stale lock; the 7th was B3's wait). Harness in
`scripts/performance/lab594/` only during each build or run, filed as `lab-*.txt`; raw runs
`lab-*.json.gz`, hashed in `evidence.json`; `lab-analysis.txt` recomputed from them. No unit, node
or packaged test ran. Decided: one transform joining phase 583's Worker records and phase 588's
install marks (scheduler anchors moved to phases 584 and 592, with records for the upload count,
decisions, hints and rechecks); harness additions (30 s load samples, a stall recorder for its own
process from A0 on, a shown-twice check, a 40-minute cap); `auto256`; gate 3's local reading;
windows (commands of either device; from the earlier of the Verify's end and the device's install
start to 20 s after); quiet as no other test process and load under 3 (B) or 4 (A).

## Not established

Whether B's card is the in-process service; the gate at a larger snapshot on a page that is not slow
(part C not run); a prune at 0 ms; a third short run; 150 ms; a phone. One Mac, a desktop, headless
Chromium, two devices and the service on one machine, generated accounts in throwaway profiles.

## At review

By the coordinating session, 2026-11-29. Kept short. No product or test file changed; the builder's working copy differs from its base only by this folder.

**Cut short by the coordinating session.** The third short run and the larger-snapshot run were not made. The operator had other work (Codex's fixes) waiting for the machine: "so what i'm gathering is that this task will delay codex so long that it'd probably be able to start and finish the rest of the backlog before this lab gate rerun finishes running". By then they had committed phase 591, so no decision waited on the remaining runs, and a gate that decides switching automation on has to run again after those fixes in any case. Starting a two-hour timed job without saying what it would hold up was my mistake.

**Recounted** from the raw runs with a script of my own (`review-recount-A.py.txt`, `review-recount-A.txt`; the short runs with phase 588's, `review-recount-B.txt`):

| Run, device, install | Storage task | Compose field held | Longest card in the 20 s after | Median card in the 20 s before |
|---|---:|---:|---:|---:|
| 0 ms, A, snapshot 1 | 3,632 ms | 0 ms | 397 ms | 208 ms |
| 0 ms, B, snapshot 1 | 1,941 ms | 0 ms | 315 ms | 206 ms |
| 50 ms, A, snapshot 1 | 3,756 ms | 0 ms | 341 ms | 240 ms |
| 50 ms, B, snapshot 1 | 1,922 ms | 0 ms | 330 ms | 242 ms |
| 50 ms, A, snapshot 2 (1.24 MB) | 6,240 ms | 0 ms | 1,485 ms | 920 ms |
| 50 ms, B, snapshot 2 (1.24 MB) | 4,027 ms | 0 ms | 1,677 ms | 944 ms |

So the finding that failed phase 583's gate is gone: the field is never held around an install, where it was held up to 5.8 s. Every card typed (5,926 and 4,308) shows on both devices at the end, none twice. My figures differ from the record's by a few milliseconds where the windows differ (1,485 against 1,405 ms; medians over 20 s against its "just before").

**What this run does not show.** The cards themselves are slow by then, for a reason that is not history: one day holding thousands of cards (CARD-RENDER-LARGE-DAY). That makes the brief's typing gate nearly empty late in a run, as the builder says, and it means the figures after snapshot 2 say little about an install on an ordinary page.

**The short runs.** One card on each device over the bound again, on a quiet machine (201 / 206 ms against 153 / 156), about half a second before the Verify ended, and none on the loaded machine. The builder's reading, that the lab's own service shares a process with the browsers' driver, fits the timing and is not established. It is before either install and outside the Worker and the page.

**Not checked by me:** gates 1, 2, 4 and 5 beyond reading the record; the stricter local reading of gate 3.

**For the operator.**

1. **Typing is no longer held when a snapshot is installed,** in the full automatic flow as in the short runs.
2. **The start bound still fails as in phase 583:** 10 of 24 and 8 of 25 automatic starts came up to 3.2 s after the minute, each waiting only for nothing unsaved; and one came 5.2 s late because phase 592's recheck runs at the minute and the command after it. The wording decision from phase 583 is still open.
3. **At 1,024 uploads the second snapshot never came due** in 34 minutes of both devices typing a card every 0.4 s (996 uploads counted). So at no network delay there was no second Create and no Prune; the 50 ms run used a lab-only threshold of 256 to see them. Whether 1,024 suits real use is yours; you called it arbitrary when you accepted it.
4. **A day with thousands of cards slows every card** (31 ms to 1.9 s over 40 minutes here). That is its own problem, outside history.
5. **Before the next gate:** run the service outside the harness's process and spread typing over days, as the builder suggests; and run it after Codex's fixes.

**Files added at review:** `review-sha.txt`, `review-recount-A.py.txt`, `review-recount-A.txt`, `review-recount-B.txt`. `for-backlog.md` is kept as the builder wrote it; its text is merged into `docs/product-backlog.md`.
