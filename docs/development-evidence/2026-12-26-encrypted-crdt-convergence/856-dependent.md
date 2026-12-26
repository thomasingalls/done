# Phase 856 · Can a valid edit be applied to the wrong letter?

**Yes, given a conflicting Yjs identifier.** A generated Account kept its own `A` when it refused another device's `B`. It then accepted a third device's deletion of `B` and removed `A`. Reversing the two reads allowed the deletion to take effect before the receiver knew of the conflict. Both results survived offline reopen. With separate identifiers, the same cross-device deletion left `A` intact.

26 December 2026 · base `85d057d436bc06320a89a832acafa85e34152283` · patch 0257. This is a deliberately constructed collision. No observation here estimates the rate of accidental collisions or concerns a real account.

## Three devices, one shared starting document

The [ordinary Account fixture](../../../test/account-membership/retired-device.mjs) generates a setup, membership, credentials, encryption, delivery and read receipts. A real Chromium workspace owner backed by fake IndexedDB opens, closes and reopens for a fresh writer. It inserts `A` before the existing master text via the normal input API and waits for durability. We observe the ID of this first character and assert clock zero. The test never assigns the receiver's ID. This is a local edit. It need not already have reached the service.

Two generated publishers start from the shared document without `A`. One inserts `B` in the same place. We deliberately select the same Yjs writer number or a different one for the control. Another writer with a distinct ID edits this B version. The fixture signs and sends each delta as position 1 of a different publisher. The service accepts both before either read. The publishers are simulated with Yjs and fixture signers. We control read order on the receiver, with ordinary live receipt checks. There is no fork at a single signed position.

| Reads in order | After first read | After both and after offline reopen | Saved positions for B, follow-up |
| --- | --- | --- | --- |
| B, then insert `!` after B | `A`, B refused | `A!` | 0, 1 |
| B, then delete B | `A`, B refused | empty prefix | 0, 1 |
| Delete B, then B | empty prefix, no identity warning | empty prefix, B refused on second read | 0, 1 |
| Distinct IDs, B, then delete B | Both letters | `A` | 1, 1 |

Only the prefix is shown. Each assertion includes the entire unmodified original text. In the first three cases the live owner identified B's publisher as stopped after reading B. On offline reopen there was no identity notice in any case. The refused B record had never been admitted, consistent with [phase 634](../2026-11-27-post-release-repair/634-ordinary-publisher-quarantine/README.md). There were no pending Yjs structs or deletions at the end or on reopen. We measured disappearance from visible text, without claiming physical erasure of the local source, irrecoverability or an undo outcome.

[Signed cases](signed-cases.mjs) · [test adapter](signed-hooks.mjs) · [observations](signed.txt). The adapter extends the existing suite in memory for one process, observes the first item's ID, and reuses the live fixture's cursor observers. The ordinary conflict check stays on. It changes no file in the test suite. An initial harness assumption that the first text edit on first activation always starts at zero failed at clock 3. Replaying the generated initial local metadata worked. The retained experiment instead reopens first and uses only the shared starting document for the remote edits.

## What information is missing?

[Frame experiment](probe.mjs) · [production bindings](bindings.mjs) · [results](probe.txt). In an independent minimal example, A and B introduce different characters at `73:0`. The real coverage comparison recognizes the conflict. Inserting a new `91:0` after that character produces byte-identical updates on both documents. Deleting the character produces byte-identical updates too, with zero new structs and the delete interval `73:[0,1)`. The encoded v1 plaintext bodies match with the actor held constant. Changing B's writer to 74 distinguishes both pairs. This comparison concerns plaintext and does not assert equality of ciphertext, signatures or service receipts.

- The six orders of A, B and insert gave three `A!` and three `B!`. All six orders with the delete ended empty. In each group two orders temporarily had a pending dependency. The identity index refused the second contradictory original in every order.
- With distinct writers for A and B, the insert and delete named B. In all 24 permutations, replaying the order twice matched the same full document under the project's `sameDocState`. Sixteen orders temporarily had pending work. A follow-up alone with its anchor absent stayed pending.
- The permutation experiment calls the real ordinary identity index and Yjs directly, treating each admitted frame as both stored and original. It isolates the ambiguity after decryption. The signed cases above independently exercise the service and storage owner.

The existing signed AB and BA cases independently confirmed that opposite arrival orders can keep different first claims. Existing live and legacy controls passed, including reopening previously admitted `AX!`. The [legitimate cross-publisher case](../../../test/historyReplayPage.test.ts) still verifies `aXc` when an edit carries another writer's structs. Those are positive constraints for any proposed repair.

## Reproduce from the repository root

Node 26.15.1, installed project dependencies, pinned patched Yjs 13.6.31, local Chromium. The Node runner warned about unavailable Node localStorage. The browser cases use generated browser storage. The four added cases took 10.48 s together. The original four took 13.24 s. The selected Vitest case passed with 21 others skipped.

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence
node scripts/check-yjs-patch.mjs
node "$p/probe.mjs"
node --import "./$p/signed-hooks.mjs" --test --test-name-pattern='^dependent edit ' test/account-ceremony/content-transfer.test.mjs
node --test --test-name-pattern='^ordinary Account quarantines a contradictory publisher — (AB|BA|legacy|live)$' test/account-ceremony/content-transfer.test.mjs
./node_modules/.bin/vitest run test/historyReplayPage.test.ts -t 'verifies a second publisher editing and carrying structs authored by the first'
```

These are characterization tests. Green means the described behavior was reproduced. The browser cases cover an ordinary unreduced receiver. There was no baseline migration, service prune, cross-view equivocation, natural collision sampling, full-suite run or production access.
