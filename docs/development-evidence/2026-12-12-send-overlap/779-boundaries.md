# Phase 779. How much of a send remains when a peer publishes?

The starting tree is 0179, `151841206036ac709c7338a0bcc6ab2c8593942b`. [Phase 777](../2026-12-12-hinted-peer-read/777-writing.md) largely removed the second send after a short read. This investigation keeps its wider primary read. The separate phase 770 envelope experiment is absent.

## Observations

Use [phase 774's Worker markers](../2026-12-12-receive-scheduling/774-probe.md) in the exact phase 777 wider bundle. Only the lab analysis after writing and drain changes. One generated account, two independent Chromium profiles. A starts with 1,000 uploads, B with 101. One Enter every 400 ms in each. Same local service, fresh copies of the saved phase 686 fixture, automatic history enabled. No real accounts, service request logs, extra Worker messages, artificial delay or CPU slowdown. The only persisted observations are aggregate figures.

* For each card, match the committed upload to its peer's page using the existing durable marker. Use the same host clock, which has millisecond resolution at the service. Start at the earlier of service observation and page return as before. Report clock clamps. Count a send as already chosen only when its scheduler grant strictly precedes that instant and its measured turn overlaps the pickup interval. At most one can qualify. A later grant while both lanes are due belongs in a separate total. Split those later grants by the preceding turn (progress, explicit yield or other).
* Intersect each operation with **only the remaining part** of that send. Check the sum against the prior independent timer. Classify the first and final delivery-status calls separately. Dispatch includes the selection and authority recheck before posting. Network includes the client wait for the service. Record starts as that wait ends and includes any reply processing, verification, persistence and readback until the next status call. Timings are elapsed, including waits. The operation containing the commit may contribute far less time than a later operation.
* Repeat from the first observed workspace content signal at or after acceptance, clipped to this send. A signal supplies neither publisher nor position. It may refer to another edit. A lane can already be due or can be held by login, a retry, an authority transition or maintenance. These observations cannot prove eligibility to interrupt. Count cards, distinct uploaded positions, distinct grants and the next observed receive turns which contained the target page.
* Measure the work after two possible boundaries, strictly after such a signal in a send ending with progress. The start of preparing a submission following a new envelope proves the envelope operation returned. The start of submit following submission preparation proves the signed submission operation succeeded. Neither measure includes time before its marker. For either, take the longer remaining suffix once. Do not extrapolate the suffix to an actual latency saving or subtract independent percentiles.
* Initially exclude sends already selected when receive was due. A 30-second pilot found 55 of 57 B → A overlaps in such sends. Before the full runs add a second, inclusive calculation to measure how much that exclusion matters. Keep the pilot separate. Its output lacks the later inclusive fields. Compare the observed duration of the immediately following receive once per distinct affected grant. An earlier turn could find different work, cost more time or request a different publisher.

## Constraints from the code

[The scheduler](../../../src/crdt/accountSyncDriver.ts) grants one turn at a time, alternates ties, and only rearms when the active promise settles. A workspace content event invalidates quiet reads and wakes receiving. It cannot displace the current grant, clear a retry deadline or certify an upload. A sweep yields to a due sender between idle reads. No turn order changes in this investigation.

[Envelope preparation](../../../src/crdt/accountEnvelopePreparation.ts) drains storage, validates selected sources, checks size before allocation, persists the allocation and sealing attempt as needed, and rereads the persisted envelope. [Submission preparation](../../../src/crdt/accountDelivery.ts) checks publication state and the earliest position, checks current authority, signs, persists and rereads. A persisted submission can also trigger [self reconciliation](../../../src/crdt/receiveSelection.ts). Stopping there changes which publisher a receive may select. Once posting starts, the service may already have committed. Keep reply verification, the comparison with the retained submission, independent precommit validation, durable evidence, status readback and unresolved-reply reconciliation together. No early application, speculative advancement or new trust in a hint.

## Reproduction

Use the [phase 776 build and seed instructions](../2026-12-12-hinted-peer-read/README.md) with the wider build only. Worker SHA-256 `230a3f9b96279f4ecfe5f4843b5b006c9ac693143835cc5372164caa508ea210`. Set LAB_SNAPSHOT to the saved generated fixture. Use fresh output names on repeat. Raw event streams are discarded.

```sh
node test/automatic-history-lab/pickup-controls.mjs
node docs/development-evidence/2026-12-12-receive-scheduling/run-trials.mjs pilotflight/hinted-live/30/pickup
node docs/development-evidence/2026-12-12-receive-scheduling/run-trials.mjs flight1/hinted-live/120/pickup flight2/hinted-live/120/pickup
```

The synthetic controls include a partial envelope, post-signal clipping, saved-boundary equality, an earlier signal, a tie at the original grant, a yield and a progress tie after acceptance, a missing durable boundary, two cards sharing one send and a disagreement with the original lane timer. The client, service, verifier and scheduler are unchanged.
