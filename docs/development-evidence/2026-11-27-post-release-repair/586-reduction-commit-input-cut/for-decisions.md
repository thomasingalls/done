# Phase 586 — decisions text, ready to paste

### 2026-11-29 — Typing ends a local-reduction commit attempt before its era switch (phase 586)

Asked "For typing held during a reduction commit: build the small fix now, or design the format
change?", the operator answered on 2026-11-29: "small fix now, record your design for the format
change and call it out loudly for codex, and remind me about it before i pass work for review to
codex". The small fix is phase 585's option D, built here; the format change (option C) is being
written up as a design by another agent and is not built.

**Decision (the builder's, inside the brief).** While a local-reduction commit holds the page's
input queue, input the page reports on its existing activity route (keydown, beforeinput,
pointerdown) ends the attempt at the commit's next point before the era switch. The last such point
is immediately before the replace exchange. A cut there leaves storage on the old era, at most with
one reserved range burned (never reused); the fenced flight ends normally with an empty handoff and
a same-key rebind, the waiting input is admitted, and the scheduler retries by its existing clocks.
From the replace exchange on (era switch, readback, replay, context copy, the page's key switch)
nothing changes. A lost or late report leaves the commit running as before. The report authorizes
nothing. A cut is the one failure after the commit's first durable write that does not close the
session, because its state is known.

**Amends no recorded decision.** The era still changes atomically under the empty-journal admission
fence (2026-10-13, rule 3); readback and replay still precede the end of the fence (removal contract,
step 5); "An interruption burns that range; no retry reuses it" (removal contract, step 3) is the
post-reserve cut; uncertain failures still close the owner; automatic preparation keeps its
input-priority, resumable design (2026-10-29, phase 175). Progress saves are unchanged
(REDUCE-SAVE-FENCE). No stored format, wire message or product sentence changes. A security review is
owed before release; it joins the operator's bulk Codex review.

**Owed:** the reminder the operator asked for, about option C, before work goes to Codex for review.
