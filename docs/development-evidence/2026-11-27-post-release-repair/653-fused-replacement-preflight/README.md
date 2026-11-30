# Phase 653 — One exact preflight and a later cancellation boundary

| Records | Result | Whole hold | Boundary key | Reservation transaction | Replacement transaction | Final census finished |
| ---: | --- | ---: | ---: | ---: | ---: | --- |
| 36,864 | installed | 1005.5 | 586.5 | 206.7 | 420.7 | True |
| 36,864 | aborted | 474.5 | 272.7 | 188.1 | — | True |
| 44,900 | installed | 1065.3 | 453.7 | 260.7 | 537.5 | True |
| 44,900 | aborted | 723.7 | 464.6 | 241.0 | — | True |

Milliseconds in generated local Chromium profiles. Each row comes from a separate run. The aborted arm submits a real edit during the replacement census. The installed arm submits it after the last cancellation check. The hold begins before the page journal drain and includes Window release; key wait is dispatch deadline through accepted writing. [Raw traces](runs.json.gz).

The reservation transaction now incorporates the full preflight. A stale live plan yields before marking the first durable write. The independent replacement comparison still sees every physical key, ciphertext and metadata field, including the reserved-counter overlay. The equality differential compared 5,625 pairs against the former key-set algorithm. After the complete enumeration and journal check, the final activity check runs immediately before the first replacement write. Strict commit, physical readback, authenticated reload, replay and journal rebind still precede admitting a new-era key. A reservation is burned even when the subsequent swap aborts.

All seven [removal controls](final-controls.json) failed their intended assertions in an isolated source copy. The focused owner, in-queue input, storage and equality files passed 60 tests. The initial repair still waited for outstanding reads before noticing a reported key. The next patch addresses that reversible wait.
