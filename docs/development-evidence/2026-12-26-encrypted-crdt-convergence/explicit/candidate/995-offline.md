# Phase 995 · Preserve the old branch and type before approval

Patch 0396 · [journal and private drafting](offline.ts) · [checks](offline.test.ts)

[933](../intent/933-durability.md) checked interrupted private writes on a different operation graph. Can the actual native writer keep making progress while A is unavailable? Compare refusing a second command in the shared writer ([992](992-successor.md)) with preparing that same command privately. Do not copy the missing old creation into a new lifetime.

One append-only local journal per attempt, authenticated encryption under a separate generated key in fake IndexedDB. Insert the exact original branch, public base and first request at creation. Append already signed packets using a count check in the transaction. Reconnect for every operation. Reopen and replay over the saved base. The local preview reports the body only. It never produces an approval. Public release projects the real authenticated union including incoming evidence and returns copies of only the exact proposed packets if every one still qualifies.

| Generated packet bytes | Original branch (2) | First request | A approval | Second command |
|---|---:|---:|---:|---:|
| One person | 734 | 550 | 309 | 820 |
| Multiplayer | 736 | 552 | 311 | 822 |

Both checks passed. Before approval there were zero external dependencies to type and retain `z!`. One petition to A and one response enable sharing here. The other peer needs both plus the second packet, with no private C/1. This counts generated envelope bytes only, excluding local wrapping and distribution. The waiting time is unbounded if no authorized device responds. A learns `z` when asked, and that packet can circulate once approved. Later withheld writing does not leave via this API. With two approved starts the public body was empty, the draft `z!` remained, and the original branch still replayed `q`.

An aborted suffix append left `z`. A lost completion left `z!` once. Stale retry and reinitialization aborted. Original and draft packets matched byte-for-byte after mutating a returned copy. The trial assumes the public base was deliberately selected and the original has not previously been shared. Possession of document keys and leaked original packets would suffice to read them.

No storage-format proposal. The fixture retains the generated vault key, roster and signing keys outside database reconnects. A real device restart, key recovery, rollback of the whole database, malicious local truncation, quota and export policy are outside this result. A test replays the original for preservation only. That diagnostic is not a new presentation or withdrawal policy.
