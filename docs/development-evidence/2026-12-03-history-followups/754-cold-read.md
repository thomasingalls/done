# Phase 754. A cold History read through the ten-second client deadline

On the deployed Linux/arm64 image, the first client could not read the latest snapshot inside its deadline at 35,000 positions. Two consecutive attempts timed out. The third verified exactly the expected sequence 2 and signed checkpoint hash. All three service operations completed successfully. The time from dispatching the first read to receiving a verified reply was about 23.9 seconds with immediate, freshly signed retries. At 48 positions the first read took 96 ms.

| Service, positions | Client observations in dispatch order | Service work for each read | Peak service RSS |
| --- | --- | --- | ---: |
| macOS Node 26.14, 48 | 58 ms verified, 19 ms verified | 30, 15 ms | unmeasured |
| macOS Node 26.14, 35,000 | 6,159 ms verified, 18 ms verified | 6,137, 16 ms | unmeasured |
| Released image, 1 GiB, 48 | 96 ms verified, 26 ms verified | 61, 19 ms | 133,176 KiB |
| Released image, 1 GiB, 35,000 | 10,009 ms timeout, 10,004 ms timeout, 3,867 ms verified | 23,737, 13,801, 3,831 ms | 786,532 KiB |

Each cell is one generated SQLite account with genuine signed uploads and two admitted snapshots. The large stores had 35,607,788 bytes of ledger blobs. Start a fresh service owner and a real remembered session, make a grant and call the application's scoped History transport. Check each successful page with the production verifier. An HTTP timeout leaves the server working. The three overlapping durations above must not be added. A successful response ends retries. A successful first read gets one immediate warm control. No reads were served from an earlier process. No production service request logging was added.

The container runs the released handlers on Node 24.22.1, with 1 GiB memory and 1 GiB memory-plus-swap. The immutable deployed digest is `sha256:e08b839fa9dfcba69d6ff98f48a15c0d359c42b346e52c0b4799cd44ccf645ec`. The client, including its ten-second timer, runs outside Docker. Only a loopback host port is published. Both SQLite files and the wrapping key belong to this generated fixture. The Mac control runs both ends on one event loop and has no enforced memory limit. Neither environment adds network latency. These runs exercise the scoped transport and immediate retry; they do not measure the automatic scheduler's own retry intervals or establish the production distribution.

The [previous direct read](../2026-11-27-post-release-repair/746-serial-ledger-proof-handoff/README.md) measured 13.38 s inside the owner without cutting off the client. The transport result shows the cost visible to the caller, including a second timeout. The next comparison should isolate one cold read with a deferred retry and count historical row authentications across concurrent latest reads. The timings alone cannot distinguish duplicate authentication from a shared cold census and repeated per-request materialization. Keep the 30-second signed lifetime, full first-use verification, changed-row, witness and authority controls.

From the repository root, run `python3 docs/development-evidence/2026-12-03-history-followups/cold-read/run.py 48` or substitute 35000. To select the production service, set `COLD_READ_IMAGE=ghcr.io/thomasingalls/done@sha256:e08b839fa9dfcba69d6ff98f48a15c0d359c42b346e52c0b4799cd44ccf645ec` with that digest already present in Docker. The test removes its own container and disposable databases on normal completion.
