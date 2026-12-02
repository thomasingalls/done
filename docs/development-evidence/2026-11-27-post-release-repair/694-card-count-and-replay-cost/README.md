# Phase 694. Card count and where a replay spends eight seconds

Two original-device fixtures with similar visible generated text. The 2,048-card fixture added eight off-day cards per native command (640 characters each), across 16 off-screen days. The unlocked editor retained its native journal and signed delivery. Create independently counted all generated cards and text at the selected cut. Each arm opened its own disposable profile copy with a silent peer and no added latency. Both fixtures inherited the same admitted checkpoint. No production code or limits changed.

| Seen on desktop Chromium | 110 cards, 1,320,000 chars | 2,048 cards, 1,310,720 chars |
|---|---:|---:|
| Required install bytes | 4,108,972, fits | 6,213,394, refused |
| Encoded Yjs state / GCM ciphertext bytes | 1,368,812 / 1,368,828 | 2,070,286 / 2,070,302 |
| First / second Enter to display, idle | 23.8 / 26.7 ms | 120.3 / 111.8 ms |
| First / second Enter to display, Create active | 29.1 / 23.3 ms | 132.0 / 123.3 ms |
| Replay / time to size verdict from replay start | 8.28 / 8.76 s | 8.46 / 9.11 s |
| Signed read batches | 131 | 134 |
| Before signing inside the paced read | 4.10 s | 4.88 s |
| Read transport, including service and client response processing | 3.71 s | 3.12 s |
| Page verification / applying the page's updates | 0.38 / 0.04 s | 0.37 / 0.04 s |

The signed read batches run serially against exact predecessor links. In these runs waiting for permission to sign and awaiting transport account for most of the elapsed replay. The lab kept aggregate timings, with no request log. The 2,048-card run took another 0.64 s after replay to reject an oversized checkpoint. Most of the potential saving from an install preflight after replay is confined to this interval. The 684 trace lacks these timers; it cannot establish the same breakdown for the much larger two-device workload.

Four consecutive key-to-card observations exceeded 100 ms on the dense store, including the idle arm. This establishes a foreground cost deserving its own attribution even when no snapshot is being created. The two fixtures also differ in generated Yjs structures, covered uploads and local stored rows. They do not isolate any one function. A declined install is untouched. These trials do not measure an admitted replacement, cold reopen, memory, or solve the original 18-second delay.

The first exploratory dense pair loaded the cached Worker from fixture generation. Its first card timings (119 ms idle, 123 ms active) are excluded from the table. The focused harness now clears only the cloned browser's service-worker registrations and caches before navigation, attaches its virtual passkey after the final navigation, and requires the actual owner asset to match the served build. One apparatus attempt stopped at the passkey prompt before any measurement. Four pinned arms subsequently passed.

[Timings and loaded Worker identity](observations.json). Repeat the phase 692 provisioning with LAB_SEED_COUNT=2048, LAB_SEED_SIZE=640 and LAB_SEED_GROUP=8, then run each pair with LAB_SECOND_MS=650 using this phase's instrumented build. Seed verification and profile material stay outside version control.
