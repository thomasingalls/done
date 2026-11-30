# Phase 635 — Fenced fold readback

The phase 633 correction changed the state-row injection fixture. The suffix reader was unchanged between the first sweep and the corrected sweep. Its probes used the same reader source and options. Separately hashed historical bundles are unavailable. Moving the reader from the test plugin to production changed its call boundary, so adoption also used a new run on the final reader.

| Final-code check | Result |
| --- | --- |
| 200 seeded histories, two installs each | Both readers accepted all 400. No fallbacks or disagreements. |
| Seven faults applied between commit and readback, each run on both readers | All 14 injections confirmed. Neither reader published. All seven suffix attempts invoked the full reader. |
| Forced suffix refusal on a valid physical install | Full readback accepted, installed once, reopened with the concurrent edit. |
| Remove each of 17 eligibility and extension checks | Each removal failed its named test. |
| Two focused Vitest files | 19 passed. Application TypeScript check passed. |

Both paths physically read the database in the held storage task. Suffix reuse requires the authenticated owner and a byte-identical sealed prefix. A declined extension takes full verification. Any thrown suffix refusal triggers a fresh full physical load under that same fence. Publication follows the successful readback. The existing phase 633 timing pairs remain the measured comparison at depth. This run measured correctness on generated data.

The machine-readable results are in this directory. The initial native test build matched a preflight instrumentation marker twice and failed before reaching either reader. The narrowed marker selects the intended branch. The complete 14-arm sweep above then ran on one revision of the reader.
