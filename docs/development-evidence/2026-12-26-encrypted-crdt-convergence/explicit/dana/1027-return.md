# Phase 1027 · Carol returns after replacement

Patch 0428 · [Return](Return.scala) · [Unchanged returning author](../replacement/Trace.scala)

The [earlier witness](../replacement/1019-witness.md) requires the original. Can a previously offline participant supply just the verifiable structure of an old creation? **Yes for this direct-reference fragment.** The 621-byte new-epoch encrypted witness included the author signature, occurrence commitment, structural header and type proof. It needed neither the old letter nor its salt.

Reopen Carol's encrypted test journal containing sightings of x and rival y plus pre-rotation signed edits z after x, v after y and independent r. Reopen Bob's replacement. Establish the join cut before draining Carol's outbox. The drain takes a checked session for this request, not a raw list selected by the relay. The driver models automatic delivery when connectivity and epoch membership resume. Carol stays authorized. No new signature, writer lifetime or user publication decision on return. Only new authored values visible under that cut are disclosed. Old sightings can supply headers only.

| Dana's evidence | z targeting x | Independent r and v targeting y | Display observation |
|---|---|---|---|
| x deleted | accepted | both accepted | r, v, y, z present. x remains deleted |
| x excluded | blocked | both accepted | r, v, y present |
| x unknown | waiting | both accepted | same as exclusion |
| x excluded and P withdrawn | blocked | both structurally accepted | P withheld, Q still shows q. Historical withdrawal support remains |
| x unknown but its deletion known | waiting, then accepted on x header | both accepted | wrong y witness ineffective. Correct witness keeps x deleted |

For each case compare the exact order, receipt states, targets and projections against both older readers outside Dana. Reissue with fresh encryption, reverse delivery order in the retry, check idempotence and reopen Carol's unchanged journal. Inspect the decrypted join and return packets for withheld salts, an old original, and the absence of new openings under the old group key. These checks cover accidental forwarding. They cannot certify semantic secrecy or eliminate metadata inferences.

The generated journal contains exactly Carol's three unpublished insertions plus two earlier observations. A general outbox would need to distinguish its own previously shared, withheld and newly authored work. The test drives finite reconnection and replay, with no background scheduling or guaranteed relay delivery. A reader who was never told of an existing deletion is still subject to the [coverage limitation](1026-cut.md). Run `bash run.sh Return`.
