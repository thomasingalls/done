# Phase 974 · Can an unseen offline view be checked?

Patches 0367–0375 · [previous decision](../bridge/README.md) · [multiplayer scope](../multiplayer-amendment.md)

**Yes for an independently possible declared view in this model. No for the actual private view without independent observation evidence.** The recipient can check an unseen combination of already admitted originals. It need never have approved that combination as a snapshot. It needs the complete relevant authenticated dependencies, a mandatory starting point and a common interpretation of native addresses. A returning participant cannot unilaterally certify any of those prerequisites.

## The new distinction

Suppose an offline writer names the U in pUx. A concurrent restored writer introduces z before U. The same raw Yjs deletion now removes z. A recipient can check the first view and remove U in the second, even if it has only ever materialized the second. An authenticated prior observation of the z branch by the author would make the first view inadmissible under the monotone policy. An unrecorded private delivery would leave the receiver facing identical evidence. These statements coexist.

| Question | Bounded answer | Record |
|---|---|---|
| Can the receiver reconstruct the screen the signer really saw? | Same signed offer and originals, different private integrations. No. | [966](966-observation.md) |
| Could the claimed source have been delivered? | Require the known floor and closure over writer predecessors, named native links and signed observations. Never force unrelated later arrivals. | [967](967-full.md), [973](973-heads.md) |
| Did every addressed unit mean the declared creation there? | Require one independently derived assignment for all effects. 592/592 matched the finite oracle, including 16 valid paired selections. | [968](968-subsets.md) |
| Can past payloads be omitted from that query? | Checked summaries gave the same decisions and all 40 destination effects. Missing observations can change the answer. | [969](969-summary.md) |
| Could an editor have selected the units? | A second deletion of an invisible unit passes a slot check. Repeating the stipulated live ASCII edit distinguishes it. A separately signed name-only command makes a weaker promise. | [970](970-effect.md) |
| Must the receiver remember every historical address table? | One checked event archive worked. The author's stale proof needed help from a holder of the new archive. | [971](971-archive.md) |
| Is the resulting evidence compact? | A tiny command can need 1,501,293 bytes of supplemental evidence at 4,096 letters. Shared paths do little when all facts are prerequisites. | [972](972-cost.md) |
| Can the signed selection be abbreviated? | Maximal event IDs reconstruct a closed selection. Bind the exact selection as well if a declared omission must still be detected. | [973](973-heads.md) |

## What should survive this investigation

Keep complete replay as an independent comparison for generated recovery histories and signed native effects. Distinguish the claim that an operation is repeatable in an eligible view from the claim that it addresses particular creations. Keep the two contracts separate in tests. No fallback from a failed native claim to a less restrictive one. Do not select a format from these numbers.

The closest established results are [causal delivery in Lean-Yjs](https://github.com/iasakura/lean-yjs/blob/6a1bfe1949602ccc7596b24de0fb0555c5d158ae/LeanYjs/Network/CausalNetwork.lean#L24-L49), [the BFT RGA validity conditions](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/BFT_RGA.thy#L76-L103) and [the historical evidence comparison](../bridge/960-witness.md). The additional contribution here is a bounded test of transporting those premises through changing native addresses and unseen source selections. No novelty or verified end-to-end implementation claim.

**What remains conditional.** Both one-principal and independently administered generated devices ran the graph checks. Assume a fixed workspace and settled authority, a checked common seed, a known C/1 at the receiver, a single unambiguous registration chain per publisher and monotone declared observations. Registration of competing historical continuations at distinct positions is a fixture premise. It grants no right to settle a same-position fork, reinterpret old unsigned native evidence, assume every receipt implies display or force a restored device to claim observations it cannot reconstruct. Current membership, address resolution and application share one immutable trial context. Failure to obtain evidence cannot establish wrongdoing. No membership rotation, incomplete grant histories, real data, service, product parser, payload disclosure policy, storage migration or durable progress test here.

**Next decision.** Is a direct command allowed to assert only the identity and eligibility of its targets, or must it establish a repeatable visible edit in a declared view? Before considering a compressed proof format, compare the two requirements on the same insertion into a deleted anchor, a cancellation or Undo, and a descendant inside a withdrawn container. Use the existing native behavior and [withdrawal controls](../bridge/961-withdrawal.md). Hold authorization fixed within each comparison. Test whether a small authenticated summary of the relevant effects can decide every difference from full replay, including when a restored writer has only an older archive. If the results depend on the product's visibility policy, report that dependency before choosing one. Keep the question of who can refresh old proofs separate.

## Reproduce

From the repository root with installed dependencies and Lean 4.36.0 available as `lean`, run

```sh
x=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/explicit
./node_modules/.bin/tsc -p "$x/unseen/tsconfig.json" --pretty false
./node_modules/.bin/vitest run --configLoader runner --config "$x/unseen/vitest.config.ts" --no-cache
lean "$x/unseen/Source.lean"
./node_modules/.bin/vitest run --configLoader runner --config "$x/vitest.config.ts" --no-cache collision.test.ts
node "$x/bridge/pair.mjs"
node "$x/bridge/witness.mjs"
```

The new suite passed 17 tests across eight files. The unchanged collision suite passed 21. The earlier pair control passed and the old witness run reproduced 24 agreements, 72 withheld cases and 12 retries. For fresh timing lines append `--reporter=verbose cost.test.ts` to the first Vitest command and select the `COST ` lines. The recorded [measurements](cost.jsonl) are a separate run. All changes in this series are isolated here. Earlier experiments remain intact.