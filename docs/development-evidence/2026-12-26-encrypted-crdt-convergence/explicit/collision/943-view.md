# Phase 943 · Can native Yjs integrate both branches?

Patch 0344 · [translator](translate.ts) · [independent command replay](bridge.ts)

**Yes for the smallest forced fork with complete references.** All 24 deliveries of the four originals, each with a duplicate, gave the same native state bytes as issuing the operations on distinct native writers. Deleting X kept Y. Reversing the target kept X. The noncolliding control retained its state bytes. Missing creation, bad offset, wrong role and unauthorized writer each withheld the derived view.

The input here is a closed set of already authenticated, single-transaction originals with phase A references. Hold the source bytes immutable. Assign each original run an interval. Keep a single preceding run and split *all* children at the first contested continuation. Preserve numeric order between otherwise distinct writers, with label order only for sibling branches without any pre-existing native tie rule. Rebuild both origins, parent pointers and delete ranges in a disposable document with garbage collection off. Let Yjs do all integration. A frame's own creations have internal offsets. No sender supplies a receiver's native client number. Original labels are equality handles under the earlier experiment's assumptions.

The oracle re-executes the original actions with this choice of fresh IDs, independently of the translator. This checks translation, not uniqueness or fairness of that choice. Hash ordering is not a sequence algorithm. The order of genuinely simultaneous siblings can be influenced by authors. Sorted replay of the complete set does not establish a safe incremental repair. A later sibling can renumber an already rendered view.

This is neither an admission policy nor a codec proposal. In particular it cannot resolve an old bare delete or decide whether a publisher fork may be displayed. It keeps every input and expands delete intervals per unit. It checks generated inputs, not arbitrary dependencies supplied by a faulty author. Next check Yjs semantics beyond plain insert and delete.
