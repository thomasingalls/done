# Phase 898 · How far back can a valid deletion reach?

**A fixed recent window did not preserve progress.** At 64 sources the last 16 labels settled 16 valid deletions and withheld the other 48. A reader retaining the full label table agreed with the original reader on all 64. No test needed to modify the original account service or store.

Patch 0299 · [depth fixture](retention-depth.test.ts) · [Lean conditions](formal/Retained.lean) · [cut representation](897-retention.md).

## One direct deletion per source

Two writers of the same publisher, fixed membership. One insertion at a time. An independent writer pads the suffix with separate one-character texts, one per transaction. Hold the state fixed and ask separately about removing each source's character. Each is valid under full replay. A second version of the oldest character has identical text and insertion bytes but a different occurrence. A direct reference to the first must fail against that version.

| Sources | Yjs state bytes | Latest 1 | Latest 4 | Latest 16 | All | Raw label bytes for all |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 47 | 1 | 4 | 4 | 4 | 128 |
| 16 | 173 | 1 | 4 | 16 | 16 | 512 |
| 64 | 701 | 1 | 4 | 16 | 64 | 2,048 |

Window columns count resolved valid deletions, of the number in the first column. The remaining requests were inconclusive. Every accepted result matched the full reader's encoded Yjs state. Every time the oldest label was evicted, the two distinct histories gave identical retained inputs. The local sibling's claim also became undecidable. These are deliberately tiny generated texts. Raw labels are 32 bytes each before encoding. The table excludes ranges, cursors, flags, packet links and JavaScript storage overhead. The trial stores hexadecimal strings. This is no estimate of real account size or frequency.

## What must remain available

The Lean checks give a sufficient condition for the **dependency decision**. A retained index may know an origin, know a slot is unoccupied, or withhold the answer. Whenever it makes a claim, that claim must match full evidence. A known mismatch settles a dispute even with another unknown target. With all required slot answers, the partial scan always returns the same verdict as the complete scan. Without a discriminating observation, two full histories demanding opposite answers force any sound deterministic reader of that input to withhold its verdict.

These are not proofs of the TypeScript cut builder, the equality labels, duplicate handling, retention of local branches or cryptography. A full history link, additional witness or external lookup could distinguish the inputs. The experiment has ruled out using this window alone, not bounded evidence in general.

## Where to go next

Keep the full reader as the oracle. Before designing a carrier, test what a returning author can supply about a direct target that the receiver has forgotten. Include delete-only retries and an independently captured identical insertion. Compare against keeping one compact range per surviving source. A legitimate edit waiting forever on evidence nobody retains is a progress failure. No product decision to drop, redirect or permanently delay it follows from this work.

The [normal commands](README.md#reproduce-from-the-repository-root) run the depth fixture. Add `--reporter=verbose --silent=false retention-depth.test.ts` for the table in long form. [The pinned runner](formal/895-branches.md) checks the four retention theorems with the phase C proofs and searches.
