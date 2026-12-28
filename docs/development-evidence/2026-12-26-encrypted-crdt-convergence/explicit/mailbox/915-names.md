# Phase 915 · Can offline names prevent a collision?

Investigation 2 · patch 0316 · [test](names.ts).

**Wide creation names let these replicas keep both restored versions. Native Yjs IDs still have to be resolved.** Force the same writer and clock, no probability argument. A and its restored twin share the signing credential, session occurrence and slot, but insert different text. Add an independent identical retype from a new session and a second credential deliberately using the same numeric writer.

| Scheme | Result |
| --- | --- |
| Fixed exclusive grants and ordered stream | Refuse the foreign writer. Withhold the forked position of the legitimate publisher. |
| Independent publisher and session occurrence | Three names for four cases. A restored session can reuse its name. |
| Scoped source label including publisher, occurrence, bytes and ancestry | Four names. A perfect bitwise copy still collapses as a retry. Identical children of distinct parents remain distinct. |

Here a creation name is an assumed binding equality label from the earlier model. No globally trusted allocator or generation of a new server position. This arm changes the semantics from one exclusive version at a slot to retaining multiple logical creations. It does not settle whether both should count as separate human intents. Deliberately reissuing a new occurrence remains possible.

Project sorted root names to small Yjs writer numbers for a fresh reconstruction. Across six root orders, a child of b and an exact deletion of b left both a creations and the child. A missing b could not be replaced by a. A later name sorting earlier moved the old root from 10 to 11. Replaying a deletion at old writer 10 erased the other root. Reconstructing by exact name removed the intended original.

This tiny alternative replays known commands after checking their original frames. It covers distinct one-character roots, one delete and one append only. It does not remap arbitrary frames, preserve numeric cursors, handle rich nested content or solve allocation without rebuilding. Keep the granted-writer path as the main reference. A design worth pursuing is durable logical creation names with a replaceable local projection and explicit treatment of stale native operations.
