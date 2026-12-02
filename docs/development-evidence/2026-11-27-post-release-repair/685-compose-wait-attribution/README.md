# Phase 685. Attribute the long compose wait from the existing trace

Source: the phase 684 trace, SHA-256 `0fbfea3b09fea06cd0b84150531ca4c3bebf223be1685977bc7a38e50d935773`. No browser was started. Times below are milliseconds from the scheduled turn of card A5453.

| Event | Time |
|---|---:|
| A5452 Enter dispatched / driver acknowledged | −103 / −79 |
| Page first observed “Input is waiting to be saved.” | −39 |
| A5453 scheduled | 0 |
| A5452 first appeared in DOM | 18,079 |
| Warning cleared / A5453 first key dispatched | 18,080 |
| A5453 Enter dispatched / appeared | 18,379 / 19,615 |

The page had a real pending save. The driver spent 18,025 ms waiting for compose to be both writable and empty before sending A5453. It did not record the two predicates separately. The preceding submitted card waited 18,182 ms from Enter dispatch to DOM. The trace cannot show how an additional human key during that interval would have been handled.

A Create was active. A’s storage queue had a generic foreground task from −1,175 to 13,524, then a queued warm audit from 13,524 to 16,185. A further warm audit ran from 16,266 to 18,584. There were no local-reduction turns, no snapshot-install/fence marks and no tagged History storage steps on A during the wait. The largest overlapping Node driver event-loop gap was 261 ms, versus 2,654 ms in the owner Worker and 1,878 ms in the page. A single driver stall does not account for the wait. The foreground label does not identify its caller, and several Worker stalls coincided with Create. These are overlaps; the trace cannot apportion causality between the storage operation, CPU contention and Create.

The smallest next probe would use one disposable deep store with comparable document size, one Create and two boundary cards, plus the same short input sequence with Create idle. Record the two compose predicates separately, actual trusted keydown, enqueue/grant/release with operation name, and first DOM display. An ordered per-realm event counter avoids a same-millisecond ambiguity. No such probe was run.
