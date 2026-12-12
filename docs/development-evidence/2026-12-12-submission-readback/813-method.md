# Phase 813 — Measure one submission readback at a time

[Plan](812-plan.md) · [Worker observer](../../../test/automatic-history-lab/readback-probe.mjs) · [Aggregation](../../../test/automatic-history-lab/readback-summary.mjs) · [Controls](../../../test/automatic-history-lab/readback-controls.mjs)

## Boundaries

The existing [preparation observer](../../../test/automatic-history-lab/preparation-probe.mjs) starts `submissionReadback` just after persist returns and ends it when [the delivery owner](../../../src/crdt/accountDelivery.ts) has recovered the saved bytes for the position. It includes the load, verification and projection. It excludes the independent precommit check, the actual commit and the network submit. Each completed submission in this fixture has exactly one such interval. A physical fallback marks the storage read separately. The existing nested load timers include their children.

The diagnostic build observes the [ordinary verifier](../../../src/crdt/accountReceive.ts) and each [incremental ledger decline](../../../src/crdt/incrementalAccountLedger.ts). The latter is associated by exact candidate array using weak keys. An unrelated speculative check cannot supply the cause. The probe records whether an authority invalidation came from refreshing history custody and whether the ordinary coverage proof existed then. A missing proof, checked-length mismatch, prefix change and rejected continuation have distinct labels, in the order checked. Prefix match means the previous rows really were compared and all matched. Identical-view validations between a reset and the next rebuild are counted separately.

Full checks use the preparation stage on the actual task, the status task, or the wrapped storage job label. A generic capture can include other work. Each record describes a checkFull call, including an audit that is interrupted. Completion refers to returning its verification result. It cannot certify the outcome of an enclosing transaction. Only a replay on the matched submission task fully contained in the readback counts against that readback.

| Timer | Elapsed work covered |
| --- | --- |
| inspect | Set up observations and parse the census |
| witness | Verify the spool witness and any installed successor or membership |
| spool | Verify spool evidence |
| delivery | Verify delivery evidence |
| inbound | Verify incoming pages and their coverage |
| self | Advance self receive and retain memo slots |
| observations | Compare coverage and record fork state |
| index | Rebuild continuation indexes where required and complete the syntax turn |
| cleanup | Finish audit scheduling and dispose of transient data |

These are elapsed Worker times, including waits, cooperative yields and descheduling. They do not independently measure CPU time. No additional application await, storage request, revalidation or service log is introduced. Task and array links are weak. Only summaries and categorical breakdowns are saved. They contain no card text, identifiers, signed material or absolute event timestamps.

## Counting the waits

A's own readback distribution appears under A. A's interference with B → A appears under B's `duringPickup`. Count a read once for its duration and once for each distinct card whose pickup window it intersects. Sum clipped intersections per card before averaging. A card can overlap several sends. Pickup runs from service acceptance to the returning page. We also clip the inner full replay to those same boundaries and separately record peer full checks at other sites. Neither the readback nor the replay is an additive component of total latency when already counted in sending.

For each direction select the slowest five percent by Enter to peer DOM exactly as in phase 811. Match the resulting mean readback overlap and the individual mean and p95 to the original preparation summary. The synthetic controls exercise two intersecting reads, a shared replay, an unrelated interrupted audit, a separate physical fallback, a differently labelled job and inconsistent clocks or missing stages.

## Reproduction

Use the [phase 810 setup](../2026-12-12-receive-status/810-method.md), adding `LAB_READBACK_PROBE=1` to both build and runner. Preserve the same generated phase 686 fixture, 120 seconds per run, 400 ms per writer, 40 ms per direction, all maintenance flags and diagnostic settings. Use a fresh copy for each run. Include the phase 807 cleanup and its matching probe change only for Shared. No other candidates. Run `node test/automatic-history-lab/readback-controls.mjs` to check the timing arithmetic without a browser.

The excluded 30-second harness check covered 150 cards and 94 readbacks. It caught an unrelated 349.2 ms replay on B. The final diagnostic build further distinguishes unsupported extensions and reports overlap for replays outside readback.

| Account Worker | SHA-256 |
| --- | --- |
| Standard | `67200f9d13244b57b708ec520fadc9e9f2b0c31bc0f154c5ebac2bcfafc40d77` |
| Shared | `6f78c049842998ed1e8bf78fcc35be040cc1e291089c09d6f1a8b0ff4d6dd2f4` |
