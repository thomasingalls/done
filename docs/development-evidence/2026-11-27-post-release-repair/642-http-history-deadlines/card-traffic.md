# Thirty-five thousand positions with distinct arriving cards

Use this table for the requested card-traffic condition. The earlier traffic control sent signed positions containing a repeated generated document. Here every arrival creates a distinct card, registers and files it in a normal Yjs transaction, then submits its update to the authenticated service delivery core. The timed history operation uses the scoped HTTP route. Creating new positions is serial with target slots 50 ms apart. The recorded count shows actual accepted cards before the domain operation settled; an event loop cannot guarantee a 50 ms wall-clock spacing.

| At 35,000 | Quiet HTTP / domain | With cards HTTP / domain | Card arrivals accepted | Result with cards |
| --- | --- | --- | ---: | --- |
| Publish | 10.00 / 21.13 s | 10.00 / 36.68 s | 665 | unavailable |
| Admit | 10.00 / 19.81 s | 10.00 / 23.75 s | 432 | committed |
| Prune | 10.00 / 46.16 s | 10.00 / 49.26 s | 934 | unavailable |

Each traffic timer in this table starts with exactly 35,000 accepted positions. Admit and prune are measured on separate, fresh generated accounts so prior traffic cannot shift their depth. Each request gets its actual 30-second signed lifetime. Prerequisites run outside the timer. We observe the eventual domain outcome, reconcile the authenticated catalog and separately examine physical pruning. All quiet and traffic HTTP replies timed out. A timeout did not establish whether a write committed.

In a separate continuing-store run the depth changed from 35,000 to 35,665 to 36,619. Publish, admit and prune lasted 36.68, 50.71 and 61.01 seconds there; all returned unavailable at the domain boundary. The exact-depth run shows that the outcome can depend on workload and machine conditions. Some runs overlapped other disposable experiments. The quiet prune alone also missed signed expiry.

The operator decision and bounded repair direction in the [phase record](README.md) remain open. [All exact-depth and continuing-store results](card-observations.json).
