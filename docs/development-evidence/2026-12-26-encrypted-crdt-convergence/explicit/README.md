# Phase 890 · Can an offline edit keep its target?

**Yes, in a small model with all the originals.** Two copies using the same credential, occurrence label and writer 73 each created a letter at clock 0. Deleting either letter produced byte-identical Yjs updates. Given the accepted A, the reader applied the deletion authored against A exactly once. It withheld the one authored against B, including when the deletion arrived first.

Patch 0291 · experiment A · signed starting point `a842a7f69`. Generated transactions only. The production implementation, service, stored formats and protocol are outside the experiment.

## Contract under test

- [Author](original.ts) captures one original transaction from pinned Yjs in an unambiguous generated view. For each external preceding clock, left or right origin, explicit parent and deleted UTF-16 unit, remember the exact original observed there and its offset. Include its own dependencies recursively. Edges inside the transaction stay inside its exact bytes. Offline capture uses no service position.
- [Reader](replica.ts) starts with an empty common base, fixed membership and an exclusive grant per Yjs writer. The grant limits **creation**. Another member can delete an item it observed. Different restored copies can spend the same grant. Earlier authenticated publisher positions have priority over later positions, regardless of arrival order. A conflicting receipt at the same position halts the reader.
- The input represents a receipt already authenticated together with its publisher, position and exact contents. The service has not decided its meaning. Each reader gets only what has arrived. It decodes the original, reconstructs the required edge list, resolves each edge against its own admitted originals, and checks the full target. A bare label, publisher, slot, position or byte count cannot settle this.
- Missing evidence waits outside Yjs. A contradiction blocks the position and its stream suffix. The reference tries each eligible prefix on a disposable document with garbage collection off and rejects native pending state. Only a successful trial or an exact repeat can advance a cursor. Each arrival drains enabled work to a fixed point. There is no fairness assumption about eventual network delivery.
- A separate local copy preserves the author's unmodified originals for inspection. It cannot grant shared admission. No local recovery or merge policy is chosen.

## Evidence and bounds

[Six focused tests](admission.test.ts) passed, including an identical retype, identical children of different parents, deletion across two sources, nested text, missing individual edges, a wrong grant, a changed scope, a malformed frame, a fork and caller mutation. A repeat at a different accepted position has no second effect. The tests use the product Yjs seam and framing decoder read-only.

The reference assumes authentic membership, complete retained history, genuine transaction boundaries and faithful capture at the author. A writer can deliberately target another member's known item. A perfect clone repeating every bit of an occurrence, including all its ancestry, is observationally a retry. The experiment neither authenticates the author's intent nor allocates grants. It expands ranges and copies entire terms, retries and replays prefixes in memory. That is suitable only for tiny generated examples. There is no new encoding, encryption, durability, snapshot or performance claim.

## Reproduce from the repository root

```sh
x=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/explicit
./node_modules/.bin/tsc -p "$x/tsconfig.json"
./node_modules/.bin/vitest run --config "$x/vitest.config.ts" --no-cache
```

## Phases 891–893 · Comparison and controls

- [Delivery schedules](891-orders.md) compare the actual ordinary identity preflight, the experimental complete-cut hold and this reader. Three independent readers agreed at every comparable prefix in 75 forced delivery orders. The result depends on the new grant and reference inputs.
- [Restored copies](892-restore.md) separate a genuine lost reply from independent typing of identical text. A peer can remove the accepted insertion without editing a different local branch. This still leaves a product decision about showing both branches and resolving their differences.
- [Phase 893 controls](removal.config.mjs) change only the in-memory experimental reader. Run `node "$x/controls.mjs"` after the two commands above. The runner requires an assertion failure in the named case for each change. A broken transform or a missing test does not count.

| Check removed or weakened | What the named test detected |
| --- | --- |
| Writer grant | A different publisher created at an unclaimed slot |
| Previously occupied slot | A later position redefined a self-deleted letter |
| Exact target | A deletion authored against B removed A |
| Occurrence label | Independent identical typing passed for the same insertion |
| Ancestry | Identical children attached to different parents passed for one another |
| Offset | A deletion cited the wrong unit within an insertion |
| Role | A deletion reference labelled as a left origin passed |
| Wait for evidence | An early, legitimate deletion became permanently disputed |
| Stop at a dispute | A blocked stream advanced |
| Match the local original in full | Independent writing disappeared from the separate projection |

Patch 0294. Type checking and **17 focused tests passed**. All ten changes failed their named tests. Node emitted a localStorage availability warning at startup. The fixtures do not use browser storage.

**Next design question.** Can a smaller reference preserve these answers when evidence is removed? Hold these histories fixed as a reference. Replace one origin at a time with evidence from a common cut and check what a fresh reader and a returning sibling can still distinguish. Keep an unresolved predecessor separate from a known disagreement. These results do not authorize any deletion or choose a representation.

## Phases 894–898 · Formal admission and the limits of recent evidence

- [894 · Agreement](formal/894-closure.md) proves which set of rows two settled readers must admit. This uses a fixed authenticated history, exclusive grants, ordered prefixes and exact interpretations.
- [895 · Veil](formal/895-branches.md) checks a restored writer, its child, a dispute, a blocked suffix and independent progress. Seven negative checks require concrete witnesses.
- [896 · Executable comparison](formal/896-projection.md) compares 845 projections with a Lean replay of the same delivered inputs.
- [897 · Compact cut](897-retention.md) compares 87 next proposals and 174 local observations with complete replay. Keeping one compact identity per accepted source matched every answer in these fixtures.
- [898 · Depth](898-depth.md) shows why a recent window alone leaves some valid edits undecidable. The four retention theorems characterize which dependency answers are safe and when an observer has to withhold judgment.

At patch 0299, strict type checking, 23 focused tests, ten in-memory removal controls, twelve printed Lean theorem checks and all Veil and projection checks passed. The earlier commands run the TypeScript checks. From the repository root, `python3 "$x/formal/check.py" /path/to/built/veil` also runs the generated comparison and formal checks with [the pinned setup](formal/895-branches.md). The runner needs Node and this workspace's Vitest installed. Compiled output and generated trace files go to a temporary directory. No production verifier, storage or service changes.
