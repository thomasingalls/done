# Phase 966 · A possible view and the actual screen

Patch 0367 · [fixture](input.ts) · [two executions](private.test.ts)

**Complete retained history cannot establish an unreported private delivery.** The closest results are [causal references in BFT RGA](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/BFT_RGA.thy#L76-L103), the [causal network](https://github.com/iasakura/lean-yjs/blob/6a1bfe1949602ccc7596b24de0fb0555c5d158ae/LeanYjs/Network/CausalNetwork.lean#L24-L49), and the [fixed-basis native comparison](../bridge/959-coherence.md). The extra question is what an independent recipient can decide without having previously seen a particular source view. If both executions look identical to it, stop attempting to recover actual observation. Test admissibility of a declared view separately.

Generate three continuations of a common p at the same writer and clock. Keep all originals. Use the existing [950 allocator](../collision/950-subtree.md) for a disposable recovery view. Two continuations give pUx. A third, chosen to sort earlier, yields pzUx. The offerer's previous writing is also present in a separate field. The checked context here is fixed and permits these distinct delivery positions. This gives no permission to accept a publisher fork.

| Actual author state | Private choice at index 1 | Applying the same native deletion locally | Is the signed pUx description accurate? |
|---|---|---|---|
| pUx | U | px | Yes |
| pzUx | z | pUx | No |

Both native transactions have identical V1 deletion bytes. Neither leaves a pending update. The two honest captures give different names and table commitments. For the indistinguishability control give the recipient **the very same signed pUx offer** in both worlds and all original updates, names and dependencies. A signer with the authority to edit can make that declaration in either world. The third continuation already exists in both worlds. Only private integration of it before the command differs. Both one-principal and independently administered configurations reproduced the pair.

This is conditional on no independent record of that observation. An authenticated author prefix can require inclusion of a previously acknowledged event. The experiment gives no way to detect undisclosed observations beyond such evidence, or to infer human intent. The signed claim names U in both worlds. A reader honoring that meaning must never substitute z.

The next decision concerns a **possible** source. Can a reader given authenticated observations and independently admitted originals reject an impossible cut while allowing an unseen concurrent omission? Keep the content and the raw coordinates fixed when perturbing the observations. No retirement or source-table certificate yet.
