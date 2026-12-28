# Phase 900 · Which history contains the creation?

**A returning editor can supply a positive observation if the reader can connect it to a creation the reader already checked.** A valid signature from the same issuer can still describe a different history. Verification against the reader's own head distinguished the two in the generated counterexample.

Patch 0301 · [premises](899-premises.md) · [experimental reader](witness.ts) · [history generator](history.ts) · [controls](first.test-cases.ts).

## What was available when

1. Alice publishes one creation. The trial binds one transaction per position. A private opening names the ciphertext digest, label of the whole creation including its dependencies, writer interval or absence of a run, and fresh salt. The digest includes the experiment domain, workspace, lineage, publisher and position. Alice signs that binding in addition to the real encrypted envelope. The generated issuer accepts an opaque digest into a chain. **This digest differs from today's service input.** It is an experiment with real signatures and synthetic semantics.
2. Bob already saw that accepted creation. He can save the opening, its signed acceptance and the preceding link before disconnecting. He makes a deletion offline. He needs no knowledge of the later history to describe that dependency. A disconnected device that has never seen an acceptance cannot manufacture this package.
3. Carol receives the full originals with the experimental associations. Before retiring them she checks the actual envelope, actor and device, the origin signature, the correspondence with independently replayed originals, and the continuous signed ledger. All positions through her cut must have been admitted or exact repeats. A blocked position, gap or outstanding Yjs dependency fails this premise. She keeps the Yjs state, positions, flags, fixed authority and one head per nonempty stream. The retained label window is zero.
4. On return Carol checks a copy of Bob's proof against her own authority and position bound. She temporarily restores just that entry for a phase 897 query. Neither the issuer private key, the original ledger nor the other participants' keys are inputs to this check. The new proposal is a separate, assumed authentic input subject to the old grant, exact target, offset, cursor and pending-state checks. A successful old proof grants no new permission.

## Two policies on the same pair of worlds

| Policy | Input beyond the saved proof | When sound |
| --- | --- | --- |
| Single history | Known contiguous, admitted cut covering the position. Compare the link directly when it is the head. | Every authentic acceptance at that position in that scope agrees. This rules out a split issuer by assumption. |
| Anchored | For an older position supply the subsequent opaque digests from that publisher through Carol's retained head. Reconstruct the links locally, starting from the signed position. | The head belongs to Carol's independently verified history, and the commitments bind their inputs. Any party may supply the later digests. A missing extension leaves membership unknown. |

In each world Alice creates the same visible A with the same writer and clock. The two creations have different occurrences. Alice advances her stream once while Bob is away. Bob's edit targeted only the first occurrence. The two cuts without their heads were identical. The full reader on the second history disputed the deletion. With the same issuer signing both histories, the single-history arm admitted it there. **That arm is an intentional negative control when the issuer equivocates.** Reconstructing to the second head rejected the first receipt with either history's suffix. With the right opening the existing probe correctly identified the target mismatch. This proves neither which world is globally correct nor agreement between receivers on different forks. Existing handling of a proved same-position fork remains separate.

Both one-owner and independent-owner fixtures recovered the intended deletion and refused the sibling. The matching result agreed byte for byte with full replay. The restored sibling's local text survived. Nine individual changes to the proof, foreign authority, out-of-cut positions, a substituted later digest, a changed origin signature, a second signed head and an issuer-signed false interpretation were checked. Failure to link a proof supplied no fact. The prior cut remained intact, and a valid unrelated edit was still processable.

## Boundary of the result

This models a fixed epoch and generation, exclusive writer grants, one contiguous creation run or a delete-only transaction per source, and correct full replay at retirement. Independent receipt validation uses the existing signature routines. The new binding, the per-query overlay and the old associations are private fixture inputs. The issuer does not see plaintext or validate the CRDT. Exact labels and links are assumed binding. No claim about information leakage, rotation, fresh-device bootstrap, liveness under withheld evidence or compatibility of a new format follows. A receiver that never established what the prefix meant has a different problem.

Run the [phase 899 commands](899-premises.md) for all returning-author controls.
