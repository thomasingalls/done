# Phase 904 · What can an admitted edit hide?

Patch 0305 · A–B · [generated schedules](interference.ts) · [assessment](903-scope.md).

**An exact target does not bound every visible consequence.** Carol deleted an empty nested note while Bob typed `mine` into that note offline. Her only explicit deletion edge named the parent. In all six orders the reference admitted both operations. Yjs marked all four of Bob's clocks deleted. The note disappeared even though Carol never saw Bob's text. Bob's local view still contained `mine`, yet every one of its operations was already marked shared.

This is a consequence of deleting a container. No identity was substituted and readers agreed on the hidden state. An application promising that deletes hide *only* observed characters needs a different rule about containers. It could preserve concurrently written descendants as recoverable work, restrict container removal, or explicitly permit removal of all descendants. The cost is retention and recovery UI, a constraint on deletion, or visibility loss respectively. Keep the underlying semantics explicit and retain the generated branch independently while testing the other layers. No automatic decision about erasing it.

| Input | Orders | Observation |
| --- | ---: | --- |
| Alice's two devices, Bob and Carol, ordinary nested note | 24 | Two authors each insert x between a and b. Carol deletes one. Exactly the other x survives. |
| One owner, same dependency pattern on a generated card | 24 | The actual day, collection, card, Goals context and nested text helpers give the same result. |
| Concurrent parent delete | 6 | All three operations admitted. The typed descendant was hidden. |
| Restored same-credential creation at a later position | 120 | The first creation remains. A deletion based on the restored twin is disputed. |
| Another device claiming a writer it does not own | 120 | The false creation is refused even when delivered first. |
| Withheld first position | 120 | The later position cannot skip ahead. An independent stream still advances. |

Compare complete shared observations for each set, including document bytes, positions, statuses, creation terms and pending state. On the first two sets deliver duplicates, vary stream priority and release a subsequent offline edit. All 414 orders passed. A separate control delayed a real prerequisite until another stream advanced, then supplied it. A same-position fork deliberately stopped the reference, which assumes a common prefix for further progress.

The card case is an adapter check. The independent-reader tests still take authenticated rows as inputs. Neither the application UI nor a production service was exercised. The case of an authorized writer deliberately deleting a known target is permitted by the initial all-edit configuration. Scope the next proof to historical edit permission and its independent relationship to exact targeting.
