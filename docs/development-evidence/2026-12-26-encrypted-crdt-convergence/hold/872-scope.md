# Phase 872 · What does a hold stop, and what does it miss?

**Stopping all receiving is safe and stops too much. It also leaves two things running that an earlier decision says should stop.**

26 December 2026 · patch 0273 · test only · [scope](scope.mjs) · [output](scope.txt) · [other work during a hold](effects.mjs) · [output](effects.txt), [reduced](effects-reduced.txt).

## Receiving

One healthy device sends three updates in order. `S` has nothing to do with the dispute. The second deletes `A` and adds `T`. `U` depends on neither. Ordinary and reduced stores agreed.

| Policy | Text | Positions |
| --- | --- | --- |
| Stop the whole receive step | `B!_` | 0/0 |
| Stop at the first dependent update, told by the test which one it is | `B!_S` | 0/1 |
| No stop | `!_STU` | 0/3 |

- `S` was safe to take. The whole stop delayed it for no benefit.
- `U` is also independent. Applying it without `T` gave the expected text at the Yjs layer. The receive position is one number per publisher, so a device cannot record that it has `U` and not `T`. **Everything behind the first dependent update in that stream has to wait.** Recording gaps would be a stored-format change.
- The middle row used an answer supplied by the test. [Phase 875](875-computed-scope.md) replaces it with one computed from the evidence.

## Everything else

| While receiving was held | Observed |
| --- | --- |
| Typing, saving, export | Worked. New writing survived reopening. |
| Uploading | Continued. The service accepted positions 2 and 3, including the disputed letter. |
| Sync status | Reported **no** identity conflict |
| Local history reduction | **Ran to completion**, removing 24 rows on the ordinary store and 12 on the reduced one |
| Finding the contradiction afterwards | Still worked. Held again at 0/0. |

Uploading matches the [November 30 decision](../../../decisions.md), which keeps sending. It also means other devices will meet the same dispute.

The reduction does not match it. That decision allows no local reduction, trim or shared snapshot work while a contradiction remains. The existing block reads the stopped-publisher and signed-fork state. A hold that sets neither is invisible to it. After reduction the disputed letter was still in the merged text, while its separate original was gone from the carried sources and from the retained last envelope. The service still had its accepted upload in this test. A later repair may need that original, so a hold has to engage the same block and the same notice.

## Limits

The history command that ran during the hold was an inspection. We did not try to create, admit or prune a snapshot from a held device. [Phase 883](883-existing-rules.md) does, with the existing block switched on. Own uploads were driven by hand, without the scheduler.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
run() { CUT_CASE="$1" node --import "./$p/$2.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs; }
run scope scope-load
run effects effects-load
run effects-reduced effects-load
```
