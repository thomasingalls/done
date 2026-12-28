# Phase 963 · Selective lookup cost

Patch 0364 · [generated driver](cost.mjs) · [run data](cost.jsonl) · `node cost.mjs`

**Use selective evidence as a small-query comparator only.** [920](../mailbox/920-index.md) studied old slots in a single publisher history. [960](960-witness.md) requires exact historical view bindings. Does this variant justify a protocol for arbitrary edits? A positive answer would require accounting for the whole operation, including the cost on the returning author.

### Results

Node 26.15.1 on one active Mac, one signing and opening operation per generated ASCII frame in fixture construction. One writer, one new letter per V1 update, no deletions before the question. Query the first and last cells. Transfers use verbose JSON with hex labels. Root 32 raw bytes per checked table. All timings in ms, median except the two replay columns which also show the observed maximum. [Raw output](cost.jsonl) includes maxima for everything. Seven repeats for replay, snapshot and tree construction, 31 for path extraction and destination translation, 101 for checking, one preliminary call for each. No machine isolation.

| Cells | Old bindings (bytes) | Two paths (bytes) | Full indexed | Full scan | Verify paths | Extract | Translate | Build tree | Replay median / max | Snapshot median / max |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 16 | 1,287 | 711 | .0034 | .0050 | .0186 | .0057 | .0163 | .036 | .171 / .200 | .062 / .099 |
| 256 | 20,883 | 1,249 | .0022 | .0223 | .0185 | .0218 | .1077 | .469 | .594 / 1.093 | .032 / .036 |
| 4,096 | 338,859 | 1,787 | .0013 | .3104 | .0169 | .3117 | 1.5938 | 6.511 | 7.377 / 8.765 | .049 / .062 |

An index already resident on the reader is the quickest choice here. Selective checking can save **local historical metadata**. The writer still has to find the slots. Linear search for each leaf and again for each destination address makes the reader's end-to-end translation more expensive than the two proof verifications. No claim of constant time. The 4,096 old native frames total 48,896 bytes. Their plain native snapshot costs 4,107 bytes. Neither includes authenticated historical associations. The current binding table, receipt tracking and proof generator's tree remain additional state.

**Wide operation.** A one-span deletion of the entire string hit the test decoder's 16-unit per-span scope. I kept that constraint. A single genuine transaction deleting the first eight of every sixteen units addressed 2,048 cells. One sample measured **1,833,881 bytes** for separate paths, **321 ms** to construct, **184 ms** to check and **1.41 ms** to check with the resident index. The path collection alone was 5.4 times the old table size. No upper bound implied. This is a property of the naive repeated-path prototype, including repeated linear searches. It does not impose that cost on all authenticated range constructions.

Replay means applying the raw native frames to an empty document, then encoding and comparing state. Snapshot means restoring one native update and doing the same comparison. Incremental check means one additional command against a prepared index or witness. Setup, signatures, decryption, I/O, persistence, browser scheduling and network latency are excluded. No comparison to production load times. Before optimizing, establish which evidence the receiver can independently verify for an unseen offline view. If that works, compare ordinary range and multi-leaf proofs with a checked full-table fallback, allow for encrypted message overhead and count all holders' storage.
