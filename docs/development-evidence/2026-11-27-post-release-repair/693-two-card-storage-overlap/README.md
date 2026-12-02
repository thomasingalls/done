# Phase 693. Submit a second card during a named Worker job

Fresh copies of the three phase 691–692 stores, one desktop, loopback and no added latency. Using LAB_SECOND_MS=650, submit Enter at replay start, dispatch z after 25 ms, extend it with the second marker from 125 ms and submit again at 650 ms. Dispatch q on its own timer another 25 ms later. The driver never waits for the compose field to empty or unlock before sending the next input. Each of the six arms displayed both cards, retained the trailing q and recorded both trusted Enter events. Times below are dispatch to observed card DOM, in milliseconds.

| Install bytes | First card idle / Create | Second card idle / Create | Active owner at second dispatch during Create | Time left in that job |
|---:|---:|---:|---|---:|
| 26,711 | 11.8 / 9.5 | 7.0 / 7.5 | deliveryStatus | 666 ms |
| 4,108,972 | 29.9 / 24.4 | 25.4 / 26.5 | deliveryStatus | 1,137 ms |
| 4,480,072 | 34.8 / 30.8 | 22.2 / 22.3 | deliveryStatus | 1,166 ms |

This exercises an actual overlap. Each second card was displayed while the captured storage operation was still running. In the largest fixture the whole job took 1.46 s. Its duration alone cannot explain an input hold. The small active arm observed the existing pending-input warning for 2.8 ms around 8.40 s after the first dispatch, long after both cards were displayed; no key was scheduled there. The larger arms observed no warning. The six cases do not reproduce the prior 18-second wait, test every instant of replay, include an active sending peer, or measure a many-thousand-card document. These are individual timings. No change to production behavior.

[Both cards, compose predicates, stage offsets, journal acceptance and queue evidence](observations.json). Repeat the phase 692 instructions with LAB_SECOND_MS=650 for each fixture, including the original small phase 686 fixture.
