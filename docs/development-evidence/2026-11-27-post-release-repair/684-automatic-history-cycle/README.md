# Phase 684. Automatic history under typing at the release threshold

The existing two-device lab runs on a copied generated account, with the service in a separate process. Both devices type ordinary cards. The editor moves to a new day every two minutes. No history command is pressed. The normal 1,024-upload trigger and automatic Create, independent Verify and Prune are enabled only in the lab build.

The lab stops after it observes a completed prune and both schedulers subsequently idle for at least 70 seconds, a terminal halt, or the typing deadline. It then visits each active day on both devices. A passing Playwright process alone means the run collected data. The five scored gates, checkpoint admissions, actual prune outcomes and final card counts decide how to interpret it. A first observation during the final per-day census can establish presence but cannot measure when that card reached disk or would have rendered on its original day.

Use the phase 680 materializer, observer build and generated two-device seed as [documented there](../680-automatic-history-lab-preflight/README.md). Omit the control mode and all reduced trigger, short typing and accelerated day settings. The command deadline is a limit on the lab observation. It is separate from the signed service request lifetime and its client transport timeout.

## Apparatus correction

The first cycle halted at its first History inspection after 99 seconds of typing. The timing probe referred to `inFlight` in the pacing pump, after that local had moved into `#decision`. Checking the emitted account-owner Worker found this single undefined identifier. The phase 680 preflight ended before a History request exercised it. The corrected lab transform passes the already computed value back to the observer. It makes no extra pacing decision and changes no product source. The rebuilt owner Worker had no undefined-name diagnostic. The five undefined-name diagnostics elsewhere in the bundle were for React’s optional DevTools global. [Original run](initial-run.json) · [Corrected build](build.json).

## Result on the corrected observer

**D4 failed.** The 0 ms lab ran 90 minutes of typing across 46 days and reached the ordinary threshold. Snapshot 1 was created and independently verified. B next inspected 1,025 uploads beyond its cut and A inspected 1,054. Both attempted snapshot 2. B returned `tooLarge` after 166.8 seconds and A after 191.4 seconds. The client calculates that outcome against the 4 MiB *installation* budget. The observer did not retain the exact proposed byte sizes. No second proposal reached the service, which ended with snapshot 1 admitted, 3,683 accepted positions and **zero retired rows**. This run never exercised the service’s prune path. The earlier, independent large-prune deadline and quiet-device confirmation findings still stand.

| Gate | Recorded result |
|---|---|
| Start when eligible | Scorer failed 14 of 49 starts. Each flagged start shares its millisecond with a readiness sample that includes `history`; the preceding sample showed only `sync`. The two arrays do not order events within a millisecond. These flags do not establish that a command actually started before writing was saved. |
| Create, verify, prune | First Create 21.2 s, independent Verify 25.7 s. Both later Creates parked on size. No Prune. |
| Local card timing | A had two cards over its 9.352 s bound, worst 19.615 s. B’s worst gated card was 6.567 s against 8.902 s. A’s compose field took up to 18.025 s to become both writable and empty. The trace cannot assign all of that wait to an input fence. |
| Peer arrival | The scorer’s relative bound passed, but its idle maximum includes observations during day navigation. Of 6,531 cards with the peer demonstrably on the same day throughout, median Enter-to-DOM was 14.0 s, p95 69.0 s, max 115.8 s. The subset excludes undelivered and off-day observations. |
| Request allowance | Zero 429s in 6,101 browser-observed requests. |

The editor accepted 11,892 generated cards. The final per-day census took 142 s from the end of typing. A showed 11,712 and lacked 180 from B. B showed 11,760 and lacked 132 from A. All originating-device cards were present; none appeared twice in the census. This establishes incomplete catch-up at the time of observation. It does not establish permanent loss. No UI typing errors or page errors were recorded. For the peer-timing analysis, 980 cards were first observed during the final census and 303 eligible cards had no peer DOM observation. Those counts and the per-day census answer different questions.

[Five-gate score](score.json) · [Stored-row counts, census, start-time ties and raw trace fingerprint](outcome.json) · [Same-day arrival analysis](arrival-windows.json). The compressed lifetime of each lab day and the sustained workload are test conditions. This was one desktop, two generated browsers and a loopback service. No RTT variant, phone comparison, larger prune prototype or general regression suite was run.

For a faster follow-up, preserve a disposable signed store and its matching locked browser profiles with one admitted snapshot and the next cut nearly due. Use that to exercise the scheduler and the prune without spending another hour generating writing. Keep a distinct case around the installation size boundary. A smaller fixture can exercise successful pruning, but it does not resolve the size block this run observed.
