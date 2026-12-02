# Three questions about the phase 602 deletion checks

These experiments use signed phase 603 (`04eedae9a`), its test-only reference comparator and disposable accounts. “Check 2 fails” below means source and transfer both returned `covered` and the independently reopened candidate did not.

## 1. What lets the device reduce later?

**There is no guaranteed retry that will make it eligible.** As long as the three inputs describe the same observations, the verdict repeats. The device can reconsider a different authenticated cut or a different faithful representation while it still has the original evidence.

| Failing history observed | What was missing in the candidate |
| --- | --- |
| Phase 603 direct reduction, 34 stored records | The peer’s last receipt carried the original 📝 at its clocks 9 and 10. The candidate snapshot held two U+FFFD units and one deletion covering both clocks. The independent boundary at clock 10 was gone. Retrying after an unrelated **own** upload, at 41 records, had the same result. |
| Existing two-writer generator, seed 600599, history 11 of 100, 37 records | Same loss at writer 52’s clocks 0 and 1. An unrelated one-clock delete from writer 41 survived, but could not establish writer 52’s boundary at clock 1. |
| Directed run using two admitted product editors, 24 records | One editor inserted 📝. The second removed each UTF-16 unit with a selected backspace, then made a later local edit. The candidate retained the peer insertion and the combined deletion but lacked the boundary at the inserting writer’s clock 1. This exercises the editing API with explicit offsets. It does not establish how often a person selects half a character. |

On each failing history, adding **either** authenticated one-unit deletion to the candidate-only comparison, one at a time, changed `unresolved` to `covered` on the identical snapshot bytes. This diagnostic borrowed evidence from before the cut. A real reader would need that evidence to survive. Phase 603’s source conflict, pending cuts, dropped-observation controls and inconclusive *source* comparisons fail a different condition.

| Route to a later eligible cut | Evidence or state that changes | Stored format and evidence to date |
| --- | --- | --- |
| A required receipt or carried source supplies the split | A surviving authenticated original must establish the boundary at this client and clock, with its deletion covered by the lossy observation. An already superseded receipt cannot simply be selected as the current head. | Existing format when the evidence legitimately occupies a retained slot. A real candidate retained a useful terminal delete in one directed variant. The single-witness diagnostic succeeded on three histories. |
| A later cut supersedes the receipt that requires the explanation | A new accepted upload from the publisher of the original emoji becomes its terminal receipt. Source and transfer still examine the old insertion and both deletes. The candidate proves its new set of obligations. This works only if no other surviving original still requires that missing boundary. | Existing writer and format. Demonstrated on the still-unreduced 34-record history and on generated history 11. An unrelated upload from the other publisher did not rescue the first history. A later legitimate checkpoint or other frontier change helps only insofar as it actually changes these observations. |
| Preserve the concrete representation | Existing ordinary compaction can merge the original update encodings while both halves of the emoji are still present. In the compact-first fixture the reduction snapshot retained the concrete surrogate pair, so its peer receipt agreed directly. | Existing format. One directed history shape demonstrated. The exact native state and retained protocol obligations still have to match. Choosing different snapshot bytes merely because the visible text is the same would not satisfy that rule. |
| Keep more authenticated evidence or reduce a smaller prefix | A writer could preserve a sufficient raw observation or verifiable split witness, or choose an earlier eligible cut and retain an authenticated physical suffix. The future reader must actually receive and verify everything on which the proof depends. | A dedicated authenticated witness field is a stored-format change. Keeping arbitrary physical rows below the cut also changes the reduced-format contract. A contiguous post-cut suffix already has a representation, but the current deletion planner requires a settled current cut and zero physical survivors. Support for selecting and exchanging a smaller cut is unproved. Neither new policy was implemented or demonstrated. |

These are the distinct changes to the proof inputs. Arrival of new corroboration is the first route if it survives the chosen cut. A different encoder is the third only if its bytes remain readable and its replay preserves the required exact state. A more capable verifier could also recognize a proof already present in an unsupported representation, without changing storage or relaxing the rule. No such proof was found in these failing candidate bytes. Treating two replacement glyphs and a single two-unit delete as proof of the former internal boundary would relax the adopted rule. Time, resigning the same bytes, an unbound hash and a cached positive verdict supply none of the missing evidence.

**Frequency.** The denominator is a generated history at a stated cut, except for the separately labelled repeated rebase cuts. The suites have different operation distributions and must be read separately.

| Existing generator or action set | Check 2 failures / histories | Earlier stops |
| --- | ---: | --- |
| Product compose/undo/redo sequences, seed 8941, replayed through Account editing commands | 0/20 | 7 unresolved sources, 13 reached candidate-only with both earlier checks covered. Two histories made no content edits. |
| Account text admission sequences, seed 171510, with both local and peer edits issued through product editors | 0/60 | 54 unresolved sources, 6 reached candidate-only with both earlier checks covered. |
| Two raw Yjs writers with inserts, one-unit deletes and emoji, seed 600599 | 1/100 | All 100 passed source and transfer. |
| ASCII insertion histories, seed 599600, honest branch before the deliberately altered control | 0/80 | All 80 passed source and transfer. |
| Generated signed cuts (30), cuts with allocation holes (12), fresh endpoints of rebase action sets (12) and own/peer endpoints (8) | 0/62 | All passed source and transfer. The existing successive rebase test also passed all 48 replacement cuts across its 12 histories. |

The 80 product-command histories therefore had zero failures by the question’s definition, and only 19 had covered source and transfer. Rerunning those same 60 text sequences with the fixture's usual direct-Yjs peer inserts gave the same counts; these are repeated sequences. For the two editor suites the probe took the saved content frames and original source frames separately, then used the protocol fixture to sign accepted positions. It preserved the writing bytes, used the fixture's signing identities and assigned one accepted position per source at the generator’s end cut. Every early source refusal in those suites contained at least one product frame for which the reference’s `diffUpdate(frame, [0])` byte-round-trip requirement failed. All 19 passing editor sources met that framing check. The early refusals are a separate obstacle to enforcing the reference unchanged.

The intentionally failing example reproduced through the product establishes possibility. None of the denominators estimates incidence in actual accounts. That needs representative product editing histories, including actual publisher batching, composition, undo, UTF-16 selections and the distribution of cuts at which maintenance runs. Only disposable generated writing was used.

## 2. Must ordinary compaction have a guard?

**Yes, for the product-wide rule that evidence is checked before it is discarded.** Ordinary Account compaction can retire a content row containing the only independent observation of a disagreement or split. A reduction gate has no way to examine that row afterward. In the signed-collision fixture the envelopes survived ordinary compaction and still exposed the conflict. That is one case in which the later check can recover the evidence. Reduction can protect its own exchange in isolation, but cannot promise this for every earlier trim.

The compactor must check agreement while the pre-merge rows and authenticated originals are present, then check faithful coverage and what remains independently verifiable from the proposed merged row, other survivors and retained originals. Its permission must be bound to the exact rows addressed by the trim before making the ambiguous replacement authoritative or retiring those rows. This is upstream of the two reduction checks. An earlier compaction pass cannot authorize a later reduction. I read the adopted phase 599 boundary, phase 602 and the existing compaction implementation, and reran the existing compact-first control as part of phase 603. I did not test or build a prospective compaction guard.

## 3. How expensive are the three comparisons?

Peak resident memory follows each elapsed time, in MiB.

| Saved records | Content frames | Source | Transfer | Candidate only |
| ---: | --- | ---: | ---: | ---: |
| 32 | 6 physical + 2 logical | 8.7 ms / 63.4 | 3.1 ms / 62.1 | 6.8 ms / 62.8 |
| 34 | 7 | 9.4 ms / 63.1 | 12.0 ms / 64.4 | 2.2 ms / 61.7 |
| 273 | 42 | 2.7 ms / 62.1 | 2.4 ms / 61.9 | 2.1 ms / 62.1 |
| 36,864 | 8,192 | 195.3 s / 342.2 | 254.1 s / 354.6 | 117.8 ms / 108.0 |
| 44,900 | 13,800 | 369.6 s / 413.3 | 464.2 s / 422.0 | 101.0 ms / 108.8 |

“Records” counts physical content, heads and outbound rows, excluding metadata. “Content” counts saved state/update frames in the source. Each stage ran in a fresh Node 26.13.1 process with detached frames from the authenticated planner input and candidate. The clock starts after input deserialization and explicit GC. Memory is the OS process high-water RSS in MiB. It includes Node, inputs and the reference comparator; it does not measure JS heap alone. The measurement excludes planner time, capture, signing, decrypting and IndexedDB. Some large jobs overlapped on this Mac. These are one-run costs and cannot establish a device latency budget. The early-refusal rows stop before a complete successful comparison.

The 34-row case is the largest direct phase 603 owner case. The 32-row non-deleting case includes separate physical, logical and combined source comparisons. The 273-row editor cut returned `unresolved` at all three stages. The two deep fixtures returned `covered` at every stage. The 36,864-row fixture contains 4,096 own and 4,096 peer positions. The 44,900-row fixture contains 5,000 own positions and 1,100 eight-entry peer receipts. Each deep candidate retained just two original frames. The complete-history source column shows one comparison. The phase 603 observer also calls the source comparator on the combined representation even when there is only one. Its two-call source stage on 36,864 rows took 388.1 s and peaked at 344.2 MiB.

The resident high-water mark had already reached roughly 61–69 MiB after loading inputs. Each reported peak exceeded its process’s prior high-water mark. The figures cannot be interpreted as incremental heap allocated by the comparison. Neither live devices nor a quiet-machine repetition were measured. [Reproduction instructions](reproduce.md)

[Raw results](results.json) · [Disposable test probe](question-probes.patch) · [Original owner dry run](../README.md) · [Reduction design](../../602-retention-pre-deletion-design/README.md)
