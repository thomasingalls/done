# Phase 799 — Where a send spends its preparation time

The [previous comparison](../2026-12-12-before-signing/README.md) found that a device often spent more of a delayed pickup preparing its own upload than checking its own stream. Measure the two preparation operations on each writer, including the time inside delayed incoming pickups. Leave every experimental runtime separate.

## Questions before collecting timings

* How much of envelope preparation is waiting for durable writing or a storage turn, projecting all prior sources and positions, selecting originals, rechecking publication, saving the allocation, saving the one-use grant, sealing, saving the wire and reading it back?
* How much of submission preparation is another load of the persisted envelope, current authority checks, signing, proposal verification, persistence and readback?
* For both, separate reservation and commit from the checks between them. Count actual calls. Attribute elapsed time to one step at a time. Show nested work separately. A slow operation can include other work and scheduling. Time overlapped by a delayed peer card is a different denominator from time per upload.
* Which repeats need a new authenticated view or a distinct durable boundary? Identify an optimization only where removing work preserves those boundaries. A speedup needs a separate paired test before adoption.

## Method

Use the generated saved pair from phase 686, with 1,000 uploads on A and 101 on B. Simulate 40 ms propagation per direction on the same link as phase 798. After a short diagnostic trial, use four fresh 120-second trials, standard / early / early / standard. Early is the isolated phase 797 experiment. Compare preparation within each arm and check that the ranking survives both. Do not combine other experimental changes. Type a card every 400 ms on each side and drain. Keep both host observations and failures. Reconcile the observed cards with accepted uploads and completed operations. Preserve a count of nonproductive preparation. Use synthetic controls for attribution. No real account data, service logging, service changes, scheduling changes or production instrumentation.

Report per-writer costs, including the slowest 5% of arrivals by Enter-to-peer display. Distinguish work on the originating device from work delaying the opposite direction. Do not attribute differences between A and B exclusively to depth. They have different roles as well as different histories.
