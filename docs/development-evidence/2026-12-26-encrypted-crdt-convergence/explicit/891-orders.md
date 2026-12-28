# Phase 891 · Same observations, different delivery orders

**The explicit reader kept the target fixed across the seven generated histories.** The current overlap check allowed the same deletion to affect either of two different letters depending on delivery. Reading the entire cut first held both letters and the deletion. With the new grant and reference, a reader could admit the authorized letter immediately and distinguish a valid deletion of it from a deletion of its competitor.

Patch 0292 · experiment B on the [phase 890 reference](README.md) · [schedules](schedules.test.ts) · [comparison adapters](baselines.ts).

## What was actually compared

For the ordinary arm, run the signed tip's `ordinaryIdentity().contradicts` preflight and append against one generated original at a time, in publisher order, stopping only the disagreeing stream. Replay the admitted bytes through Yjs. For the reading-order arm, run [weigh](../hold/weigh.mjs) once with the complete cut available and no private initial writing. For the new reader use identical originals and positions plus the proposed exclusive writer grant and captured references. The other two arms have neither extra input. No browser, service, key material or real history. These are isolated policy comparisons. They do not measure rates of incidents or exercise the full application.

The first original is from A at 73:0, the other at the same slot. In the two-publisher case B lacks the proposed grant. With a restore, A's second position reuses A's writer. With a retype, even the insert bytes match but the capture is distinct. C saw one original and removed its letter. The target was fixed independently of delivery. The losing views represent possible prior observations or inconsistent histories. They do not presume a correct new reader would expose an invalid creation to C.

## Observations

Insert one duplicate delivery of C's delete. Enumerate every distinct order. The ordinary columns count final effects on the intended or other creation. A held result gives no deletion. The last two columns give the decision for the same history.

| History | C saw | Orders | Ordinary intended | Ordinary other | Complete-cut hold | Explicit |
| --- | --- | ---: | ---: | ---: | --- | --- |
| Ordinary | First | 3 | 3 | 0 | Applied | Applied |
| Two publishers | First | 12 | 6 | 6 | Held | Applied |
| Two publishers | Second | 12 | 6 | 6 | Held | Disputed |
| Restored | First | 12 | 12 | 0 | Held | Applied |
| Restored | Second | 12 | 0 | 12 | Held | Disputed |
| Identical retype | First | 12 | 12 | 0 | Applied | Applied |
| Identical retype | Second | 12 | 0 | 12 | Applied to first | Disputed |

For the ordinary and hold arms the observer attributes a deleted clock to the first original that supplied it. Two identical insertions already coalesce there. The last row is a difference under the proposed **distinct occurrence** rule. The current representation does not distinguish those two meanings. Even granting the complete history cannot reconstruct which one C observed. The different-letter rows do not depend on that convention.

Three new readers per order, different stream scan priorities, different delivery orders and separate local copies. **75 orders, 225 reader runs, 891 delivery steps, 45 distinct nonempty received subsets across the seven cases.** After every step, compare readers with the same observations, including admitted targets, retained originals, document bytes, visible text, pending state, stream decisions, cursors and effect count. No substitution, duplicate effect, native pending state or disagreement. Every valid delete took effect when its target arrived. The local losing letter and its later exclamation remained separately readable.

A further five-row case ran all 120 orders. After a dispute on C, C's second position stayed blocked. A and B's concurrent inserts both arrived and settled to `A*+`, with cursors 2, 1, 0. No promise of progress for a disputed stream or permanently absent evidence.

Run the [same two commands](README.md#reproduce-from-the-repository-root) with `--reporter=verbose --silent=false` on Vitest to print the counts. Eight tests passed at this patch. The old experiments and production modules were only imported.
