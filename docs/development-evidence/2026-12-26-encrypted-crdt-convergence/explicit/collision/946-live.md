# Phase 946 · Is a successful document replay sufficient for a live editor?

Patch 0347 · [selection, Undo and Redo controls](live.ts)

**No.** In all three scenarios the translated update replay matched the native oracle's encoded state before the next command. Copying numeric ranges and the cursor unchanged still moved the cursor and caused the next Undo to remove the wrong character. Mapping the stack without the live Item.redone pointer still failed when a deletion had already been undone.

The positive control rebinds both stacks' insertion and deletion ranges, the relative position, and the redone link through the old and new maps. Insertion with Undo available, insertion already undone with Redo available, and insertion resurrected by undoing a deletion all matched the native text, cursor index, pending flag and stack depths before and after the next two undo/redo actions. The native oracle performs the actions on the final writer numbers with the same observations. The candidate independently transfers the updates emitted with the earlier numbering.

During development, issuing Undo in the oracle *after* delivering the late insertion produced different encoded states. The resurrected item's left origin changed from the shared prefix to that insertion. This changed what the author saw at command time. Kept as a third control. Re-executing a command against today's document would not preserve that earlier history.

These are single-unit, single-text tests with garbage collection off and an unoccupied fresh writer for the resurrection. No application metadata, extended redone chains, active composition, history grouping across edits or persisted selections. The product's same-address copy in src/crdt/yjs.ts already accounts for redone links and stack contents. It does not purport to change namespaces. Never swap in a repaired native document while retaining undo or selection state copied as-is.
