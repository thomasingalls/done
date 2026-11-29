# Phase 586 — backlog text

## REDUCE-COMMIT-FENCE (append to the entry)

*Partly repaired in [phase 586](development-evidence/2026-11-27-post-release-repair/586-reduction-commit-input-cut/README.md)
(the operator chose phase 585's option D on 2026-11-29: "small fix now, record your design for the
format change and call it out loudly for codex, and remind me about it before i pass work for review
to codex").* Input reported while the commit holds the input queue now ends the attempt at its next
point before the era switch; the key shows once the attempt unwinds, and the scheduler retries by
its existing clocks (no sooner than 60 s, after 10 s without input). At 2,000 positions in a browser
a key pressed before the reserve showed in 14 ms and one during the reserve in 55 ms (fences of 17
and 205 ms, against 73 to 600 ms late at the base). The worst case before the switch is about 100 to
135 ms, a key landing as the reserve exchange starts. Nothing was lost, and the third attempt
completed after two automatic retries. From the era switch on
nothing changed: a key pressed then still waits for the switch, readback, replay and the page's key
switch, and that part grows with history (176 + 166 + 20 ms at 2,000 positions in phase 585). Only
option C (a small switch transaction, retired rows deleted outside the fence; a stored-format
change) removes it; another agent is writing it up as a design. **The operator asked to be reminded
of option C before work goes to Codex for review.** Security review of phase 586 owed (in the bulk
Codex review). Not measured: a phone, a larger history, how often steady typing cuts a commit.
