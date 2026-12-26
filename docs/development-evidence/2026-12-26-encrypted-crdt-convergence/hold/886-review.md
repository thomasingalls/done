# Phase 886 · Second review: two missed contradictions, and what an update leaves behind

**The review was right. The check from phase 884 missed real contradictions, and now does not.** It also showed that updating is not enough: two updated devices could still prune the only evidence, if they built on a snapshot an older build made. That is fixed in [phase 887](887-before-pruning.md).

26 December 2026 · patch 0287 · [review](review-0277-0286.md) · changes the app: [comparison](../../../../src/crdt/replayIdentity.ts) · [its tests](../../../../test/replayIdentity.test.ts) · [replay test](../../../../test/account-history/source.test.mjs).

## What the check missed

It compared each upload with what the rebuilt document held. Yjs can hold less than it was given.

| Originals, in order | Why the third was accepted | Found by |
| --- | --- | --- |
| `A` typed and deleted, `C` typed and deleted, then `A` alive | Yjs kept the first `A`, and nothing remembered `C` | Reviewer |
| 😀, its first half deleted, then 😁 | Deleting half an emoji replaces both halves | Reviewer |
| A record that dropped deleted writing, then `A`, then `C` | The first says nothing about what was there | This phase |

**The check no longer asks the document.** It keeps its own copy of every distinct claim. A repeat of a kept claim is dropped, and typing that continues a kept run joins it.

| Document work, one Mac, 35,000 uploads | Time | Held by the comparison | The document itself |
| --- | ---: | ---: | ---: |
| No comparison | 405 ms | | 5 to 10 MiB |
| Prototype | 1,150 ms | 85 to 98 MiB | |
| Phase 884 | 631 ms | See below | |
| This change | **500 ms** | **7 to 14 MiB** | |

The lower figures are typing in runs, the higher ones typing scattered so that nothing joins. **The “under 1 MiB” reported in phase 884 was wrong.** All cases shared one process, and memory still waiting to be freed hid the result. [Each case now has its own](replay-cost.mjs) · [output](replay-cost.txt). The old version's memory was not measured again.

### Why 48,000 random histories did not find it

They seldom put three awkward originals at one identifier. The new test tries **every sequence of three** from 26 kinds: letters, emoji that share a half, maps, words, and each of them deleted, half deleted or dropped.

| | Result |
| --- | --- |
| The phase 884 version on that test | 438 of 17,576 wrong |
| This version, sequences of three, then of four | None wrong in 17,576 and 456,976 |
| This version, wider random histories | None wrong in 48,000 |
| The reviewer's signed history through the product's replay | Refused. The old version accepted it |

The random test still would not have caught the old version in its usual 400 histories. Removing each of ten parts of the new code makes at least one test fail. That exercise found a mistake in the rewrite too: a long claim stored ahead of a shorter one could be skipped. It is a named test.

## Updating does not settle older snapshots

The real History commands, with one switch standing for the update. Both contradictory originals are at the service.

| Before the update | After it | Result |
| --- | --- | --- |
| A snapshot was saved but not sent | Resume | Sent without a check. An updated device refuses to verify it, an older one would not |
| A verification was signed but not sent | Resume | **Admitted without a check** |
| A snapshot was admitted | Updated devices create, verify and prune | **All succeed. Both originals are gone** |

[Case](upgrade.mjs) · [output](upgrade.txt). A replay starts from the latest snapshot, so it never reads what that snapshot covers, and pruning compares nothing. Whether a prune runs in one step or in slices makes no difference by reading, since neither looks. An account whose originals are already pruned cannot be helped.

**Built since in [phase 887](887-before-pruning.md):** before pruning, read the uploads about to be removed and compare them with the snapshot that replaces them. Pruning is the only step that cannot be undone, so one check there covers all three rows. It costs reading that stretch once more, unless the same session has just compared it. An older build can still prune without it.

## The other points

| Review | Answer |
| --- | --- |
| Handoff with accepted `B!` and a competing unsent `A` | **As predicted.** The app builds it without any notice. The new device gets `B!_`. When it deletes that `B`, the same deletion removes the producer's unsent `A` ([case](handoff-unsent.mjs) · [output](handoff-unsent.txt)) |
| A prepared upload that never arrived, against one whose reply was lost | **The device's own stream tells them apart.** Counting the first as sent lost `B!`. Reading what the service accepted holds it, and still admits a genuine deletion in the second. This first said that the position alone was enough, which [889](889-review.md) corrects ([case](order-prepared.mjs) · [output](order-prepared.txt)). The experimental rule now does this |
| Must the first page wait for the whole absence? | **No. My statement in phase 885 was wrong.** A stream's early uploads cannot refer to its later ones, so only the other streams must be read first ([case](order-prefix.mjs) · [output](order-prefix.txt) · [proof](Order.lean) · [output](order-proof.txt)) |
| A later page in a batch | **Correct.** Only the first page of a batch may be shown. The others are evidence. `batchSecond` in the proof is the counterexample |
| Explicit reference by position | **Correct on both counts.** It has to be recorded when the edit is made, not when it is sent, and it cannot separate two identical creations the author had already read. [885](885-cost.md) is corrected |
| Two restored copies type the same text, one uploads | **A limit, by reasoning.** The copy that did not upload has the same saved records, and sees the same service, as a copy restored after typing. No rule on that evidence can protect one and not the other. Not run |

## What a returning device waits for, corrected

| 1,024 uploads missed | Requests before anything can be shown |
| --- | ---: |
| All from one device | 1 |
| Evenly from two | 16 |
| Evenly from three | About 22 |
| Phase 885 said | 32 |

This is counting, from 32 uploads a request, and assumes the busiest stream is shown first. It also needs one signed reply as the ceiling. Contradictions later in that stream are still found before their own page is admitted.

## Checks

| | |
| --- | --- |
| History and membership tests | 342 passed |
| Related unit tests | 396 passed |
| Native device tests for history, snapshots and identity | 60 passed |
| Chromium evidence cases, old and new | 23 passed |
| Recovery tests | 97 of 99 passed. Two expect service schema 25 where this branch has 26. Neither they nor the service were changed here |
| Type check, build, size budget, inventories | Passed |

The full unit suite was not repeated. The authority map has the same four stale entries as before. Collisions are forced, and nothing here was released or run on a phone.

## Still open from the review

The replacement writer across the page and Worker boundary, a batch truncated mid-way under the reading rule, recovery handoffs as evidence, and how recovery and adding a device should report the edit they drop.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
DEPTH=4 npx vitest run test/replayIdentity.test.ts -t 'short sequence' --testTimeout 110000
node --test --test-name-pattern='phase 88[46]' test/account-history/source.test.mjs
node "$p/replay-cost.mjs"
run() { CUT_CASE="$1" node --import "./$p/$2.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs; }
run upgrade upgrade-load; run handoff-unsent handoff-unsent-load
run order-prefix order-load; run order-prepared order-load
out=$(mktemp -d); (cd "$p" && lean Cut.lean -o "$out/Cut.olean" && LEAN_PATH="$out" lean Order.lean)
```
