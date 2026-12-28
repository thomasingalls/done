# Phase 1009 · Three edits in one text

Patch 0410 · [Proposed test](../architecture/README.md) · [phase 958 control](../bridge/958-existing.md)

**Yes for an honestly generated direct effect.** Bob needs no earlier text to integrate Carol's root insertion. Under each of the two stronger declarations he waits. This first check isolates the engine. The events in this patch have no signatures or grants in force yet.

The closest result is [Da and Kleppmann's BFT RGA](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/BFT_RGA.thy#L15-L103). Its [graph predicate](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/Hash_Graph.thy#L35-L49) checks every predecessor. The new question is whether narrowing the declared past breaks the honest placement or a later edit. [Three.scala](Three.scala) derives the order input and left anchor from the actual source rows. Alice inserts x. Carol sees x, appends z, and types r at the start of xz. The direct edit declares just its exact target when one exists. The other generators sign up to checking all *declared* heads, with the third additionally checking the claimed index against that declared source.

| Declaration on the three edits | Bob with r alone | Bob with z alone | Full result across six orders | New insertion at 1 |
|---|---|---|---|---|
| Direct | r | waiting | rxz | rbxz |
| All heads | waiting | waiting | rxz | rbxz |
| All heads and cursor | waiting | waiting | rxz | rbxz |

All 18 matched the complete source's exact IDs, row payloads and delete flags, heads and decisions. The driver deliberately does not sort the ready edits. [Graph.scala](Graph.scala) calls the published validity and interpretation functions. The adapter supplies a transitive ancestor relation and hashes a canonical, sorted finite predecessor set and typed operation. The integer payload packs a leading bit, the event commitment and one ASCII byte. The first adapter run decoded a 16-bit character including commitment bits. Reading just the low byte fixed it. No change to ordering. This models one letter per edit.

A smaller order input on r against a higher-stamped x admits xr under the first two contracts. The explicit index-zero claim fails under the third. Lying about the index on the actual three edits also fails. Honest placement depends on generation. No proof of prior observation or user intent follows from the stamp. The adapter does not prove that the declared heads include every known fact.

Run `bash run.sh Three` with RGA pointing at the pinned checkout and CP at the Scala 2.12.21 compiler, reflect and library jars. Java 27.0.1.1 here. [The runner](run.sh) checks the source digest and compiles to a temporary jar. The export warns on unsupported sets. Only finite positive sets occur here. This test passes the first stop point and permits the authority and withholding tests.
