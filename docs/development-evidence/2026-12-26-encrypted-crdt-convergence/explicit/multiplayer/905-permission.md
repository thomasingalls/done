# Phase 905 · Which permission governs a delayed edit?

Patch 0306 · C · [Lean](Grants.lean) · [Veil](Transition.lean) · [checked witnesses](check.py).

**Keep accepted history and today's right to submit separate.** A permission on each authenticated position applies even to operations that only delete. The grant of a writer lifetime is a second test on operations that create slots. The trial assumes a common, final boundary for each withdrawn credential. The issuer cannot unilaterally move this boundary. A reader still needs to know which authority history is current. No implementation of authority consensus, freshness or key distribution follows.

### Lean results

The four statements compose with the unchanged phase 894 model. Every admitted position had permission. An admission sequence transfers to another grant view preserving that permission on already admitted work. Two settled readers with the same observations and equivalent permission on delivered rows have the same admitted set. With a fixed final position per publisher, an earlier run inside the bounds is included in a settled replay and no later row is admitted. The latter uses a simple withdrawal model, no regrant on the same credential. Closure positions are zero-based, so the bound is a count. Operational positions below start at one.

The common row database, interpretation, immutable writer ownership and authenticated cut are assumptions. The result says nothing about a grant change relabelling a slot, two competing histories or a device unaware it has been revoked. It proves no property of Yjs integration, ciphertext, durability or user intent. No fairness premise in these four results.

### Finite exploration

One previously saved offline edit, an acceptance before or after withdrawal, delayed delivery and dependency, unrelated writing and indefinitely repeated idle turns. Allow out-of-cut receipts on purpose. The checked policy passed 38 states for safety and 88 product states for two temporal properties. A waiting decision with evidence eventually settles if continuously enabled decisions receive a turn. An unrelated ready writer progresses under weak fairness of its own turns. Neither assumes network delivery.

| Changed rule | Required witness observed |
| --- | --- |
| Consult only today's permission | Earlier accepted position denied after withdrawal |
| Trust stale permission | Post-cut position applied |
| Drop private branch | Saved flag lost on withdrawal |
| Require prior success globally | Independent writer waits forever |
| Remove decision fairness | Available evidence, decision waits forever |
| Demand unconditional progress | Accepted position, necessary evidence never arrives |

The saved flag abstracts preservation. The next experiment tests actual serialized originals. The previous branch and replay models remain independent. From the repository root with the phase 895 toolchain, run `python3 docs/development-evidence/2026-12-26-encrypted-crdt-convergence/explicit/multiplayer/check.py /path/to/built/veil`. Lean 4.36.0, pinned Veil, only standard Lean axioms.
