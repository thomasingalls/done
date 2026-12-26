# Scope and lifetime of the receive hold

**A hold can protect the person's writing across reopening and when the deletion arrives first, without a new format, if the device reads complete evidence before it admits anything.** Remembering the hold is not what makes it safe. A review found gaps in the first version. Restored copies and newly added devices are now covered. Identical typing is covered only before it is uploaded, and one claim was withdrawn. Typing in progress is covered too. The snapshot process could destroy the evidence. The app now checks new snapshots, and checks again before anything is pruned, whatever is decided about the hold.

26 December 2026 · branch `codex/encrypted-crdt-convergence` · base `ccfbf1e91606d0e09a4a14627c70394b977bc228` · patches 0272–0290 · [first review](review-2026-12-26.md) · [second review](review-0277-0286.md) · [third review](review-0287-0289.md). Test only, except [884](884-snapshot-check.md), [886](886-review.md), [887](887-before-pruning.md), [888](888-reduced-device.md) and [889](889-review.md), which change the app. 889 also adds a request to the account service. No stored format, message or policy changed. Collisions are forced and give no estimate of frequency.

| Question | Answer |
| --- | --- |
| [871 · Does it survive reopening?](871-lifetime.md) | Only by finding the contradiction again. It failed when the snapshot request failed once, when an older service view returned, and when a catalog less than half a second old was reused. |
| [872 · How much has to stop?](872-scope.md) | Not everything. Independent updates before the first dependent one are safe. Later ones in that stream have to wait. Local reduction kept running during the hold and should not. |
| [873 · What if the deletion comes first?](873-deletion-first.md) | A hold is too late. The snapshot check from phase 867 can also refuse the very snapshot a healthy device is waiting for. |
| [874 · Can reading order prevent it?](874-order.md) | Yes, using one signed reply the service already sends. |
| [875 · Can the scope be computed?](875-computed-scope.md) | Yes. No damage in 4,000 generated collisions, against 1,785 when only the contradictory publisher stops. |
| [876 · What about a restored copy?](876-restored-copies.md) | The first version lost its writing. Reading the device's own stream fixes that. Identical text typed twice is caught only if one side was never uploaded. |
| [877 · What about a newly added device?](877-handoffs.md) | Reading the handoff closes the gap, shown with a real fourth device. |
| [878 · When does the proof apply?](878-premise.md) | When every source of writing is in the evidence. Recovery handoffs and older keys are untested. Removed devices stay listed ([883](883-existing-rules.md)). A snapshot does **not** settle what an offline edit meant. |
| [879 · Can the evidence disappear?](879-lost-evidence.md) | Yes. A snapshot can silently keep one side and pruning removes the other. Locally reduced devices do not notice a contradictory upload when it arrives. |
| [881 · What do the History commands do?](881-commands.md) | They run over a contradiction on a reduced device, or after reopening. **The device that did notice can end up read-only.** A small check in one shared function prevents it in the test. |
| [882 · What about work under way?](882-in-flight.md) | Uploads and prunes are safe. Typing was lost, and taking a new writer identifier in time fixes it without a lock. |
| [883 · Does it fit the existing rules?](883-existing-rules.md) | Yes, if the signed reply keeps coming while the block is on. The signed-fork rule still wins. Recovery chooses a side silently and must not be made to refuse. |
| [884 · Refuse contradictory snapshots](884-snapshot-check.md) | **Built.** Creating and verifying refuse. Adding a device does not. |
| [885 · What do the alternatives cost?](885-cost.md) | Reading order needs no extra request for a device that is up to date. After an absence it has to read every stream but one first. An explicit reference is a few bytes. |
| [886 · Second review](886-review.md) | The snapshot check missed three kinds of contradiction and was rewritten. An update does not cover older snapshots. Three statements about cost were corrected. |
| [887 · Compare before pruning](887-before-pruning.md) | **Built.** What a prune would remove is compared first, whichever build made the snapshots. |
| [888 · A reduced device checks](888-reduced-device.md) | **Built.** It refuses a contradictory upload like any other device. |
| [889 · Third review](889-review.md) | Three ways past the checks of 887 and 888, all closed. The service now signs where its surviving uploads begin. |

## Worth doing regardless

These are gaps against the November 30 decision, and none needs a format change or the reading-order rule. All are in the [product backlog](../../../product-backlog.md).

1. **Done in [884](884-snapshot-check.md) and [886](886-review.md):** refuse to create or verify a new snapshot over contradictory originals.
2. **Done in [887](887-before-pruning.md):** before pruning, compare what is about to be removed with the snapshot that replaces it.
3. **Done in [888](888-reduced-device.md):** check incoming uploads on locally reduced devices, as unreduced ones already do.

## Requirements for any hold

1. **Evidence first.** Admit nothing beyond the positions in one signed reply, and only after comparing everything up to them: every stream including the device's own, a named snapshot and every listed handoff. The one exception is the stream a page belongs to, which only has to be read as far as that page. A failed or missing read means wait.
2. **Three answers.** Contradiction, waiting for something this candidate supplies, and waiting for something nobody has supplied each need their own handling.
3. **Protect what never arrived.** Another device cannot have meant it, however similar its own looks. Only the device's own stream, read back, says what arrived. Its position does not, because a restored copy can have used it.
4. **Narrow and computed.** Hold what depends on the dispute. Only starting text is safe to call settled.
5. **Engage the existing block.** The hold must show in sync status and stop local reduction and snapshot work, as decided on November 30. Keep reading the signed reply meanwhile, or healthy devices are cut off too. The signed-fork rule keeps precedence and stops the hold's own requests.
6. **Recompute, never assume.** Every new owner and every change to local writing needs a fresh comparison.
7. **Change writer, save, then compare.** If the evidence names an identifier this session could still create, take a new one before saving and comparing. Typing then never has to wait.

## What this gives the format decision

The decision stays separate and nothing here makes it. These are the things reading order **cannot** provide, so they are what a format change would have to be worth.

| Limit | Why reading order cannot help |
| --- | --- |
| Which of two identical, uploaded creations was meant | Their evidence is the same. An explicit reference helps only if the author had read just one |
| Whether an offline edit was written before or after a snapshot | The bytes are the same. This is also what lets a faulty device stall others on anything newer than the starting text |
| A service that omits writing | The evidence is whatever the service returns |
| Continuing a stream past a held update | The saved position is one number per publisher |
| Showing the dispute offline after reopening | Nothing is saved |
| Recovering writing already lost to an earlier deletion | The deletion never said what it meant |

The first two came out of the review. The second is the strongest argument so far for an explicit reference, because it is about keeping healthy devices moving and not only about safety.

## Next

What is left is a choice: adopt a hold with reading order, take the explicit reference, or neither. [Phase 885](885-cost.md) has the costs.

Still open, and smaller: a dedicated Worker owner, recovery handoffs as evidence, how adding a device should report the edit it drops, and a reader that has been through a removal.

The wider writer identifier is independent of all of this and remains worthwhile.

## Evidence

Thirty-six Chromium cases with generated credentials, signed service decisions and fake IndexedDB, one recovery case in Node, two frame experiments and three proof files passed. Controls that are meant to lose writing did. Cases call the receive step directly and choose the publisher order. The suites run for the change to the app are listed in [phase 884](884-snapshot-check.md).
