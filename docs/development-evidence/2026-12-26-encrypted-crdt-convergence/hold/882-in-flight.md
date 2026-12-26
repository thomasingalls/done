# Phase 882 · Work already under way when a hold begins

**Uploads and prunes in progress are safe. Typing in progress was not, and a cheap change fixes it.** Text typed between the comparison and the save was lost, because the comparison had not seen it.

26 December 2026 · patch 0283 · test only · [typing](order-typing.mjs) · [output](order-typing.txt) · [uploads and prunes](order-flight.mjs) · [output](order-flight.txt) · [rule](order-load.mjs).

## Typing

The person has typed nothing yet, so the comparison is clean. `A` and its deletion are on the way in. The person then types `B!`, and this session's writer happens to be the one those updates name.

| When `B!` is typed | Rule so far | With the change |
| --- | --- | --- |
| While the evidence is still being read | **Lost**, `!D_` | Held, `B!D_` |
| After the comparison, before the page is saved | **Lost**, `!D_` | Everything admitted, `B!D_` |

Both stores agreed. On an unreduced store the loss was followed by read-only opening, because two saved edits then disagreed. The application's present check ran in these cases and did not catch either one. It compares with writing that is already saved.

[Phase 868](../precommit/868-typing.md) closed the same window for snapshots by locking out typing and comparing every row again. This is cheaper:

1. Read the evidence.
2. If it names an identifier this session could still create, **take a new writer identifier now**.
3. Save what has been typed so far.
4. Compare, then admit.

Anything typed after step 2 uses an identifier the evidence does not contain, so nothing in that evidence can touch it. Anything typed before it is saved in step 3 and is part of the comparison. Typing never waits.

The [admission queue](../../../../src/crdt/admissionQueue.ts) already takes a new writer, after a remote update has advanced its own. This does it before.

## Uploads

An upload was accepted and its reply was lost, so the device could not tell. It contained `E` and `B!`. Another device had read `E` and deleted it. The disputed `A` was also waiting.

| Step | Result |
| --- | --- |
| Admit the genuine deletion of `E` while the outcome is unknown | Admitted. The service has the upload. Since [886](886-review.md) the rule asks for the device's own signed position instead of counting every prepared upload as offered |
| Disputed stream | Held at 0 |
| Send again | The service returns its earlier answer to the same bytes. Sending recovers without the receive step |
| Reopen | Still held, `B!_` |

## A prune under the reader

Two other devices make two snapshots and prune, between the signed reply and the reads. The page is no longer there. The device waited one turn with nothing changed, then caught up through the new snapshot. With the shared identifier it held `B!_` instead, on both stores.

## Limits

- The typing cases use the page's own queue. A dedicated Worker owner, where typing and storage are in different threads, was not run. It needs the same order: change the writer in the page before asking for the save.
- Each change of writer adds one entry to the document's list of writers. It should happen only when the evidence names this session's next identifiers.
- The upload case ran on the unreduced store only, because both images belong to one device and only one can upload.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
for k in order-typing order-flight; do
  CUT_CASE="$k" node --import "./$p/order-load.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
done
```
