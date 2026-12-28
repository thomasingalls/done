# Phase 1015 · Independent progress in a single encrypted text

Patches 0410–0416 · [Experiment proposed in 1008](../architecture/README.md) · [Multiplayer scope](../multiplayer-amendment.md) · [Native comparison](../candidate/1005-candidate-three.md)

**Advance the direct-effect candidate to a history replacement test.** On this trace, typing at the beginning of the same text can make progress under the same credential, automatically, even if an earlier insertion loses its real anchor. No second grant, native address reserve or explicit release was used. This is a working small candidate, without a production engine decision.

## The discriminating example

Alice's x is at the start. Carol types z after x, then types r at the start of xz. Carol's generator derives a larger order component from the source. It signs an insertion at the root, with no reference to x or z. The chosen order and the exact authenticated occurrence serve different purposes. The interpreter is the unmodified [Da–Kleppmann Scala export](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/BFT_RGA.scala#L278-L322). We supplied the identity encoding, ancestry function, command generation, encrypted delivery, policy checks and projections.

| Bob's evidence | Direct effect | Every declared head required | Every head and declared cursor checked |
|---|---|---|---|
| Only r and Carol's authorization | r | waiting | waiting |
| Plus z and x with x's authorization unknown | r | waiting | waiting |
| All valid | rxz | rxz | rxz |
| Instead, x proven outside the signed scope | r | empty | empty |

In the last row x is denied, z is blocked and r is unchanged. Carol's private local reconstruction remains rxz. A separate control starts from a fully eligible history and then excludes x. Carol's truly dependent s also stops. The direct r stays. Withdrawing the whole object has the wider effect of hiding r in that object, while r in another object stays visible.

The difference is the **signed dependency contract**. Requiring all heads can deliberately enforce a stronger observation barrier. A receiver cannot strip that dependency from an already signed claim. An honest generator placed r as intended under all three contracts. A deliberately low order value can place r after x despite acceptance of a direct effect. Only the explicit cursor check detects that departure from an asserted position. A raw insertion cannot stand in for proof of a user's prior view. No new custom sequence semantics were needed.

## Evidence

| Phase | Result |
|---|---|
| [1009](1009-three.md) | 18 engine deliveries, matching rows and follow-up positions. Poor order and false cursor controls. |
| [1010](1010-eligibility.md) | 144 signed delivery orders, two grant outcomes, clean local reopen and duplicate re-encryption. |
| [1011](1011-continuation.md) | Found and repaired generator overflow at a peer-chosen 64-bit maximum. |
| [1012](1012-restore.md) | 240 restored-writer schedules. Exact deletion, identical text, competing claims and signed substitutions. |
| [1013](1013-loss.md) | Late exclusion and 1,440 withdrawal schedules, including the owner's lost dependency. |
| [1014](1014-model.md) | Lean locality and positive progress for the small admission model. All 768 prediction rows matched the adapter in both directions. |

The old candidate directory was copied unchanged into a separate scratch root and run with its own Vitest configuration. All 60 tests in 25 files passed, including the original native withdrawal and exhausted-spare controls. The Node runner warned about unavailable localStorage. No change to those fixtures, production verification, storage or service.

## Boundaries

* The device authenticates exact effects under generated credentials. The example uses single ASCII letters, a pre-agreed roster, a fixed document with two permanent fields, an authority that issues one statement per slot and a separate owner veto. No global sequencer. An owner can suppress P. Conflicting authority decisions and general membership changes remain open.
* Bob can integrate r without receiving z. A normal reconnect still queues all of Carol's intended shared edits for existing entitled readers. A later refusal cannot retrieve information they already obtained. The test does not send privately scoped drafts. Local acceptance in this fixture uses a recoverable encrypted branch with retained keys. It does not settle release policy for edits whose recipients lose access before delivery.
* The graph records required predecessors. It cannot certify that Carol reported every observation. An insert that actually uses a missing creation still needs that evidence. The three-edit result rules out a blanket same-writer barrier for this effect. It does not establish that all edits at every cursor can be decomposed that way.
* This is finite reconstruction with complete evidence retained at origins. It does not cover rich text, general Undo, user-visible fairness under indefinite load, metadata privacy beyond encrypted fixture packets, proof of implementation correspondence or safe compaction. No performance inference from these small runs.

## Reproduce

From this directory, set `RGA` to a checkout of [the upstream repository](https://github.com/LiangrunDa/bft-crdt-isabelle/tree/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95) at that revision, and `CP` to a classpath containing the Scala compiler, reflect and library jars. Java, Lean and shasum must be on PATH. The runner checks the source digest, compiles directly to a temporary jar, generates fresh keys and uses disposable stores. Java 27.0.1.1, Scala 2.12.21 and Lean 4.26.0-rc2 here. The three upstream non-exhaustive match warnings concern set forms outside the finite positive sets used in this experiment.

`bash run.sh` runs the complete isolated check. Compare stdout to [the retained result](results.txt). It includes no generated keys or private data. `bash run.sh Compare` checks the Lean predictions alone against the authenticated adapter. The published source is external and unchanged. No Isabelle rebuild or proof port.

## Next decision

The [retention obligation](../architecture/1006-constraints.md) now has a concrete candidate. Keep a full-history peer as oracle. Replace history on Bob, then have an independently restored author deliver a late edit anchored to the original x, a retry, an edit anchored to the competing occurrence, and an independent root insertion. Include x deleted, x ineligible and P withdrawn. Compare exact targets, exclusions, retry identity, visibility and the next edit, including when a required witness is absent. Measure what must be retained or disclosed. A result that requires all forgotten payloads, reopens a withdrawn object, accepts a false target or blocks the independent insertion defeats that proposed replacement. Preserve this complete-history implementation as the control.
