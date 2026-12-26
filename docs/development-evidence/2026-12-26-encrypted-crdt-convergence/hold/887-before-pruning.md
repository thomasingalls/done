# Phase 887 · Compare before pruning

**A device now reads what a prune would remove, and refuses if it hides a contradiction.** It no longer matters which build made the snapshots. In [phase 886](886-review.md) two updated devices pruned both originals, because they built on an older snapshot. The same devices now refuse, and both originals stay.

> **Corrected in [phase 889](889-review.md)**, after a review. Two failed reads could hide a stream and let the prune through, so the service now signs where its uploads begin. Uploads after the latest snapshot are compared too. The section on finding the start and the costs below describe the first version.

26 December 2026 · patch 0288 · changes the app · [comparison](../../../../src/crdt/prunedOriginals.ts) · [tests](../../../../test/account-history/pruned-originals.test.mjs) · [the case from 886](prune.mjs) · [output](prune.txt).

## What it compares

Right before a prune is sent, the uploads it would remove are compared with:

1. each other
2. the later uploads that the latest snapshot covers
3. the latest snapshot itself, which can hold a claim whose upload went in an earlier prune.

| | |
| --- | --- |
| A contradiction | Nothing is sent. The approved sentence is shown, and automatic history stops for the session, as in [884](884-snapshot-check.md) |
| Typing, sending, receiving | Continue |
| A lost connection | Nothing is sent. Automatic history tries again, as it did for a prune before |
| A prune sent in slices | Compared once for each pair of snapshots, and again after reopening |
| While it runs | “Step 2 of 3: reading uploads to verify the snapshot”, with the count and time left. No new sentence was written |

No stored format changes. This version changed no message or service behaviour either. [889](889-review.md) adds one request.

## Finding where the uploads start

Earlier prunes removed the oldest uploads, and the snapshot that says how far they went is gone too. The device finds the edge by asking for single uploads and halving, about ten requests for each device in the account. A passing refusal looks the same as a removed upload and could hide some, so the edge is checked again at the end. A test refuses each read in turn. Every time, all uploads were compared or the command failed.

The first upload left cannot be checked against the one before it. Its author's signature is checked, and the chain from it has to end at the snapshot's signed position.

## What it costs

| One cycle of 1,024 uploads | Requests | Received | Service | Device |
| --- | ---: | ---: | ---: | ---: |
| One replay, to make or verify a snapshot (today) | 128 | 1.4 MiB | 1.4 to 2.2 s | 0.9 to 1.4 s |
| **Comparing before a prune** | **258 to 282** | **2.8 MiB** | 2.7 to 2.8 s | 1.3 to 1.4 s |

[Measurement](prune-cost.mjs) · [output](prune-cost.txt). One device makes the snapshot, another verifies it and then prunes, so an account's reading for each cycle about doubles. It is background work and gives way to sync. The allowance refills 16 requests a second, so expect 15 to 20 seconds. The first prune of a long history reads all of it once.

**Half of that is for one rare case.** Leaving out the later uploads would halve the cost. It would miss two contradictory edits that both deleted themselves, followed after the snapshot by one of them alive, which is the reviewer's first case spread over two snapshots.

## Limits

- **Uploads under a key this device never had are passed over.** A device added after another was removed cannot read them. Refusing would mean that an account with only such devices could never prune again. This was a choice.
- Uploads already pruned cannot be compared, and an older build still prunes without looking.
- It starts over after closing the app. With long histories and short sessions the first one can take several openings. Making a snapshot already behaves this way.
- A service that lies about what it holds can hide an upload. It can also delete it.
- An account that refuses to prune does so at every opening, after reading again. Its service history stops shrinking.
- Not released. Not run on a phone or in the packaged app.

## Tests

| | |
| --- | --- |
| Three devices, the real service, real encrypted uploads and prunes | Contradictions between removed uploads, with a later one, with the snapshot only, at the first upload left, and the reviewer's case across snapshots |
| The app's own command over its HTTP routes | Compares, prunes, remembers the pair, sends nothing after a lost connection or a contradiction |
| A key change | Uploads under the missing key are passed over |
| A real device in Chromium | Prunes behind two ordinary snapshots, then refuses behind two that kept one letter. Both snapshots came from the other devices |

Removing each of ten parts of the change makes at least one test fail.

| Suite | Result |
| --- | --- |
| History and membership | 352 passed |
| Related unit tests | 185 passed |
| Native device tests for history, snapshots and pruning | 62 passed |
| Chromium evidence cases | 24 passed |

The full unit suite was not repeated. The same two recovery tests as in 886 expect an older service schema.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
node --test test/account-history/pruned-originals.test.mjs
node --test "$p/prune-cost.mjs"      # about a minute
CUT_CASE=prune node --import "./$p/prune-load.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
```

The cases from 881 and 886 describe the app before this change. Their loaders now take it out in memory.
