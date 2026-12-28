# Phase 957 · A bounded native correspondence

Patch 0358 · [sequence](../prior-art/README.md) · [driver](trace.mjs) · [Lean runner template](Trace.inc)

**Keep the upstream model as an executable oracle for this fragment.** Closest result is [Lean-Yjs convergence and replay](https://github.com/iasakura/lean-yjs/blob/6a1bfe1949602ccc7596b24de0fb0555c5d158ae/LeanYjs/Network/Yjs/YjsNetwork.lean#L1127-L1220). The additional question was whether pinned native broadcasts with deletion, retries and a continuation could be translated even with a fixed namespace. A mismatch here would stop work on translating recovered addresses through the same interface.

## What was compared

Generated V1 updates, one ASCII Y.Text, gc disabled, clients 10, 20 and 30. Insert ac. Concurrently put X and Y in its gap. Delete X before seeing Y, then insert Z. The Y writer observes X before adding p at the beginning. A final deletion covers two cells. Each writer resumes its own history in a disposable document. The test observes the native linked list, splitting merged strings into units. It compares all origins, right origins, contents, IDs and deletion membership against the upstream direct and indirect interpreters. Additionally it checks visible text, absence of native pending data and native duplicate delivery. Logical delivery is deduplicated.

| Observation | Result |
|---|---|
| 7 transactions expanded to 9 model operations | 9 complete causal transaction orders, 39 nonempty prefixes. All matched both models. Final visible pYc. |
| Delete then insert, client 20 | Both have native start clock 1. Assigning that number to both broadcasts violates strict monotonicity. Model clocks count broadcast units including deletes. Map later references through the same order-preserving embedding. |
| Causality | The p insertion refers to no X, yet delivery before X fails the supplied observation order. Causal histories are **given** here. Origins alone cannot reconstruct them. |
| Invalid origin and its converse | The upstream [example](https://github.com/iasakura/lean-yjs/blob/6a1bfe1949602ccc7596b24de0fb0555c5d158ae/LeanYjs/Algorithm/Insert/Basic.lean#L361-L416) executes to anob and aobn without validity. The fixture check rejects o despite resolving both endpoints and allows a concurrent interior item in the genuine gap. |
| Absent delete creator | The indirect interpreter accepts an unobserved delete and retains its target. The separate sender check rejects it. A native pending queue is no substitute for that rule. |

The producer and ordered observations supply the native-to-model table. No network receiver can infer this table just from merged updates. Multi-unit expansions assume the native transaction remains atomic for observation. The reachable-gap check uses the native predecessor order on this fragment. We did **not** construct a Lean proof of `YjsOperationNetwork` for the fixture or prove equivalence of that check to `IsItemValid`. The incomplete-history checks and clock collision are separate executable controls. They do not prove an application enforces the model. The printed dependencies of both convergence theorems and the direct progress theorem were propext, Classical.choice and Quot.sound.

## Reproduction

Use an isolated clean checkout at [6a1bfe19](https://github.com/iasakura/lean-yjs/blob/6a1bfe1949602ccc7596b24de0fb0555c5d158ae/lean-toolchain), Lean 4.26.0-rc2 with its pinned Lake dependencies, and the repository's patched Yjs 13.6.31. I built the two targets below, leaving upstream source unchanged. The shallow ProofWidgets checkout needed its matching v0.0.82 tag and `lake build proofwidgets:release`. I built remaining required dependencies from source after the optional cache tool failed. Upstream emitted linter and experimental tactic warnings.

```sh
(cd "$UPSTREAM" && lake build LeanYjs.Network.Yjs.Progress LeanYjs.Indirect.Network.Yjs.YjsNetwork)
node trace.mjs "$UPSTREAM"
```

Run from this directory. The script generates ground Lean commands in temporary storage. It does not modify the model. No claim for split surrogates, mixed insert/delete transactions, reordering inside a broadcast, retained snapshots, gc, maps, authorization or untrusted sender histories. [Earlier native experiments](../collision/README.md) remain independent.
