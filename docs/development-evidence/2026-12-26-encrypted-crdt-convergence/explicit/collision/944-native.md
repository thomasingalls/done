# Phase 944 · What does renumbering change?

Patch 0345 · [native commands](native.ts)

**Arbitrary fresh numbers are unsafe for retroactive repair.** Native Yjs integrated X from writer 73 before P from writer 74 in the same gap. Reissuing only X as writer 90 changed aXPc into aPXc. The ordered projection kept aXPc even with another branch on writer 73. Fresh allocation *before* an operation exists is a different case.

For the other four tests the independent oracle runs real Yjs commands with fresh IDs chosen by the projection. Compare each translated update with the native command's bytes, then compare the encoded document including deleted content with garbage collection off and require no pending updates. Cases checked here:

- 32 seeds × four insertion points in abc with a collision in another text. All 128 matched the requested cursor and native bytes. Phase 940's old negative control remains untouched.
- One contiguous deletion of a prefix and an emoji became two native ranges. The other branch and a peer's insertion inside it survived as X+YZ.
- Two nested Y.Text parents created at the same address received independent child updates. Formatting on one did not affect the other.
- Four actual Y.UndoManager updates on one branch including undo and redo integrated with a competing insertion. This tests history already emitted. A live undo stack is a separate question.

Retain Yjs as the ordering oracle. The cases do not establish preservation across every valid native history, move semantics or arbitrary rich-text features. A receiver must also be able to edit after repair without assuming today's numeric projection lasts forever.
