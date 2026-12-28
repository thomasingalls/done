# Phase 897 · Can a smaller cut give the same answer?

**Yes for compact labels of all sources in this sample. A fixed recent window already loses a decision at two uploads.** Of two deletions aimed at the remaining half of a split emoji, one should apply and one should be disputed. Keeping only the latest source per publisher made both inconclusive.

Patch 0298 · bounded part of F · [candidate](retention.ts) · [fixtures](retention.test.ts). No persistent change. No account data or service. No rows deleted.

## Inputs and comparison

Start with every clean subset of 15 generated histories. Disputed or waiting positions cannot be silently folded into a cut. Build a separate copy containing the complete Yjs state, stream cursors, and selected identity evidence. Check it is the same when built with reversed delivery. Give a fresh reader one remaining proposal at a time and separately check two possible local originals against that same cut. The reference keeps all originals. Only the test can see the reference and the old rows. The compact reader gets the cut, fixed authority and a packet with compact targets.

| Labels retained per publisher | Clean cuts | Next proposals | Inconclusive | Separate local observations | Inconclusive local |
| --- | ---: | ---: | ---: | ---: | ---: |
| All | 48 | 87 | 0 | 174 | 0 |
| Latest one | 48 | 87 | 2 | 174 | 4 |
| None | 48 | 87 | 34 | 174 | 82 |

**Every decisive verdict matched**, including the exact resulting Yjs state bytes for admissions. Full evidence gave 33 admissions, 20 disputes, 21 waits for evidence, 11 position gaps and two repeats. Without any labels the reader withheld 15 admissions, 15 disputes, two waits and both repeats. Missing older evidence is a separate outcome. A genuinely absent dependency still waits for delivery. A known mismatch takes priority.

## What survives

Each event label in this private test is the output of the platform SHA-256 function on a fixed ordered tuple of scope, creator, occurrence, original bytes and each labelled reference with role, slot and offset. A retained creation has a contiguous writer-clock range and its event label. A delete-only event has a label without a range. This assumes distinct terms have distinct labels in the trial. It makes no claim about authentication or a protocol. The sender still has full evidence at capture. Ancestry stays distinguishable **through a retained child** even when the parent is gone. That does not resolve a direct reference to the parent.

The state vector identifies clocks occupied in the checked common document. Occupied slots without labels cannot be used as evidence for matching, declaring a dispute or spending a slot again. When a delete-only event ages out there is no creation to locate by clock. The conservative trial withholds an otherwise unidentified delete-only proposal on that stream, including a potentially new deletion. An identified local match can be recognized. Unknown local work remains protected.

A distinct pair shows why this matters. One writer inserted A twice in separate restorations with different occurrences. In each history an independent writer on that same publisher then inserted x. The Yjs bytes, cursors, retained label for x and entire one-row evidence view were equal. The very same deletion required admission in one history and dispute in the other. The test only equates the inputs of this candidate. An authenticated history link, outside proof or surviving issuer may carry more information.

**Scope.** Clean cuts, one next proposal, at most one created run per original, no authority change. The state itself can grow. The experiment keeps no new wire field and does not price storage, prove hash equality, implement rolling replacement, or test recovery from already ambiguous snapshots.

Run the [focused commands](README.md#reproduce-from-the-repository-root) adding `--reporter=verbose --silent=false retention.test.ts` to Vitest to print the counts.
