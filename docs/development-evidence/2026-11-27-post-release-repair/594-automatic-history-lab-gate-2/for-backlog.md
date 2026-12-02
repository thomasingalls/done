# Phase 594: text to add to the backlog

**HIST-INSTALL-HOLDS-WRITING** — add:
*Phase 594 (the full lab gate on phase 591's code):* typing is no longer held by an install. After
each of three admissions (0.31 to 1.24 MB) the compose field was never read-only (phase 583: up to
5.8 s) and cards in the 20 s after stayed inside the gate's bounds: at most 397 / 315 ms and
342 / 330 ms after the first snapshot (cards took about 150 to 175 ms at the median just before),
1,405 / 1,677 ms after the 1.24 MB one (about 810 ms before, on pages already slowed by a full day).
The storage task is as long as before (3.6 to 3.8 s on A with about 18,000 saved records, 1.9 s on
B with about 9,000; 6.2 and 4.0 s for the 1.24 MB snapshot), and the page waited 109 to 143 ms for
the final step of the small ones, 413 and 722 ms for the 1.24 MB one. Not measured: that final step
on a page that is not already slow; a larger snapshot without long cards (phase 594's part C was not
run).

**AUTO-HIST-STAGES** — add:
*Phase 594 (lab, a card every 0.4 s on both devices):* at the operator's 1,024 uploads the second
Create was not due 34 minutes after the first snapshot (996 uploads at the last inspection), so the
chain stopped at Create, Verify and Resume in a 40-minute run. With the threshold lowered to 256 in a
lab build only, Create, Verify, Resume and Prune each ran twice, none failed, parked or halted, and
no request was refused with 429. The start bound still fails as in phase 583: 10 of 24 and 8 of 25
starts late, each waiting only for `durable` (up to 3.2 s), plus one Prune 5.2 s late because the
recheck before it (phase 592) ran at its minute. The two decisions phase 583 asked for still stand.

**AUTO-HIST-HINT-RESTARTS** — add:
*Measured in phase 594's lab gate:* no needless restart in either run (phase 583: two a run). Of the
hints that met a paused sequence, the recheck found the catalog changed three times (each time the
other device's snapshot pending, so Verify replaced a Create that would have been wasted) and
unchanged once (a Prune went on in place, but 5.2 s past its minute: the recheck took the minute).

**CARD-RENDER-LARGE-DAY** — add:
*Phase 594:* short cards do it too, on the active day. Typing a card every 0.4 s on both devices,
the median card went from 31 ms to 291 ms after 6 minutes, about 1 s after 24 and 1.9 s after 38
(about 5,900 cards on the day); the page's main thread showed stalls of 250 to 490 ms. This makes
the automatic history gate unreadable past the first minutes of a run.

**SYNC-STEADY-TYPING-BACKLOG** — add:
*Phase 594:* the same in both full runs: arrival on the other device had a median of 9.9 s (0 ms,
40 minutes) and 7.4 s (50 ms, 19 minutes), at most 44.9 s and 31.6 s, with or without a command.
The lab's account service runs in the harness's process, which stalled over 100 ms 417 times in the
40-minute run (longest 2.0 s) and also drives both browsers; that may add to it, and to typing.
