# Phase 909 · How expensive is the reference representation?

Patch 0310 · G · [timed fixtures](cost.ts). Node 26.15.1, ordinary local run. Generated data, no network. Figures below are from the first focused G run. Use the reproduction commands with `-t "G ·"` for a new run.

**The uncompressed reference representation cannot be the proposed wire format.** Deleting one 8,192-character paste used a seven-byte Yjs update. Repeating one reference for each UTF-16 unit required 751,566 experimental payload bytes, exceeding the existing 512 KiB admission cap. That cap belongs to the first consumer. Neither changing it nor a new format is proposed here.

## One position per character

One stream, one writer, single-letter appends to one ordinary text. All lengths are bytes. Control uses the product envelope with just the generated Yjs update. Trial uses the same codec with the experimental payload. Each includes its own route, authentication and ciphertext. The signed acceptance responses are separate. A self-contained portable receipt would also need its predecessor or equivalent knowledge. No HTTP, serializer overhead outside these values, storage encryption, pending inbox or local undo costs.

| Positions | Total Yjs | Control envelopes | Trial envelopes | Signed replies | Materialized Yjs | One publisher page | Full manifest |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 44 | 912 | 1,890 | 1,340 | 17 | 901 | 1,359 |
| 16 | 164 | 3,643 | 8,081 | 5,367 | 29 | 3,140 | 3,614 |
| 64 | 644 | 14,587 | 32,945 | 21,495 | 77 | 12,116 | 12,654 |
| 128 | 1,284 | 29,208 | 66,208 | 43,028 | 142 | 24,113 | 24,739 |

The page is JSON with hexadecimal labels, intervals and signed-position links. It can sit locally or be supplied later to a device keeping the same state and 32 more raw bytes for its independently checked digest. At 128 positions the labels and links alone account for 8,192 binary bytes before intervals. The minimal active state still needs the actual document, roster, cursors and heads. Fetching the entire page for one answer trades local storage for dependency on availability and linear transfer.

| Positions | Create packets and seal, ms | Receive all in order, ms | Reconstruct the page 100 times, ms |
| ---: | ---: | ---: | ---: |
| 4 | 0.87 | 3.84 | 1.30 |
| 16 | 2.97 | 12.68 | 1.81 |
| 64 | 17.12 | 57.32 | 4.89 |
| 128 | 30.90 | 79.61 | 8.21 |

Medians of three after one warm-up. First column starts with generated structured sources, second with envelopes and receipts. Neither includes issuer time. The receiver verifies, opens, probes and snapshots its final state. The reference builder repeatedly hashes ancestry. The receiver re-checks device signatures on open, scans entries and reconstructs Yjs state. These are engineering baselines only. No sustained throughput or complexity claim.

## Shape matters

On a generated card the control and trial creation envelopes were 536 and 755 bytes. A two-edge insert went from 229 to 513 bytes, a one-edge deletion from 223 to 422. Nested note creation went from 242 to 363. The principal label slightly changes the header sizes.

| Characters removed from one insertion | Control envelope | Trial envelope | Packet and encoding median, ms |
| ---: | ---: | ---: | ---: |
| 16 | 221 | 1,721 | below timer resolution |
| 256 | 222 | 23,157 | 0.04 |
| 1,024 | 222 | 92,325 | 0.12 |
| 4,096 | 222 | 374,949 | 0.78 |
| 8,192 | 222 | refused | 1.47 |

Five samples after one warm-up, excluding capture of the structured original. Next try one grouping control inside the experiment. Require complete reconstruction of every reference and a separate test crossing an actual creation boundary.
