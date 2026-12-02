# Phase 710. Three forks and two complete comparisons during one Enter

The 12,000-card window performed three full-document forks and two full comparisons for a single new card. Their non-overlapping spans occupied 429.3 ms of its 526.3 ms local admission. The confirmed journal append took 1.8 ms. A key, click or pointer event waiting on this synchronous work cannot dispatch, even with an editable compose field.

| One trusted Enter | Wall time |
| --- | ---: |
| Make the canonical document's private intent draft | 76.7 ms |
| Fork the command's workspace and undo history | 75.2 ms |
| Apply the command's update to the intent draft | 0.3 ms |
| Fork canonical state for independent source coverage | 72.9 ms |
| Compare the source replay with the draft | 101.9 ms |
| Append to encrypted local journal | 1.8 ms |
| Compare documents after journal confirmation | 102.6 ms |
| Queue grant to release | 526.3 ms |
| Trusted keydown to card DOM / next animation frame | 537.0 / 539.2 ms |

The trace times the whole source-proof comparison and its nested sameDocState call. The table counts it once. Remaining time includes about 35 ms from grant to initial draft fork and 44 ms between the command fork and applying its result. These spans were not attributed further. Phase 700 reported 557.2 ms to the first frame. The figures come from separate single runs and do not estimate a performance change. No peer, History command, CPU throttling or network latency. Provisioning 3,510,318 bytes of generated state took 94 ms. The Phase 700 harness supplies a real encrypted journal and a simulated downstream flush.

A focused implementation experiment would construct the card-addition update and source frames once, then prove they describe exactly the staged command without cloning the whole document for each representation. It must preserve journal-before-apply, actor attribution, conflict handling and the existing undo and refused-input behavior. Keep the current full path as the differential oracle for inserts, multiline cards, queued cards, refusals and offline reopening. The post-journal comparison is a separate protection. These measurements justify investigating the pre-journal work first. No command semantics were changed.

Build and run the [phase 700 fixture](../700-isolated-dense-compose/README.md) with LAB_DENSE_DETAIL=1 in both the build and test environments. The targeted Playwright assertion requires each of the three fork spans and the source-proof comparison once, together with the existing single journal write. [Ordered trace](enter.json).
