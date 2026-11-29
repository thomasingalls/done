# Phase 577 — The old node failures: four of them run against the release's product code

Records only. No product code and no test changes.

Phase 575's builder ran the 155 node files that reach the modules it changed and found 20 failing cases that fail the same way before that phase. Six are TEST-LIVENESS-ANCHOR and one file is TEST-FROZEN-OVERLAYS, both already known. The other thirteen were on no list, and phase 575's review filed them as TEST-NODE-OLD-FAILURES with one thing not established: whether four of them (three in `test/account-receive/batch-transport.test.mjs`, one in `test/account-decision-composition/native.test.mjs`) fail at the release, since the code they drive has changed on this branch.

**They do.** The coordinating session ran those two files twice on 2026-11-29: on the working tree (phases 575 and 576 applied), and with every product file under `src/`, `account-service/` and `account-protocol/` put back to the release merge `60413e4c8` (21 files; the test files themselves have not changed since before the release). The same four cases fail both times, and the same 22 pass:

- a complete four-page allowance stays coalesced without skipping any receipt
- a short batch advances only its returned prefix and refetches every missing prediction
- batch HTTP preserves original receipts and cold replay without changing the stored format
- shared sync scheduler keeps lane-specific outcomes for a real conflict delivery decision

So this branch did not introduce them. Why they fail is still not looked into.

The product files were swapped for 178.5 s and put back; the script compares `git status` and a hash of every changed file before and after, and the working tree was then checked to be exactly the tree of patch 0002 (`ecb0a10461fd3b099475ff9ef8cc7da1f92feb48`).

**Not run at the release:** the seven `test/account-residue` cases and the one in `test/account-failures/http.test.mjs` (their plugin finds no anchor in `src/crdt/admissionQueue.ts`), and `test/account-receive-editor/prepared.test.mjs` (which asks for a setting the plain run did not give). None of those test files has changed since the release merge, and `admissionQueue.ts` has not changed since 2026-10-29, so the residue eight cannot have been introduced here either.

**Base:** phase 576, tree `ecb0a10461fd3b099475ff9ef8cc7da1f92feb48` (patch 0002; no commit when this was written).

| File | What |
|---|---|
| `run.py.txt` | the script: run at the tip, swap the product files to the release, run, restore, check |
| `results.json` | both results, the window, the 21 files swapped |
| `tip.log.gz`, `release.log.gz` | the two runs' output |
