# Phase 784 — Use the verified predecessor for the first ordinary reply

[Phase 783](README.md) isolated the cost of detached reads. This second change shortens the chain walk. The same full reply reader is available for unsupported cases.

## What justifies reusing the prefix

The full ledger index computes each expected acceptance link from the authenticated spool. The incremental ledger extends the same map and drops its affected suffix on retry. Separately, advanceSelfReceive derives the local cursor from verified signed decisions and checks received and checkpoint evidence. The response selection requires an exact match between that cursor and the indexed predecessor at acceptedThrough, with zero at genesis. A missing or mispositioned predecessor, a cursor ahead or behind, or unequal links declines the projection. A witness mismatch still fails. This is a per-lease decision. No cache crosses the transport boundary.

The one-position input is freshly detached. The normal expectedPosition decodes the target envelope and constructs the subject from its own bytes. It never uses the target's cached expected subject. A target with a parent refusal still uses the full walk. Checking the actual signed response, independently verifying the proposed durable row under fresh authority and rechecking the witness before storage are unchanged. No stream cursor is advanced by a projection.

At positions 1, 8 and 35 the one-position chain produces exactly the full subject. The tests also damage the predecessor position and link, omit the predecessor, move the cursor, change its link and supply a false cached subject at the active position. The signed-reply and fallback cases from 783 pass unchanged.

## Measurements

Same [procedure](README.md) and restored input in two more four-send comparisons. First compare [0184 with 0185](784-predecessor.json), then [0183 with 0185](784-combined.json). The order below is the run order. All times are milliseconds, measured at the same boundaries as 783.

| Comparison | Patch | Step | Network | Local | Selection | Expected subject | Precommit | Prefix links |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Predecessor | 0184 | 862.7 | 512.0 | 350.7 | 10.6 | 20.6 | 16.8 | 1,005 |
| Predecessor | 0185 | 825.8 | 510.5 | 315.3 | 9.3 | 0.1 | 16.2 | 3 |
| Predecessor | 0185 | 828.6 | 516.2 | 312.4 | 8.9 | 0.0 | 16.4 | 3 |
| Predecessor | 0184 | 865.7 | 515.2 | 350.5 | 10.4 | 19.4 | 16.7 | 1,005 |
| Combined | 0183 | 903.0 | 525.6 | 377.4 | 36.3 | 20.2 | 17.3 | 1,005 |
| Combined | 0185 | 841.1 | 518.4 | 322.7 | 8.9 | 0.1 | 17.0 | 3 |
| Combined | 0185 | 837.8 | 518.2 | 319.6 | 9.1 | 0.0 | 17.0 | 3 |
| Combined | 0183 | 898.8 | 528.3 | 370.5 | 35.2 | 20.2 | 17.2 | 1,005 |

All eight sends used 17 warm loads, 11 authority checks and 272 audited rows. Removing 1,002 link computations is exact for this history. A displayed 0.0 is rounded. Reusing the predecessor saved 35.4 and 38.1 ms locally against 0184, including less copying and clearing. The combined saving against 0183 was 54.7 and 50.9 ms (14.5% and 13.7%). The timings are paired observations. Do not add savings from separate runs or infer the live pickup benefit from this fixture.
