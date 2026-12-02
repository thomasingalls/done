# Phase 600 — A reference for observable Account coverage

Phase 599 adopted two requirements for coverage. Saved state must account for each authenticated update and its deletions, and independent observations of the same Yjs clocks must agree on placement and comparable live content. The [reference](../../../../test/coverage-identity/reference.ts) accepts separate saved rows and original V1 updates from one workspace. The caller supplies their authentication. The [tests](../../../../test/coverageIdentityReference.test.ts) label the outcomes from the edits used to construct the inputs. [Phase 599 decision and design](../599-coverage-same-identity-design/README.md)

The reference decodes each frame before replay. Within each client’s clock space it compares intersecting items across saved rows, original updates and the two sets together. A native split inherits the immediately preceding clock as origin. Canonical V1 carries the root or parent item and map key when placement is explicit. Otherwise the origins identify the items supplying placement, and the reference checks the observations of those items too. The second check accounts for saved intervals and deletion ranges and uses the Yjs seam’s fork, apply and state comparison for replay effects. A native skip leaves a gap. A garbage-collected interval needs separate deletion evidence.

| Verdict | What the caller has established |
| --- | --- |
| `covered` | All required effects are present, replay is complete, and the comparable evidence agrees under the phase 599 rule. |
| `pending` | Saved state still awaits a dependency. An original whose clocks or deletion effects are still pending must have its exact frame saved. Recheck on dependency arrival. |
| `missing` | A required range, deletion or replay effect is absent. |
| `unresolved` | The available evidence cannot certify the comparison. Examples include unsupported framing, an uncorroborated erasure and an unexplained replacement glyph. |
| `coverage-identity-conflict` | Independently observed comparable fields disagree. This also applies when the saved rows contain exact copies of both conflicting originals or their common dependency has yet to arrive. |

## What the controls found

A generated honest history exposed a false refusal in the first draft. Insert 📝, then delete its high and low UTF-16 units in separate edits. Yjs repairs the split and can combine both deletion ranges in the snapshot. Requiring the split to be visible in the snapshot alone returned `unresolved` even with both original deletions available. The reference now accepts a cut at precisely that clock when a retained deletion records it and the lossy frame’s own deletion evidence covers that range. The replay check still requires all supplied originals to be covered.

A directed control keeps the distinction observable. With only the compacted snapshot and the original emoji, the result is `unresolved`. Adding the two deletion records gives `covered`. Supplying two distinct live emoji originals gives `coverage-identity-conflict`. A separate control checks that a later snapshot showing a valid split cannot retroactively explain an earlier live frame containing only replacement glyphs.

Other controls cover a one-clock substitution inside a long item, explicit root and map key, each insertion origin, nested parent ID, content type and payload, partial overlaps, pending deletes and inserts across reopen, skip gaps, and collection after deleting a parent. Two fixed-seed properties exercise 80 chunked insertions with a substitution and 100 two-writer histories with edits, deletes and UTF-16 splits. The tests use generated documents.

## Reproduce

```sh
node_modules/.bin/vitest run --maxWorkers=1 test/coverageIdentityReference.test.ts test/baselineReplayCoverage.test.ts test/preparedCoverage.test.ts test/coverageBatches.test.ts test/incrementalLedger.test.ts test/seam.test.ts
```

All 52 tests across the six suites passed in the branch worktree, including 19 reference tests. The application TypeScript project and formatter checks passed. These checks establish a test oracle for the exercised cases. A useful next comparison is to capture both inputs at real unreduced and baseline-backed owner boundaries, especially across compaction, and check whether honest stores retain the evidence required for a complete verdict. A production verifier, migration policy for inconclusive old evidence, and cost measurements remain separate work.
