# Phase 589: backlog text

## REDUCE-COMMIT-FENCE — add at the end of the entry

*Measured at the ordinary size in [phase 589](development-evidence/2026-11-27-post-release-repair/589-ordinary-reduction-fence/README.md)*
(desktop headless Chromium, released flags, one run per size, no phone). The policy counts rows of
the three content stores, and a commit leaves none, so rows at a commit are records since the last
reduction. The fence of the next commit, nothing typed: 88 ms at 1,150 rows, 103 ms at 2,088, 153 ms
at 4,071, against 499 ms for a first reduction of 14,402 rows in the same lab (phase 585: 598 ms).
About 60 ms of it does not shrink with rows (entry checks, baseline reload and replay, the page's
key switch). With phase 586 only a key from the era switch on waits: about 50 ms at 1,150 rows, 56 at
2,088 and 83 at 4,071 by the Worker timers, about 306 ms for a first reduction. At 1,175 rows a key
before the reserve showed in 12.5 ms, one after it in 11.0 ms and one after the switch began in 43.7
ms; idle keys 2 to 5 ms; nothing lost. No progress save at these sizes. By reading, a card a minute
commits at about 1,030 rows; a card every 10 s never has the 10 s quiet while writing, so its commit
covers everything since the last one (about 2,950 rows after an hour); editing text adds about 2.2
rows a character. **So on a desktop the ordinary automatic commit is inside 100 ms, and the format
change (phase 587's design) is needed for a first reduction and for a long gap**: the fence passes
100 ms near 2,000 rows and the worst key near 4,000 to 5,500 (extrapolated). Not measured: a phone,
keys at 2,000 and 4,000 rows, stores with rows received from another device.

## REDUCE-SAVE-FENCE — add at the end of the entry

*Phase 589:* no progress save happened at 1,150, 2,088, 4,071 or 14,402 rows in a desktop browser;
preparation finished in one slice (342 ms to 9.3 s). By reading, saves come where a slice is cut, on
a slower device or a larger store; a save is still not measured in a browser.
