# Phase 874 · Read what the author could have seen, then decide

**Reading in the right order caught the deletion-first case before anything was applied, with the messages and formats the service has today.** It relies on the evidence being complete. Two gaps in this first version were found and closed in phases [876](876-restored-copies.md) and [877](877-handoffs.md). [Phase 879](879-lost-evidence.md) shows a third, where the evidence itself is gone.

26 December 2026 · patch 0275 · test only · [rule](order-load.mjs) · [comparison](weigh.mjs) · [cases](order.mjs) · [proof](Cut.lean) · [proof output](cut.txt).

## The idea

A device normally learns about another device's writing from the service. So if someone deletes `A`, the service accepted `A` **before** it accepted the deletion. A receiver that has read everything accepted up to that moment has `A` in hand, and can see that its own letter is a different one.

The [signed catalog reply](../../../../account-protocol/historyExchange.ts) already carries every publisher's accepted position, read together by the service. The receive path uses only the catalog field of that reply ([accountReceive.ts](../../../../src/crdt/accountReceive.ts), line 2187). The test uses the rest:

1. Take the positions in one signed reply as a ceiling. Admit nothing beyond it.
2. Read every stream up to the ceiling, and the snapshot if the reply names one this device has not installed. If either is unavailable, wait and ask again.
3. Compare all of it with what the device holds, **before** admitting any of it.
4. Separately, treat a reference to this device's own writing that was never offered to the service as a contradiction. Nobody else can have seen it.

Every page went through the application's ordinary signature, decryption and link checks. No saved marker exists. A reopened device finds the dispute again by following the same order.

## Results

Ordinary and reduced stores agreed in every row where both were run.

| Situation | Without the rule | With the rule |
| --- | --- | --- |
| Deletion offered first, no snapshot | `!_STU` at 0/3 | Held at 0/0, `B!_`, twice from a cold start |
| Different identifiers | | Everything admitted, `B!_STU` at 1/3, nothing waiting |
| `A` and its deletion accepted between the catalog reply and the reads | | Nothing beyond the ceiling admitted. Next turn holds |
| Same, but positions collected stream by stream | **`!_`, no dispute seen** | |
| Older service view from [phase 871](871-lifetime.md) | `!_` at 0/1 | Held at 0/0 |
| `A` pruned, snapshot request fails once | `!_` at 0/1 | Waited, then held `B` ([order-cuts](order-cuts.mjs)) |
| `A` never reached the service, `B` never offered | `!_` at 0/1 | Held by step 4 |
| `A` never reached the service, different identifiers | Not run. In [phase 873](873-deletion-first.md) an unread `A` left the deletion waiting inside Yjs | Waits outside the document, continues by itself once `A` arrives |
| `B` uploaded and genuinely deleted by another device | | Deleted, as it should be |
| Same, on a copy restored from before that upload | | Deleted. Its own stream shows the upload ([876](876-restored-copies.md)) |
| **`A` in no evidence at all, letter already uploaded** | | **Not detected. Letter lost** |

Two controls show which parts matter. Collecting positions one stream at a time loses the letter, so the positions must come from one reply. Ignoring the device's own stream on a restored copy holds a genuine deletion, which is a false alarm and not damage.

## What the proof adds

[Cut.lean](Cut.lean) states the argument for any number of streams and uploads. `closed` shows that if every stream is asked again no earlier than the update was accepted, everything the update refers to has been seen. `sameCreation` shows that if nothing seen disagrees at that identifier, the author meant this device's creation. It needs agreement only at the identifiers the update names, which is what allows a narrower hold. `piecemeal` and `outside` are the two failures above.

This is the condition [phase 863](../offline/README.md) left open for using the existing identifiers as references: each must have one meaning across the relevant histories. A receiver can establish that for a complete signed cut. It could not from the update alone.

The premise is explicit. An honest author refers only to the common starting point, uploads accepted earlier, or its own upload. [Phase 878](878-premise.md) says which facts about the application provide it, and why the comparison establishes equal content and not the same creation. The proof says nothing about the TypeScript.

## Where the premise fails

- **Adding a device.** The handoff [still includes the source device's own unsent writing](../../../account-history-management.md). The new device can see and delete `A` before any stream carries it. The handoff is stored by the service and listed in the same signed reply. [Phase 877](877-handoffs.md) reads it and closes this case.
- **A dishonest or incomplete service.** It can sign a reply that leaves out `A`. Earlier phases already assume a service that does not show different histories.
- **A dishonest author.** It can name anything it is allowed to edit. This keeps its edit from being misread, not from being made.

## Not established

- **Cost.** The rule needs a catalog reply at least as new as each delivery. Today the catalog is normally read at most every five seconds. The test compares all retained writing on every turn and is far too slow for real use. `closed` also permits a cheaper order: read a page, ask every stream once more, and use the second answers as evidence. That was not built.
- Typing that lands between the comparison and the write. [Phase 868](../precommit/868-typing.md) covers that boundary and would have to be combined with this.
- The live scheduler, notifications, batched reads and membership changes.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
for k in order order-window order-private order-shared order-absent; do
  CUT_CASE="$k" node --import "./$p/order-load.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
done
lean "$p/Cut.lean"
```

The proof was checked with Lean 4.34.0, the version available on this machine. Earlier phases used 4.36.0. It imports nothing.
