# Phase 807 — Visit shared objects once during cleanup

This describes the separate phase 807 experiment on top of 0209. The sequential patches contain the evidence only.

The first walk of [eraseUnretained](../../../src/crdt/verificationOwnership.ts) still collects **every** backing buffer reachable from the new view. The second walk now reuses the first walk's visited-object set. An object already reached from the new view necessarily has all its reachable byte buffers protected. Its descendants cannot contain a buffer to erase. An object previously visited only on the old side already had its children processed or scheduled by the current recursion. These are private plain graphs and the entire operation is synchronous. No comparison across different operations relies on object identity.

This argument does not work for the reverse order, for asynchronous mutable graphs or for invalidating buffers by view identity. A previous-only subarray can share backing storage with a different retained subarray. The protection check still uses backing-buffer identity. The separate set for erased buffers still prevents repeated fills, and a retired view clears the entire allocation. With nothing retained, cleanup visits all previous objects as before. No data or visited set is cached between calls.

The observer still reports two passes per adoption. The second count now measures objects first reached from the previous view. Adding the counts gives the size of the union. A skipped branch still needs a reference lookup, so the object count saving cannot be read as a time saving. The live probe still times the whole retained walk and the subsequent retirement pass separately.

[Verification controls](../../../test/verificationOwnership.test.ts) exercise a shared cyclic map and set, a distinct alias, retirement through a map key and a second view, and cleanup when the last owner goes away. The predecessor version reported ten visits on the old side instead of six. A separate generated control uses the indexes chosen by the generator as its backing-buffer oracle over 200 examples. No traversal code supplies the expected result. The ordinary controls continue to cover caller isolation, late invalidation and failed verification.

The other callers cover receipt parser disposal and the cleanup of an abandoned ledger extension. They use the same synchronous private graph traversal. This changes neither the parser escape check nor the comparison that decides whether the verified prefix can be shared. The independent precommit proof and all per-load counter, shape, audit and authority checks stay in place. The phase 803 flag remains active in both builds.

## Fixed position 1,003

[Fixed trials](walkfour.json) used fresh copies of the saved [four-card fixture](../2026-12-11-send-storage/README.md) with no injected propagation delay. Each comparison required the exact same source hashes, indexes and order. The counting transform from phase 806 is absent. Times in ms. Local is elapsed send minus the transport interval.

| Arm | Send | Transport | Local | Of which verified adoption | Warm loads | Authority checks |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0206 | 968.6 | 619.6 | 349.0 | 48.1 | 17 | 11 |
| Shared walk | 956.7 | 626.2 | 330.5 | 31.1 | 17 | 11 |
| Shared walk | 937.8 | 621.5 | 316.3 | 33.0 | 17 | 11 |
| 0206 | 1017.3 | 662.0 | 355.3 | 48.2 | 17 | 11 |

Local time fell by 18.5 and 39.0 ms in the two pairs. The six adoptions in each send took 17.0 and 15.2 ms less, respectively. Do not assign the other time differences to this change. The [simultaneous comparison](README.md) counts only the adoptions inside preparation, with both profiles writing.

## Independent object count

The [count-only transform](count-after.diff) applies with `git apply --unidiff-zero` on the candidate. A separate [repetition](walk-after.json) reproduced all six stages with exactly the retained-object and protected-buffer counts from phase 806. It visited 18,224 objects on the previous side, exactly the predicted difference at every stage. Total distinct visits across the six replacements fell from 375,035 to 205,769. The transforms for the counts are absent from both comparison Workers.
