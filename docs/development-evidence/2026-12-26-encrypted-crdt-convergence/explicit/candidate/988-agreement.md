# Phase 988 · Differential delivery schedules

Patch 0389 · [combined driver](agreement.test.ts)

[979](979-merge.md) checked six honest packets. Does the new reader still agree with the unchanged candidate in that case, and does it agree with the desired result when its purpose is to differ? Stop on any divergence at a complete delivery or missed prerequisite in the subset checks.

| Trace in each of two principal configurations | Orders across both | Distinct nonempty receipt subsets across both | Result |
|---|---:|---:|---|
| Insert, compensation, concurrent insertion, container, child and withdrawal | 1,440 | 126 | Original candidate and new reader agree on statuses, selected history and display on each subset. Every complete replay also matched independent arrival-order Yjs bytes before and after the probe. |
| Two B/1 claims, A's independent x, C's child under the note, A's continuation ! | 240 | 62 | Both B branches excluded. C's child blocked. Only A's two original IDs active. All complete deliveries show x! with one encoded state per scope, including a follow-up native probe. Re-encrypted retry leaves five packets. |

The fork subset oracle is explicit. A's first edit needs the original note to verify its history. The child needs that note and no conflicting B/1 to remain eligible. The continuation needs the two named B records and A's first position. All orders were delivered. Each distinct nonempty subset was scored once per configuration. Only the known honest trace was fed directly to a native replica.

With three B variants, knowledge of a different pair did not satisfy a witness naming an unavailable packet. A command explicitly naming the available pair could be checked. **Signing that alternative at the same A/2 after the first command had already been signed makes A equivocate.** Do not regenerate the witness on retry. Carry the original command and recover its specific supporting evidence. This full-history design depends on keeping those packets available.
