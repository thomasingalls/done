# Phase 743 · Signed automatic History candidate with bounded service verification sharing

Signed patches 0139–0144 end at `3983e9baf92295bc794ba3d46a98991a8bec34cc`, tree `97e5349ed9bc72c2cee390072d41d2621327d4f8`. All six signatures verified and every resulting Git tree matched the corresponding patch. The build used the repository Dockerfile and allowlisted paths streamed from the signed tree. The local Linux/arm64 tag is `done-local:history-3983e9ba`. Its immutable manifest list is `sha256:33ff9242359c7718770924aaf314cdf9e59b52684de7e52b899aa388581008a2` and the platform manifest is `sha256:2dad30bfeef1561529770a4edd8c06b4f106b369238850cbbce59d3401f4fac0`.

Build provenance records `VITE_ACCOUNT_HISTORY_AUTO=1`, incremental Account verification, coordinated-2000 batching, range receive, and automatic and resumable local reduction. The private partial-join flag was omitted. All 38 image-build tests passed. Initial JavaScript was 322.4 kB gzipped against a 350 kB budget. A separate read-only container check compared the complete packaged file lists and contents with Git. All 75 service and 46 protocol files matched. [Build and source check](build.json)

All eight public-runtime checks passed, including service identity and accepted registration state across process death, ownership exclusion, and byte verification of all 73 precache assets. The smoke check cleaned up its disposable volumes. [Public runtime](public-runtime.json)

## Two-device automatic cycle

Two Chromium profiles used the same packaged client and service on loopback. Each run restored fresh copies of the saved near-due fixture. A card reached its peer before maintenance. Ordinary editing drove the scheduler throughout, without a manual History command. The runs used no artificial network latency.

| Run | Cards entered | A published | B admitted | B prune reply | Stored outcome |
| --- | ---: | ---: | ---: | --- | --- |
| First | 157 | 198 s | 265 s | HTTP 200 at 326 s. The browser observer could not read the body. | Checkpoint 2 admitted. A1–80 and B1–9 retired, zero beyond the cuts. |
| Repeat | 101 | 220 s | 286 s | HTTP 200 at 348 s, checkpoint 2, zero remaining. | Same roles, same 89 retirements, zero beyond the cuts. |

The first run failed the final confirmation assertion. Its database establishes the commit, but the observer missed the prune reply body and a later publish reply body. The repeat used the unchanged signed test, the same immutable image, the original timeout and fresh fixture copies. It passed in 353 seconds with all observed reply bodies available. Times include editing and scheduler waits. The missing body in the first run remains unexplained. [First run](first-cycle.json) and [repeat](packaged-cycle.json)

## Updated service at 35,000 positions

Each request order used a fresh cold service process with a 1 GiB memory limit and swap disabled. The fixture generated signed decisions directly. Only the test driver and disposable database were mounted in the container. Both operations used the service code packaged in this image. The driver verified the signed replies and counted the committed retirements independently in SQLite.

| First request | Prune | Latest snapshot read | Positions retired | Remaining | Peak process RSS |
| --- | ---: | ---: | ---: | ---: | ---: |
| Prune | 17.85 s | 14.64 s | 2,048 | 32,951 | 872 MiB |
| Latest snapshot read | 16.66 s | 14.06 s | 2,048 | 32,951 | 883 MiB |

Both processes exited successfully. All four replies fit the 30-second signed lifetime and exceeded the ordinary 10-second client wait. Each observation measures the service directly on Docker Desktop. The browser cycle exercised one slice on its smaller fixture. [Deep service observations](depth-35000.jsonl)

## Reproduction and rollout

Use the phase 717 browser instructions with the manifest list above. For the deep service run, execute phase 740’s `prepare.py` in a disposable copy of the signed sources. Copy the original phase 736 `container-arm.mjs` into the generated lab in place of its adapter, then run `node <lab>/measure.mjs 35000 <image-digest>` from the repository root. This selects the image’s installed service modules in both arms. [Browser instructions](../717-automatic-history-release-image/README.md) and [deep fixture](../740-cold-sharing-runtime/README.md)

Deploy the service supporting committed prune slices before enabling clients. Retain that service through a client rollback so cached new clients can finish pending steps. Older clients can use the existing atomic route. The release keeps the 4 MiB shared-install and 8 MiB reduced-baseline write limits. Verification was local. Publication awaits the operator.
