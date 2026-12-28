# Phase 921 · Fair turns need available space

Investigation 8 · patch 0322 · [bounded queue](queue.ts) · [Veil](Flood.lean) · [formal checker](check.py).

Generated after authentication, with a fixed roster of three. Offer 256 distinct A2 proposals without A1 in 32 turns. C depends on B which becomes available after three turns. Compare six global slots against two slots each, both with a 1,024-byte per-fact encoded size limit. Each round-robin turn tries at most one waiting item. Failed items wait for a change in retained evidence. Redelivery is explicit. No arbitrary position gets acknowledged.

| Policy | First B and C both through | Peak pending facts / JSON bytes | Projection attempts | Offers deferred |
|---|---:|---:|---:|---:|
| Global | Never in 32 turns | 6 / 3,402 | 6 | 311 |
| Reserved | Turn 6 | 4 / 1,939 | 7 | 254 |

Both refused an oversized submission. The successful run accepted a late alternative for B1 as evidence, withheld both branches and withdrew the dependent from the projection. The queue is a scheduling trial. The test replays accepted facts, so one attempt is not bounded CPU. JSON bytes exclude heap overhead, authentication, journal, retained facts and the generator. One author can still fill its own slots before the needed predecessor arrives. In particular A1 would be deferred here. A real queue needs demand for missing predecessors and a path to recover refused evidence.

Veil explored 10 safety states and 14 product states. Once the independent dependency arrives permanently, a reserved slot plus weak fairness for a continuously enabled offer and its processing suffices in this abstraction. An endless noisy action gives counterexamples under shared capacity, without processing fairness and without the parent. Eventual delivery of all relevant forks and credentials remains an assumption. No bound on time, verification cost, opening more identities or hostile network traffic follows.

The checker also exercised phases 914 and 916. All six Lean lemmas passed the axiom check. All three models passed their selected positive properties and reproduced the eight expected violation traces.
