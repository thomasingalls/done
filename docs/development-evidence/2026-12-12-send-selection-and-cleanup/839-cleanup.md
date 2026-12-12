# Phase 839 · Adopt the shared traversal in the patch series

Patch 0240 takes **Walk only** from the [four-way comparison](README.md). It carries the same runtime and test changes as the archived phase 807 candidate, with current inventories. Do not apply 807 again. The earlier opening selection, source allocation and scheduling experiments remain separate. The original seven envelope and three submission loads, authority checks, independent verification, counter and shape checks, and audit deadlines remain in place.

## Scope of the optimization

[Buffer retirement](../../../src/crdt/verificationOwnership.ts) fully traverses the retained graph first. Within this synchronous call, the old graph may share objects with the new one. Every descendant of a shared object is already protected. One visited set avoids enumerating those objects again. Old-only byte views still require a backing-buffer identity check. An alias can keep a buffer alive even when the previous view alone refers to one of its subarrays. Unprotected allocations are still erased once and final retirement still clears them. There is no cross-call cache or extension to a verification lifetime. The profiler now counts distinct objects first reached by each pass.

The change also applies to [other cleanup callers](../2026-12-12-verified-buffers/807-cleanup.md). No service, schema, wire, authentication or deployment changes. The single change can be backed out by reverting 0240 on this series.

## Checks

- With the two source changes together, 250 tests passed. The retained traversal on its own passed 239 tests across the same 16 files. The 11 additional cases exercise the combined opening and stay with that candidate. These totals overlap.
- [Ownership](../../../test/verificationOwnership.test.ts) includes a shared cyclic subtree, aliased byte views, erasure after retirement, and 200 generated overlap examples with an independent oracle. Reverting just the traversal on the current source made the shared-subtree test see two visits instead of one. After restoration all six ownership tests passed.
- The other focused Vitest files were verifiedRecords, warmContent, localBaselineWarm, envelopePreparationProjection, publicationMetadataSelection, accountDelivery, accountLedgerCloneBudget, accountLedgerIndexBudget, inboundReceiptTurn, incrementalLedger, oracleReplayWindow, deliveryProposal, warmAuditScheduler, warmAuditPressure and warmAuditStart. Run with two workers.
- Both source combinations passed TypeScript, focused formatting and lint, and preparation, pickup and audit timing controls. The selected tree also passed the ten-site shape controls. That historical probe assumes ten sites. It was disabled across all four timing builds. To reproduce Open or Both, use 0237 and their original source/test edits as described in the [method](837-fixed.md), without that probe.
- The selected 555-source runtime census and planning inventories matched after regeneration. All 28 general, generated and inventory cases passed. The planning command still lists 619 unresolved obligations of 1,197. No full unit, native or release campaign was run.
- Rebuilt both selected diagnostic Workers and compared them byte for byte with the [measured Walk builds](837-fixed.md). Both matched. No release image was built or published.
