# Phase 925 · How far can a blind mailbox take us?

Patch 0326 · [earlier multiplayer comparison](../multiplayer/README.md) · [test entry point](../mailbox.test.ts)

**Use a blind mailbox as the working reference for ordinary collaboration. Keep finality an explicit separate question.** The current evidence supports dropping trusted service sequencing from the path for making, encrypting, exchanging and provisionally displaying edits in these examples. The earlier sequenced reader remains a useful independent comparator. No production change, new public format, or policy decision follows.

## What converges

The growing set of authenticated facts merges by union. A sender's position and predecessor still matter. Given the same facts, fixed credential bindings and a deterministic rule, recompute the admissible set and its Yjs view. The service need not read creation references or decide which conflicting original a user meant. The experiment exposes routing identifiers, epochs, sequence, lengths and timing. It assumes recipients have authentic verification keys, necessary decryption keys and a common starting authority. Some tests exercise encrypted transport and others start after authentication. No service is contacted.

The shared view can shrink when the evidence grows. Two isolated copies can each offer a different value for the same exclusive slot. If they both get a local guarantee of irrevocable shared acceptance, on reunion the slot must hold two incompatible claims. Lean proves this conditional contradiction. It leaves open treating the claims as different creations, declining finality during isolation, or coordinating before a decision becomes final. Ordinary intentional deletes are distinct from this reclassification of a previously valid operation.

The JavaScript reader rebuilds from complete evidence. No live Yjs mutation is reversed. The evidence set can grow even while a branch disappears from the current view. An offline author needs an independent recovery route. Without exchange, readers can remain separated indefinitely. Without a trusted initial root, membership, a fresh checkpoint or a complete set of past facts cannot be inferred merely from plausible signatures.

## Investigation results

| Investigation | Evidence | Limiting case |
|---|---|---|
| [1. Ordering · 914](914-order.md) | 120 orders, duplicate and encrypted retry controls, Lean and Veil | First arrival diverges. Recomputing can withdraw work. |
| [2. Offline names · 915](915-names.md) | Four distinguishable originals and six replays with remapped slots | A stale native deletion can hit the wrong creation. Arbitrary remapping remains open. |
| [3. Permissions · 916](916-rights.md) | 720 orders, 180 with provisional permission, Lean and Veil | Withdrawal can invalidate a previously usable path. |
| [4. Native correspondence · 917](917-native.md) | Two readers agree at 136 prefixes, 67 closed under prerequisites | Equal documents can disagree about a future target. |
| [5. Restricted joins · 918](918-join.md) | Two equal current states require opposite answers about a delayed deletion | Disclosing origins can also distinguish excluded histories. |
| [6. Recovery · 919](919-resolve.md) | Two reviewers settle the known pair in 720 orders | A third claim or a contrary decision reopens the split. |
| [7. Evidence · 920](920-index.md) | 12 selective answers agree, including proof of absence for a pure deletion | External storage grows. An unavailable path blocks the query. |
| [8. Fairness · 921](921-queue.md) | Independent work finished in six turns under 256 unusable submissions. Veil reproduced starvation. | Slots alone do not bound CPU or protect the missing head of the same stream. |
| [9. Private history · 922](922-private.md) | Six admitted events, hidden child, encrypted local replay and explicit copies | Acknowledgment provides no safe retention deadline. |
| [10. Second application · 923](923-apps.md) | 48 orders on a card and an outline, with duplicate delivery and delayed continuation | A converged move can make a cycle. String links can omit the creation meant by the writer. |
| [Combined · 924](924-rotation.md) | Two signed withdrawal policies, 24 orders each, actual key change | An authorized child can lose its parent. A new-key-only reader can lack the evidence to restore it. |

No single program yet implements all these choices together. The credential rules, recovery votes, alternate allocation, lookup tree and scheduler are bounded comparisons. Theorems about a deterministic view do not prove that the view faithfully implements every application command.

## Next ten investigations in priority order

1. **Keep both restored branches without retargeting.** Extend the small name projection to a shared prefix, interleaved text, nested edits, deletion and undo after a late twin. Compare replay against explicit author intent and the exclusive-slot reader. Establish which commands can keep both without cloning the common prefix.
2. **Make application references checkable.** Compare a typed move naming both node incarnations with arbitrary Yjs updates and side declarations. Omit or substitute an endpoint. Can the reader derive every required reference or must the command vocabulary be restricted?
3. **Determine the minimum stable decision.** Compare a continually revisable view with a jointly closed generation under partitions, conflicting closures and a lost signer. Specify what a user can count on after a save, what needs agreement and what can still be recovered later.
4. **Preserve dependent work through permission changes.** Compare retaining the smallest authorized ancestor set, holding a private branch and explicit re-authoring. Include denied, still unseen and deliberately undisclosed parents. Measure collateral loss and any redisclosure.
5. **Bootstrap authority and keys independently.** Exercise an actual member invitation from a prior trust anchor, competing membership branches, signer replacement and stale key delivery. Test what a single dishonest introducer can induce a reader to accept.
6. **Justify a current-only starting state.** Two incumbents independently reconstruct an allowed projection while the newcomer lacks earlier keys. Compare a fresh generation with limited lineage evidence using identical-looking histories, stale starts and late offline edits.
7. **Replace a live history without circular trust.** Advance an authenticated index through edits, split claims and two replacements. Compare every later decision, including old-position challenges and negative lookups, with complete replay. Withdraw the last external copy and measure what stops.
8. **Separate local durability from publication.** Interrupt a local save, withdrawal, restore and release of a private branch at each durable boundary. Test two recovery devices racing to restore the same intent. Establish when a local copy could actually be retired.
9. **Bound work before and after authentication.** Reserve a path for a missing head and late fork evidence. Combine oversized requests, bogus identities, valid noisy streams and large reference ranges. Measure work and bytes per turn and a healthy writer's delay.
10. **Refine an incremental implementation against the full reference.** Combine the selected rules in a single reader. Check each arrival prefix, restart and replacement against replay, including private visibility and hidden state. Use Lean for the crucial preservation step and Veil for scheduling assumptions. Measure both consumers before selecting a permanent representation.

Start with 1 and 2. They decide whether arbitrary Yjs frames can remain the replication unit. Defer a general format and any migration until there is an answer.

## Reproduction and limits

From the repository root with the clean [previously pinned toolchain](../formal/895-branches.md) and VEIL_CHECKOUT pointing to that checkout, run

```sh
x=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/explicit
./node_modules/.bin/tsc -p "$x/tsconfig.json"
./node_modules/.bin/vitest run --config "$x/vitest.config.ts" --no-cache
python3 "$x/mailbox/check.py" "$VEIL_CHECKOUT"
```

For just this directory's cases and measurements add `mailbox.test.ts --disableConsoleIntercept` to Vitest. The earlier [independent checks](../multiplayer/README.md) and [returning-author proofs](../returning/README.md) retain their own instructions.

TypeScript passed. All 73 tests across ten files passed, including 15 new ones. The added formal checker verified six Lean lemmas and checked three Veil models with eight required negative traces. The earlier ten removal controls, multiplayer proofs, phase C proofs and models and returning-author proofs passed separately. The earlier 845 projections still agreed, with 837 changed decisions detected. Those counts cover the previous reader only. Node reported that localStorage was unavailable. The new storage fixture explicitly uses fake IndexedDB.

Everything is generated. There were no production accounts, product changes, live network tests, deployment changes, performance claims for production sizes or proofs of the cryptographic primitives.
