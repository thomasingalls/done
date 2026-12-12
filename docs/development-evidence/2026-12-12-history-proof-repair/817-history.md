# Phase 817 · Keep ordinary evidence across a verified History refresh

12 December 2026 · patch 0218

## Eligibility

Only the existing refresh after a History write gets the narrower treatment. On the same owner the fresh joined-device or original-device custody read must authenticate. Compare the record using the prior record with just the refreshed History progress, seal reservation and MAC. Require a nondecreasing reservation. Compare the full marker payload after substituting its previous custody MAC and, for promotion, the previous reservation. Any other difference retires the owner as before. No trust is placed in whether the History command reported success. Its reservation can commit independently.

After those checks, leave the existing ordinary observation proof, row count and coverage verdict alone. Never save a pointer to reinstate later. The proof describes content rows. Reuse still requires the live verified view, an exact unchanged prefix and the existing length and extension checks. The history write cannot grant permission to apply or append. Both refresh and general invalidation withdraw scheduling hints, change the maintenance stamp, expire shadow work, revoke final-apply permission and invalidate cached custody authentication. General invalidation also discards the proof as before, including checked membership transitions. The separate audit and the independent precommit and durable readback checks still run.

## Controls

Use the [phase 816 command](816-receive.md) on this tree for all 21 cases. They passed together in 56.5 s. On 0217 the two new submission controls both lost the proof and replayed once. With 0218 each reached ready through actual submission preparation, rotated its permission stamp and kept the same proof with zero ordinary full replays.

| Generated owner case | What was exercised |
| --- | --- |
| Published | Real authenticated History inspection after allocation, before submission |
| Interrupted | Stop just after the durable seal reservation in the History vault. Inspection refuses. Subsequent submission works without replay. |
| Invalidated | Trigger the general checked-transition invalidator during refresh. The previous proof stays gone. The next submission rebuilds once. |
| Changed | Supply a different rotation identifier to the comparison after authenticated read. Inspection refuses and the owner retires. |

The last two inject the specific owner boundary in the test bundle. They do not simulate a full membership ceremony. An initial mismatch injector produced a falsy value for an absent optional field. The recorded test uses a distinct 64-digit identifier. The save interruption affects only the generated History channel.

The [probe](../../../test/automatic-history-lab/readback-probe.mjs) records whether a proof existed and survived a successful refresh. It records no content, keys or identifiers. The [summary](../../../test/automatic-history-lab/readback-summary.mjs) keeps refresh observations separate from proof resets. The earlier compiled diagnostic records its History resets, without the new retention event. The timing control now finds its damaged replay by event type. Readback, preparation, pickup and status controls passed, as did the retained status recomputation, type check, focused lint, runtime census and 28 inventory checks. See [the comparison](README.md) for the automated run.
