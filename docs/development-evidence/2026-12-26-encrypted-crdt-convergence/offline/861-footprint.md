# Phase 861 · What to remember when making an offline edit

**Remember which creation supplied each dependency in the version the command actually edited.** A delete of B and a delete of A can have the same bytes. Once the original association is lost there may be no safe way to reconstruct it. The comparison here runs outside the application. It assigns no new public identifiers.

26 December 2026 · patch 0262 · [earlier signed example](../856-dependent.md) · [Lean and Veil comparison](../comparison/README.md) · [probe](cases.mjs) · [results](frames.txt).

## Observation boundary

The [admission queue](../../../../src/crdt/admissionQueue.ts) prepares sources against the current revision when the command gets its turn. Direct text uses its exact frame. A structural command can have several originals. The [Window mirror](../../../../src/crdt/windowAccountMirror.ts) and [owned path](../../../../src/crdt/accountCapture.ts) use [capture capsules](../../../../src/crdt/sourceCapture.ts). One random 16-byte identifier covers a prepared group of ordered sources. A repeated ID with different capsule bytes is already an integrity failure in that catalog.

The natural place to resolve references is between preparation of those originals and acceptance of their journal entry or direct durable write. Use the same admitted base as preparation, then the earlier originals of that command in order. A no-op needs no new creation. A queued key is too early and a later spool scan can be too late. Input that never reached acceptance must leave no active bindings. Promote the bindings only with the corresponding accepted state. A stale preparation must be discarded together with its candidate. This concerns the target of an actual command, with no inference about the person's intention from the timing of a keystroke.

## Test-only construction

[The observer](basis.mjs) starts with known creation evidence for the base. Its input is a genuine original transaction, with independently known scope. An event distinguishes the workspace, creating credential, capsule ID, source index, actor, kind, exact update and the ordered external dependencies of that update. Each newly created unit names that event **and its offset**. Each dependency gives its role, the Yjs writer and clock, and the event and offset previously assigned there. It follows that two otherwise identical insertions after different parents remain distinct when another edit refers to the insertion.

- Read the left and right origins, explicit parent IDs and the writer's implicit preceding clock. An explicit root name is in the original bytes. For a deletion include every covered clock, including deleted material even when it is no longer visible.
- Resolve internal edges inside the known transaction. Keep external edges on the previously observed creations. Preserve each predecessor's own dependencies. A transaction cannot introduce a new version of an occupied slot. A repeat of the identical event can name it again.
- Compare the complete expected references against independent resolution of the same original in the receiving view. Missing evidence withholds the effect. A known mismatch with complete evidence disputes it. Nothing pending goes into the live Yjs document. A later receipt can establish missing evidence, never rewrite the earlier observation.

These are definitions in an experiment. The observer copies small terms and expands every clock. It assumes complete and unambiguous original sources, fixed route history and a shared initial interpretation. It uses no digest as a stand-in for equality. It rejects opaque source structs and does no general replay validation, assignment of authority, deduplication of effects or crash recovery. Arbitrary carried deltas, split or re-encoded copies and merged states cannot be declared new originals by calling this function. The [existing identity comparison](../../../../src/crdt/identityCoverage.ts) has separate obligations for them. This is intentionally unsuitable for per-key use at depth.

## Results and controls

| Probe | Observed |
| --- | --- |
| A and B at 73:0 | Identical plaintext deletion bodies. A delete observed against B matches B, waits for an absent slot and disagrees with A. Reconstructing it against A instead creates a **locally consistent wrong claim**. |
| Delete before its target | Native Yjs retained the pending deletion of B. Delivering A alone woke it, left no pending state and removed A. Deferring a check until Yjs reports resolution is too late. |
| Same original retransmitted or altered | Repeating the original preserved the index. Substituting the bytes under the same ID, the source index, workspace, credential or independently issued capture changed the verdict. |
| Indirect dependency | The same child locator and identical insertion bytes put an exclamation mark after A or B. Comparing only the child would accept its deletion in the wrong branch. Preserving its own dependency distinguished them. |
| Other references | Separately removed left origin, right origin, nested map parent and implicit writer predecessor. Each omission was detected. A parent created and used inside one original succeeded. |
| One range across three insertions | Deleting A😀Z covered four UTF-16 clocks. Losing any one binding left the check pending. Omitting any one claimed reference led to disagreement. |
| Reconstructing from saved document bytes | Inserting A😀Z in one transaction produced byte-identical full-state bytes to the three insertions, including equal document state. These bytes cannot reconstruct the original transaction boundaries. |
| Undo and redo | Undo of a deletion reinserted A. The original deletion targeted 73:0 and redo targeted 73:1, the reinsertion. |

The choice to distinguish two independently issued but byte-identical originals is conservative here. The test does not declare them different writing for product purposes. Nor does indistinguishability of merged snapshots rule out a future scheme with different semantics for equivalent histories.

## Reproduce

From the repository root with its installed dependencies, run the following command. [Bindings](bindings.mjs) use the repository's Yjs instance and actual capsule, frame and envelope codecs through an in-memory Vite build.

```sh
node docs/development-evidence/2026-12-26-encrypted-crdt-convergence/offline/cases.mjs
```

[Output](frames.txt) retains the assertion summaries. Node's unrelated localStorage warning on stderr is omitted.
