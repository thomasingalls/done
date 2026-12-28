# Phase 965 · What we can inherit from the verified editors

Patches 0358–0366 · [prior-art review and plan](../prior-art/README.md) · [multiplayer contract](../multiplayer-amendment.md)

**Keep native editing. Separate exact names, native address resolution and materialized content.** The most important unresolved case is a legitimate offline view the receiver never checked. The positive evidence-retention result requires the receiver to recognize that view. No new ordering algorithm, format, deployment decision or change to the same-position fork rule.

| Planned investigation | Bounded answer | Remaining premise |
|---|---|---|
| 1 · Lean-Yjs | [957](957-native.md) matched both published interpreters across 39 prefixes. [964](964-units.md) isolates a real payload difference on UTF-16 splits. | Source observation histories and clock embedding were supplied. Need a defensible broadcast translation and native content relation. |
| 2 · Established ordering | [958](958-existing.md) passed 128 cursor placements, move controls and a cycle with the authors' Scala exports. | Require distinct ordered events and honest generation. Ordinary list and tree ordering can leave the research queue. |
| 3 · Restored writer | [959](959-coherence.md) distinguishes a signed splice from a genuine multi-branch delete and preserves grouped Undo over two address shifts. | This was a verified source under fixed authority. Bare legacy deletes remain ambiguous. |
| 4 · Returning author | [960](960-witness.md) matched all 24 full decisions with paths from a previously checked source. | A supplied root can endorse impossible combinations. No known bound on how many old views must remain recognizable. |
| 5 · Withdrawal | [961](961-withdrawal.md) compares hiding an anchor and removing a container over generated independent device traffic. | Permission for the descendant, disclosure to new members and restoration after policy changes need explicit rules. |
| 6 · Proof, progress and feasibility | [962](962-proof.md) proves conditional targeting in Lean and checks the scheduler abstraction in Veil. [963](963-cost.md) identifies expensive large requests. | The prototype's evidence and current lookup assumptions are still unproved for untrusted arbitrary inputs. No case for adopting this per-cell representation. |

## Keep three statements distinct

1. **Which occurrence was named?** Stable identity with an offset, independently linked to admissible history. A signed message can still claim two incompatible bindings.
2. **Which address implements that occurrence here?** Resolve against the current destination at the time of application. Preserve a verified old observation across unrelated replacements. Discard its stale numeric translation. If the relevant authority changes, evaluate eligibility again.
3. **Which content and descendants remain observable?** This depends on native operations and visibility policy. A split can replace both halves even when only one was deleted. A map removal can hide a still-authorized child. Neither is explained by substituting the wrong writer identity.

## Next decision before designing another certificate

**Can the receiver independently validate the part of an unseen view that matters without reconstructing the whole earlier view?** Closest references are [BFT RGA validity](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/BFT_RGA.thy#L76-L103), [Snapdoc](https://martin.kleppmann.com/papers/snapdoc-pets19.pdf), the [forest extension lemma](../collision/951-proof.md) and [960](960-witness.md). Test this in two steps.

1. With full originals, compare an ever-offline editor's genuine source numbering with another internally consistent numbering that places the same target at the wrong slot. Give the receiver only a common checked base, later admitted originals, their dependencies and the offered command. Omit a sibling which would shift the rank. Distinguish an optional concurrent sibling from one that the command's own evidence requires. Require one independently derivable address assignment for all declared effects. If the two alternatives remain observationally identical, report exactly what fact is missing. Do not equate omission of an unseen concurrent edit with misconduct.
2. Only if the full reader can decide, remove the old mapping again. Compare recomputing from a closed source subset with using an authenticated range witness and with the simpler contract where the actual replicated command directly names creations. The latter cannot also attest to preservation of a particular signed native transaction unless that relation is checked. Charge witness generation, worst-case transfer and storage across holders. Keep the wide selection in 963 as a ceiling comparison.

Separate policy question for later. When a formerly authorized parent must disappear, may an independently permitted descendant be private and recoverable until reattached? Preserving it in shared state under a shell changes the application contract. Do not choose silently. No new product behavior follows from this series.

## Evidence boundary

Generated accounts, keys, strings and snapshots only. No account-service traffic, persistent user data or product edits. Each phase links the runnable source and assumptions. Lean-Yjs was built from its pinned revision using its own toolchain. Isabelle-generated exports were compiled and exercised as published. Isabelle itself was not rerun. Local Lean and Veil were checked with the earlier pins. The stored [transcript](checks.txt) includes deliberate counterexamples. A second run reproduced it byte for byte. The earlier Vitest fixtures were selectively rerun without edits. No general JS-to-Lean refinement, verified payload normalization, unbounded liveness or format recommendation.

For later comparisons, use the commands in [957](957-native.md), [958](958-existing.md) and [962](962-proof.md). The Node-only runs from this directory are `node pair.mjs`, `node witness.mjs`, `node withdraw.mjs` and `node cost.mjs`. Keep the [earlier controls](../collision/README.md) independent. Require the nearest result, the additional question, both outcomes and a stopping rule at the outset of each future investigation.
