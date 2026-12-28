# Phase 917 · What does agreement on Yjs state establish?

Investigation 4 · patch 0318 · [native trials](native.ts).

The independent full-term Replica and mailbox projection agreed on effect counts and normalized document state at 136 arrival prefixes. At all 67 prefixes where every available fact was admitted, applying those frames directly in arrival order gave that state too. A common additional edit retained agreement. These counts include incomplete permutations of formatting, split surrogate deletion, a nested child concurrently edited and removed, and actual UndoManager undo and redo. There were zero normalized differences against GC enabled at the 67 points. This comparator normalizes deleted state, so this says nothing about recovering hidden content.

A counterexample separates state and origin. Two successive inserts of a and b compare equal as a document to their merged update. A subsequent deletion explicitly naming b applied to the separate originals and was disputed against the merged creation. A truncated update threw at fact construction, before projection. A receiver must isolate malformed submissions at decoding. The projection tests assume already authenticated, decoded facts.

Preserve original identities when packing history. A merged state can be a replay aid. It cannot certify what transactions an author saw. These cases do not establish completeness for all Yjs content types, arbitrary update encodings or invented internal dependency graphs.
