# Phase 765. Compare an exact prefix without an async call per row

The same four cards on the same saved history took **560 ms locally before and 497 ms after**, averaging the two sends on each build. Both orders improved. The unchanged and prefix comparisons together fell from 105 to 48 ms per send. The number of storage reads and the amount of copied data stayed the same.

## What changed

The owner already held private inputs on the serialized queue. In the cooperative path, a prefix used to compare each pair of rows as two one-element arrays, await the result and begin again. An exact unchanged comparison also consulted the CPU budget twice per small copied row. Each poll checks the live task and reads the clock.

The two comparisons now use one routine that returns the number of initial exact rows. An unchanged view still requires equal total lengths and a complete match. Reuse on an append ends at the first differing kind, generation, sequence, byte length or byte. The routine compares up to 64 rows or 64 KiB before consulting the existing 8 ms CPU budget. A row over 32 KiB is handled separately, with the original 64 KiB chunk checks and final poll. The unbudgeted path stays synchronous. No evidence is carried between scans.

* The owner still checks validity and revision after asynchronous work and before extending or publishing. Cancellation can be noticed one bounded group of comparisons later. The code makes no storage or authority decision in that group.
* The caller still owns the input. Only equal internal predecessor rows can be shared. New bytes are copied, read results remain detached, and failures and stale completions cannot publish the new view.
* There is no change to physical store checks, authority, independent publication checks, precommit verification, witness checks, rolling audits, reply handling or readback. The comparison remains linear in retained history.

## Fixed send

[Measurements in execution order](scan-fixed.json) from [the phase 764 fixture](README.md). Local time is sendStep minus sendNetwork. Values in milliseconds, rounded to one decimal place. Timers overlap. Transport includes cold service work even on loopback.

| Run | Send | Transport | Local | In loads | Unchanged | Prefix | Physical shape | Proposal |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | 1,302.5 | 717.5 | 585.0 | 340.5 | 65.2 | 41.7 | 60.3 | 94.4 |
| Candidate 1 | 1,370.9 | 872.5 | 498.4 | 269.7 | 31.4 | 16.5 | 57.9 | 81.6 |
| Candidate 2 | 1,112.4 | 617.6 | 494.8 | 263.6 | 30.1 | 17.4 | 57.0 | 81.9 |
| Control 2 | 1,128.7 | 594.3 | 534.4 | 320.2 | 62.1 | 40.1 | 55.9 | 83.8 |

The first candidate's whole send took longer because its transport wait grew by 155 ms. The second candidate's whole send was 16 ms shorter. These four isolated sends establish a local saving on this fixture. They cannot establish an end-to-end improvement with another writer.

All four reached the same authenticated position 1,003 with the same four source references in order. All had the same operation and selection sequence, 17 warm loads (15 selected), 272 audited rows, 11 authority checks, 11 unchanged checks, six prefix checks and 8,820,824 copied record bytes.

## Controls

With 129 three-byte rows the previous routine made 258 budget calls. The new regression test expected three and failed on the previous code. It covers both an unchanged view and an appended prefix, and checks a byte-limited group as well as a row-limited group. Further controls change metadata, length and the final byte around group boundaries with an unchanged token, and invalidate the view during a prefix pause before extension. Separate controls revoke the owner at the last budget pause in an unchanged comparison and an append, without clearing the revision. Both must fail before returning success or attempting extension. Existing tests exercise large rows, unaligned buffers, detachment, invalidation and ownership.
