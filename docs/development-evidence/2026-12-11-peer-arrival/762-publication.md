# Phase 762. Select a single submission and verify its reply with the authenticated link

**Withheld.** In both orders, each direction had higher end-to-end p95 on the candidate. Keep the product path unchanged. The separate experiment patch in the handoff packet (experiments/phase-762/publication-candidate.patch) applies after 0162 and is excluded from the series.

The experiment implements the bounded delivery part of F2 from the [November send investigation](../2026-11-11-release-repair/investigations/09-send-path.md). A device can be the sender of its own edits during most of a long wait for a peer card. This change cuts work inside a turn without changing which turn the scheduler grants.

## What changes

* In a composed incremental owner, prepareSubmission selects the current publication state, accepted frontier, persisted submission, target envelope and latest retry refusal. A network response re-enters the storage queue and selects a fresh view. It checks the pending position and exact retained submission again. No lease, raw record or previously selected answer crosses the transport as evidence for that fresh check.
* The expected subject, preceding acceptance link and retry parent were already computed from authenticated history. A complete index builds them from the spool. Continuation verification populates them as it verifies the position. A retry removes that position and all successors from the expected map. The response selection reads the entry only from the same verified view as the delivery state. When absent, it detaches the spool and reconstructs the chain in full. Without a selectable carrier the existing record-based load and validation still run.
* Every reply still goes through verifyDeliveryDecision under current authority. The delivery state supplies the exact prior responses at that position, and the complete status counts where a duplicate or conflict can need them. New decisions still require the speculative verification against current rows, the spool witness check and the ordinary persisted readback. The projection is never installed as an authority. No change to a stored record, protocol, service, batching, retry, audit or verification policy.

## Checks

The signed position fixture compares the new reply path with full reconstruction and the missing-index fallback. It covers duplicate acceptance, another position's valid proof, damaged proof, superseded authority and a later extension. At position 8, reconstruction performs seven link calculations, reuse performs zero. A second selection test mutates the returned submission, verifies the next result, counts fresh carrier and authority checks and rejects a superseded authority.

## Matched two-writer profiles

Same starting profile copies, service code, automatic history settings, host and 120 s steady-writing procedure as phase 761. The first pair was followed by a second in reverse order to expose drift. The baseline image is reused across both pairs, as is the candidate image. Calls inside a turn include waits. All durations in ms, with per-turn counts and internal times averaged and rounded. The end-to-end p95 groups cards by source. An upload can carry several cards. Non-card traffic also contributes to turn counts.

| Run | Source | Cards | Uploads with cards | Send progress turns | Link calculations | All selection copies / expected-chain time | Envelope preparation | Submission preparation + submit | Send step | Peer p95 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| cost | A | 300 | 129 | 132 | 1076 | 49 / 26 | 267 | 347 | 684 | 2440 |
| cost | B | 300 | 174 | 177 | 191 | 19 / 5 | 172 | 234 | 455 | 3490 |
| candidate | A | 299 | 111 | 114 | 12 | 13 / 0 | 320 | 372 | 776 | 3228 |
| candidate | B | 300 | 147 | 150 | 3 | 3 / 0 | 219 | 263 | 544 | 4805 |
| candidate2 | A | 300 | 117 | 120 | 2 | 13 / 0 | 301 | 327 | 712 | 2856 |
| candidate2 | B | 300 | 157 | 160 | 3 | 3 / 0 | 206 | 253 | 513 | 4343 |
| cost2 | A | 300 | 123 | 126 | 1065 | 51 / 29 | 269 | 370 | 716 | 2723 |
| cost2 | B | 300 | 165 | 168 | 188 | 20 / 5 | 183 | 246 | 486 | 4124 |

[Baseline 1](cost.json) · [Candidate 1](candidate.json) · [Candidate 2](candidate2.json) · [Baseline 2](cost2.json)

The expected-chain timer rounds to zero on the candidate. The remaining link counter includes work elsewhere, such as extending the verified view and reconstructing the chain if the index is missing. This is a narrow optimization. Neither the number of storage checks nor the cost of constructing a new envelope was its target.


A's combined selection and chain time fell from 75–80 ms to about 13 ms and B's from 24–25 ms to about 3 ms. In the first pair A's whole send got 92 ms slower, in the second it got 4 ms faster. On B it got 89 and 27 ms slower. A's envelope preparation alone varied from 267 to 320 ms across the runs. Receive turns also took longer in the candidate arms. These samples cannot separate changes in workload and machine speed from a side effect of the patch. They establish that the internal saving did not result in a demonstrated improvement in card arrival.

All 2,399 submitted cards arrived in these four runs. Application and service release settings were unchanged. The next comparison should control the exact work per position by holding the history and batch contents fixed. Profile the repeated physical shape checks, prefix equality checks and the delivery proposal clone separately, then repeat with concurrent writers before considering a product change. No authorization to relax those checks is assumed.
