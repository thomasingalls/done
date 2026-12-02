# Phase 695. Attribute the reproducible foreground pause

Repeat phase 694 with timestamped entry, grant and release on the page's admission queue. Inside a structural card insertion, time the workspace-history fork and the synchronous journal write. All eight card submissions reached the head of the queue within 0.1 ms. The two 2,048-card arms again exceeded 100 ms. There was no competing queue head to remove for these specific stalls.

| Phase inside page admission | 110 cards, four submissions | 2,048 cards, four submissions |
|---|---:|---:|
| Grant to fork | 4.5–6.9 ms | 28.4–33.3 ms |
| Fork | 5.7–6.8 ms | 19.4–21.8 ms |
| End of fork to journal call | 7.3–13.6 ms | 39.8–47.0 ms |
| Synchronous journal write | 0.3–1.2 ms | 0.2–1.9 ms |
| End of journal write to queue release | 1.8–2.5 ms | 16.4–19.8 ms |
| Whole local admission | 21.5–27.7 ms | 108.0–118.3 ms |
| Enter dispatch to card DOM | 25.2–32.8 ms | 116.6–123.9 ms |

This pause occurs on pressing Enter to create a card. It includes preparation before the workspace fork, command and source preparation after that fork, and promotion after journal acceptance. The rows above time intervals. They do not assign all time in an interval to a single function. The explicit adoption comparison probe did not fire for these eight cards. No conclusion about text insertion into an existing card or about a key arriving during a received-page fence. The observed four dense pauses are much shorter than the phase 684 event; they explain a reproducible part of poor responsiveness and leave the historical 18-second wait open.

[Per-card observations](observations.json). Same reproduction as phase 694 with this phase's test-only build. No change to journalling, undo, authority, editor behavior or warning.
