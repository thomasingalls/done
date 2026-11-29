# Ordinary Account compaction on the proposed state row

**Compaction introduced no change in coverage verdict or visible writing in these 262 fixtures.** The 61 product histories already unresolved at source remained unresolved. All 180 generated histories in Group A stayed covered. The split-emoji history stayed covered. The conflicting signed originals still disagreed at the same clocks after the trim.

Each verdict triple below is **source / transfer / survivors**. Source uses the pre-compaction saved frames and their authenticated originals. Transfer compares the proposed merged row against the input saved frames and originals and the surviving originals. Survivors compares the row read back after trim against only the originals independently authenticated after trim. Compaction does not discard source capsules or accepted receipts in these fixtures. The transfer and survivor inputs use the cold row verified byte-identical to the observed proposal. The two no-op cases have one seed row throughout.

| Group and histories | Count | Committed reference, source / transfer / survivors | Test-only variant, source / transfer / survivors |
| --- | ---: | --- | --- |
| A — ASCII insertions | 80 | covered / covered / covered | covered / covered / covered |
| A — two Yjs writers, including one-unit deletes | 100 | covered / covered / covered | covered / covered / covered |
| A — signed peer emoji deleted by two individual edits | 1 | covered / covered / covered | covered / covered / covered |
| A — signed `ABC` and `XYZ` at the same clocks | 1 | conflict / conflict / conflict | conflict / conflict / conflict |
| B — compose, undo and redo, already unresolved | 7 | unresolved / unresolved / unresolved | covered / covered / covered |
| B — compose, undo and redo, initially covered | 13 | covered / covered / covered | covered / covered / covered |
| B — text and commands through two product editors, already unresolved | 54 | unresolved / unresolved / unresolved | covered / covered / covered |
| B — text and commands through two product editors, initially covered | 6 | covered / covered / covered | covered / covered / covered |

**Group A** comprises 182 cases whose complete pre-compaction evidence passed the committed framing check, including both directed cases. The two signed originals still survived. The emoji case went from seven saved content records to one and kept all 11 original observations. The collision went from five content records to one and kept all nine original observations. The table abbreviates the reference's `coverage-identity-conflict` verdict as “conflict”. **Group B** comprises 80 histories. **61/80 were unresolved before compaction.** The other 19 stayed covered, including two without an edit after the seed state. Those two skipped the replacement. In total the owner made 260 actual replacements.

**What ran.** A disposable fake IndexedDB held encrypted, signed fixture histories. The normal Account content owner ran its ordinary compactor, from authenticated census through publication and exact-row removal. The probe observed the bytes at the real compactor's publish call, passed them through, cold-opened a fresh owner, and authenticated both the resulting row and the originals from full protocol replay. It verified that exactly the original content keys retired, the replacement bytes matched, and every non-content row and original survived. Neither fixture selection nor the compactor consulted a reduction candidate. The Group B run reused the actual saved and source frames from Part 1, with the same one-position-per-source fixture packing.

**Visible-writing stop condition.** For each proposed replacement the probe compared the root texts including deltas, the workspace maps including nested card bodies and order, and the fixture texts against replay of the pre-trim frames. It checked the proposal alone, the temporary union of old rows plus proposal, and the cold post-trim rows. Every replay fully integrated its dependencies. A visible difference would have stopped the serial run. There were none. In the signed-collision case the visible projection stayed the same even though the two underlying claims disagree.

**Limits.** The finding is for these generated in-memory database histories and the ordinary main-thread compactor. I read the existing compactor and exercised its present behavior. I did not build a guard or test concurrent writers, worker scheduling, crash points, live accounts or the frequency of these histories in use.

[One row per compacted or unchanged fixture](compaction-cases.csv) · [Editing histories and all three Part 1 verdicts](framing-cases.csv) · [Framing analysis](framing.md) · [Reproduction](reproduce.md)
