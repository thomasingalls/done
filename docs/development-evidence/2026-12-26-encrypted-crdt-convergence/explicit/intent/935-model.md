# Phase 935 · Which prior decisions survive?

Investigation 10a · [Lean](Intent.lean) · [Veil](Revision.lean) · patch 0336

A name is clean if its local inputs (existence, permission, semantic checks and dependencies) are identical and every dependency is clean. Invalidate the reverse closure of all changed names including parents arriving for the first time. At any common finite depth Lean proves that clean answers agree by induction on the rounds. It then proves that replacing only the other answers agrees with complete recomputation given correct prior answers. Both proofs use propext and Quot.sound. No acyclicity, permission monotonicity or fairness premise. This is a fixed-depth result. It does not prove a specific cache computes the right clean set, that the implementation terminates, that answers have stabilized at any particular fuel, or that the rendering is correct.

A second bounded model makes the scheduling obligation explicit. A known withdrawal hides the affected result immediately. With weak fairness for starting and finishing a continuously enabled check, unrelated arrivals do not prevent settlement. Four states and seven product states checked. Leaving the stale view visible violated safety. Throwing away staged work for every unrelated arrival created a loop even with weak fairness. Removing finish fairness also admitted a loop.

The model abstracts an indivisible publication and a fixed withdrawal. It neither models every graph operation nor gives any guarantee during endless changes of the same dependency. The next comparison must rebuild invalidation from actual commands, include the missing-parent case and compare against independent answers.
