# Scope and lifetime of the receive hold

**A hold can protect the person's writing across reopening and when the deletion arrives first, without a new format, if the device reads complete evidence before it admits anything.** Remembering the hold is not what makes it safe. A review found gaps in the first version. Restored copies and newly added devices are now covered. Identical typing is covered only before it is uploaded, and one claim was withdrawn. The present snapshot process can still destroy the evidence, and that should be fixed whatever is decided about the hold.

26 December 2026 · branch `codex/encrypted-crdt-convergence` · base `ccfbf1e91606d0e09a4a14627c70394b977bc228` · patches 0272–0280 · [review](review-2026-12-26.md). Test only. No production code, stored format, message or policy changed. Collisions are forced and give no estimate of frequency.

| Question | Answer |
| --- | --- |
| [871 · Does it survive reopening?](871-lifetime.md) | Only by finding the contradiction again. It failed when the snapshot request failed once, when an older service view returned, and when a catalog less than half a second old was reused. |
| [872 · How much has to stop?](872-scope.md) | Not everything. Independent updates before the first dependent one are safe. Later ones in that stream have to wait. Local reduction kept running during the hold and should not. |
| [873 · What if the deletion comes first?](873-deletion-first.md) | A hold is too late. The snapshot check from phase 867 can also refuse the very snapshot a healthy device is waiting for. |
| [874 · Can reading order prevent it?](874-order.md) | Yes, using one signed reply the service already sends. |
| [875 · Can the scope be computed?](875-computed-scope.md) | Yes. No damage in 4,000 generated collisions, against 1,785 when only the contradictory publisher stops. |
| [876 · What about a restored copy?](876-restored-copies.md) | The first version lost its writing. Reading the device's own stream fixes that. Identical text typed twice is caught only if one side was never uploaded. |
| [877 · What about a newly added device?](877-handoffs.md) | Reading the handoff closes the gap, shown with a real fourth device. |
| [878 · When does the proof apply?](878-premise.md) | When every source of writing is in the evidence. Recovery handoffs, removed devices and older keys are untested. A snapshot does **not** settle what an offline edit meant. |
| [879 · Can the evidence disappear?](879-lost-evidence.md) | Yes. A snapshot can silently keep one side and pruning removes the other. Locally reduced devices do not notice a contradictory upload at all. |

## Worth doing regardless

Both are gaps against the November 30 decision, need no format change, and do not depend on adopting the reading-order rule.

1. **Refuse to create or verify a snapshot over contradictory originals.** It is the last moment when all of them can be read.
2. **Check incoming uploads on locally reduced devices**, as unreduced ones already do.

## Requirements for any hold

1. **Evidence first.** Admit nothing beyond the positions in one signed reply, and only after comparing everything up to them: every stream including the device's own, a named snapshot and every listed handoff. A failed or missing read means wait.
2. **Three answers.** Contradiction, waiting for something this candidate supplies, and waiting for something nobody has supplied each need their own handling.
3. **Protect what was never offered.** Another device cannot have meant it, however similar its own looks.
4. **Narrow and computed.** Hold what depends on the dispute. Only starting text is safe to call settled.
5. **Engage the existing block.** The hold must show in sync status and stop local reduction, as decided on November 30. The signed-fork rule keeps precedence.
6. **Recompute, never assume.** Every new owner and every change to local writing needs a fresh comparison.

## What this gives the format decision

The decision stays separate and nothing here makes it. These are the things reading order **cannot** provide, so they are what a format change would have to be worth.

| Limit | Why reading order cannot help |
| --- | --- |
| Which of two identical, uploaded creations was meant | Their evidence is the same |
| Whether an offline edit was written before or after a snapshot | The bytes are the same. This is also what lets a faulty device stall others on anything newer than the starting text |
| A service that omits writing | The evidence is whatever the service returns |
| Continuing a stream past a held update | The saved position is one number per publisher |
| Showing the dispute offline after reopening | Nothing is saved |
| Recovering writing already lost to an earlier deletion | The deletion never said what it meant |

The first two came out of the review. The second is the strongest argument so far for an explicit reference, because it is about keeping healthy devices moving and not only about safety.

## Next

1. **Finish sending and maintenance.** Uploads in flight when a hold begins, the History command on a reduced device that holds both claims, what its next reduction does with them, and removed or recovered devices.
2. **Then measure.** One signed reply per delivery against asking every stream a second time, at the usual history depths, beside the size of an explicit reference. If neither reading order is affordable, that settles the question in favour of the reference.

The wider writer identifier is independent of all of this and remains worthwhile.

## Evidence

Twenty-one Chromium cases with generated credentials, signed service decisions and fake IndexedDB, two frame experiments and two proof files passed on the final files. Controls that are meant to lose writing did. Cases call the receive step directly and choose the publisher order. The full test suite was not run, since no application or test-suite file changed.
