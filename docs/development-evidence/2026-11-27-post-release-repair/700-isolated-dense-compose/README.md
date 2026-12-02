# Phase 700. One Enter on a 12,000-card Account page

Desktop Chromium, one sample, no CPU throttling, no peer or Create. One transaction directly generated 100 short cards on each of 120 off-screen days. Generation and encoding took 91 ms (3,510,318 bytes). The open workspace reported exactly 12,000 cards. The test supplies the already-replayed document at the Window Account mirror's recovery boundary. The product Workspace, day UI, Web Lock, command planner, source capture, encrypted localStorage journal and undo were real. The simulated Worker accepts later flushes in memory; no ordinary sync or history scheduler ran. The run isolates the foreground cost of Enter, not native cold open or a full deep ledger.

| Interval for the single local job | Milliseconds |
|---|---:|
| Trusted Enter to queue entry | 0.7 |
| Queue entry to grant | <0.1 |
| Grant to fork start | 114.8 |
| Fork | 78.0 |
| End of fork to journal call | 233.7 |
| Encrypted journal append | 1.8 |
| Journal return to queue release | 116.5 |
| Whole local admission | 544.8 |
| Trusted Enter to saved card DOM / next animation frame | 555.3 / 557.2 |

The trace contains one local job and one successful journal append. Saving the card held the main thread for about half a second on this fixture, with no preceding queue job. The longest interval lies between the fork and the journal call. The probe does not distinguish individual functions within that interval. Phase 695 measured 108–118 ms for the full local admission on a differently shaped 2,048-card fixture; these are individual observations, not a fitted growth rate. The new compose behavior remembers input dispatched after a slow save; it cannot make the browser dispatch during a synchronous main-thread task.

Build with LAB_DENSE_ENTRY=1 and the phase 695 Account settings. Set LAB_BUILD to the output directory, LAB_DENSE_RESULT to the result filename and LAB_DENSE_URL to http://127.0.0.1:54687/test/history-create-lab/dense.html. Run the history-create-lab Playwright config. The test starts its own loopback static server.
