# Phase 1028 · A missing opening must not stall unrelated letters

Patch 0429 · [Transport controls](Isolation.scala) · [Receiver](Return.scala)

The [published graph interpreter](../effects/Graph.scala) has no separate decryption step for one slot. Does separating evidence from the letter introduce an accidental global display barrier? **Yes in the first batch interface.** Phase 1027 required the complete set of visible openings on each delivery. A relay withholding z's opening could thereby stall the whole update even after authorization and placement succeeded.

After a checked join, process each fact and opening separately. Preserve the union of checked facts, recompute the admissible graph and keep only openings for presently permitted slots. Each slot carries the exact event and an optional letter. A partial view cannot be read as complete text. Missing content never becomes an empty letter, a deletion or a guessed cursor position. Never reinterpret a refused delivery as a valid fact. No UI, cursor policy or scheduler is implied.

* A valid structural z with its value withheld left exactly one gap. Independent r and v displayed, a packet missing its required proof was isolated, and supplying z's opening completed the same state as one batch.
* All 12 rotations and reversals of the six packets converged on exact decisions and ordered text after automatically retrying early values once the headers arrived. No fairness assumption beyond actually receiving the six packets and retrying. No unbounded adversarial queue claim.
* A later owner exclusion blocked z, removed its opening from this view and survived replay of the old proposal's facts and late packets. The previously disclosed value cannot become secret again. The test only removes it from the new projection.
* In a separate generated history a genuine signature for P with only a Q grant was denied. Its dependent was blocked, while Carol's independent r stayed visible. Carol's rights never changed.

A complete initial invitation inventory is still a prerequisite. Dropping a signed fact covered by the observation stalls that join. Incremental delivery after joining and disclosure to a new reader have different availability constraints. Run `bash run.sh Isolation`.
