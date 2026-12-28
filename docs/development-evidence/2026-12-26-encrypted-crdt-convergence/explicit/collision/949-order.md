# Phase 949 · Can learning about a different note change existing writing?

Patch 0350 · [late nested fork](nested.ts)

**Yes with the first numbering scheme. Reject it for live reconstruction.** One shared prefix, two sibling branches and one further transaction on each. Each transaction inserts its letter into an empty text and sets the same map key. The first reconstruction displays xy and the map value y. A restored sibling of the x transaction writes only p in a different text. Its sole external edge is a prior writer slot. After learning of it, the same reader displays yx and the map value x. Even reversing the input order agrees on this wrong change.

The numbering assigned both siblings before either sibling's children. Initially x continued the earlier branch under its client number. Splitting that branch moved x beyond the unaffected branch. Both reconstructions were internally consistent and converged. The earlier preservation check between different original writers could not see this case because both branches came from one writer.

The additional requirement is stability of the order between existing branches when the authenticated set grows. Try assigning a complete subtree before the next sibling, and compare the earlier subtree order before and after each arrival. Numeric identities still cannot be used across versions.
