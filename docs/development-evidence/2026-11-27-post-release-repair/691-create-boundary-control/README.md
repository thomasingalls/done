# Phase 691. Submit a card while an exact-cut Create is replaying

Two identical disposable copies of the saved phase 686 fixture, one original device online, 1,101 accepted positions, one prior admission, no artificial latency. The manual Create and automatic Create use the same history implementation. Automatic service history was off to give the experiment control over timing. Check history runs in both arms. In the active arm, the owner signals when it begins replay of the chosen cut. A card already composed on the page is then submitted by trusted keyboard input. The next trusted character goes to compose immediately after the Enter dispatch returns, without waiting for the field to become empty or editable. This first control covers one timing offset on a single desktop.

| Observation | Idle | Create active |
|---|---:|---:|
| Dispatch to card DOM | 13 ms | 10 ms |
| Dispatch to first animation frame | 15 ms | 12 ms |
| Following character retained in compose | Yes | Yes |
| Checkpoint bytes required to install | — | 26,711 |
| Exact-cut replay | — | 7.97 s |

The saved state at this cut is small (8,069 Yjs update bytes). The long command did not cause a long wait for this submitted card. No conclusion yet about deep stores or other arrival times. Read-only and empty are separately observed. Journal time is the admission queue's successful synchronous journal write; display is the first DOM observation. The animation-frame callback is a paint opportunity, not a screen capture. Queue grants and releases identify their exact source site. The warning remains enabled. All instrumentation is confined to the lab build.

[Observed event times and queue overlap](observations.json). Run with the phase 686 fixture, the build flags from that phase except VITE_ACCOUNT_HISTORY_AUTO=0, and a Vite build using test/history-create-lab/vite.config.ts. Set LAB_SNAPSHOT, LAB_BUILD, LAB_RESULT_PREFIX and LAB_ARTIFACTS to absolute disposable paths. Run Playwright with test/history-create-lab/playwright.config.ts. Use metrics.py on the two JSON results. The lab clones the snapshot into a fresh private directory for each arm.
