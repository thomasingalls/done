# Typing during automatic local reduction in Chromium

Both natural runs completed. The first 600 scheduled keys were followed by 15 seconds without typing and another 600 scheduled keys. The first pass started about 69.9 seconds from the first key, during the pause. Preparation overlapped the second typing burst. Every actual progress-save and final-commit fence in those two runs fell after that burst ended. Reporting only the regularly scheduled keys would therefore conceal the main cost.

## Every observed input hold

Durations are milliseconds from the Window taking its actual journal fence to completion of its release. The list columns give each hold, in order within that kind. The wait columns give the longest scheduled-to-accepted key among keys due inside a fence of that kind. A dash means no key was due during those holds. The raw trace and JSON also separate handler-to-accepted time from event-loop delay.

| Start rows | Run | Save holds (ms) | Max key wait during save (ms) | Commit holds (ms) | Max key wait during commit (ms) | Longest regular key (ms) | End of observation |
| ---: | --- | --- | ---: | --- | ---: | ---: | --- |
| 36,864 | Fixed schedule | 2065.0 | — | 2090.7 | — | 9.0 | Installed |
| 44,900 | Fixed schedule | 2616.6, 4473.3 | — | 2169.4 | — | 8.7 | Installed |
| 36,864 | Extra key at first fences | 2203.7 | 2206.2 | — | — | 14.4 | preparation-saved |
| 44,900 | Extra key at first fences | 2389.1, 4644.4 | 4646.9 | 2475.5 | — | 8.5 | Installed |
| 36,864 | Extra key at commit entry | 2321.8 | — | 19.7 | 21.9 | 13.5 | activity-or-journal |
| 44,900 | Extra key at commit entry | 2700.5, 5283.4 | — | 27.2 | 30.3 | 15.7 | activity-or-journal |
| 36,864 | Extra key inside successful exchange | 2266.5 | — | 2354.6 | 1453.6 | 14.3 | Installed |
| 44,900 | Extra key inside successful exchange | 2486.2, 4197.3 | — | 2320.1 | 1386.2 | 11.4 | Installed |

## What the boundary controls establish

Each additional run retained the 1,200-key schedule. The save controls explicitly submitted one extra key during each of the first two holds reached within the observation horizon. At 36,864 rows the extra key waited through a save and the reduction was still unfinished at the observation deadline. At 44,900 both extra keys encountered saves. Neither control implies that every future save will hold a key for this long.

At commit entry the additional key invalidated preparation before the irreversible exchange at both depths. Those are real, short aborted holds. To measure the completed path we submitted another key after the final activity check, while the exchange was in flight. Both of those attempts installed. This separates catching a key while cancellation is still possible from waiting for the storage work and its verified readback.

All eight runs used real IndexedDB in fresh local Chromium profiles and generated signed account history. The fixture explicitly enabled automatic local reduction, preparation resumption, and automatic service history. The local owner had no connected network login. These runs isolate local reduction and measure admission, not display latency. No CPU throttle was applied. Several runs overlapped other generated fixtures on the same machine; exact timings are per-run observations, not a device-class budget or a quiet machine comparison. The held-key result is directly observed in Chromium. No extrapolation to a phone was used.

[Per-hold counts and timings](windows.json), [compressed raw observations](typing-traces.json.gz), [native fixture](../../../../test/account-maintenance-depth/browser-holds.node.mjs), [summary and consistency checks](../../../../test/account-maintenance-depth/summarize-holds.py).

**Release implication.** The operator previously accepted a short held window for installing a service snapshot. This measurement concerns separate local-reduction progress saves and the final replacement. A multi-second key wait during either deserves its own release decision. For REDUCE-SAVE-FENCE, investigate staging progress outside the page fence with a short checked publication. Profile the final exchange and readback separately before changing it. Neither change is implemented here.
