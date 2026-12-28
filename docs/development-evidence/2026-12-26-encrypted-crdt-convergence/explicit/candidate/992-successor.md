# Phase 992 · Publish independently of a private branch

Patch 0393 · [reader and writer](lifetime.ts) · [original failure fixture](branch.ts) · [checks](lifetime.test.ts)

[The native collision comparison](../collision/README.md) distinguishes a creation from its Yjs address. [986](986-limits.md) shows why skipping a publisher position or a native clock strands the author. Can an independent device verify new work without obtaining the blocked original?

In the old example Carol still has `q` in Bob's note. B/1 also claims `x`. Her old C/1 cannot continue. The request starts C2/1 with `z`, issued while the old packets are present locally. The receiver projects authenticated starts into C2/1 only with matching approval. Later frames must name that start and carry both signatures. Old commands continue through the existing reader. The earlier modules expose the existing proposal helper and add the reserved native address to the static table. No change to their historical comparisons, Undo, Yjs replay, withdrawal guard or generated credentials.

In both principal configurations the first source was empty. Neither the approval nor the request alone enabled shared writing. The new native slot was 76:0, the private one 75:0. Carol appended `!`, another device replied `?`, and a peer independently got `z!?` from reverse delivery with no private C/1. Undo of the exclamation yielded `z?`. Delivering C/1 late still blocked it and preserved the shared view. Its original branch reproduced `q`. The successor could neither name C/1 as its Undo suffix nor exercise A's withdrawal right.

Equal letters in both namespaces gave `zz`. An old signed deletion without its creator waited. With its creator it removed just its own letter. A dual-approved request reusing the old native frame failed the existing structural check. Ten focused checks passed including the unchanged negative and visibility controls.

This trial generates complete encrypted packets. The holder passes specific packets explicitly. Forwarding a private archive would defeat separation. There is no revocation of the old key, automatic promotion of old writing or guarantee of approval. A still valid C can coexist with C2. A missing proof can delay a reader indefinitely.
