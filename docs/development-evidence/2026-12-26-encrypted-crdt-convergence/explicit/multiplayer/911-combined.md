# Phase 911 · Does the result survive a whole cycle?

Patch 0312 · A–G combined · [test](combined.ts).

**All 120 orders of the five encrypted positions reached the same materialized document, creation observations, counters and heads.** This includes the case where a deleted container hides a delayed, historically permitted child. One reader per permutation. Independent structural replay provides the expected cut. Order does not change the child into a new-period edit.

Alice creates an empty note and her other device writes independently. Bob writes `mine`. His old credential gets position one, but Bob misses the acknowledgement. His next local save adds `!` and loses completion. He reopens his private copy as `mine!`. Carol deletes the container under the next authority without ever receiving the child. Bob's replacement credential writes separately with a new writer. The clean shared state hides the note. Bob's saved copy still reads `mine!`.

1. A previously checked reader retires the first period, retains the roots and rehydrates the original pages. With only the second content key it incorporates the next two messages and reaches the reference cut.
2. A newcomer with the same current material and **no independently checked first period** cannot replay the first three encrypted originals. This was the missing generation key, caught before the clean-prefix check. We split that reason from the generic unknown-input error in the harness. A valid producer signature alone still leaves the reader waiting. In the comparator with historical keys and complete messages the signed offer matches.
3. Separately inject the late old position past Bob's boundary, even giving it a service signature. That suffix cannot join or enter a clean checkpoint. The next valid Alice position still enters shared state. Bob's private journal is unchanged.

This is one generated authority transition with pilot storage and transport components. No new device is automatically entitled to the old keys. No production recovery, browser, network or deletion work was performed.
