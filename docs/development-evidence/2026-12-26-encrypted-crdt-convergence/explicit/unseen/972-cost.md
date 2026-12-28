# Phase 972 · Who holds and sends the evidence?

Patch 0373 · [generated driver](cost.test.ts) · [nine measurements](cost.jsonl)

**Do not adopt the selected-row proof as a general compact witness.** [963](../bridge/963-cost.md) needed paths into a table the receiver already recognized. Does sharing paths keep a small query cheap for an unseen table? Measure an older prefix as well as a cut containing every event. Keep the wide deletion as a stress case.

Node 26.15.1 on one active Mac. One A registration per ASCII letter, plus C/1 in a different field. No fork in this size probe. The generated B device can serve a proof from the reader's checked archive. The old view includes all A events through k and C/1. Source and current mappings are provisioned linearly for this graph. At 16 letters the ordinary admission and full replay reader also checked all summaries and outputs. At larger sizes compare translated targets with the separately signed name-only effects. Each timing in ms is the median of five after one preliminary call. The JSON lines also give the maximum. These are query costs, excluding durable storage, networking and original admission.

| Letters / k / targets | Native command bytes | Named command bytes | Evidence bytes | Extra hashes | Produce / seal ms | Open + check evidence ms | Native / direct query ms |
|---|---:|---:|---:|---:|---:|---:|---:|
| 16 / 16 / 2 | 1,693 | 1,618 | 6,067 | 0 | .010 / .068 | .211 | .172 / .122 |
| 256 / 256 / 2 | 17,773 | 17,698 | 93,500 | 0 | .055 / .309 | 1.209 | .610 / .305 |
| 4,096 / 2,048 / 2 | 137,837 | 137,762 | 750,480 | 12 | .571 / 2.572 | 7.959 | 3.303 / 1.159 |
| 4,096 / 4,096 / 2 | 275,053 | 274,978 | 1,501,293 | 0 | 1.287 / 4.726 | 16.812 | 8.642 / 3.179 |
| 4,096 / 4,096 / 2,048 | 421,327 | 420,244 | 1,501,293 | 0 | 1.269 / 4.439 | 16.636 | 8.527 / 4.404 |

Columns count actual generated signed encrypted envelopes, with verbose internal JSON, base64 and hex. Commands and auxiliary evidence are separate transmissions. Queries include command opening, source checks and target resolution or native translation. They exclude editor application. The same proof can be cached across queries if the archive, membership and selection still match.

## At 4,096 letters

* The checked summaries occupy 1,473,552 bytes. The proof holder also needs a lookup index and 262,560 bytes of hashes if packed at 32 bytes each. Building that tree took 7.526 ms median. The experiment uses larger hex strings and JS maps. These are encoded sizes and packed hash estimates, not measured heap. The holder could rebuild from original envelopes (2,338,455 bytes, 48,913 raw Yjs bytes). The observer of the original claims still needs the applicable keys and verification context.
* The reduced reader keeps a 236-byte serialized anchor including two floor IDs, an independently checked current destination table (322,551 bytes), current native state (4,122 bytes) and separate scope, authority and receipt state. A resident summary reader pays the summary cost locally, avoiding auxiliary transmission. Supplying the whole ordered archive in an envelope takes 1,473,707 bytes, **less** than a proof with each row indexed on a full cut. This is a byte comparison. The indexed witness was executed. A separate fallback exchange was not built.
* The author needs exact original names, source facts or access to them, and enough state to capture the edit. The proof holder can be separate. If the author keeps the complete summaries and tree it bears those costs too. An author that never received later facts may lack that tree. None of the totals includes long-term key management or retransmission costs.
* The wide query addresses the first eight of every sixteen units. In 963 separate paths cost 1,833,881 bytes for 2,048 cells and only 1,787 bytes for two. Those were plaintext paths for a different question with a known table. Here **no sibling hashes** are sent at full depth. Every selected fact still comes back. Sharing paths cannot resolve that cost.

Replacing the full declared list in the size calculation with its two maximal IDs measures 688 bytes for two targets, 146,962 for the wide case. The cost driver sealed these hypothetical head lists only to measure size. This does not shrink the 1.5 MB dependency witness. Test uniqueness and exact reconstruction of a closed source before recommending any head-based interface. Neither these encodings nor the one-event-per-letter workload is a lower bound.