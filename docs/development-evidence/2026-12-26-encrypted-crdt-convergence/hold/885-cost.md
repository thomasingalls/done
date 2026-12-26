# Phase 885 · What each alternative costs

**Reading order is affordable for a device that is up to date, so cost does not settle the format decision.** One batched read, asked in the right order, needs no extra request. The price is paid after an absence: nothing can be shown until everything missed has been read.

26 December 2026 · patch 0286 · measurement only · [requests](request-cost.mjs) · [output](request-cost.txt) · [reference size](reference-size.mjs) · [output](reference-size.txt) · [comparison](replay-cost.mjs) · [output](replay-cost.txt).

## Per delivery, device up to date

Three devices, the real service in process on one Mac, network time excluded. Each measurement follows a new upload.

| | Requests | Service time at 512 uploads | At 8,192 | Received |
| --- | ---: | ---: | ---: | ---: |
| Today: read the stream that changed | 1 | 5.0 ms | 5.3 ms | 1.6 KiB |
| **A.** Also ask for one signed reply | 2 | +12.8 ms | +13.7 ms | +1.5 KiB |
| **B.** One batch, changed stream first, then the others | **1** | 12.2 ms | 12.5 ms | 2.1 KiB |

- **None of them grows with the history.** The service keeps verified ends of each ledger.
- **B was not on the reviewer's list.** The service [answers a batch strictly in order](../../../../account-service/inboundBatch.ts). So every other stream is read after the changed one, which is what the [proof](Cut.lean) asks for. Each signed page also names its stream's accepted position. A batch holds four reads, so more than four devices need a second one.
- B does not list snapshots or handoffs. The signed reply is still needed when a page has been pruned or the set of devices changes. Today it is read at most every five seconds anyway.
- Neither adds a round trip. The announcement follows the upload, so both requests can leave together.
- Checking the signed reply takes the device 0.5 ms. Comparing an upload takes well under 0.1 ms ([884](884-snapshot-check.md)).

## After an absence

| 1,024 uploads missed | |
| --- | --- |
| Requests | 32 |
| Service time | 1.3 s |
| First writing can be shown today | After the first request |
| Under either reading order | **After the last** |

At 50 ms a round trip that is about 3 s before anything appears, and at 300 ms about 11 s, before the device's own work. A device that installs a snapshot only has to read what came after it. The rule has to compare everything before admitting any of it, because an early upload can depend on a claim that has not been read yet.

## After the service restarts

The first request verifies whole ledgers again: 1.4 s for the signed reply and 3.9 s for the changed stream at 8,192 uploads. This happens today. The batch stops after 250 ms of work and answers only its first read, so under B the device has to ask again for the rest before admitting anything.

## An explicit reference

The upload would say what its author had read. Two forms, for generated typing by three devices.

| Added to each upload | Average | Most |
| --- | ---: | ---: |
| How far the author had read each other stream | 3.5 bytes | 7 bytes |
| Each upload the edit refers to | 3.6 to 4.3 bytes | 13 bytes |

An upload takes about 1.4 KiB on the wire, so either form adds less than 1%. A 32-byte digest to tie the statement to exact contents would add about 5%.

The first form looks sufficient, by reasoning only. If an honest author says it had read one stream to position 5 and another to position 2, an identifier can mean only a creation inside those bounds. That would separate two identical creations, and an edit made before a snapshot from one made after. It would also let a returning device show writing as it arrives, since each upload says what it needs. **None of that was built or proved.**

## What the numbers say

| | Reading order | Explicit reference |
| --- | --- | --- |
| Extra bytes | About 0.5 KiB per delivery | A few bytes per upload |
| Up to date | No extra request with B | None |
| After an absence | Waits for everything | Could show writing as it arrives |
| [Limits listed in the summary](README.md) | Remain | The first two could go |
| Stored format and older versions | Unchanged | Have to change |

The decision stays open. Cost removes no option. What an explicit reference buys is resolving the two cases reading order cannot, and not having to wait.

## Limits

One Mac, small uploads, one account and no competing work. No real network, phone or packaged app. The present app already adds some reads of other streams to its batches, which would make B cheaper still. That was read in the code and not measured. Reference sizes come from generated typing and exclude any signature or encoding overhead.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
node --test "$p/request-cost.mjs"      # about a minute
node "$p/reference-size.mjs"
```
