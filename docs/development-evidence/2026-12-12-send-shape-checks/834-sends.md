# Phase 834 · Where the ten checks go

**One pair is a good candidate for a single verified selection.** Source selection and the initial publication decision can use the same fresh view after the current authority check. The other apparently unchanged pair spans two queue turns. An actual intervening edit changed what signing needed to read.

[Plan](832-plan.md) · [Worker method and controls](833-method.md) · [Two fixed sends](shape-fixed-aa.json) · [Intervening edit](shape-gap.json) · [Simultaneous writing](shape120.json) · [Host](shape120-host.json) · [Summary checker](check-sends.mjs)

## Fixed observations

Both restored sends selected the identical ordered four sources at position 1,003. At entry the three stores contained 1,109 content, 3,108 heads and 3,008 outbound rows. Each send used 17 warm loads in all, 11 authority checks and 272 rolling row checks. All 17 shape transactions together took 56.2 ms in both trials. The ten preparation transactions accounted for 32.1 and 33.2 ms inside 113.1 and 117.2 ms of preparation loads. The other seven loads include status, sending and recording the reply. No injected network latency here.

## Two writers

Both generated profiles entered 300 cards, all visible locally and at the peer after drain. A prepared 160 positions and B prepared 178. The numbers of shape groups, completed envelopes, completed submissions and accepted positions match on each device. There were 3,380 shape checks in these groups. Both independent semantic checks completed, 3,459 and 2,864 ms after typing stopped.

Mean elapsed ms per fresh upload. Load includes its shape check. A new counter alone denotes a reservation with the same retained view. New rows count the difference since the preceding observation.

| # | Operation | Observed transition | Shape A | Shape B | Load A | Load B |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| 1 | Source view | First | 3.99 | 2.50 | 26.33 | 17.24 |
| 2 | May publish | Same counter and view | 4.15 | 2.56 | 9.18 | 7.32 |
| 3 | Before allocation commit | New counter alone | 3.89 | 2.42 | 8.87 | 6.94 |
| 4 | Allocation readback | +1 heads | 3.82 | 2.44 | 23.64 | 13.75 |
| 5 | Before grant commit | New counter alone | 4.06 | 2.36 | 9.00 | 6.86 |
| 6 | Before envelope commit | +1 heads and the next reservation | 3.92 | 2.42 | 20.64 | 12.80 |
| 7 | Envelope readback | +1 outbound | 3.90 | 2.35 | 24.03 | 13.77 |
| 8 | Signing selection | Same counter and view in this run | 4.56 | 2.65 | 10.00 | 7.25 |
| 9 | Verify proposed submission | New counter alone | 3.91 | 2.31 | 8.89 | 6.75 |
| 10 | Submission readback | +1 outbound | 3.87 | 2.32 | 20.73 | 12.83 |
| | **Total, before rounding** | | **40.05** | **24.35** | **161.30** | **105.51** |

The ten shape transactions together took 48.0 / 31.3 ms at p95. Intervals up to count callbacks accounted for 30.05 / 15.26 ms on average, including dispatch and waits. The old nested shape timers independently reported 40.03 / 24.35 ms. The total envelope and submission operations averaged 254.07 / 175.46 ms. Shape was 15.8% / 13.9% of those operations. The cost was broadly spread across the ten calls.

Host busy time was 61.19%, higher than the 38.50% in phase 831. Arrival p95 was 1,821 / 1,920 ms, with 40 ms simulated in each direction. This run measures attribution. There is no paired speed claim. See `node check-sends.mjs` for arithmetic and consistency checks.

## Which results could be shared?

- **1 and 2.** On all 338 normal uploads these read the same view in one task. The first selects source metadata. The second follows a fresh authority check and refuses an inbound fork or a halted delivery. Keep that authority check, take both projections from one subsequent synchronous selection, and detach the selected answer before returning it. Never just skip the second check. [Phase 804](../2026-12-12-send-loads/804-opening.md) already tried this. The measured second load of 9.18 / 7.32 ms is a scale estimate only. A combined load still has to do the useful work of both. It would also advance one fewer rolling slice per upload. The candidate remains separate.
- **3, 5 and 9.** These observe a durable reservation. The [carrier](../../../src/crdt/contentStore.ts) updates its in-memory counter only on the exact owned predecessor. That proves no old row was changed by the reservation itself. It cannot certify the rows still on disk. A successful counter comparison and unchanged end keys both survived an interior deletion in the generated store. Keep the fresh checks. The independent [signed proposal proof](../../../src/crdt/accountDelivery.ts) concerns bytes that did not even exist at check 8.
- **4, 6, 7 and 10.** Each is the first verified selection in this sequence to see a new committed row. The [envelope code](../../../src/crdt/accountEnvelopePreparation.ts) consumes the allocation and attempt state, then returns persisted wire. Signing likewise returns the saved submission. A warm readback authenticates the counter, checks the stores, advances the rolling check and verifies the owned continuation. It does not necessarily fetch the latest row's ciphertext again. No earlier view has that continuation.
- **7 to 8.** The [driver](../../../src/crdt/accountSyncDriver.ts) returns to its gate and releases the first task. On 333 of 338 steps no intervening storage grant was observed. On five steps one intervened, with the retained token and counter still matching. In the separate controlled run a real editor save completed there. Check 8 saw two additional content rows and one additional outbound row, and a different view. The original source order and position still passed. Do not retain a lease or presume the second task can trust the preceding answer. A fused operation would have to address the pause gate, signing eligibility, fresh authority, and allowing foreground work its turn. The injected gap is evidence of possibility only.
