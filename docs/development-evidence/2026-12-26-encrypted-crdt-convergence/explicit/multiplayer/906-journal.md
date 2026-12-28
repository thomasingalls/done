# Phase 906 · What survives losing permission?

Patch 0307 · D · [offline fixture](diary.ts) · [authority schedule](permission.ts).

**The editor must be able to recover the private branch separately from the shared document.** After a cut allowing Bob's first position, the shared text was `first`. His local text remained `first!`. Appending under a new credential would change its authorship. The experiment leaves the unresolved suffix local.

- Generate insert, insert, undo and redo with the pinned Yjs UndoManager in a disposable planning document. Capture the actual frames with their original references. Close the fake IndexedDB connection at each boundary, reconstruct the local view from the saved originals and compare the four successive texts and compact identities.
- At each of two batches simulate an abort before commit and a lost completion after commit. In four cases rereading first located the exact saved prefix. A reordered replay with duplicates produced four effects, no pending update and the expected final text. Mutating a read result left the journal unchanged.
- Clone a saved prefix onto another independent store. Both use the same next clock to produce the same letter. A later conflicting claim blocked its dependent suffix. The shared copy read `ab` and the restored local copy still read `ab!`.
- Reopen the hidden descendant from phase 904. It survived despite every local occurrence being shared. A rule discarding the local copy on finding every occurrence admitted would remove this particular recovery route.
- The second authority history makes Alice's B read-only, withdraws C and introduces E. It accepts a delayed old C1 and denies later C work. Credential and key checks follow in E.

These four tests model transaction boundaries and recovery from explicit original sequences. They do not prove physical persistence, real browser termination, encryption at rest, undo across restarts, bounded storage, simultaneous local writers or automatic branch reconciliation. Private copies deliberately retain all originals. No production journal changes.
