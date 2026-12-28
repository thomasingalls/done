# Phase 1019 · Can the restored author replace a missing structural record?

Patch 0420 · [Witness controls](Witness.scala) · [Earlier archive result](../unseen/971-archive.md)

**Yes with the signed original and the receiver's retained restrictions. No unconditional progress guarantee.** Unlike an archive proof against a later root, the original direct event can be checked without knowing anything that happened after the author went offline. The fixed signer and scope are still verifiable. This does not prove which events Bob had already accepted. It uses ordinary admission to learn a missing positive fact again.

Take the same-letter case, remove the entire x insertion record before sealing and keep the signed deletion's summary including its exact target. This is a deliberately defective cut, not a second supported mode. Even before Carol returns the old delete is waiting, rather than having its original decision. After z, v and r arrive, the unaffected insertions v and r are admitted. Carol's z is stalled. The rival y cannot help. In the deleted-only case this is a genuine availability loss.

| Bob kept | z without x | Complete history | After the old packet and a further reopen |
|---|---|---|---|
| Delete | waiting | accepted | accepted |
| Delete and exclusion | waiting | blocked | blocked |
| Both plus owner withdrawal and its context | waiting | blocked | blocked, field still hidden |

Carol reopens a separate encrypted observation of x, retrieves the exact signed A2 statement and re-encrypts it. The offer helper has Carol's local key, the public roster and shared read key. It neither needs A2's signing key nor Bob's later history. A damaged packet fails. The warm and cold repaired projections matched full decisions, IDs, retained values, heads and display. Re-compaction gave exactly the resident summary. The replay did not make x visible. Withholding that packet indefinitely leaves the difference unresolved. The experiment supplies the packet explicitly. There is no automatic retrieval guarantee.

Removing this root record saved **161 bytes** in the local trial encoding. The offered encrypted x was **253 bytes**, excluding any request. This is also renewed disclosure of the original letter, creator and context to an already entitled reader. The regular summary needs no return of that packet for z. It must not be sent to a different audience merely to advance a dependency. A holder that retained only a creation ID cannot generate this offer.

Three further controls rule out shortcuts.

* Erase the deletion as well as x. Returning the signed x restores text full replay keeps deleted. Erase an exclusion alongside x in a separate history and the same false appearance occurs.
* Drop the highest-clock deleted child a of p. Visible text stays p but the next honest order differs. Preserving a maximum alone would address only this observation.
* Let z refer to a and later exclude p. With a missing, z waits. Guessing a was a root admits z incorrectly. The actual parent chain blocks it. The authenticated original repairs the hole under the earlier fixed-grant assumptions.

The latter result shows a real need for the dependency relation or equivalent evidence. It does not imply a lower bound of 161 bytes per occurrence or prove that every deleted row must remain. Run `bash run.sh Witness`.
