# Phase 983 · Admit an observation without promising to display it forever

Patch 0384 · [evaluation](isolation.ts) · [checks](isolation.test.ts)

[979](979-merge.md) stranded an author after merely observing another's disputed slot. [973](../unseen/973-heads.md) establishes when a closed subset can be presented first. Preserve the underived historical claim. Does it suffice to check that claim independently and require the **same operation** to survive exclusion?

Use the original signed operations, fixed authority and complete encrypted history. A certificate here is an ephemeral record of the reader's own verification. Compute two results.

1. For each original, check the exact signed selection in isolation using [the existing verifier](replica.ts). Require one coherent branch per position in that view. No subsequent contradiction can turn an originally impossible operation into a valid one.
2. Withhold every variant at a disputed position. Replay a formerly valid command if its source shrinks, using only eligible events in its own history. Require the complete publishing prefix, the original references, authorization and identical native frame from the signed command. Never insert an unrelated arrival into that check. Skip repeat verification only when the original authorized selection is unchanged under this fixed roster.

**Same encrypted inputs.** In both principal configurations, Alice's unrelated root writing survives under its original ID and signature, while the targeted child passes historical checking but cannot enter the shared document. Neither B candidate enters it. Candidate 0 still excludes Alice's writing. An operation that falsely claims insertion into a filled gap remains impossible even after the fill is excluded. The real offline insertion succeeds. Missing history waits. A signed source that tries to integrate both forks fails.

This addresses eligibility of the first command. A new source listing just Alice's surviving writing is no longer closed under the old rule. Reproduce this at the next position before extending the private candidate. Do not silently relax the historical check.
