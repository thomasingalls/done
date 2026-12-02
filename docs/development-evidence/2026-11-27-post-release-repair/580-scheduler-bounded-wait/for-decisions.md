## 2026-11-29 — automatic history starts after a bounded wait under continuous typing (phase 580)

The operator adopted investigation 569i's plan on 2026-11-28 ("i'm happy to adopt these
recommendations", "looks good to me"); its step S6 reads: the scheduler starts after quiet, or
after a bounded wait under continuous typing, and never cancels a running command. The operator's
condition for automatic work, 2026-11-27: "it's important to me that we don't create an
unskippable pause on user input if we're running maintenance tasks automatically". On switching
the flag on: "i'd like to see it working after the whole set of planned work is done, but probably
yes". `VITE_ACCOUNT_HISTORY_AUTO` stays off.

This amends phase 126's rule (2026-10-27) that an automatic command waits for ten seconds of input
quiet and quiet foreground send and receive lanes. Its assumption, that a command holds the storage
queue for its whole length, expired with phases 575 (a command runs beside sync) and 578 (its
requests take only what sync leaves of the allowance). Ten quiet seconds with every condition
holding still start a command at once. Under input that never pauses that long, a due command
starts at the latest one minute after it became due (the first look that found it due; for each
later command of a turn, the end of the one before); input and hints never move that moment. Once
the minute is over, quiet sync lanes are no longer required; a visible page, a ready gate, no
passkey needed, a durable workspace, no other history command, no local-history removal and no
automatic local reduction still are, with no timer while one fails (the event that restores it
calls the scheduler). Input between two commands pauses a turn instead of ending it; newer control
evidence still ends it and asks for a fresh inspection. Nothing starts in an owner's first ten
seconds (phase 578's allowance estimate starts empty). Nothing cancels a running command. The
builder chose these without asking: one minute (a proposal, not a measurement, **for the operator
to confirm**), the same minute between commands (the alternative is no wait once a turn has
started), a paused turn keeping its next command while a kept condition fails, and no new status
field (each status change wakes local reduction, which treats it as a new event). Not amended:
the 1,024-record and one-hour creation policy, events plus backoff for failures, halting on unknown
failures, the four-command turn, parking, and how a command runs (phases 575 and 578). No stored
format, wire message, service or product sentence changes
([phase 580 record](development-evidence/2026-11-27-post-release-repair/580-scheduler-bounded-wait/README.md)).
