# Phase 749. Capacity without raising either limit

The released install row keeps the signed ciphertext as hexadecimal. The baseline then saves that entire row as hex. The focused test tries canonical padded base64 for just the ciphertext in a private local row. It restores the original v2 row byte for byte, runs its real admission, decryption and coverage verifier, and checks rejection after a ciphertext change. The released reader rejects the new tag. The application cannot write or open this experimental representation.

For each phase 708 result below the input is its recorded ciphertext length N. The difference in installation bytes is exactly 2N − 4 ceil(N/3). The v3 test tag has the same width, and all other fields are identical. In the baseline's hex-encoded history field the saving doubles. These are projections holding every other field fixed, including local writing. They are not measurements of a complete replacement with a new writer.

| Generated cards | Released install B | Projected install B | Released baseline B | Projected baseline B |
| ---: | ---: | ---: | ---: | ---: |
| 110 | 4,108,957 | 3,196,405 | 8,347,482 | 6,522,378 |
| 112 | 4,183,180 | 3,254,134 | 8,421,620 | 6,563,528 |
| 120 | 4,480,057 | 3,485,041 | 9,089,684 | 7,099,652 |

One format-free change is ready separately from any writer decision. After parsing the whole checkpoint, the shared estimator sizes a JSON skeleton and adds the length of the validated ASCII ciphertext. It no longer allocates a second multi-megabyte JSON payload just to count it. It keeps parser, size, admission and service policy checks. Existing boundary tests compare the estimate to actual encoded rows for both supported tags.

Run `node_modules/.bin/vitest run test/historyInstallBound.test.ts`. All four cases passed on the first run (9.19 s overall). Only the focused test implements the alternative layout. The 112-card arithmetic closes the observed gap; larger documents can still exceed either bound. The decision is whether to take this intermediate representation or proceed to chunked storage. Before enabling a writer, test signed creation, peer admission, installation and fold over a local suffix, offline reopen and rollback on two packages; a reader-first image must be available as the rollback. Extending the service's threshold also requires accounting for the least capable supported installer. No service admission or rollback policy changed here.

On 2026-12-03 the operator chose “Keep both as investigations for now”. Neither a compact-row writer nor a chunked install is enabled.
