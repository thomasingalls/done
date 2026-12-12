# Phase 758. Do timed-out clients pay for another ledger verification?

On two fresh 1 GiB copies of the same 35,000-position signed ledger, both immediate and delayed retry authenticated exactly 35,000 historical rows across all requests. Each first client hit its ten-second deadline. Delaying the retry shortened that request to 70 ms, while increasing total time to the verified snapshot from 13.29 s to 25.08 s. The next service target is the first complete verification. The evidence does not justify extending a client's backoff to avoid repeated verification.

| Rows | Wait after timeout | Client requests (ms) | Time including any wait | Server operations (ms) | Historical rows authenticated in total | Peak RSS (KiB) |
| ---: | ---: | --- | ---: | --- | ---: | ---: |
| 48 | 0 s | 125 success, 17 success | 142 ms | 87, 13 | 48 | 137,660 |
| 48 | 15 s if needed | 84 success, 21 success | 105 ms | 63, 18 | 48 | 149,336 |
| 35,000 | 0 s | 10,004 timeout, 3,281 success | 13,285 ms | 13,223, 3,272 | 35,000 | 783,424 |
| 35,000 | 15 s | 10,001 timeout, 70 success | 25,078 ms | 12,516, 39 | 35,000 | 795,344 |

The [uncounted release run](754-cold-read.md) took two timeouts and a third attempt on a separate ledger. These controls demonstrate one complete historical authentication per counted cold owner and variability in elapsed time. They do not measure the effect of the counter itself. The 48-row controls received a warm reply on their second request and never waited 15 seconds.

The optional test loader checks the release module's SHA-256 and exact insertion point before adding one counter at phase 745's historical-row authenticator. No signing, comparison, request authorization, witness, timeout or commit logic changes. No row contents, identities or per-request production logs are recorded. Each counted arm gets fresh byte-for-byte copies of the same database pair, a new process and real scopes. The independent client signs each request and verifies the returned snapshot hash and sequence. Its immediate retry is a transport probe. A device's actual automatic scheduler can schedule later. Runs above used Docker Desktop, Node 24.22.1 Linux/arm64, with no added latency. See phase 754 for the release digest and reproduction. Add `COLD_READ_COMPARE=1` to select this pair.
