# Phase 951 · What can be established beyond this example?

Patch 0352 · [Lean 4.36.0](Forest.lean) · [comparison driver](check.py)

**Adding subtrees preserves the relative traversal order of already visible runs.** Model one writer as a forest of original transactions, with immutable prior edges and sibling order. The earlier set is closed under prior edges. A missing parent therefore has no retained descendants. By structural induction, enumerating the earlier forest is exactly filtering the larger preorder to the earlier names. Lean checked Writer.stable with propext only.

For the phase 950 fixture, TypeScript supplies unallocated parent edges and the actual rankings by projected client and clock for each of the 63 nonempty delivery sets. Lean constructs the closed trees from those edges, sorts names and checks the order independently. The 88 ranks agreed. The initial candidate disagreed on two delivery sets. Removing the negative control makes the driver fail. The prefix selection comes from TypeScript. This is a finite comparison to the allocator, not a proof of the TypeScript implementation.

Run `python3 check.py` from this directory with Lean 4.36.0 on PATH and repository dependencies installed. Intermediates go to a temporary directory. No SMT calls or new framework. The theorem does not prove that the declared parents were authentic, that Yjs compares only ranks, that a new map write cannot supersede an old one, or that a retained snapshot supplies sufficient evidence. If restoring or pruning changes the parent of an existing node, this argument no longer applies.
