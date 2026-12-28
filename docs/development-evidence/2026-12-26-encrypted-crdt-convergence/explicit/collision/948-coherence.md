# Phase 948 · Does the target set fit one native namespace?

Patch 0349 · [per-edit check and removals](coherence.ts)

**Check the full named ancestry of each unprojected original separately.** Walk its reference closure, including prior-writer edges. For each native slot, require one creating original in that closure. Use all slots of referenced originals even when only one offset is named. Also keep phase 943's role, offset, scope, writer and replay checks. Checking the entire union for a single meaning would rule out the restoration we are trying to support.

The encrypted two-slot example from phase 947 still passes the earlier checks and fails this one. Both genuine controls pass. A second example makes two peers write the same dependent bytes in two different histories. A subsequent deletion names two distinct peer slots. Comparing only direct creators passes, but their ancestor runs cannot coexist at their original numbers. The recursive check withholds that candidate. A genuine deletion of both peer creations on one branch passes, as does a genuine offline deletion while a sibling is present. Missing evidence withholds the candidate.

This is a necessary consistency check on declared legacy-style references, not proof of actual observation, permission or that any arbitrary bytes were emitted by the native editor. It would be wrong to apply this single-namespace rule unchanged to a post-repair edit. Phase 945 has a different basis with distinct aliases for both siblings. These tests are separate, not a recursive protocol. Full walks retain all originals and can cost quadratic work. A rejection here withholds a disposable reconstruction. Production admission and unaffected-stream progress are outside this helper.
