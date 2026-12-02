# Phase 697. Same visible text size, different installation costs

Directly generated Yjs state, actual product checkpoint and admission primitives, two distinct certified signing devices, a second replay of all generated update frames and the real installation verifier. These are isolated sizing fixtures; they do not measure transport, browser responsiveness, an on-disk exchange or release thresholds. Each main shape holds 1,320,000 visible characters. The card cases make eight separated deletions per card in 1,024 cards. The multiwriter case distributes them among eight Yjs writer IDs. These IDs represent independent editing sessions, not eight certified devices. The signed heads are fixed fixture inputs. Native publication and installation are exercised separately in phase 696.

| Shape | Encoded Yjs bytes | State vector / delete set bytes | Required installation | Product size decision | Node process high-water RSS |
|---|---:|---:|---:|---|---:|
| Long Goals text | 1,320,128 | 6 / 2 | 3,962,566 B | Fits | 323 MiB |
| Deleted cards, one editing writer | 1,578,697 | 10 / 36,746 | 4,885,265 B | Oversize | 460 MiB |
| Same cards, eight editing writers | 1,578,732 | 38 / 36,746 | 4,885,482 B | Oversize | 446 MiB |

Peak RSS is for each entire fresh Node process, including Vite's test bundle build and fixture generation. It is not incremental browser memory. The JSON files also give the pre-comparison process high-water mark, head sizes, actual event, ciphertext and install lengths.

With a fixed long-text shape, one extra ASCII character costs three installation bytes. The creator's check accepted 4,194,301 B and exactly 4,194,304 B, then refused 4,194,307 B. The local installer could accept all three for this specific reader, whose actual epoch encoding costs 15 fewer bytes than the widest allowed reader. This difference is deliberate. Do not equate one reader's capacity with the permission to publish or prune for everyone.

**Earliest refusal.** On an authenticated completed replay with N encoded bytes, the raw payload plus the hex-encoded ciphertext alone require at least N + 2(N+16) bytes. If that exceeds the limit, rejection can precede sealing, signing and reopening; it saves only the work after replay. An exact computation at that point also needs the actual manifest, heads, sources and widest admissible install envelope. A partial replay's current encoded length cannot establish that the final cut is too large. In the pinned Yjs, with GC disabled, a document with alternating deletions encoded to 30,542 bytes; a subsequent honest deletion coalesced the intervals and it encoded to 4,117 bytes. This is a counterexample to stopping replay on the first oversized intermediate state. No early-refusal logic or new writer limit was shipped.

Run: node test/history-create-lab/shape-sizing.mjs SHAPE OUTPUT, once in a fresh process for each of boundary, long, deleted and writers. Preliminary fixtures missing lineage or card authors were correctly rejected and were fixed before measurement. All final checks passed. [Boundary](phase697-boundary.json) · [Goals](phase697-long.json) · [Deleted cards](phase697-deleted.json) · [Multiple writers](phase697-writers.json).
