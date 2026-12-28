# Phase 934 · What does one turn cost?

Investigation 9 · [dispatcher](capacity.ts) · [encrypted commands](wire.ts) · patch 0335

Four offers per round, one per turn. Mix 100,000-byte frames, unknown credentials, invalid signatures, a false author, malformed and unsupported billion-unit ranges, 32 signed waiting children, an exact missing root and a healthy child. Frames are capped at 2,048 bytes before decoding. The generated envelope uses WebCrypto AES-GCM and Ed25519 in a fixed trial context. Signer, size, order and timing remain observable. No range expansion is permitted in this vocabulary.

| 128 turns each | Healthy through | Peak pending | Max dependency entries inspected per turn | Total / max turn ms |
|---|---:|---:|---:|---:|
| Two slots per author only | Never | 5 | 10 | 28.33 / 1.10 |
| Also admit an exact requested root into a full lane | 11 | 5 | 10 | 24.73 / 0.47 |
| Same but let the first unverified name claim the ingress slot | Never | 4 | 8 | 22.12 / 0.57 |

Each trial performed 116 signature checks, at most one per turn. The largest frame admitted to decoding was 386 bytes. At most six buffered frames at this roster size. The test counts references visited by the request and wake scans. It excludes compatibility lookups, memory overhead, input generation, allocation by transport, renderer, persistence and history. Single local elapsed run, including asynchronous waits. No latency guarantee.

The first schedule can be stalled by an honest out-of-order stream filling both slots before its own parent. The successful policy bypasses only for a verified zero-dependency root requested by the pending set. The third gives a bad claimant the first offer every time. The good source still offers but the verifier never sees its frame. Independent access to turns before authenticating the payload is a real assumption. Sustained congestion, new identities, deep missing chains, permanent invalid entries and an ever-growing accepted set remain open.
