# Phase 804 — Read publication status and the spool together

This experiment is separate from the sequential runtime patches. The changes described below apply only with the phase 804 combined-opening patch in the handoff folder, on top of the phase 803 flag. The main series still uses two opening selections.

## Ten loads explained

[The storage owner](../../../src/crdt/contentStore.ts) authenticates the counter, checks the shape of the stores and advances a bounded rolling audit on a warm load. The verifier then compares the already opened rows or the prefix it is about to extend. Each step in the following table was a separate verified load before this change. These counts are for a fresh accepted position. The whole send includes additional status checks, transport and recording the reply.

| Before | Purpose | After |
| --- | --- | --- |
| 1 | Get the sources and positions | Joint opening |
| 2 | Refuse a fork or a halted delivery before using them | Joint opening |
| 3 | Before committing the allocated position | Fresh check |
| 4 | Read back the committed position and attempts | Fresh readback |
| 5 | Before committing the single-use grant | Fresh check |
| 6 | Before committing the sealed envelope | Fresh check |
| 7 | Read back the persisted envelope | Fresh readback |
| 8 | Select the envelope and current delivery state for signing | New storage task |
| 9 | Independently check the signed proposal against its predecessor | Fresh proof |
| 10 | Read back the stored submission | Fresh readback |

[The incremental Account owner](../../../src/crdt/accountReceive.ts) previously loaded the spool and then called `readState` to decide if publication was allowed. It now calls that same `readState` once. The normal fresh authority check precedes the fresh authenticated selection. The selector checks all retained inbound forks and the delivery state before it returns any source metadata. A halt produces no spool. The preparation task treats that as a refusal, including on an otherwise empty turn. Native or authority failure never triggers a fallback. Only a detached projection crosses the lease boundary.

[Envelope preparation](../../../src/crdt/accountEnvelopePreparation.ts) still waits for durability. The new opening is available only on the selective carrier when explicitly provided. Raw records and the existing separate-selection fallback retain their previous checks. The current publication predicate is shared by the new opening, all three before-commit callbacks and the record-based comparison on this owner. An opening grants no permission after a reservation. The lifetime, publisher order, nonce budget, exact originals, signed proposal and readbacks stay unchanged.

## Why stop at nine here?

The next opportunities cross different boundaries. Allocation, grant and envelope persistence each consume a durable reservation. A failed grant cannot be reused. A later callback must recheck authority and the current spool witness. Between the envelope and the submission a different storage task can run and the driver can pause. The predecessor validation also checks a proposal that did not exist on the prior load. It would take a separate argument to share work across those boundaries. A remaining load does not imply a requirement to traverse every old in-memory object at every step.

There is one less opportunity to advance the bounded rolling audit per fresh position. The audit on each actual load, the time and pressure triggers, invalidations and forced full reads stay intact. There is no new cache of earlier delivery status, authority or caller-owned bytes.

## Controls

[Projection tests](../../../test/publicationMetadataSelection.test.ts) cover one lease on idle, an expired or stale lease, storage and authority refusal, local and peer forks, delivery conflict, closure and finalization. [Envelope tests](../../../test/envelopePreparationProjection.test.ts) decrypt and compare the selected originals, verify resumed attempts, retain the record-based path and inject revocation at each write. Each refusal leaves exactly the previous durable prefix, with no wire. The complete generated send timing separately counts actual checks in the composed product owner.

[Fixed comparison](flonefour.json) in the same fixture as [phase 803](803-fold-observation.md). Each send used the exact saved position and sources.

| Arm | Send ms | Transport ms | Local ms | Loads | Authority checks |
| --- | ---: | ---: | ---: | ---: | ---: |
| Flag | 868.5 | 548.6 | 319.9 | 17 | 11 |
| Combined | 830.6 | 537.5 | 293.1 | 16 | 11 |
| Combined | 842.3 | 538.9 | 303.4 | 16 | 11 |
| Flag | 846.5 | 544.0 | 302.5 | 17 | 11 |

One fewer load in both orders. Local time fell by 26.8 ms in one pair and rose by 0.9 ms in the other. The exact fixed example alone is insufficient to establish the time saving.

The eight focused files passed all 117 cases on this candidate. All 12 selected native controls passed, including signing across an authority change, lost replies, cold retry, contradictory prefix proofs and a different local envelope. The runtime census, inventory and 28 registration and inventory tests matched. The paired live comparison and decision are in [phase 805](README.md).
