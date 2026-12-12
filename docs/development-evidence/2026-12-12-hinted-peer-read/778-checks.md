# Phase 778. Signed range retry and verification controls

**A fresh content hint cannot widen a forced single-position retry.** The generated Chromium case uses the ordinary joined Account owner, fake IndexedDB and a signed service fixture. It invokes the owner's real content callback before each driven receive. The earlier unhinted batched control and the new range case both passed. The two-profile trials in [phase 777](777-writing.md) use the ordinary notification path.

| Step for the disputed publisher | Signed after | Limit | Stored position after processing |
| --- | ---: | ---: | ---: |
| Manual discovery | 0 | 1 | 1 |
| Fresh hint, short response with a valid prefix and a contradictory tail | 1 | 4 | 1 |
| Hinted retry after independent peer progress | 1 | 1 | 2 |
| Hinted refusal of the disputed position | 2 | 1 | 2 |
| Cold offline reopen, then manual retry online | 2 | 1 | 2 |

The signed batch was refused without partial progress. The test checks the saved cursor on the actual owner, the other publisher's writing, the identity notice, the accepted prefix and the absence of the refused text, then the saved position and text after cold reopen and retry. The fixture retains only the relevant publisher's request bounds in test memory. The initial assertion also counted an empty activation read before the conflicting history existed. Starting observation after activation isolated the five requests above. No service logging.

Replacing the hint handler's call to `contentHint()` with the old quiet invalidation caused this assertion to fail. The same signed primary read asked for two positions instead of four. The four other request bounds stayed identical. The modified file was restored and both application sources matched the timed diff.

## Focused controls

Each of ten isolated temporary edits produced an assertion failure in the selector cases. They disabled the signal, reused it, left it through invalidation, spent it on retained work, bypassed single-position recovery, ignored the range flag, exceeded remaining credit, truncated an existing wider plan, widened only the wire width or restarted rotation on every hint.

```sh
node --test --test-concurrency=1 --test-name-pattern='a fresh content hint cannot|ordinary Account quarantines a contradictory publisher — batched' test/account-ceremony/content-transfer.test.mjs
./node_modules/.bin/vitest run --maxWorkers=2 test/receive*.test.ts test/rangeWriterPolicy.test.ts test/multiEntry*.test.ts test/inbound{Dense*,Page*,Mixed*,Membership*,Replacement*,StoredReceipt*,HandoffPage}.test.ts test/account{SelfReceive,ReceiveLedger,ReceiveDriver,SyncDriver,WorkerReceive}.test.ts test/{sendDueReceiveYield,boundedInboundPreparation,ownedReceiveQueue}.test.ts
node test/automatic-history-lab/pickup-controls.mjs
node docs/development-evidence/2026-12-11-peer-arrival/check-arrival.mjs
node docs/development-evidence/2026-12-12-hinted-peer-read/check-hinted.mjs
```

The focused Vitest run passed 392 tests across 36 files, then passed all 392 again with `VITE_ACCOUNT_RANGE_RECEIVE=1`. The signed native case explicitly enables range receive. Automatic history is off in this isolated refusal fixture and on in all eight writing trials. The timeline controls and both arrival checks passed. TypeScript and focused lint passed.

The runtime inventory matches its 555 sources. The test graph and manifest include the changed tests and probe. All 28 focused inventory controls passed. Planning still reports 619 unresolved obligations of 1,197. No full suite or release campaign ran. The only application files changed since 0176 are `src/crdt/accountReceive.ts` and `src/crdt/receiveSelection.ts`. The phase 770 envelope candidate stays separate on its original base after 0173.
