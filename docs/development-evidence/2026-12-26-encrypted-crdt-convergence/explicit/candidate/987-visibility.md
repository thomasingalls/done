# Phase 987 · Withhold the disputed note in a trial reader

Patch 0388 · [candidate read](continuation.ts) · [checks](visibility.test.ts)

[986](986-limits.md) shows that the active sequence alone can resurface a withdrawn note. Does a checked withdrawal against this exact creation provide enough evidence to abstain without choosing a branch? **Yes for this fixed-owner model. Permanent resolution remains undecided.**

Use `read()` to derive the display. If the eligible native history would show a note for which an independently valid owner withdrawal exists, return no note and an unresolved marker naming the creation and supporting event IDs. Count all child writes as withheld in this single-note model. Decline local edits of this uncertain container before signing. Other fields remain writable by eligible authors. A withdrawal that is still active already hides its note in the normal way. The low-level `state()` is diagnostic and intentionally retains complete evidence. No interpretation of the disputed position becomes shared writing.

The two exposure cases in 986 now withhold the text both live and after reverse reconstruction, including after an unrelated body edit. Both principal configurations. Removing the extra check displays hidden again. An unauthorized signature does not withhold the note. A withdrawal of the old creation does not affect a replacement at the same path.

**Cost of the trial.** An owner that signed both a valid withdrawal and an alternative at the same position can keep the note unresolved indefinitely in this model. It has no procedure for releasing that hold. The evidence does not justify choosing the alternative or making every such veto irrevocable. A permanent rule needs an independently authorized resolution or an explicit suppression policy. No such decision was made. This check is for historically verified, explicit withdrawal controls. It cannot anticipate unseen packets, eliminate stored plaintext, enforce access on other key holders or generally preserve every native deletion.
