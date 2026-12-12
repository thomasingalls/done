# Phase 816 · Require the ordinary proof before admission

12 December 2026 · patch 0217 · generated devices only

Phase 815 found a gap between a History progress write and the next changed ledger row. A byte-equal load could return a verified view even though its separate evidence for comparing a new update had been discarded. A postcommit replay cannot decide which previously stored writing should have been refused before commit.

On the ordinary path, clear a surviving verification view when its proof is missing at validation. Rebuild on the authenticated saved prefix. Both single and grouped receipt admission require that proof for new writing. Check its lifetime and the owner's invalidation stamp after comparison, before the fresh custody and prefix checks, and at native commit. Losing either defers admission. A disputed group still narrows to single positions. A signed fork at one position still has its own existing evidence rule. Reduced records continue through their baseline validator. No wire, custody format, service, journal or undo changes.

## Reproduction and controls

The generated signed Chromium cases use fake IndexedDB and a manually timed real History inspection. On the input tree all four new cases failed in 11.8 s. The single and two orderings recorded the disputed receipt and the group missed isolation. With the repair all 14 cases in the first run passed in 36.0 s, including the previous quarantine, legacy, unattributed, same-position fork, hint and physically reduced controls. The new cases check the refused position after an offline owner restart. The two-publisher orderings keep the first text and position zero for the other publisher. A single stream retains position one. The grouped case admits only the independently isolated good prefix.

Three additional fault cases passed in 10.0 s after correcting an escaped newline in the test injector. Dropping only the proof before loading forces revalidation. Losing it just before comparison or at native commit refuses the first valid receipt, leaves position zero on reopening and permits a fresh retry. The tests inject only in the generated Vite bundle. Reproduce all 17 together with:

```sh
node --test --test-concurrency=1 --test-name-pattern='a History write before a disputed receipt|ordinary Account quarantines|a fresh content hint cannot|retired checkpoint cut on a physically reduced device|ordinary receipt proof|History-only refresh' test/account-ceremony/content-transfer.test.mjs
```

TypeScript, 147 tests across accountAuthority, verifiedRecords, accountReceiveDriver, localBaselineWarm, historyCommandSteps and historyCommandProgress, plus 28 inventory checks passed. Updated the runtime census and validation graph. Planning remains blocked on the same 619 of 1,197 obligations. No full campaign.

This prevents new unchecked admission. It does not roll back previously saved conflicts. Already admitted writing may have local dependencies and retains its legacy reopen rule. Rebuilding the proof can still be expensive after a History refresh in this patch.
