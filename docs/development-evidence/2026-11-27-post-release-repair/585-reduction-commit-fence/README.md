# Phase 585 — the reduction commit's input fence: investigated, not built

Base: `06e26af1d` plus the four waiting patches (579, 582, 581, 580). Worktree
`/Users/thomasingalls/Code/done/.claude/worktrees/agent-a322bca7a41e99212`. No product or test file
changed. This folder is the only change.

**Outcome.** Nothing was built. The part of the commit that must run with no input in between (the
era switch and the page's key switch) took 176 ms at 2,000 positions in Chromium, and the
verification that recorded decisions require before input resumes took 166 ms more. The gate asks
for every key to show within 100 ms. No change inside the recorded decisions can reach that, and
that part grows with history. The options are below; they are the operator's to choose.

## 1. What runs inside the fence, and how long it takes

**Browser, 2,000 positions** (one run, `lab-base1-summary.txt`): phase 565's `snap-2000` (device A,
14,435 rows at the commit), the released flags plus the profile-only timers, desktop headless
Chromium. Fence 598 ms, page clock, from `workspaceFence` to its reply. Worker clock:

| Step (code) | ms | Kind |
|---|---:|---|
| Page: take the queue head, flush (`admissionQueue.ts:1172-1184`) | 0.6 | waiting: none (journal was empty) |
| Worker: `withFence` pins the journal (`accountWorkerRuntime.ts:118-125`), runs `retentionReady`, retires flights (`accountReceive.ts:1241-1257`) | ~25 | checks |
| Fresh authority, plan copy, preflight read and compare (`contentStore.ts:1080-1093`) | 88 | read-only |
| Reserve exchange, seal, counter MACs (`localRetentionStorage.ts:219-279`) | 115 | durable, old representation, old era |
| **Era switch**: replace exchange, census + compare + clear + counter (`localRetentionStorage.ts:281-287`) | **176** | must be atomic with the key switch |
| Readback, reload, replay, end authority (`contentStore.ts:1111-1139`) | 166 | required before input resumes (decisions below) |
| Cleanup and cache removal (`contentStore.ts:1140-1150`) | ~7 | — |
| Context copy (fresh authority task, `accountReceive.ts:2464-2482`), `workspaceContext`, **page key switch** (`windowAccountMirror.ts:219-300`: 1.2 ms of page time), replies | ~20 | must be atomic |

`retentionFenced` (the commit's whole callback) was 577.5 ms. Storage-queue waiting was 16 ms over
the whole run's 31 storage tasks. So almost all of the fence is the Worker's own commit work, not
waiting. The commit completed (rows 14,435 to 21).

**Keys, same run.** Ten idle keys 100 ms apart, before the commit: in the field 1.6 to 4.5 ms after
keydown, painted by 3.1 to 6.2 ms. Six keys pressed inside the fence, 100 ms apart: in the field 73,
177, 283, 389, 494 and 600 ms after their keydown, all in one update when the fence ended. Two keys
after it: 1.5 and 1.8 ms. All 18 characters are in the card. "Input is waiting to be saved." showed
from the fence's start to 606 ms. This matches phase 574 (497 and 595 ms fences).

**Unit harness, two sizes** (`fence.probe.ts.txt`: phase 556's probe with the product's own
profile-only timers; real content owner and WebCrypto, fake in-memory IndexedDB, Node; no
authority checks, no page). `probe-1600.json` and `probe-3200.json`, ms, median of runs:

| Rows (≈ positions) | Preflight | Reserve | Era switch | Readback + reload + replay | Commit |
|---|---:|---:|---:|---:|---:|
| 14,400 (≈ 2,000) | 67 | 88 | 74 | 50 | 299 |
| 28,800 (≈ 4,000) | 131 | 173 | 150 | 87 to 121 | 588 to 638 |

Every step that touches the history doubles with it. 8,000 positions was not run: seeding the probe
took 45 s at 14,400 rows and 265 s at 28,800, so 57,600 rows would take about 20 minutes or more.
No larger browser snapshot exists (phase 574: growing one takes about 30 minutes per 1,000).

## 2. What must be atomic with the key switch, and why

The page journals each key synchronously under its current binding before it shows it (decision
2026-10-28, `decisions.md:5956`; `journalStore.ts:306-325`). The binding names the journal era, and
a reader refuses any entry whose era is not its own (`journalEra.ts:61-77`). If a key were admitted:

| Where | What would happen |
|---|---|
| Before the fence takes the head | Flushed into rows by the fence (`admissionQueue.ts:1184`); the preflight compare sees a changed inventory (`contentStore.ts:1092`) and the attempt yields. Safe; today's behaviour. |
| After the flush, during the preflight or the reserve | Journaled under the old era. The Worker's pinned snapshot still says empty, so `checkJournal` passes (`accountCapture.ts:779-787`). The entry is still there when the era switches: next row. |
| From the era switch to the page key switch | An old-era entry under a new-era store. The rebind refuses a non-empty journal and closes the session (`windowAccountMirror.ts:258-263`); reopening refuses the cross-era journal and keeps it (`account-local-retention-fences.md:40`): the device needs repair, the key is stuck. Accepting it instead reopens the 2026-10-13 counterexample (a retired capsule identity read as new). |
| Between the rebind's two halves | The pending check (`:258`) and the swap (`:279-288`) straddle two awaits (`:252`, `:277`). A key in between lands in the old owner, which is then disposed (`:288`): orphaned. |
| After the key switch | Journaled under the new era, which matches storage. Safe for the key. |

**Must have no input in between:** the fence's flush, the era switch, the context copy and the page
key switch. **Also inside by recorded decision, not by key safety:** the readback, reload and replay.
**Happen to run inside:** the preflight, the reserve and the seal (read-only or old-representation).

Decisions read: 2026-10-13 "Select local retirement evidence rules" (`decisions.md:4542-4545`:
"Change the era atomically with source retirement under the existing empty-journal/admission
fence"; cross-era journals refuse); 2026-10-28 synchronous sealed append (`:5956`); 2026-10-29
worker conversion (`:5977-5978`); 2026-10-29 rebind under the final admission head (`:5994-6002`);
2026-10-29 Worker history mutation reserved through Window acknowledgment (`:6004-6011`: "automatic
preparation must retain its existing input-priority/resumable design"); 2026-10-29 maintenance final
effects require the admission head (`:6103-6107`). Contracts: `account-local-retention-removal.md`
36-57 (step 5: verify "before releasing admission"; one strict transaction; no partial cut) and
99-100 ("no bounded typing-pause claim"); `completed.md:14161-14162` ("Readback authenticates the
reduced result before admission can resume"); `account-local-retention-resumption-design.md:114-116`
("A provisional final fenced exchange target is 250ms; evidence must establish it or select smaller
cuts"). The operator, 2026-11-27: "it's important to me that we don't create an unskippable pause on
user input if we're running maintenance tasks automatically".

## 3. The smallest change, and why none was built

Times are from the browser run at 2,000 positions; all grow with history.

| Option | Fence left | Amends | Meets 100 ms |
|---|---:|---|---|
| A. Preflight, reserve and seal before the fence; the fence refuses (input cuts the attempt) instead of flushing | 370 to 395 ms | removal contract step 1 order | no |
| B. A, plus reload and replay after the key switch (the readback compare stays before it: it proves the era committed) | 255 to 280 ms | A, plus removal step 5 and `completed.md:14161` | no |
| C. Commit a small switch (baseline, pointer, era) and delete retired rows later, outside the fence | small, flat | stored format; removal contract (one transaction, no partial cut); readers | likely; not measured |
| D. Fence as today, but input cuts the commit at any point before the era switch (the first ~230 ms) | ~370 ms for a key pressed as the switch starts | none, by reading (2026-10-29 input priority) | no |

A needs the Worker to enter the page's fence from inside its own storage task. The fence's flush
needs that same storage queue, so it would deadlock unless the fence refuses a non-empty journal.

**Crash at each step, today:** before the reserve, nothing durable and the journal empty: reopens
unreduced. After the reserve, before the switch: the range is burned and the old era stays: reopens
unreduced. After the switch, before or during the key switch: new era, empty journal: reopens
reduced; a lost reply retries as "already removed". A and D keep these, plus old-era keys typed
before the switch replay normally. B adds: a crash during the replay with keys typed under the new era
reopens with a matching pair. C adds a state with retired rows still present, which today's readers
reject ("Reappearing prefix rows are rejected").

**Recommendation.** Only C bounds the pause independent of history; it is a format and design change
that needs the operator's decision, a design note and a security review. Inside the decisions, D is
safe by construction but does not meet the gate. I would not build A or B: they reorder the key-switch
path, amend contracts, and still leave 255 to 395 ms at 2,000 positions.

## 4. Progress saves

By reading, a save takes the same path: `contextQueue.run` (`accountReceive.ts:1222-1231`,
`workerContextQueue.ts:23-34`) enters the same fenced flight, then the context copy and a
same-key rebind (the fingerprint guard refuses a key change, `windowAccountMirror.ts:256`). Input
waits for all of it. The probe's save work: 516 ms at 14,400 rows with a forced 500 ms slice, and
1,120 ms at 28,800 rows with the production slice. No save happened in the browser run (the pass
finished in one slice on a desktop), so no browser save was measured. A save changes no key
material; its fence comes from the 2026-10-29 "maintenance final effects" decision and its
journal-empty check. A different change would cover saves (taking them out of the page fence),
which amends that decision. The resumption design lists "No storage/admission monopolization" for
saves (`account-local-retention-resumption-design.md:124`); today they hold admission.

## What I ran

- `fence.probe.ts` copied into `scripts/performance/reduction-cost/`, run and removed (filed here
  as `.txt`): 64 pairs (try), 1,600 pairs (3 arms), 3,200 pairs (2 arms); under the lock for the last two.
- One browser run, `lab585.mjs` on a scratch build (`build-lab.sh.txt`, `lab-run.sh.txt`), under the
  lock; the page probe is phase 574's `probe-init.js`, unchanged (same sha256).
- `vitest run` of `test/workerWorkspaceQueues.test.ts`, `test/windowAccountMirrorRebind.test.ts`,
  `test/retentionFenceCollision.test.ts`, `test/windowJoinedMirror.test.ts`: 38 passed, at the base.
- Not run: no tests added, so no variants; no gate; no packaged spec; no typecheck (no code changed).

## What I decided without asking

Not to build; to use 3,200 pairs as the larger size; to measure saves in the harness only.

## Not established

- One browser run; one machine with other builders' unit tests running; no phone; no browser save.
- Option C's fence time and its reader rules; whether D starves the commit under steady typing.
- Why a progress save needs an empty journal, beyond the decision that requires it.
- No new product sentence.

## At review

By the coordinating session, 2026-11-29. Nothing was built, so there is no code to review and nothing joins the security review list from this phase.

**Checked.** Four of the record's citations, against the code and the documents: the rebind refuses a non-empty journal and disposes the old journal owner (`src/crdt/windowAccountMirror.ts`, the lines the record names); "Change the era atomically with source retirement under the existing empty-journal/admission fence" (`docs/decisions.md`, the 2026-10-13 entry); the removal contract's "it has no bounded typing-pause claim"; and the resumption design's "A provisional final fenced exchange target is 250ms; evidence must establish it or select smaller cuts". All four read as the record says. The measurements were not run again: they are the builder's one browser run and its unit harness at two sizes.

**Worth knowing.** The resumption design set a provisional target of 250 ms for the final fenced exchange. The measured fence is 598 ms at 2,000 positions and doubles with history.

**The operator's decision,** 2026-11-29. Asked "For typing held during a reduction commit: build the small fix now, or design the format change?", they answered: "small fix now, record your design for the format change and call it out loudly for codex, and remind me about it before i pass work for review to codex". So:

- phase 586 builds option D (input before the switch ends the commit attempt);
- phase 587 writes the design for option C as `docs/account-local-retention-switch-design.md`, with a section for the reviewer at its top, and builds none of it;
- the coordinating session reminds the operator of that design before they pass work to Codex.

Not decided: a progress save holding input (REDUCE-SAVE-FENCE), which rests on a different decision.

`for-backlog.md` is kept as the builder wrote it; its text is merged into `docs/product-backlog.md`. `for-decisions.md` has no entry, since nothing was built; the operator's decision is in `docs/decisions.md`.
