# Phase 585 — backlog text

## REDUCE-COMMIT-FENCE (append to the entry)

*Investigated in [phase 585](development-evidence/2026-11-27-post-release-repair/585-reduction-commit-fence/README.md),
not built.* At 2,000 positions in Chromium the fence was 598 ms, almost all of it the Worker's own
commit work (storage waiting 16 ms over the whole run; the page's flush 0.6 ms; the page's key
switch 1.2 ms). Split: preflight 88 ms, reserve 115 ms, the era switch 176 ms, readback, reload and
replay 166 ms, context copy and key switch about 19 ms. Six keys pressed inside it showed 73 to
600 ms late; idle keys showed in 2 to 5 ms. In the unit harness every history-sized step doubles
from 14,400 to 28,800 rows (commit 299 to about 610 ms). What must have no input in between is the
flush, the era switch and the page's key switch: an old-era key journaled before the switch is
refused afterwards and leaves the device needing repair. The verification after the switch is
inside by decision (2026-10-13; removal contract step 5). The era switch alone exceeds the 100 ms
the gate asks for, so no change inside the recorded decisions makes typing show. Options for the
operator, with fences left at 2,000 positions: A, preflight and reserve before the fence (370 to
395 ms); B, A plus replay after the switch (255 to 280 ms); C, a small switch transaction with
retired rows deleted later outside the fence (stored-format change; the only option that does not
grow with history; not measured); D, input cuts the commit before the switch (worst case about
370 ms). Recommended: C, after a design note and a security review; D is safe but does not meet the
gate. Not measured: a phone, 8,000 positions, option C.

## REDUCE-SAVE-FENCE (new entry, after REDUCE-COMMIT-FENCE)

- **REDUCE-SAVE-FENCE — a reduction progress save holds input too.** *read, and measured in the unit
  harness only* (phase 585). A save goes through the same fenced flight as the commit
  (`accountReceive.ts`, `contextQueue.run`; `workerContextQueue.ts`), then a context copy and a
  same-key rebind, so local input waits for the whole save. The harness's save work: 516 ms at
  14,400 rows with a forced 500 ms slice, 1,120 ms at 28,800 rows with the production slice. Saves
  happen where slices are cut: longer histories and slower devices, so the hold is longest on a
  phone. A save changes no key material; its fence comes from the 2026-10-29 decision "maintenance
  final effects require the actual admission head" and its journal-empty check. The resumption
  design lists "No storage/admission monopolization" for saves. Taking saves out of the page fence
  would amend that decision; the operator's call. Not measured in a browser.

## BANNER-NOT-INPUT (append to the entry)

*Phase 585, at the base:* during a reduction commit the notice showed for the whole 598 ms fence
(606 ms on screen) while six keys waited, so there it was true. A 2 ms flicker followed about
270 ms after the fence ended, 126 ms after the last key; its cause was not traced.
