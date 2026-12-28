# Phase 1022 · How much can Bob forget before Carol returns?

Patches 0417–0423 · [Architecture](../architecture/README.md) · [Unchanged full-history reader](../effects/README.md) · [Multiplayer requirements](../multiplayer-amendment.md)

**For this direct-effect fragment, Bob could replace signed packets with a local verified summary while retaining the old dependency relations.** The summary let Bob accept an edit anchored on a deleted creation, withhold one whose target had never arrived and block one whose target was ineligible. A competing occurrence at the same clock could not take the original's place. An independent edit continued. The smaller trial that discarded the creation's structural record lost that guarantee.

The most useful distinction is between three kinds of evidence.

| Fact | What happened when it was omitted |
|---|---|
| A deleted insertion's explicit letter | Future placement and display still matched while Bob kept the original ID, order and dependency. |
| Its structural record | A legitimate edit waited. Carol could restore the record with a signed original from her old encrypted journal. Guessing a parent admitted a dependent edit incorrectly after an exclusion. |
| The receiver's knowledge of a deletion or exclusion | The same authentic original could bring back writing full replay suppressed. A disconnected author cannot usually supply a fact learned after she went offline. |

## Results

| Phase | Check |
|---|---|
| [1016](1016-distinguish.md) | Three different correct responses to one late edit behind identical visible IDs and text. |
| [1017](1017-basis.md) | Independent summary and reopen, 66 observations across six cuts. |
| [1018](1018-schedules.md) | 2,016 comparisons across 288 arrival schedules. Exact next command matched 288 times. Removal, tamper, pending and signed refusal controls. |
| [1019](1019-witness.md) | One smaller cut saved 161 bytes locally, then needed a 253-byte old packet to recover. Without the packet, progress differed. |
| [1020](1020-size.md) | With 512 children inserted and deleted, 410,139 bytes of encrypted input became 240,493 bytes including the pin. One visible letter. Metadata still grows. |
| [1021](1021-retire.md) | Lean proof for repeated display payload retirement on a fixed structural interpretation. |
| [Recorded output](results.txt) | Complete isolated runner, with [size table](size.csv) reproduced byte for byte. |

## Implementation boundary

[The fixture](Trace.scala) uses copied and reopened encrypted journals, generated principals, redelivery of previously signed events under fresh encryption, a competing writer and pre-existing group read access. The original complete interpreter receives every input independently. [The replacement](Basis.scala) verifies its own inputs and has no access to the oracle or retired packets after reopen. They share the authenticated packet decoder and unmodified published RGA list primitives. The trial compares real interpreter behavior with a summary-specific dependency evaluator. It never uses the full result to resolve a missing witness. Repeated comparison snapshots are in memory. Author journals are independent of Bob's summary.

The summary is trusted only on a device with its own independently held pin for that cut. The test assumes fixed grant answers, monotone owner restrictions, direct operations, permanent object IDs and persistence of old authenticated obligations. It does not cover loss of both pin and state, reinstatement, reversal of deletes, authorization changes across epochs, rich text, arbitrary cursor claims, private transfer to a newcomer or secure erasure. It omits explicit values while retaining sensitive commitments and references. No application, service, production format, earlier candidate or external interpreter changed.

## Reproduce

Use the [same pinned upstream source and tools as the oracle](../effects/README.md). Set `RGA` to the upstream checkout, `CP` to a classpath with the Scala 2.12.21 compiler, library and reflect jars, and put Java and Lean on PATH. The runner checks the source digest and compiles into a fresh temporary jar. This run used Java 27.0.1.1 and Lean 4.26.0-rc2. Three warnings in upstream generated matches concern unsupported set forms. The fixtures use finite positive sets only.

`bash run.sh | diff -u results.txt -` runs the comparison, controls, size check and Lean file. To isolate one case use `bash run.sh Witness` or `bash run.sh Schedules`. No network service required.

## Decision and next falsifier

Keep this as a **linear local reference** for smaller alternatives. The failed structural omission does not show that one row per edit is necessary. It shows the cost of forgetting specific information without an adequate replacement.

The cheapest next test is to separate repeated signed statements from the effect they jointly justify. In [1020](1020-size.md) 512 independent deletes of one target leave one integration effect but 512 event decisions. Compare a compact target record and separately authenticated receipt evidence against this local reference and full replay. Test an exact retry, a later distinct author, a grant that arrives late, a withdrawal citing one specific event and an unavailable receipt witness. A repeated effect must stay idempotent and an unavailable witness must never be treated as proof of absence. Report exactly which receipt queries can still be answered locally, whether an unrelated edit is held and where the remaining evidence lives. Do not silently drop the existing by-ID audit requirement. A new reader without Bob's pin is a separate experiment.
