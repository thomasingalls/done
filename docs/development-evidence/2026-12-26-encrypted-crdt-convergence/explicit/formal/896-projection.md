# Phase 896 · Does the executable reader make the same decisions?

**All 845 generated observations agreed.** Flipping one decision in each of the 837 nonempty observations was detected every time. The eight empty subsets stayed empty.

Patch 0297 · [projection](../projection.test.ts) · [Lean replay](Replay.lean) · [reproduce](895-branches.md).

| Observation | Count |
| --- | ---: |
| Six Veil deliveries, four choices of parent and delete ancestry, all 64 delivered subsets, forward and reverse | 512 |
| Every step in the 75 phase 891 schedules, including duplicates | 297 |
| All prefixes of six orders for an exact reoffer and six for an edit with two targets | 36 |

The TypeScript adapter takes the original input, interns structurally equal full origins and events using local integers, records every grant, slot, and required target, then asks the reader for its settled decisions. The numbers are scoped to one trace. They are never public identities. The expected decisions and effect count are passed only to the comparison. Lean rebuilds the accepted prefix from empty in simultaneous rounds, using the [checked dependency scan](Reader.lean). It checks every delivered row for admission, repeat, missing position, missing evidence or dispute. It compares unique effect counts. The adapter also checks stream cursors and native pending state.

This is a finite differential against the executable Lean rule. The order-independent [proof](894-closure.md) is about its relational specification. Neither claim proves the TypeScript compiler or code correct. The adapter shares the experiment's Yjs footprint extraction, equality labelling and authority inputs. The Lean replay does not see bytes or validate framing, membership or actual Yjs integration. Those are independent obligations. The Veil search explores intermediate processing turns while these observations are taken after a drain.
