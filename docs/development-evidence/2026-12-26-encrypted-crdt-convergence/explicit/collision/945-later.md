# Phase 945 · What happens to edits made on a repaired view?

Patch 0346 · [late fork](later.ts)

**The collision repair can recreate the original bug.** Take two siblings and edit the first visible one. A third, older offline sibling arrives whose label sorts first. The same numeric client and clock now denote *that third creation*. A bare delete applied with no pending update and erased the late arrival. The intended target stayed visible. The test selects three ordered members from a fixed set of five. This is a counterexample, not a probability.

The positive control freezes the exact set the editor saw, inverts the table at edit time and names each external target by creation and offset. A second reader independently reconstructs that earlier view, checks the numeric claims there and then resolves those creations in its current view. With either input order, a delete, an insert into the old gap and a delete spanning both original siblings all matched independently issuing those commands against the intended targets in the final view, down to update bytes. A substituted creation, substituted view and absent original withheld the operation. Without the basis check a real target may occupy a different slot.

This is one fresh, last-ordered writer after repair. In this experiment the old set and the subsequent edit are given together. Binding them in an authenticated message, repeated post-repair authoring, reserving a new writer, proving availability after pruning and supporting arbitrary membership changes remain separate. The full retained input is a sufficient upper bound. No claim that every reference needs that much evidence.

**Decision.** Never persist a projected numeric address as an independent identity. Pin its meaning at capture, including local editor state that will issue a command later. An exact declared target is verifiable under these assumptions. What a human actually saw is not.
