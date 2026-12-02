# Phase 744 · Three consecutive automatic prune turns

On signed release `3983e9baf`, two of 17 sequential requests exceeded the client's 10-second wait. The initial cold latest read took 15.3013 seconds and the first prune took 15.3158 seconds. The next two prunes took 3.1904 and 3.0798 seconds. Every read after the first completed within 49 milliseconds in this run.

| Owner command | Requests in dispatch order, milliseconds | Signed remaining |
| --- | --- | ---: |
| Initial inspection | latest 15,301.3 · pending 29.1 | |
| Slice 1 | latest 21.2 · pending 24.7 · latest 29.3 · previous 25.0 · prune-step 15,315.8 | 32,951 |
| Slice 2 | latest 48.8 · pending 27.5 · latest 22.7 · previous 41.1 · prune-step 3,190.4 | 30,903 |
| Slice 3 | latest 46.1 · pending 27.1 · latest 22.7 · previous 27.0 · prune-step 3,079.8 | 28,855 |

The owner sequence took 39.410 seconds including the two one-second inter-slice waits. It verified all three signed progress replies for the same snapshot pair. An independent SQLite read after the process exited confirmed 6,144 retired rows, all within the first 6,144 positions, among the original 35,000 rows. The cold service process reached 865,288 KiB (845.0 MiB) peak RSS under the 1 GiB limit and exited normally. Peak RSS is Linux's process high-water mark. [Measurements in request order](measurements.json)

The phase 736 fixture generated the account, all signed positions and two admitted checkpoints. The phase 743 Linux/arm64 image ran one service process using a fresh SQLite copy, one authority owner and one AccountCore for every request. No product modules were mounted. The driver invoked the release client's actual `runHistoryMaintenance` once for inspection and three times for automatic prune, with retained signed admission, in-memory client progress, and no competing hints or uploads. The owner generated and signed every request and verified the replies. Direct calls allowed a request to finish past 10 seconds. The per-request time spans service dispatch to returned reply. It excludes transport, signing and client reply verification. This measures service cost in client order. A device using the real HTTP timeout can lose a reply or retry before seeing this sequence complete. The initial setup attempt found Docker stopped and issued zero requests. The measurement used a freshly generated account after the release digest was verified.

To reproduce from the dependency-equipped signed source plus this evidence directory, run `python3 prepare.py` here. From the repository root run `gtimeout --kill-after=5s 12m node <printed-path> 35000 sha256:33ff9242359c7718770924aaf314cdf9e59b52684de7e52b899aa388581008a2` with that local image available in Docker Desktop. The adapter sends only generated state through private process pipes and emits aggregate timings. The optional memory-limit comparison and card differential were outside this run.
