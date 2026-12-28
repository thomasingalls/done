# Phase 958 · Retire the ordinary ordering question

Patch 0359 · [phase 940](../intent/940-intention.md) · [published interpreter driver](Controls.scala)

**The supplied constructions are sufficient for these examples.** The closest results are [BFT RGA](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/BFT_RGA.thy#L15-L103), [OpSets local insertion and order stability](https://www.isa-afp.org/browser_info/current/AFP/OpSets/outline.pdf#page=22) and [tree moves](https://github.com/trvedata/move-op/blob/6c23447c12a7862ff31b7fc2205f6c90fbdb9dc0/proof/Move.thy#L34-L59). The extra question was whether the published implementations agree with our actual sequential expectations under restored identity controls. If so we can suspend new ordering rules.

I compiled the two authors' unedited Scala exports. The driver supplies generated nodes with an operation hash, single-parent graph ancestry and monotonically generated order components. It calls the exported graph check and RGA interpreter, and the other project's exported move interpreter and parent lookup. The expected cursor, parent and cycle policy are external observations. This does not rebuild Isabelle proofs, check code generation, implement an OpSets refinement or compare arbitrary concurrent text semantics.

| Control | Observed |
|---|---|
| Insert X into abc at 4 positions in 32 instances | 128/128 at the requested position, preserving abc. Same shape as 940, different order data. |
| Move the same node twice to two different parents | 32/32 kept the later move under both delivery orders. |
| Reverse observations X then Y versus Y then X | pYX versus pXY, each in the later actor's folder. Giving the later RGA edit a lower chosen stamp passed semantic validation but failed the expected position both times. |
| Same chosen ID on unrelated p and q | Delete naming p with p in its past left q. Naming the equally numbered q outside its past failed even though q was present. |
| Two concurrent moves forming a cycle | Both arrivals preserved the same one edge. Reusing an entire timestamp for two different moves made results depend on arrival. |

The old independent Vitest control still reproduces 49 misplaced non-appends and 16 stale parents. Thirteen selected tests across the intent and collision fixtures passed. No change to them. Honest order generation matters. Hash separation and ancestry do not impose it. A restored move writer needs distinct, consistently ordered event IDs. No trust in a central sequencer follows from needing comparable values.

Use [BFT_RGA.scala](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/BFT_RGA.scala) and [Move_Code.scala](https://github.com/trvedata/move-op/blob/6c23447c12a7862ff31b7fc2205f6c90fbdb9dc0/evaluation/src/main/scala/Move_Code.scala) at those revisions. Scala 2.12.21 and Java 27.0.1.1 here. From this directory with compiler, library and reflect jars in CP, put classes directly into a jar because generated nat and Nat collide on a case-insensitive filesystem.

```sh
java -Dscala.usejavacp=true -cp "$CP" scala.tools.nsc.Main -d "$TMPDIR/paired.jar" \
  "$RGA/BFT_RGA.scala" "$MOVE/evaluation/src/main/scala/Move_Code.scala" Controls.scala
java -cp "$CP:$TMPDIR/paired.jar" Controls
```

Compiler warnings include non-exhaustive generated matches. These fixtures use finite positive sets, one-digit-safe padded stamps and explicit ancestry. Fixture strings hashed here are local deterministic test identifiers only. No proposal to sign language-specific object rendering. Revisit only when we have a different observable requirement.
