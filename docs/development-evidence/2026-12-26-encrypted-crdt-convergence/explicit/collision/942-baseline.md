# Phase 942 · What needs repair after an actual collision?

Patch 0343 · [generated control](base.ts)

**Decision under test.** Can a receiver keep both valid restored creations and all exact dependents while retaining native Yjs editing, or must it keep a branch separate for explicit recovery? The earlier collision tests already established that a numeric slot does not identify a creation. Phase 940 also rules out our replacement editor. No new sequence algorithm here.

Start with ac and two privately captured native insertions at the middle using the same writer and clock, even the same occurrence. Raw application gives aXc or aYc by arrival. A pure deletion intended for X has identical native bytes to one targeting Y. Applying it after the collision gives ac both ways. With Y first it silently erases the wrong letter. No pending state. The earlier mailbox reader conservatively withholds both siblings. An independently generated fresh-writer native history gives aYc after deleting X, and aXc after deleting Y.

Read in this checkout, src/crdt/admissionQueue.ts allocates a writer with newWriterId and rotates on a remote advance of that writer. The pinned Yjs transaction cleanup also notices a remote clock advance. In the equal-length duplicate-slot control the clock and writer remained unchanged. This forced collision tests sufficiency of evidence. It does not show ordinary product reopen routinely reuses a writer, or that product preflight admits this collision.

**Next discriminating test.** Keep authenticated originals intact. Translate only disposable native updates, including both origins, parent IDs and deletion intervals. At each forced fork compare against separately executing the original editing actions with noncolliding writers. Require agreement on resulting state and on subsequent edits. An unprovable target must never be guessed.
