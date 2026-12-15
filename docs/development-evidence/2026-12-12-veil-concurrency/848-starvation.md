# Phase 848 · Can a due operation wait forever?

**Yes, even with alternating lanes and recurring capacity, if every opportunity can be taken away before dispatch.** A second counterexample needs no competing user of capacity. With strict priority, the dispatcher can keep taking uploads while a read stays due forever. The repair proposed for design review is to keep pending work, alternate contested grants and retain the next eligible local turn through dispatch or an explicit revalidation outcome.

## Repeated operations

[Turns.lean](Turns.lean) models a single contested resource, such as a local dispatch slot or a turn to submit a returned result to the owner. This is one arbitration point at a time. Either side can become due on its own, both can keep requesting forever, and nothing forces arrivals to alternate. While one side is serving, its opposite can become due. Each lane coalesces demand into one bit and cannot request another turn while active. Ticks allow perpetual delay even with enabled work.

The property for each lane is always, once due, eventually active. This includes a single wake that is subsequently erased. A property about lanes *remaining* due forever would miss that defect. Disabled lanes and owner replacement are outside this model. A turn ending may mean a timeout, refusal or success. Progress of a verified publisher, completion of every individual card and a bound in milliseconds are all stronger claims.

The default assumptions are weak fairness of three **generic** actions. A continuously enabled action eventually runs. There is no assumption of fairness for send or receive individually.

| Assumption | Operational obligation | Remove it |
| --- | --- | --- |
| Offer | A continuously vacant, unavailable local slot must eventually become available. Depends on quota returning and an owner that can still run. | Idle forever with due work and no credit. |
| Choose a turn | A continuously enabled dispatcher eventually executes. Needs a wake, a live event loop and no permanently stuck blocker. | Credit and due work remain, the dispatcher never starts. |
| Finish | A started turn eventually settles, fails or times out and releases its slot. Requires every wait, including local continuation, to return or be recoverable. | One active upload and a pending read can stay there forever. |

These are explicit obligations on an implementation. They cannot be inferred merely from using Workers, or from setTimeout in a suspended page. Repeated lock, loss of eligibility, permanently closed gates, a frozen tab, stuck storage and unlimited higher-priority holds can defeat them. We would need a separate argument about re-entry on resume.

## Veil temporal results

The search considers infinite behaviors on a finite graph without a depth cutoff. Counts for temporal checks refer to the search over model and property together. The counterexamples include the prefix that reaches a cycle and the cycle itself.

| Policy or removal | Result |
| --- | --- |
| Alternating grants, retain credit once due, retain the other wake | Both properties held together, 63 product states. Once the other lane wins, the still due lane has priority at the next grant. |
| Always favor sending | A read stays due. Finish upload → request another upload → offer → choose upload. Repeat forever. Every generic action gets a turn. |
| Allow another consumer to take every offer | Offer → take elsewhere → repeat. Both lanes wait forever. Dispatch is enabled again and again but never continuously. |
| Same competition, **strong** fairness for dispatch | Both properties held, 79 product states. This assumes intermittent opportunities must eventually be won. No such guarantee has been demonstrated. Reject it as the default. |
| Erase a peer wake on upload grant | A due read is forgotten. Uploads can continue indefinitely with no subsequent read. |
| Remove each environmental obligation | Three separate failures as above. |
| Deliberately deny the existence of a busy fair execution | The checker found a repeating run granting both lanes. The assumptions allow sustained work. |

## Application to this branch

[The scheduler](../../../src/crdt/accountSyncDriver.ts#L283) already uses the opposite of the last started lane for a tie and rechecks eligibility after selection. [Request pacing](../../../src/account/requestPacing.ts#L238) grants a background permit from a local estimate, then rechecks places and can return the permit. [Scoped transport](../../../src/account/scopedTransport.ts#L278) sends sync without that background wait. The service decides actual admission. Neither an observed empty place nor a local reservation establishes a remote guarantee. The counterexample concerns a proposed design. It does not show current sync losing a service permit.

For overlap, prefer local ordering that can be enforced. On completion give a pending owner continuation its eligible turn before letting a newly arrived competing operation leapfrog it. Keep the wake or queue position if dispatch has to defer. Never carry forward permission to send after authority changes. Leave space for the prior flush from phase 847. Bound simultaneous work by actual permitted headroom and fall back to serial service if absent. Do not hold storage while waiting for transport.

This isolated check leaves composition open. Two individually fair queues can form a cycle, a return can reserve a slot needed by its own prerequisite, or a stale reply can spend the next owner's turn. Before introducing a second grant, test the composed waiting graph and the actual application schedule. Include intermittent capacity, deadline expiry, genuinely continuous typing and a committed page awaiting promotion.
