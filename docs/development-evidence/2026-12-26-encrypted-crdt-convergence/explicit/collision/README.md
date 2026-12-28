# Phase 952 · Keep native editing, separate native addresses from creation identity

Patches 0343–0353 · [previous intent controls](../intent/README.md) · [tests](../collision.test.ts)

**Continue with native Yjs and explicit references. Withhold automatic merge of disputed publisher positions.** A generated reader could rebuild a native view containing two restored branches and their independently targeted edits. It did not need a replacement sequence algorithm. The evidence supports a recovery experiment when the relevant originals and exact bindings exist. It gives no way to recover the intended target from a bare legacy delete, and establishes no permission to accept a fork.

The question was whether to keep Yjs for edits and integration or replace it when restored copies collide. A stable creation name belongs to the replication layer. Numeric addresses used by the editor can be derived and can change. Keeping the two separate imposes real obligations on the live editor and on retained history.

| Phase | Result that changes the design |
| --- | --- |
| [942](942-baseline.md) | X and Y occupied one slot. A delete of X could erase Y with no pending update. Two different intentions gave identical native deletion bytes. Prefer fresh writers at session start. |
| [943](943-view.md) | All 24 deliveries with a duplicate matched independent native reauthoring after a forced fork. Preserve both origins, parent pointers and every delete target. |
| [944](944-native.md) | All 128 cursor cases matched. Arbitrary fresh numbers during repair changed ordering. Preserve order between writers. Also compared formatting, nested text, split ranges and emitted undo/redo. |
| [945](945-later.md) | Another returning sibling made a previously correct alias point elsewhere. A later offline edit needs its own verified basis. |
| [946](946-live.md) | Identical native state still permitted Undo to remove the wrong letter. Rebind the live selection, stacks and redone links before exposing a rebuilt view. |
| [947](947-exchange.md) | Opened independently encrypted originals in both principal configurations. One credential could sign individually plausible references from incompatible histories. Keep publisher authorization separate. |
| [948](948-coherence.md) | For originals captured in one native namespace, check each named ancestry together. Direct creators alone missed a conflicting ancestor. |
| [949](949-order.md) | A new note reversed xy and changed which map value won in an existing field. Agreement on the final state alone missed it. |
| [950](950-subtree.md) | Ordering entire branches together kept those prior results in all 720 schedules, with an independent native replay. |
| [951](951-proof.md) | Lean proved order preservation for closed subsets of a fixed ordered forest. Its separate evaluator detected the original defect. |

## Limits and next decision

The comparisons use generated V1 local transactions, complete retained inputs, a fixed grant for each original writer and gc:false. Labels assume distinct captured terms can be distinguished. If both copies repeat every bit including the occurrence, there is no evidence to distinguish retry from two creations. No inference about the frequency of collisions in the product. All alias schemes here are experiment-local. Never relay derived state as original author evidence.

The phase 943 translator is deliberately callable independently of the phase 948 check so the invalid example stays reproducible. The old-namespace check and the phase 945 post-repair reader are separate controls. No tested end-to-end admission rule yet combines both through repeated recovery. No bounded history result, general UI migration, convergence proof for Yjs, throughput estimate or new format. The existing editor, service, stored formats and publisher-fork rule are unchanged.

**Next decision.** Can a receiver validate an edit made after repair from a bounded certificate of the relevant names, or must it retain access to the earlier view? Capture a later edit spanning both branches, retire the earlier mapping, then let an independently restored participant return with one older sibling. Compare against full retention on exact targets, hidden native state and a subsequent undo. Remove the context that distinguishes two otherwise interchangeable targets. If the reader can no longer tell, it must withhold that edit and preserve it separately. The decision concerns which evidence must survive replacement.

## Checks

From the repository root with dependencies installed:

```sh
x=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/explicit
./node_modules/.bin/tsc -p "$x/tsconfig.json" --pretty false
./node_modules/.bin/vitest run --config "$x/vitest.config.ts" --no-cache
python3 "$x/collision/check.py"
```

The last command requires Lean 4.36.0 on PATH. The type check passed. The experiment suite passed 110 tests across 12 files, including 21 new cases and the earlier independent controls. The Lean comparison covered 63 delivery sets and 88 ranks. No product tests, live accounts, service traffic or user content.
