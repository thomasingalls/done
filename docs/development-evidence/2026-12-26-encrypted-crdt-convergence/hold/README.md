# Scope and lifetime of the receive hold

**A hold can protect the person's writing across reopening and when the deletion arrives first, without a new format, if the device reads its evidence before it admits anything.** Remembering the hold is not what makes it safe. The result depends on the service holding everything other devices could have seen, and adding a device currently breaks that.

26 December 2026 · branch `codex/encrypted-crdt-convergence` · base `ccfbf1e91606d0e09a4a14627c70394b977bc228` · patches 0272–0276. Test only. No production code, stored format, message or policy changed. Collisions are forced and give no estimate of frequency.

| Question | Answer |
| --- | --- |
| [871 · Does it survive reopening?](871-lifetime.md) | Only by finding the contradiction again. It failed when the snapshot request failed once, when an older service view returned, and when a catalog less than half a second old was reused. |
| [872 · How much has to stop?](872-scope.md) | Not everything. Independent updates before the first dependent one are safe. Later ones in that stream have to wait. Local reduction kept running during the hold and should not. |
| [873 · What if the deletion comes first?](873-deletion-first.md) | A hold is too late. The existing snapshot check can also refuse the very snapshot a healthy device is waiting for. |
| [874 · Can reading order prevent it?](874-order.md) | Yes, using one signed reply the service already sends. Not if the original never reached the service and the local letter had. |
| [875 · Can the scope be computed?](875-computed-scope.md) | Yes. No damage in 4,000 generated collisions, against 1,785 when only the contradictory publisher stops. |

## Requirements for any hold

1. **Evidence first.** Admit nothing beyond the positions in one signed reply, and only after comparing everything up to them, including a named snapshot. A failed or missing read means wait.
2. **Three answers.** Contradiction, waiting for something this candidate supplies, and waiting for something nobody has supplied each need their own handling.
3. **Narrow and computed.** Hold what depends on the dispute. Do not let a faulty device put long-shared text in dispute.
4. **Engage the existing block.** The hold must show in sync status and stop local reduction, as decided on November 30.
5. **Recompute, never assume.** Every new owner and every change to local writing needs a fresh comparison.

## What this gives the format decision

The decision stays separate and nothing here makes it. These are the things reading order **cannot** provide, so they are what a format change would have to be worth.

| Limit | Why reading order cannot help |
| --- | --- |
| A service that omits writing | The evidence is whatever the service returns |
| Continuing a stream past a held update | The saved position is one number per publisher |
| Showing the dispute offline after reopening | Nothing is saved |
| Recovering writing already lost to an earlier deletion | The deletion never said what it meant |

Writing seen only through a device handoff is not on this list. The handoff is available from the service, so it may only need reading.

## Next bounded question

Two things decide whether this is practical, and either could end it. **Compare the listed handoffs** and check that the one undetected case closes. **Measure one signed reply per delivery** at the usual history depths, beside the cheaper order of asking every stream a second time. If neither is affordable, that is a strong argument for putting the reference in the format. Stop there before building anything in the product.

The wider writer identifier is independent of all of this and remains worthwhile.

## Evidence

Fifteen Chromium cases with generated credentials, signed service decisions and fake IndexedDB, the generated histories and the proof all passed on the final files. Controls that are meant to lose writing did. Cases call the receive step directly and choose the publisher order. The full test suite was not run, since no application or test-suite file changed.
