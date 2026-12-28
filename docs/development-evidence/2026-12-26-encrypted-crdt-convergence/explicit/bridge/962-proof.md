# Phase 962 · The targeting implication and a progress counterexample

Patch 0363 · [Lean](Targets.lean) · [Veil](Turns.lean) · [runner](check.py) · [checked results including deliberate failures](checks.txt)

**Retain stable evidence across unrelated changes. Re-resolve addresses in the view that will actually receive the command.** The closest results are [indirect simulation](https://github.com/iasakura/lean-yjs/blob/6a1bfe1949602ccc7596b24de0fb0555c5d158ae/LeanYjs/Indirect/Algorithm/Equivalence.lean#L185-L217), [earlier selective evidence](../formal/Retained.lean) and [the branch model](../formal/Branches.lean). The extra question is what remains correct when the origin and destination no longer share an address space and the latter changes during preparation. If checking a source once would cause substitution or prevent progress, the handoff contract would have to change.

### Machine-checked for arbitrary finite target lists

`Bridge.exactTargets` reuses Retained.sound and Reader.apply_iff. A successful selective check followed by successful address resolution gives exactly the ordered list of creation names read at the declared source, and exactly the names on the supplied claims. A name includes its offset. Different destination address tables may succeed with different numbers. Both must yield the same names. `Bridge.sufficientEvidence` gives a positive result when all queried facts are supplied, the full judgment accepts and the destination has all addresses. `Bridge.stale` provides a concrete swap where the unchanged numbers no longer work.

The original full table is a function for one source. Each supplied fact must be sound for **that** table. Destination lookup must resolve to slots which the current table reads as the requested name. Missing lookups fail the whole translation. No arbitrary choice among roots or per-slot assembly from different histories is justified. The theorem covers logical target lists before Yjs coalesces or reorders ranges. No proof of the JS parser, capture of all references, hash implementation, position issuance, Yjs effects, role checks or durability. In particular these premises would be wrong if the destination could change between resolution and effect. Nothing here proves that a returned witness suffices to establish its own authority.

### Bounded model, including infinite executions

Two target placements, one delayed edit, an unrelated writer, a preparatory step and a commit step. A replacement swaps the placement. Checked commit resolves against the current placement atomically. No progress assumption for safety. 32 explicit states passed both safety properties. 108 product states passed three temporal checks. Supplied evidence persists through unrelated replacement. Progress requires weak fairness for continuously enabled preparation and commit, and for supply only where claiming eventual delivery. Unrelated work needs only its own fair turn. A permanently missing witness need never arrive. Fixed authorization and an available destination are assumed.

| Removal | Witness found |
|---|---|
| Use prepared address at commit | Supply, prepare, swap, commit removes the other creation. |
| Allow cursor skip | One transition advances without applying. |
| Forget the verified source evidence on every unrelated swap | Supply and swap can alternate forever. Even weakly fair supply, preparation and commit do not ensure progress. No step requiring the evidence remains continuously enabled. |
| Block independent work on the missing operation | The second writer starves even under its own weak fairness assumption. |
| Drop supply or commit fairness from the corresponding stronger property | A loop keeps the operation unfinished in each case. |

These are finite Veil verdicts, including explicit failing controls. No unbounded scheduler proof or concrete Worker refinement. Changes to the relevant cut or authority can invalidate evidence. That is different from the unrelated swap modeled here.

Run `python3 check.py /path/to/veil` with Lean 4.36.0 on PATH and the earlier built [Veil checkout](https://github.com/verse-lab/veil/commit/d618dab314bf67d96f78e1ef226e9b2eb45f9080). This uses the local model toolchain, independently of the 4.26.0-rc2 upstream comparison. Earlier proofs are imported unchanged.
