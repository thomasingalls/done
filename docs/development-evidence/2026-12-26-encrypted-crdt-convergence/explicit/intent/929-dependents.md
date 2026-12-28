# Phase 929 · Which ancestors can be kept?

Investigation 4 · [counterexample](dependents.ts) · patch 0330

B inserted b, C added ! after it and B erased b. Independent z also exists. With B's work withdrawn, both B events and one authorized dependent become ineligible. Only z remains shared. Private replay keeps !. Three possible treatments follow.

| Treatment | Result |
|---|---|
| Keep just the transitive prerequisites of ! | C's ! survives but so does the previously erased b |
| Preserve both the B insertion and its deletion | The previous visible text survives in this case. Both B events remain in history |
| Explicitly issue a new ! at the root | No b appears, but there are two exclamation marks if the earlier child later qualifies |

A causal ancestor set excludes concurrent or subsequent operations that made an ancestor invisible. It is an unsafe automatic disclosure policy. A missing parent keeps the child waiting. The classifier distinguishes transit, a proved denial and an explicitly undisclosed dependency only if given independent evidence. The test supplies those decisions, it does not infer a denial from a timeout. No general minimal disclosure rule is established.
