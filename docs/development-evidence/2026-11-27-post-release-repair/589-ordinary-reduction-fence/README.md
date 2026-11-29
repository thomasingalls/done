# Phase 589 — how long an ordinary automatic reduction holds typing: measured, nothing built

Base: `b67fa9565` plus the three waiting patches (583/585/587 records, 584, 586). Worktree
`/Users/thomasingalls/Code/done/.claude/worktrees/agent-a3eb2858d995c11a7`. No product or test file
changed; this folder is the only change. Desktop headless Chromium, phase 585's lab build (released
flags plus profile-only timers, `build-lab.sh.txt`), sync on. **One run per size.**

## How the stores were built, and how records were counted

- **Records are rows.** The policy's `hint.records` is `records.length` (`src/crdt/accountReceive.ts:688-697`):
  every row of the `content`, `heads` and `outbound` stores (`src/crdt/contentStore.ts:293-306`, `:403-445`).
  The lab counts the same three stores. A commit with nothing typed left **0 rows**, so rows at a
  commit are records since the last reduction.
- **One grow run** (`grow`, 3.5 minutes) on a copy of phase 565's `snap-2000`, device A: its first
  reduction with nothing typed (the control below), five cards from the compose field, then words
  typed into one card at about 13 characters a second. At each target the session closed and the
  profiles, service and seed were copied: 1,143 rows (517 content, 66 heads, 560 outbound), 2,081
  (951/108/1,022) and 4,064 (1,870/195/1,999). In the later sessions a key every 2 s or less kept the
  10 s quiet from passing; rows only grew. Typing added about 2.2 rows per character.
- Each measure run copies a snapshot, opens A, adds one card and waits for the automatic attempt.

## 1. The fence of the next commit, nothing typed

Worker profile timers, ms, grouped as phase 585's table. "Switch begins" sums the Worker steps up to
the replace exchange; "key from the switch on" is the fence minus that: the longest a key can wait with
phase 586 (in brackets, if all unattributed entry time came after the switch).

| Rows at the commit | Fence (page) | Entry, checks | Preflight | Reserve + seal | Era switch | Readback, reload, replay | Cleanup | Context copy, key switch | Switch begins | Key from the switch on |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1,150 (`m1100`) | **87.9** | 15.2 | 9.5 | 11.1 | 15.0 | 29.8 | 0.6 | 6.7 | 38 | **50** (65) |
| 2,088 (`m2000`) | **103.0** | 15.7 | 12.7 | 17.1 | 19.9 | 31.4 | 0.8 | 5.4 | 47 | **56** (72) |
| 4,071 (`m4000`) | **152.6** | 18.2 | 23.1 | 26.2 | 36.0 | 41.1 | 1.7 | 6.3 | 69 | **83** (102) |
| 14,402, first reduction (`grow`) | **499.4** | 20.5 | 83.4 | 87.7 | 157.8 | 138.4 | 6.2 | 5.4 | 193 | **306** (327) |
| 14,435, phase 585 | 598.3 | ~25 | 88 | 115 | 176 | 166 | ~7 | ~20 | ~230 | ~370 |

From 1,150 to 4,071 rows the fence grew about 22 ms per 1,000 rows, from about 62 ms. About 60 ms
does not shrink with rows: entry checks (15 to 18), baseline reload and replay (25 to 30; they follow
the document's size) and the page's key switch (5 to 7). One fence per run, no long task, no page
error. Today's control was 499 ms against phase 585's 598 ms (keys were pressed inside that one).

## 2. Keys pressed through the 1,100 commit (`k1100`, 1,175 rows, one run)

Ten idle keys, then in each attempt a key at a chosen offset into the fence and every 100 ms until it
ended. Keydown to the key in its field, and painted.

| Attempt (60.5 s apart) | Key pressed | Outcome | In field / painted ms | Fence ms | Notice ms |
|---|---:|---|---:|---:|---:|
| Idle, ten keys | — | — | 2.2 to 4.9 / 4.4 to 9.7 | — | — |
| 1 | +5.9 ms | cut before the reserve | 12.5 / 15.1 | 16.9 | 18.4 |
| 2 | +28.2 ms | cut after the reserve (8.3 ms exchange) | 11.0 / 16.1 | 37.7 | 39.2 |
| 3 | +43.9 ms | after the switch began: waited; completed | 43.7 / 46.5 | 85.9 | 87.6 |
| After each fence | — | — | 1.8 to 2.4 | — | — |

"Notice" is how long "Input is waiting to be saved." showed. 16 characters typed, 16 in the card, no
error; 1,175 rows to 9 (the keys typed after the commit).

## 3. Progress saves

None at these sizes: each attempt had exactly one page fence, the commit or a cut, and preparation
finished in one slice (342 ms at 1,150 rows, 640 at 2,088, 1,512 at 4,071, 9,347 at 14,402).

## 4. How often the released policy commits (read, not measured)

`src/crdt/automaticLocalRetention.ts`: at least 1,024 records (`:27`, `:334-340`); 10 s without input
or workspace change (`:28`, `:446-457`, `:663-667`; keys, pointer, own and received changes wake it,
`accountReceive.ts:4335-4347`); 30 minutes after the last completed reduction in this open (`:29`,
`:568`; in memory, so a reopen clears it); 60 s after a cut (`:30`). The hold (`:37`) parks sync only on
the full-check path (`accountReceive.ts:4309`) and does not decide when a commit happens. One card from
the compose field added 8.2 rows (41 for five, measured in `grow`).

| Writing | Rows a minute | When the commit happens | Rows it covers |
|---|---:|---|---:|
| A card a minute | ~8 | 1,024 rows after about 2 hours; a 10 s gap comes between cards | about 1,030 |
| A card every 10 s | ~49 | no 10 s quiet while writing: at the first pause, once 1,024 rows (about 21 min) and 30 minutes have passed | 1,480 after 30 min, 2,950 after an hour, 5,900 after two |

Editing text inside cards adds about 2.2 rows a character, so steady editing passes 1,024 within
minutes and the 30-minute cooldown sets the size (about 2,600 rows at 40 characters a minute).

## Conclusion

At the size an ordinary automatic reduction commits, about 1,100 rows, typing is held for at most the
88 ms fence; with phase 586 a key waits 11 to 13 ms before the switch and about 44 to 50 ms from it:
inside 100 ms. **On a desktop the format change is not needed for the ordinary case. It is needed for
a first reduction** (499 ms fence, about 306 ms for a key from the switch on) **and for a long gap:** the
fence passes 100 ms at about 2,000 rows, and the worst key reaches about 100 ms between 4,000 and
5,500 rows, which a card every 10 s reaches after about 80 to 110 minutes with no 10 s pause. No
cadence brings the fence below the fixed part, about 62 ms here.

## What I ran

- The lab build (4 s) and five browser runs, each under the shared lock (`locked.sh.txt`): `grow`
  13:56-13:59, then `m1100`, `m2000`, `m4000`, `k1100` 14:00-14:04. Runner `lab589.mjs.txt` (phase 586's
  runner in two modes), wrapper `run.sh.txt`, page probe phase 574's `probe-init.js` unchanged (sha256
  `1d24597e…a839a`), summaries by `summarise589.py.txt`. Raw results, summaries and logs: `runs.tar.gz`.
- Not run: no unit, node or packaged tests; no typecheck (no code changed).

## Decided without asking

Stores grown by typing in one card rather than one sync position at a time; targets counted as rows
since the reduction; `k1100` offsets 3, 27 and 42 ms from `m1100`'s timers; the control from `grow`.

## Not established

- One run per size; one Mac with other builders' work beside it; no phone. A phone three times
  slower (the design's assumption) would put the ordinary fence near 260 ms and the worst key near 150 ms.
- Keys only at the 1,100 size; the worst-key figures at 2,000 and 4,000 rows come from the timers.
- Fast typing grew the stores; slower writing or rows received from another device may mix content,
  heads and outbound rows differently at the same count.
- The crossing near 5,500 rows is a straight line through three sizes, not a measurement.
- No new product sentence.

## At review

By the coordinating session, 2026-11-29. A measurement; no product code changed, so there is no diff to review and nothing joins the security review list.

**Recomputed** from the raw runs (`runs.tar.gz`, unpacked) with a script of the coordinating session's own (`review-recompute.py.txt`, output `review-recompute.txt`): the four fences match exactly (87.9, 103.0 and 152.6 ms at 1,150, 2,088 and 4,071 rows; 499.4 ms for the first reduction of 14,402 rows), each store was empty after its commit, and no run had an error. In the keys run the three fences match (16.9, 37.7 and 85.9 ms), and each key pressed inside one waited as long as that fence still had to run: 11.7, 10.0 and 42.6 ms, within about 1 ms of the record's in-field figures. The split of each fence by step and the cadence table were not recomputed; the cadence is read from the policy, as the record says.

**What it means.** The coordinating session asked for this measurement after reading phase 587's design: the 598 ms that started this was a first reduction, and the ordinary case had never been measured. The answer is plain. On a desktop, a device that keeps reducing holds typing for under 100 ms at a commit, and with phase 586 a key waits about 12 ms before the switch and about 45 ms from it. The format change of phase 587's design is not needed for that case. It is still the only thing that would help a first reduction (about half a second) and a device that could not reduce for hours while someone wrote steadily.

**What it does not settle.** No phone: at three times slower, which is the design's assumption and not a measurement, the ordinary fence would be about a quarter of a second. One run per size. Stores grown by fast typing on one device.

**For the operator, when the design comes back from Codex:** this measurement belongs beside it. It makes the cheaper course in the design's section 11 (keep ordinary commits small, and make a first reduction of a long history an explicit action, which a recorded decision already allows) look sufficient on a desktop; a phone measurement would decide it.

`for-backlog.md` is kept as the builder wrote it; its text is merged into `docs/product-backlog.md`.

## After Codex's review (2026-11-29)

A correction to how this was summed up. "Under 100 ms on a desktop" is true of the smallest cohort only: the fences were 88 ms at 1,150 rows, 103 ms at 2,088 and 153 ms at 4,071. Nothing here says what a phone does. See [phase 595](../595-codex-review-2026-11-29/README.md).
