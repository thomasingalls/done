# Phase 587 — backlog text

## REDUCE-COMMIT-FENCE (append to the entry)

*Design written in [phase 587](development-evidence/2026-11-27-post-release-repair/587-reduction-switch-design/README.md),
not built: [the switch design](account-local-retention-switch-design.md). **Codex security review
required before any of it is built; the operator asked on 2026-11-29 to be reminded of it before
they pass work to Codex.*** It works out phase 585's option C. Inside the fence the commit writes only
the new baseline chunks, pointer and era, plus a signed list of the retired rows (a new `history`
value under counter v5 and one new metadata record), in a transaction that reads and deletes no row.
Preflight, reserve and seal move before the fence; the replay verification moves after it. A Worker
task deletes the retired rows later, in batches checked against the list, outside the fence and
yielding to input. Estimated fence: 35 to 95 ms on a desktop, flat in rows; by reading and
assumption, not measured; a phone may still miss 100 ms. It amends nine recorded contracts and
decisions (listed at the top of the design), is one-way for the 2026-11-27 build, and stops two
partial restores being detected while deletion is pending. Before building: measure the switch
transaction in Chromium (kill lines in the design's section 10) and alternative E, which needs no
format change: reduce often enough that each commit covers a small suffix, with the first reduction
of a long history run as an explicit action (`decisions.md:6009-6010`).
