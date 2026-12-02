# Phase 623 — One ordinary append and comparator memory

A complete comparison per append adds work proportional to the evidence. Both measurements below used an unreduced, generated Account, fake IndexedDB and the normal editor and receiving storage owner. The first key appended one content row and one source capsule. The instrumentation submitted a second key at entry to incremental validation, observed its acceptance independently, and checked every saved frame and the authenticated originals before that validation could return. No real account, network or service was involved.

| Saved rows before append | Additional comparison on one append | Second key accepted after | Peak sampled live heap above comparator entry | Copied original payload at open |
| ---: | ---: | ---: | ---: | ---: |
| 36,864 | 269.6 ms | 2.0 ms | 10,232,107 B (9.76 MiB) | 163,328 B |
| 44,900 | 366.0 ms | 2.2 ms | 12,401,995 B (11.83 MiB) | 199,048 B |

Both appends compared as covered. The second key was accepted before the comparison finished. This establishes that the ordinary append did not logically hold that key until verification finished. A key submitted during a synchronous Yjs operation or later in sustained typing was not measured. One sample at each depth shows growth here, without establishing its rate. Enabling a complete replay for every append would reintroduce a history-dependent cost.

Cold-comparison memory was sampled in a separate operation. Chromium collected garbage and reported the renderer's used V8 heap plus backing storage at comparison entry, after decoding, with the replay document and with the comparison clone live. The table subtracts the entry reading. It measures retained memory at those boundaries, not an allocation high-water mark between them. The collector's already-live original bytes are given separately. Hashing, protocol replay, fake IndexedDB and other preexisting application allocations are in the entry reading. Heap sampling was disabled for the timed append. The normal uninstrumented cold-open comparison is in [phase 621](../621-authenticated-replay-observations/README.md).

Run with `OPEN_APPEND=1 OPEN_TARGET=36864 OPEN_RESULT=/tmp/ordinary-append.json node --test --test-name-pattern='receiving Account retains' test/compaction-guard/owner-open.mjs`, then use 44900. [Raw timing and heap readings](measured.json).

### Removal controls

The focused owner suite passed all 25 tests with the collector intact. Three independent test-build transforms each caused exactly its intended assertion to fail. The other selected test stayed green. The controls never mutated working-tree product files.

| Removed input | Failing observation |
| --- | --- |
| All but the first update of a peer envelope | The second independently signed-in-the-envelope text frame was absent from the replay capture. |
| The verified installed checkpoint | Its decrypted state frame was absent even though the saved state row remained. |
| All but the first member of a carried source capsule | The actual reduced baseline still carried the unallocated second member, but the collector did not report it. |

Run each of `OBSERVATION_CONTROL=envelope`, `installation` and `carried` with `node_modules/.bin/vitest run --config test/compaction-guard/collector-controls.config.ts test/coverageIdentityOwner.test.ts -t 'opens every frame|ordinary replay collector keeps'`. The three intentional failures establish that removing these inputs is detectable. They grant no permission to delete rows or reinterpret existing reduced baselines.
