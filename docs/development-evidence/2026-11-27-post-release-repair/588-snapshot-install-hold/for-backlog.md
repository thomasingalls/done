# Phase 588 — backlog text

## HIST-INSTALL-HOLDS-WRITING (append to the entry)

*Measured in [phase 588](development-evidence/2026-11-27-post-release-repair/588-snapshot-install-hold/README.md),
not built.* A short lab scenario reproduces it (manual Create on A, Verify on B, both typing a card
every 0.4 s, about 1.5 minutes per admission): after a 148 KB admission, cards took up to 2,535 ms
(A, 15,230 saved records) and 1,218 ms (B, 6,423) from their turn to the page, against 51 and 60 ms
idle; on reduced devices (about 1,400 records) up to 379 and 568 ms; with a 1.36 MB snapshot on
reduced devices up to 2,114 and 2,184 ms. The page's main thread is idle meanwhile: it waits for
its input queue, which the install holds because it uses the fenced handoff. Almost all of the
install is the readback after the commit: the incremental ledger does not extend over an
installation record, so the device re-checks every saved record (0.44 s at 1,400 records, 0.9 s at
6,400, 2.1 s at 15,200, 3.2 s at 17,000; `incrementalAccountLedger.ts:351-368`). Verification,
loading, cut checks and the write add 0.1 to 0.9 s. What must have no write in between is the
witness-to-commit span, kept exclusive by the storage queue, not by the page fence; and, on the fold
path only, the unsent-writing check through the commit (phase 550), which does need the page fence.
Options for the operator: **P** (recommended) install through the prepared handoff that receipts use,
with the fold path still fenced; same checks and storage task; amends the scope line of the
2026-10-12 prepared-handoff design ("History installation retains the original fenced path"); a
lab-only prototype took the small-snapshot hold to 96 and 109 ms (bound about 160 ms); the storage
queue, and so sync both ways, is still held 0.6 to 4.2 s per install. **I** an incremental readback
over installations (a verification change, review needed; would also shorten the sync hold). **R**
local reduction under steady typing (reduced installs still hold 0.6 to 2.1 s). **C** input cuts the
install before its commit (never installs under steady typing). If P is chosen, it is a security
review item for the operator's bulk Codex review. Not measured: a phone, 50 ms, the fold path under P,
30,000-record devices.

## LOCAL-REDUCTION-NO-BOUNDED-START (append to the entry)

*Phase 588:* reduction shortens an install's readback (0.44 s at about 1,400 records against 2.1 s at
15,200), so this also bounds HIST-INSTALL-HOLDS-WRITING, but reduced installs still hold the page
0.6 s (small snapshot) to 2.1 s (1.36 MB) at the base.

## CARD-RENDER-LARGE-DAY (new entry)

- **CARD-RENDER-LARGE-DAY — a day holding very long cards slows every card's showing** (phase 588,
  lab, not traced). After two cards of 250,000 characters on the active day, each new card took 95 to
  145 ms at the median from its turn to the page with nothing else running, against 35 to 38 ms
  before. Probably rendering; the page's main thread showed no gap over 200 ms.
