# Phase 652 — Final history replacement before repair

Each observation uses a generated Chromium Account with native IndexedDB and an actual journalled key delivered as the Worker begins its replacement transaction. Times are milliseconds. Each whole transaction includes its listed parts. The last column includes native transaction settlement and Worker resumption. It is not an isolated disk-flush measurement.

| Records | Run | Hold | Boundary key | Preflight read / compare | Reserve census / compare / whole | Seal | Final authority before swap | Replace census / compare / whole | Full readback / reload / replay | After replace callback until resolution |
|---:|---|---:|---:|---|---|---:|---:|---|---|---:|
| 36,864 | final-base | 1302.7 | 674.5 | 146.9 / 70.4 | 157.8 / 100.7 / 330.7 | 6.1 | 56.1 | 167.6 / 77.9 / 496.6 | 14.5 / 99.5 / 5.2 | unmeasured |
| 44,900 | final-base | 1452.8 | 716.6 | 183.0 / 89.6 | 254.0 / 91.6 / 369.0 | 6.0 | 56.1 | 184.4 / 84.1 / 486.9 | 29.4 / 122.3 / 5.2 | unmeasured |
| 36,864 | final-detail | 1461.8 | 826.2 | 146.2 / 71.6 | 159.6 / 101.5 / 336.9 | 6.2 | 54.9 | 194.1 / 75.1 / 525.7 | 88.5 / 144.8 / 5.1 | 239.5 |
| 44,900 | final-detail | 1448.9 | 736.4 | 178.1 / 88.7 | 259.3 / 84.6 / 364.4 | 7.2 | 55.9 | 232.9 / 81.0 / 538.9 | 14.2 / 107.3 / 5.2 | 206.5 |

The separate snapshot-install and progress-save timings do not describe this final transaction. The old rows are read three times: preliminary read, reservation census, then replacement census. The last read and complete deletion proof are what authorize the clear. Original post-swap authentication and the page journal rebind precede releasing input. The phase 587 logical-retirement format remains a separate design decision.

[Timestamped native traces](runs.json.gz). Run the phase 651 native harness with REDUCTION_TARGET_SAVE=1 and REDUCTION_COLLISION=exchange at each depth.
