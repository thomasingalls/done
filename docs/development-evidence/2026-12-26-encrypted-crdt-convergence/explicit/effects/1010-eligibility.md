# Phase 1010 · Bob lacks x, then proves x ineligible

Patch 0411 · [engine baseline](1009-three.md) · [packets](Packets.scala) · [offline branch and tests](Offline.scala)

**The unchanged r survives a positive refusal of x.** A denial also excludes z, even though its author, Carol, may insert in this field. Under the two controls which require every predecessor in the eligible graph, r is also blocked. This is a result for these contracts. It does not show that proving a historical cursor always requires eligibility today.

[The upstream graph predicate](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/Hash_Graph.thy#L35-L49) does not supply permissions. Here the question is whether adding authority outside the interpreter forces the suffix stall back into the graph. Generated A1 and A2 are Alice's devices. B and C are Bob and Carol. Bob has only the public roster, group key and packets actually delivered. Each credential has one slot under a pinned authority. One independent fixture gives A2 permission for P and Q. In the other the authentic authority certificate for that same role permits only Q. Alice signs a P edit in both. The adverse arm is a genuine out-of-scope edit signed by a known writer. The grant is neither guessed from a missing response nor inferred from signature failure. A non-equivocating issuer is assumed in this trial.

Carol observes x with a valid A2 signature but lacks its scope decision. She types on an explicit speculative local branch. She commits z, then r while offline, before learning the outcome. This tests provisional work, not loss of an already verified grant. Shared receipt processing never projects unproved edits. After reopening, the reconnect harness automatically emits her two authored edits. Bob can process the second before the first. He receives no consent prompt or special transition. This is a finite drain on reconnect, with no scheduler, censorship or indefinite-offline guarantee.

| Contract | r and Carol's certificate only | Add z and x without Alice's certificate | Add P permission | Add only Q permission |
|---|---|---|---|---|
| Direct | r | r | rxz | r |
| Heads | waiting | waiting | rxz | empty |
| Heads plus cursor | waiting | waiting | rxz | empty |

Each final column is a separate world with independent keys. The first three text packets and A2's certificate were delivered in all 24 orders per world and contract with Carol's authorization available. In all **144** orders the final decisions, heads and full integrated rows agreed with in-order receipt. Every denied prefix withheld x and z. Every direct prefix containing r admitted r. In all six fixtures two freshly encrypted retries preserved both signed events and added no extra effect. Reopening the local file journal with the original keys reproduced x, z, r and the exact speculative text rxz.

Signed Ed25519 events and authority statements travel in AES-GCM packets. The slot binds roster root, document, role and verification key. The direct r carries its own author, scope, occurrence, type, letter and order value 3, with no index, prior event reference or x or z payload. Entitled readers can infer ordering information from that value. Relay observers can see packet sizes, timing and routing. All four members share read access. The automatic outbox includes z for entitled peers even when later blocked. Delivering r alone needs none of its bytes. This does not make previously delivered content secret, or justify automatically sending a private draft.

Generated evidence only. A forced file per locally retained packet, a separate local key and a new branch instance simulate clean reopen. No crash, fsync of the directory, key loss, adversarial storage or key rotation claim. The roster has one author per signing key and one authority decision per slot. The adapter rebuilds the tiny graph in memory. No general claims for scaling or rich text.

Reproduce with `bash run.sh Three Offline` as in [1009](1009-three.md).
