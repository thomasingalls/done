# Phase 980 · Can one replay reproduce the group's sources?

Patch 0381 · [Lean 4.36 proof and negative control](Undo.lean)

[973](../unseen/973-heads.md) characterized a **single** delivery prefix. [977](977-undo.md) now tracks several transactions in one native Undo group. Can that group have a single legal replay in which each tracked transaction occurs exactly where its author declared? If this premise fails, independently checking one prefix per member would be inadequate.

**Yes, precisely for a chain of declared observations.** On an archive admitting a bounded injective legal delivery, take the relation whose outgoing edges are the entire declared source at each event. Require transitivity, including all of each predecessor's dependencies. For a finite list of tracked events there exists a legal replay ordering in which each one's entire preceding set equals its declared source if and only if every two distinct tracked events are comparable by that relation.

* `promote` stably puts a selected event's source first, then that event, then the remaining events. The change preserves legal delivery.
* `preserve` shows an existing exact prefix for another comparable event remains exact.
* `trackedReplay` iterates over the tracked group. Conversely any such schedule orders two different group events, so the later must include the earlier. The two-event control shows why unordered concurrent edits both claiming empty histories cannot be tracked this way.

The candidate's closed explicit lists and same-writer prefix rule imply comparability for the named suffix. The signed history can contain concurrent events outside it. Their original authors need not have shared a global order. The proof gives an existence criterion, without assuming fair scheduling, an honest timing claim or private Undo stack. It does not verify the TypeScript traversal, equivalence of payloads across all legal orders, the native editor or cryptography. Separate replay controls exercise those specific generated examples. Lean reported propext, Classical.choice and Quot.sound for the theorem. No new axioms or admitted goals.
