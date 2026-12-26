# Phase 864 · Which creation survives local reduction?

**A queued edit survived all three reductions. Reconstructing its exact local parent from the carried originals succeeded in one of the three.** The newest receipt can also identify an accepted upload. It does not contain the private capture identifier.

26 December 2026 · patch 0265 · [prior question and proof](../offline/README.md) · [test](reduction.mjs) · [output](reduction.txt).

## Experiment

A generated joined Account first sent its system metadata as position 1. Its owner wrote A at Yjs slot 73:0 and saved it. We varied how far this writer's accepted prefix had advanced when it inserted an exclamation immediately after A. In all three arms the exclamation was saved locally and had no allocated upload. The independent [phase 861 observer](../offline/basis.mjs) recorded the original it followed. The application never received that answer.

For each arm we asked the real owner to reduce the store, closed it and opened a new owner. We inspected its authenticated replay, asserted that the reduced document still contained the parent slot, and checked complete visible text with no pending Yjs updates. We compared the retained receipt and decrypted update to the exact submission evidence from before reduction. We separately reconstructed the association from the actual carried source capsules and the common handoff.

| Where A was when reducing | Physical rows removed | Carried original groups | What survived cold reopen |
| --- | ---: | ---: | --- |
| Local, before allocation | 14 | 2 | Both A and the dependent original. Reconstructed the same event, including the capture ID, bytes and offset. |
| Last accepted upload, position 2 | 19 | 1 | Dependent original only. The position 2 receipt retained A's exact frame and signed response. |
| Earlier accepted upload, position 2 of 3 | 26 | 1 | Dependent original only. The receipt was for the later period at position 3. No original position 2 envelope in the baseline. |

The probe used a different writer for the independent period at the end of the document. An initial trial treated the first position as A. The carried capsule exposed that mistake. The saved probe verifies the system-only startup group and accepts it separately before typing A.

## Why these cases differ

[Reduction](../../../../src/crdt/localBaselineReplay.ts) carries capsules with any unconsumed sources, including consumed indices for a partly allocated capsule. This experiment used single-source captures. An entirely consumed capsule falls away. The [baseline](../../../../src/crdt/localBaselineRecord.ts) also carries the document, signed frontier evidence, cuts and an installation if present. Its authentication and the chain link matter for integrity. They are not an inverse lookup for old source indices.

The test reports `pending` when the remaining **private originals alone** cannot resolve a dependency. This is a result from the observer. The real editor opened and showed the expected writing. A signed frontier receipt could establish a public position for the last upload. The [outbound body](../../../../src/crdt/accountEnvelopePreparation.ts) leaves out the private capture ID and its observation of the parent. Recovering a correspondence requires independently justified uniqueness or a surviving association. In the third case an older receipt might still be retrievable elsewhere before service pruning. This run did not attempt that retrieval.

## Reproduce

From the repository root with Node 26.15.1, installed dependencies and Playwright Chromium, run this focused generated case.

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/continuity
CUT_CASE=reduction node --import "./$p/hooks.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
```

[Loader](hooks.mjs) and [device controls](device.mjs) reuse the [generated membership fixture](../../../../test/account-membership/retired-device.mjs) in memory. They expose the existing fake IndexedDB copy and restore operations, select the writer draw, observe pending state and project verified baseline and receipt data. The harness forces the background sync scheduler's existing offline gate while invoking the owner operations explicitly. It runs in a disposable Chromium page with fake IndexedDB and a generated service. Snapshots of client storage include local and session storage after owner close. No live account or deployed service participates. The run did not simulate an OS restore, concurrent production scheduling or an unflushed crash. The transcript omits the Node host-localStorage warning.
