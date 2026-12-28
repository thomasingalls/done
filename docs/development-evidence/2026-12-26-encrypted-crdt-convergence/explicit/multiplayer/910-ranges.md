# Phase 910 · Consecutive references in one deletion

Patch 0311 · G · [test-only grouping](ranges.ts) · [control](909-cost.md).

**The large-paste limit in the first prototype was mostly repeated evidence.** The same deletion survived encryption, decryption and exact reconstruction of every reference using one run per consecutive group. The result depends on fragmentation. This is a feasibility probe, with no production encoding decision.

| Equal-size original insertions, 8,192 characters in all | Exact payload | Grouped payload | Grouped encrypted envelope |
| ---: | ---: | ---: | ---: |
| 1 | 751,566 | 212 | 427 |
| 2 | 750,456 | 304 | 519 |
| 16 | 742,724 | 1,575 | 1,790 |
| 128 | 735,012 | 11,624 | 11,839 |

All values in bytes. Same consumer envelope and principal. No receipt or transport overhead beyond the envelope. Each run keeps the writer, starting clock, role, label, initial source offset and count. The decoder independently recovers the required slots from the Yjs frame. Only adjacent clocks with consecutive offsets and identical role, writer and label may combine. The recovered proposal must compare exactly with the uncompressed input. Also checked card and nested note inputs and a deletion spanning two publishers.

For the small two-creation control, merging across the boundary while preserving clock coverage produced a dispute. Changing the label or offset alone also produced a dispute. Invalid counts, reordered runs, wrong role and missing tail failed expansion. A single nominal range in Yjs therefore gives no permission to forget an interior creation boundary.

The trial still expands references per UTF-16 unit on both sides. A highly fragmented edit can approach the earlier limit. This has not measured worst-case work, validated arbitrary decoder inputs or selected chunking or a grammar. A practical reader would need limits before expanding the frame itself and equivalence of a range-based scan with the independent exact reference. No direct savings claimed for the offline journal or archived identity table.
