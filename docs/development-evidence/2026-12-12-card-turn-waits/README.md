# Phase 842 · Card delivery while both devices write

**Once eligible, sending and receiving together waited an average of 352.5 ms per card, about 30% of the 1,159 ms from Enter to peer display.** Receiving waited longer in all four observations. Under 1 ms per card on average was a gap with no active turn. On these desktop runs the main scheduling cost was waiting for the device's other sync operation.

[Plan](840-plan.md) · [Definitions and reproduction](841-method.md) · [Arithmetic and completeness checks](check-scheduling.mjs)

## Workload and outcomes

Same runtime as signed 0240, with lab observations enabled. Each run used a fresh copy of the generated near-due pair, with A holding the deeper own stream. Each device submitted a card every 400 ms for two minutes in desktop Chromium. Simulated propagation was 40 ms **each way**, with automatic history on. No CPU slowdown. Keep the two runs separate when comparing directions. Each row names the writer first. For B → A, the receiving device doing its own send is A.

| Run | Host busy | Cards | Uploads with cards / all | Arrival p50 | Arrival p95 | Replay equality after writing stopped |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [1 A → B](first.json) | [71.01%](first-host.json) | 300 | 154 / 157 | 1,117 | 1,944 | 4,495 |
| 1 B → A | 71.01% | 300 | 170 / 173 | 1,135 | 2,031 | 3,972 |
| [2 A → B](repeat.json) | [63.87%](repeat-host.json) | 300 | 159 / 163 | 1,094 | 1,972 | 3,319 |
| 2 B → A | 63.87% | 300 | 181 / 185 | 1,031 | 1,689 | 2,643 |

All 1,200 cards arrived. Fourteen other accepted positions contained no tracked card. Each of the 678 accepted uploads matched a productive send. Preparation retained seven envelope loads and three submission loads, with four and three authority checks respectively. All four devices completed independent replay with equal results and no unfinished attempts at observation. The harness observed a further 45 seconds after drain. The separate 150-card pilot is excluded.

## Where the time went

Milliseconds. Each cell through Total is a mean over the same 300 cards. Wake is Enter to the local Worker notification. Before is time until the grant that actually carried this card, including previous turns. Send ends at submission. Service runs from submission to acceptance, including outbound propagation. Read ends at page return. Save ends at the durable peer receipt and Display at first observation in the peer DOM.

| Run | Wake | Before send | Send | Service | Before read | Read | Save | Display | Total |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 A → B | 21.8 | 329.8 | 296.0 | 51.9 | 252.6 | 119.2 | 43.6 | 60.7 | 1,175.4 |
| 1 B → A | 20.9 | 300.6 | 214.2 | 51.1 | 338.0 | 148.3 | 45.8 | 77.0 | 1,195.9 |
| 2 A → B | 22.6 | 368.9 | 277.4 | 50.5 | 264.5 | 115.5 | 40.9 | 58.8 | 1,199.1 |
| 2 B → A | 20.6 | 280.9 | 198.3 | 48.8 | 258.3 | 144.7 | 44.8 | 68.3 | 1,064.6 |

The first card in each of 664 marked uploads averaged 400–511 ms before its send. The 536 followers averaged 100–208 ms. In 158 cases the carrying send was already in progress at the local wake, including 101 past its allocation gate. A peer read was already in progress and returned the card in 204 cases. Each of these intervals is clipped at the relevant card boundary.

### Eligibility and wait for a turn

Breakdown of the two Before columns, in mean ms. Earlier covers another operation of that same lane. Batch is only the extension past the raw deadline. Timer is other time before the effective deadline. Time without a scheduled attempt was at most 0.01 ms on average per lane. Ready wait is cumulative time due but without a turn. The p95 is computed per card.

| Run | Lane | Earlier | Batch | Timer | Ready wait | Ready p95 | Of ready, no active turn |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 A → B | Send A | 102.6 | 46.4 | 30.6 | 150.2 | 363.5 | 0.53 |
| 1 A → B | Receive B | 63.2 | 0 | 4.5 | 184.9 | 585.7 | 0.22 |
| 1 B → A | Send B | 68.5 | 83.9 | 24.1 | 124.2 | 313.3 | 0.20 |
| 1 B → A | Receive A | 46.6 | 0 | 0.3 | 291.1 | 804.2 | 0.35 |
| 2 A → B | Send A | 122.1 | 73.9 | 33.9 | 139.0 | 341.3 | 0.27 |
| 2 A → B | Receive B | 71.9 | 0 | 2.4 | 190.2 | 578.0 | 0.22 |
| 2 B → A | Send B | 64.2 | 82.7 | 24.4 | 109.5 | 258.3 | 0.16 |
| 2 B → A | Receive A | 37.4 | 0 | 0.0 | 220.9 | 610.5 | 0.19 |

No card encountered an earlier send returning a batch deferral. No eligible send accumulated time behind a receive selected when both were due. Sends waited because the receive had started earlier or sending became due during it. A deadline can move and a turn can miss this card. The [checker](check-scheduling.mjs) also prints the final continuous wait for each lane.

### Which choices could change?

Mean ms per card of eligible receive waiting behind the device's own send. In flight means granted before service acceptance. Later tie means granted after acceptance with both due. Later solo means only the send was due at that later grant. Together with the no-active-turn column above, they account for the receive wait. The last two columns describe a subset of later ties in which a workspace content signal had already arrived after acceptance and before that grant.

| Run | In flight | Later tie | Later solo | Cards with tie after signal | Mean after-signal tie wait over all cards |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 A → B | 71.7 | 100.7 | 12.3 | 69 | 87.4 |
| 1 B → A | 153.7 | 134.6 | 2.4 | 64 | 115.6 |
| 2 A → B | 82.7 | 101.4 | 5.9 | 72 | 82.3 |
| 2 B → A | 130.0 | 90.7 | 0.0 | 54 | 81.5 |

Across these runs, 259 cards waited behind a later send chosen with both due after a signal. Multiple cards can share the same wait. The signal names no position. The scheduler cannot tell whether an earlier read would have found the card. Across all opposite sends, eligible receives spent 74–128 ms per card in envelope and submission preparation, 56–79 ms in transport, 31–51 ms in recording the reply and 20–32 ms in other work. These are elapsed intervals inside the waits above.

### Slowest arrivals

Each row selects the 15 slowest cards by **end-to-end arrival** in that direction. Combined p95 uses the per-card sum for all 300. The other slow columns are means for the selected 15, with the after-signal tie column a subset of receive wait.

| Run | Combined ready mean, all | Combined ready p95, all | Slow send ready | Slow receive ready | Slow combined | Slow after-signal tie | Slow arrival |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 A → B | 335 | 834 | 346 | 580 | 926 | 313 | 2,337 |
| 1 B → A | 415 | 955 | 258 | 769 | 1,027 | 570 | 2,342 |
| 2 A → B | 329 | 748 | 267 | 512 | 779 | 307 | 2,895 |
| 2 B → A | 330 | 817 | 269 | 638 | 906 | 419 | 1,990 |

The second A → B tail also contained substantial **pre-eligibility** delay. Its 1,668 ms before send included 721 ms in earlier sends, 558 ms of batch extension and 123 ms of other deadline time. The same group in the first run took 790 ms before send. A tie-break change could not by itself address that variation.

## Next comparison

Try a bounded change to one choice in the lab. When a send and receive are both due and a new content signal is pending, compare the ordinary alternation with granting one read first. Preserve the deferred sender's next eligible turn, even under a stream of hints. Exclude an already owed send, retry waits, holds and any receive sweep that explicitly yielded for sending. Keep one active operation, all authority and receipt checks, the publication deadline and normal reconciliation. Count affected choices, useful reads, time shifted onto local uploads and both directions' arrival tails. A read that cannot make progress can make both devices slower.

This is a measurement on two generated desktop runs. It cannot establish phone latency, isolated typing latency or a causal gain from a different scheduling choice. Production scheduling is unchanged. The earlier [overlap experiment](../2026-12-12-send-overlap/README.md) explains the separate cost of interrupting an already selected send.

Run `node check-scheduling.mjs` from this folder to verify the retained results.
