# Phase 755. Submitted cards appearing on the other device during steady writing

The published client showed multi-second peer delays on a loopback service. In the last 30 seconds of two minutes of writing, Enter-to-peer p95 was 2,563 ms A→B and 3,467 ms B→A. On the originating device, Enter-to-admitted-card p95 in that window was 60 and 57 ms. Every one of the 600 cards appeared at the peer, within a 1.55 s drain after the writers stopped.

| Client / duration | Direction | Trusted Enter events | First / last 30 s peer p95 | Worst 30 s peer p95 | First / last 30 s local p95 | Outstanding when writers stopped → after drain |
| --- | --- | ---: | --- | ---: | --- | --- |
| Published bc3c6d25 / 2 min | A→B | 300 | 2,126 / 2,563 ms | 2,563 ms | 17 / 60 ms | 4 → 0 |
| Published bc3c6d25 / 2 min | B→A | 300 | 2,346 / 3,467 ms | 4,111 ms | 15 / 57 ms | 6 → 0 |
| Local 343a294c0 / 6 min | A→B | 898 | 1,857 / 5,814 ms | 14,169 ms | 17 / 184 ms | 10 → 0 |
| Local 343a294c0 / 6 min | B→A | 898 | 3,303 / 8,117 ms | 13,847 ms | 17 / 180 ms | 13 → 0 |

All 1,796 cards arrived on the longer run. Both directions drained within 3.26 seconds. This arm used the local packaged build labeled 343a294c0, precache 5ef3ac030534. Its application and account-service source trees match bc3c6d25, but its packaged assets differ. The exact deployed app was extracted from the phase 748 immutable image, precache fe47b7e8d4ec. Its timing stands independently. An earlier two-minute local apparatus check delivered 300 cards per direction and drained in 1.54 s. That check preceded the local-time observer. [Published two-minute windows](steady-writing/published-two.json) · [Local six-minute windows](steady-writing/local-six.json) · [Initial apparatus check](steady-writing/local-two.json).

Each run copied both generated phase 686 profiles and the corresponding near-due SQLite service. Both Chromium pages stayed visible on the same day. Each attempted one card every 400 ms, with a trusted Enter and a unique generated ID. The observer records the first DOM update in an admitted card, excludes the pending card, and keeps only aggregate measurements on disk. A peer count was checked again every 500 ms after the last input, so drain times are upper bounds. The pages shared a host clock. The gateway and development service ran locally with real signing, verification and no deliberate network delay. No phone, background tab, mobile radio, or rotated day was measured. No assertion identifies a particular transport lane as responsible for the delay. The two profiles share CPU on this Mac.

The increase justifies a next trace with timestamps for the writer's accepted upload, verified receipt commit and visible peer card. This would separate publishing and batching, receiver backlog and time spent rendering the active day. On the released build the local card usually appeared much earlier than the corresponding peer p95; an optimization limited to compose would leave a substantial part of this wait. The [earlier long run](../2026-11-27-post-release-repair/684-automatic-history-cycle/README.md) had different day changes, duration and store depths.

To reproduce, set LAB_STEADY_WRITING=1, LAB_STEADY_SECONDS=120 or 360, LAB_SNAPSHOT to the saved phase 686 fixture, LAB_BUILD to the static app, and LAB_OUT to a fresh JSON path. Run `node_modules/.bin/playwright test --config test/automatic-history-lab/release.config.mjs`. The timing probe uses disposable copies and does not change the default release-cycle test.
