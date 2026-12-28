# Phase 920 · How much of a checked archive must come back?

Investigation 7 · patch 0321 · [selective lookup](index.ts).

A returning reader independently retained its immutable document, authority and cursors together with one trusted 32-byte root for the exact cut. Build a balanced ordered tree over creation slots and publisher-scoped original labels including pure deletions. Compare against keeping every entry and against forgetting all entries. Read each authenticated node once per question. Only a verified empty child establishes absence. No response or a changed node stops the lookup.

| A inserts plus one C deletion | External tree, bytes | Retry nodes / bytes | Fresh delete nodes / bytes | Wrong twin nodes / bytes |
|---:|---:|---:|---:|---:|
| 4 | 3,191 | 6 / 1,903 | 5 / 1,612 | 5 / 1,612 |
| 16 | 10,940 | 10 / 3,198 | 9 / 2,907 | 9 / 2,907 |
| 64 | 41,996 | 14 / 4,495 | 13 / 4,204 | 13 / 4,204 |
| 128 | 83,491 | 16 / 5,154 | 15 / 4,863 | 15 / 4,863 |

JSON arrays of node bodies only, including child links. These are generated in-memory measurements. No network, encryption, key storage, document, address overhead or old receipt links included. A starts with ab, then appends single characters. C deletes a and returns with the same operation, a deletion of b, or a deletion of b from another creation. All 12 answers matched complete evidence. Forgetting everything gave 12 inconclusive answers. Reuse of the temporary negative result for another query would be unsound.

The receiver can bound local lookup metadata at a checked cut. Total storage still grows. This layout duplicates entries by clock and is expensive for long runs. It assumes availability, trustworthy initial construction and an immutable anchor. It does not answer old fork challenges, authenticate a new member's starting point, hide lookup patterns, retire a writer safely or bound arbitrary multi-target work. A generation reset changes the promise for old operations as in phase 918.
