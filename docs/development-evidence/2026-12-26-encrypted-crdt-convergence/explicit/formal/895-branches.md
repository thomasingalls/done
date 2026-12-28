# Phase 895 · A child of a restored writer

**A matching immediate child does not suffice.** Veil found the following trace when the reader ignored ancestry. A supplies its authorized letter. B appends an exclamation after that letter. C deletes an otherwise identical exclamation it saw on the other branch. The reader links B, then deletes B's exclamation for C. Nothing in that trace requires delivery of the other letter.

Patch 0296 · [finite system](Branches.lean) · [replay and witness checks](check.py).

## What Veil checked

A second position from a restored A can arrive before A's first. B's and C's declared origins are chosen independently. The later C position needs its predecessor. D can progress alone. The receipt for C's deletion can repeat. The two origins stand for full observed ancestry. The receiver uses only the declared references. No path is required to deliver any particular message.

Lean 4.36.0 and Veil `d618dab314bf67d96f78e1ef226e9b2eb45f9080` explored **540 states** for safety and **2,760 product states** for four temporal properties. The valid chain progresses through C's second row. A wrong ancestral target becomes disputed. A child of the wrong letter is refused. D can proceed even without A. With a refused B, the absence of an admitted child leaves C waiting. The model never invents evidence that the slot has been filled.

Progress assumes only that each continuously enabled decision named by its property eventually gets a turn. In the TypeScript reader a delivery drains ready work synchronously. Separate turns here let the model explore pauses inside that drain. The scheduler in a future implementation would have to justify the assumption.

| Negative check | Required witness, observed |
| --- | --- |
| First arrival wins | Restored position takes the slot before its predecessor arrives |
| Compare only the immediate child | B's original parent, C's restored basis, one erroneous effect |
| Advance past a dispute | C's next position admitted despite the disputed deletion |
| Process a duplicate again | Two effects for one deletion |
| Permanently disable erase | Waiting deletion repeats forever even with weak fairness |
| Remove weak fairness | Ready deletion waits forever behind unrelated work |
| Assert no independent progress during dispute | Counterexample with C stopped and D admitted |

These are finite temporal checks over infinite schedules and concrete counterexamples. The model abstracts the bytes, fixed grant and immutable signed positions. The [separate closure proof](894-closure.md) quantifies over rows and dependencies. It does not derive these liveness results.

From this directory use `python3 check.py /path/to/built/veil` with the [existing pinned setup](../../../2026-12-12-veil-concurrency/README.md). The runner rejects warnings, unexpected theorem dependencies, missing checks and wrong counterexample states.
