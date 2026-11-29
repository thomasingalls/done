# Product-written V1 frames and the phase 602 decision

**The 61 source refusals are false negatives of the reference's input check.** The observed updates are valid in pinned Yjs 13.6.31. Narrowly recognizing the anchored Item header that its own writer emits makes all 61 histories covered at source, transfer and candidate-only.

**Writer and bytes.** A concrete example is product-peer history 15, saved update 19 (one-based). The device-label command replaces `device-label:device-one` in the workspace's `meta` map. Applying this frame to its actual predecessor changed the label from `device1` to `device3`. The new ContentAny Item is at client 491691, clock 2013. Its left origin is the old map entry at clock 8 of the same client, which the update also deletes. The frame is 29 bytes. Only the eighth byte differs.

```text
saved   0101ab811edd0fa8ab811e080177076465766963653301ab811e010801
diff    0101ab811edd0f88ab811e080177076465766963653301ab811e010801
```

The product runs the mutation on the admitted workspace document. Yjs emits its native transaction update. The editor captures those bytes as an individual source and also prepares the saved update with `mergeUpdates`, which passes through a single input. The admission queue passes the sources to Account capture for the capsule. On Account flush, the writer persists each capsule source as its own content update beside the capsule. Here each of the 136 differing saved frames also occurred as a source. This is the command and native update path, including map-backed items in the compose/undo/redo suite. [Device label command](../../../../../src/crdt/workspaceCommands.ts) · [Workspace transaction capture](../../../../../src/crdt/admittedWorkspace.ts) · [Admission](../../../../../src/crdt/admissionQueue.ts) · [Account capture](../../../../../src/crdt/accountCapture.ts)

**Why decoding loses no information here.** In Yjs `Item.write`, bit `0x20` means the integrated Item has a map key (`parentSub`). With a left or right origin, the writer omits the parent and key payload. Both V1 readers read the anchor and ignore this bit for that Item. On integration, the Item inherits parent and key from the anchor. `diffUpdate` reads a detached Item and re-encodes it before integration, so it clears the bit. In the example, both `a8` and `88` encode the same anchored ContentAny. The other observed pair, `a7` and `87`, encodes an anchored ContentType. Neither changes a string, a placement claim, an ID or a delete range. The dependency inspection used `src/structs/Item.js` (write and getMissing), `src/utils/encoding.js` (integrating reader) and `src/utils/updates.js` (lazy reader and diffUpdate) in the pinned yjs package.

**Count and independent controls.** Ran the original and a disposable variant on all three inputs captured during actual reduction preparation. Bytes were retained from the previous run of the seeded product commands, signed using the same protocol-fixture method and cut at the same endpoint. The variant locates Item headers through the pinned V1 decoder, masks just the redundant bit at anchored Item headers in a comparison copy, and otherwise requires the same byte-for-byte empty-vector round trip. Replay, pending-frame byte equality and all comparisons still receive the original bytes. The original reference was only read.

| Editing cohort | Source already unresolved with committed reference | These histories covered under variant, source / transfer / candidate-only |
| --- | ---: | ---: |
| Compose, undo and redo (20) | 7 | 7 / 7 / 7 |
| Account text and commands through two product editors (60) | 54 | 54 / 54 / 54 |
| Total (80) | 61 | 61 / 61 / 61 |

All other 19 remained covered in every column. There were 136 distinct affected frames, present once as saved update and once as source. Their only byte differences were 136 anchored ContentAny flags and 10 anchored ContentType flags. The decoded structs and delete sets were equal on every affected frame. Native replay of the raw updates and of their diff encodings yielded identical full V1 document state and no pending dependencies after each of 1,807 prefixes. The variant also kept trailing data and a repeated delete-client section unresolved. These controls characterize the observed framing difference; they are not a classification of every V1 encoding.

**Eligibility as written: no, while any of those frames remains a required source observation.** Phase 602 requires `covered` before reservation. These cuts fail immediately, and more edits or retries cannot make an old frame pass the same byte check. Even if the saved copy were normalized, its authenticated original remains subject to the check.

**Recommendation for a future decision.** Accept the specific anchored-Item flag equivalence above. Keep the remaining strict framing checks and use original bytes for claim comparison and replay. Simply accepting anything `decodeUpdate` can read would also admit trailing material or collapsed sections. This investigation changed neither the committed reference nor the product. Live accounts, other Yjs versions and the general set of noncanonical frames were not tested.

## Adopted in the test reference

After the evidence commit `45b8286c9`, the operator approved this anchored-Item equivalence. The reference now uses the pinned V1 decoder to locate Item headers. It still requires an exact round trip at every other byte and keeps the original frame for pending identity and replay.

The two focused suites passed all 36 tests. Repeating the captured editing and ordinary-compaction probes with the revised reference matched every row of the archived variant columns. All 80 editing histories passed source, transfer and candidate-only, including the 61 formerly unresolved at source. Of 262 compaction cases, 261 stayed covered and the signed collision stayed a conflict at every stage. The visible-writing check passed throughout. For reproduction, follow [the original probe instructions](reproduce.md) and copy the revised `test/coverage-identity/reference.ts` into the disposable checkout after generating the frozen variant. The original CSVs retain their pre-adoption verdicts.
