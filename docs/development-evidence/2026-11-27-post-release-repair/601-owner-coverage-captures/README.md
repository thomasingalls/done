# Phase 601 — Which original updates survive Account compaction and reduction?

**An honest, readable reduced Account can give the phase 600 reference an inconclusive result.** A different control gave the opposite failure mode. A collision demonstrable before reduction became undetectable from the retained evidence afterward. Both findings concern what a later reader can prove. The tests also check what the same snapshot proves when supplied with the independently captured earlier records. [Adopted rule](../599-coverage-same-identity-design/README.md) · [Unmodified phase 600 comparator](../../../../test/coverage-identity/reference.ts)

## Owner captures

Each observation closes the prior content owner, opens a new one and calls its Account reader. On a complete store the test also runs the full ledger verifier against the owner's authenticated census and counter. On a reduced store the owner authenticates and replays the persisted baseline and suffix. Pass-through test observers copy plaintext updates returned by envelope opening, source capsule decoding and checkpoint verification before their buffers are wiped. Only a successful read supplies comparator inputs. The saved side consists of the state and update rows of that same logical read. Earlier inputs enter only the separately identified comparisons. [Owner cases](../../../../test/coverageIdentityOwner.test.ts) · [Storage owner](../../../../src/crdt/contentStore.ts) · [Ledger replay](../../../../src/crdt/localBaselineReplay.ts)

The fixtures use generated writing, WebCrypto, signed service decisions, the production storage owner, content compactor and atomic reduction, with fake-indexeddb in Node. The task and authority context are supplied by the fixture, and its journal is empty. These are cold storage and replay observations on small two-publisher histories. They do not measure incidence in existing accounts, browser transaction timing or user-visible latency.

## Honest history

The peer publishes 📝. The local writer sees it, deletes the two UTF-16 units in separate edits, and uploads both deletes. A later unrelated local upload moves the last retained own receipt beyond both deletions. The peer insertion remains its publisher's last receipt. An unallocated draft also survives reduction.

| Cold capture | What the owner can still supply | Reference |
| --- | --- | --- |
| Complete store with individual content rows | Peer insertion, both local deletes and the draft | `covered` |
| Complete store after ordinary compaction | One merged state row, both deletes still independently available from signed envelopes | `covered` |
| Reduce the individual rows directly, then cold-open | The peer insertion survives. Its two deleted clocks now contain U+FFFD twice. Neither original delete survives. | `unresolved` |
| Compact first, then reduce the same kind of history | Neither original delete survives. The two deleted clocks in the new baseline still contain the original surrogate pair. | `covered` |
| Reduce directly while the second delete is still the latest own receipt | Both deleted clocks contain U+FFFD. One retained deletion establishes the native split boundary. | `covered` |

The cases read both deleted units at the inserting client's exact clocks and check that visible peer text agrees. Ordinary compaction merges encoded updates, including adjacent deletion ranges. Direct reduction replays individual updates before encoding its baseline, so the document experiences the split. In the inconclusive case, adding just the first authenticated delete from the earlier capture gives `covered` on the **same baseline bytes**.

After reduction, all three histories accepted another signed peer update. At the next cold read the comparator checked the baseline plus that suffix and gave the same verdict as at initial reduction. Asking the reduced owner to compact returned `retained`, removed zero rows and left the captured state and suffix byte-identical.

## Collision, pending updates and checkpoints

- Two generated, signed uploads contained `ABC` and `XYZ` at the same Yjs clocks. Full replay completed. The reference found `coverage-identity-conflict` both before ordinary compaction and after it, while the signed originals were available. The merged content row alone no longer showed the disagreement. Once a subsequent reduction retired both originals, the reference returned `covered` for the observations still available. Supplying the saved pre-reduction originals restored the conflict verdict on the same reduced bytes.
- A locally saved edit depended on an outstanding signed peer update. Unreduced and baseline-backed cold readers both supplied the exact pending frame. Both compaction attempts retained it across reopen. Delivering the dependency changed the result from `pending` to `covered`.
- An installed shared checkpoint remained available as an independently verified update before compaction, after compaction and after conversion to a reduced baseline. Each capture gave `covered`.

## Consequence for integration

A strict cold-open gate would withhold an honest existing workspace in the direct-reduction case. Conversely, checking only the already-reduced result would miss the collision. Before changing production, design the conversion check on both sides of deletion. The current inputs must agree while both originals still exist. The proposed replacement must also give a complete verdict using only the evidence the next cold reader will have. A redundant pre-reduction copy in the test cannot satisfy this second obligation. Existing stores with inconclusive evidence need an explicit compatibility rule. Compacting first worked on this history and has not been established as a general remedy.

## Reproduce

```sh
node_modules/.bin/vitest run --maxWorkers=1 test/coverageIdentityOwner.test.ts
```

Seven owner cases cover 25 cold captures. Use the [reference cases](../../../../test/coverageIdentityReference.test.ts) for isolated interval and framing controls.

In the target worktree all 93 tests passed across the owner captures, reference comparator, content compaction, baseline replay coverage, warm baseline, retention storage and retention preparation owner suites. The application TypeScript project and formatter checks passed.
