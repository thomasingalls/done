# Where the reference spends time, and what ordinary compaction can retire

## A. Source and transfer at depth

**Replay accounts for 99.9% or more of each comparison.** The reference replays the saved history once, then forks its whole document, applies one original observation, and compares the two documents. On these completed histories it repeats that sequence once per original. In these four runs, pairwise comparison of overlapping claims took 21–49 milliseconds per comparison.

| Saved records | Comparison | Overlapping claims (s) | Replay (s) | Other (s) | Total (s) |
| ---: | --- | ---: | ---: | ---: | ---: |
| 36,864 | source | 0.026 | 171.6 | 0.090 | 171.7 |
| 36,864 | transfer | 0.021 | 229.4 | 0.099 | 229.5 |
| 44,900 | source | 0.035 | 315.2 | 0.127 | 315.3 |
| 44,900 | transfer | 0.049 | 445.7 | 0.131 | 445.8 |

Times are elapsed seconds from one fresh Node 26.13.1 process per row. The four timed comparisons ran serially on this Mac. Each consumes the same detached input as the earlier cost measurement, including original physical frame boundaries. Each returned `covered`. Source here means one comparison on the complete physical representation. The previous dry-run observer also repeated that comparison when constructing a combined-source verdict. The transfer comparison tests the replacement against the old saved frames, old originals and new surviving originals. It has just one saved frame, the candidate snapshot. [Earlier measurement and fixture sizes](../questions/design-answers.md)

**Inside replay.** Forking and full-state equality together took 92.9–93.4% of replay. The following times are included in the replay column above.

| Saved records | Comparison | Forks | Fork (s) | Apply (s) | Equality (s) | Rest of replay (s) |
| ---: | --- | ---: | ---: | ---: | ---: | ---: |
| 36,864 | source | 12,288 | 72.6 | 9.0 | 86.9 | 3.1 |
| 36,864 | transfer | 20,482 | 94.3 | 14.8 | 120.0 | 0.3 |
| 44,900 | source | 18,800 | 133.9 | 15.5 | 159.3 | 6.5 |
| 44,900 | transfer | 32,602 | 178.8 | 29.4 | 237.1 | 0.5 |

The pairwise timer covers the sorted interval traversal and each overlap check. “Other” includes decoding and framing, indexing the claims, collecting deletion evidence for the pairwise pass, and call overhead. Replay includes its own range/index checks, applying the saved inputs, pending checks, and fork/apply/equality/cleanup. The remainder in the replay table includes those steps outside the three timed calls. The counters and timings are in the [raw observations](results.json).

**What I would change.** Keep the raw-claim comparison. Replay the saved frames once and use their integrated document and deletion intervals to prove when applying an original is a no-op. There is already a conservative positive proof under the pinned Yjs semantics. Keep the independent fork/apply/equality path for pending, ambiguous or unsupported cases, including an origin that could split a surrogate pair. A state vector alone cannot prove placement, payload or deletion coverage. [Existing no-op proof](../../../../../src/crdt/yjs.ts) · [Reference](../../../../../test/coverage-identity/reference.ts)

Before replacing the reference, demonstrate why a positive shortcut implies the same per-frame result under the pinned Yjs. Retain exact pending bytes, dependency bookkeeping and deletion checks. Compare all five verdicts and their precedence with the independent reference on generated histories, real owner captures and directed cases covering signed collisions in either order, saved-only observations, missing intervals, GC, both valid anchored headers, malformed framing, split UTF-16 units and pending frames followed by dependency arrival. Re-measure cost on these same cuts. The clean, complete fixtures here do not estimate costs for dense conflicts or pending input. No proposed optimization was implemented or timed. These are comparison-only measurements, excluding storage, crypto and planning. There was no phone measurement, repetition or controlled idle-machine baseline.

## B. What can disappear during ordinary compaction?

**An authenticated protocol original survives ordinary compaction. An observation that exists only in an old content row can lose its meaning. Under the adopted phase 599 rule a compaction guard is still required for that second case.** The ordinary deletion set already protects the physical copies of capsule, signed-envelope and installed-checkpoint evidence. That fact alone does not establish verdict equivalence for a replacement row. A reduction-only check can be introduced independently, but it cannot inspect a raw row that a previous compaction retired. [Adopted rule, “Capture the evidence before combining it”](../../599-coverage-same-identity-design/README.md) · [Phase 602 source and transfer checks](../../602-retention-pre-deletion-design/README.md)

| Where the observation comes from | What the code does |
| --- | --- |
| Normal Account edits and uploads | `accountCapture.persist` writes each update and its source capsule together, in `content` and `outbound`. Rotation flush does the same. Position and retry evidence is also outside `content`. [Capture](../../../../../src/crdt/accountCapture.ts) · [Rotation](../../../../../src/crdt/rotationCapture.ts) · [Store mapping](../../../../../src/crdt/contentRecord.ts) |
| Received updates and subsequent installed history checkpoints | Single/group/range receive saves the writing with a signed receipt in `heads`. History installation saves the verified update with the checkpoint-install record in `heads`; the verifier can reopen it. Neither kind of evidence is in the trim set. [Receive and history installation](../../../../../src/crdt/accountReceive.ts) · [Range group](../../../../../src/crdt/receiveGroup.ts) · [Install verification](../../../../../src/crdt/historyInstall.ts) |
| Local writing carried into the original Account | Promotion replays Local rows and the journal into one genesis snapshot. Handoff keeps the same stores. The v4 activation path flushes bare journal updates and treats earlier writing as included in genesis, without creating a capsule per old frame. Consequently an individual Local insert or delete can still exist only as a physical frame. The v5 conversion explicitly capsules each surviving content frame; earlier compaction may already have combined several. The older local-only Account editor can itself compact before upload activation. [Raw Local journal flush](../../../../../src/crdt/custody.ts) · [Genesis](../../../../../src/crdt/promotionGenesis.ts) · [Handoff](../../../../../src/crdt/promotionHandoff.ts) · [Activation](../../../../../src/crdt/accountUploadActivation.ts) · [Local-only Account editor](../../../../../src/crdt/accountWorkspace.ts) |
| Joined or recovered initial state | `joinedAccount.baseline` reconstructs the initial state from the retained authenticated reading. Installation appends `b.initial` as a bare content row before enabling the spool, and stores subsequent receive events with their receipts. Compaction may retire this exact saved row; it does not remove the marker or its reading. I found no evidence here that deleting this derived row alone destroys an independent protocol original. [Initial state and installation](../../../../../src/crdt/joinedAccount.ts) |
| An earlier merged state row | `contentStore.compact` publishes its merged state into `content` without a source capsule for that new representation. A later ordinary trim can replace that row again. This matters only to the extent that it contains a distinction no surviving observation can establish. With an active retained-baseline pointer the owner returns `retained` without trimming. [Content owner](../../../../../src/crdt/contentStore.ts) · [Baseline pointer](../../../../../src/crdt/localBaselineMetadata.ts) |

**How the distinction is lost.** `compactContent` requires an integrated input, calls pinned `Y.mergeUpdates`, then rechecks the sealed census and deletes precisely the covered `content` keys. Merging can combine separate one-unit delete ranges into one two-unit range. It can also put a once-live insertion and its later deletion in the same observation. The reference treats payloads that were already deleted in *both* observations differently from a conflict with a separately observed live insert. An exact native row-set recheck establishes which rows were replaced. It does not preserve either distinction. The Local worker/window trim also restricts deletion to `content`. [Ordinary trim](../../../../../src/crdt/contentCompaction.ts) · [Local worker commit](../../../../../src/crdt/windowLocalTrim.ts) · [Reference overlap rule](../../../../../test/coverage-identity/reference.ts)

**Five new disposable-owner controls.** Each ran the current storage owner and real signed protocol fixture in fake IndexedDB. Each checked the phase 603 source verdict on both sides of ordinary trim, independently reopened the resulting row, and verified byte-for-byte survival of all `heads` and `outbound` rows and the same recovered originals. “Transfer” gives the merged row access to the old observations. “After” has only the new saved row and surviving originals.

| Input condition | Before | Transfer | After |
| --- | --- | --- | --- |
| One honest Yjs history: initial 📝, two separate half-deletions; live insertion and later lossy snapshot independently retained; both deletion witnesses content-only | covered | covered | unresolved |
| Same, first deletion also in a source capsule | covered | covered | covered |
| Same, second deletion also in a source capsule | covered | covered | covered |
| Bare live `ABC`, later deleted; signed snapshot describes deleted `XYZ` at those clocks | conflict | conflict | covered |
| Same, original live `ABC` also in a source capsule | conflict | conflict | conflict |

The first three use observations from one writer's real Yjs edits. They have no conflicting live claims. The fourth and fifth deliberately introduce a contradiction. In both groups the tested text was empty before and after compaction. Even supplying the already-deleted `ABC` genesis-style snapshot in the conflict control could not substitute for the formerly live insert. This narrows my earlier answer. The five controls demonstrate loss of a distinct **saved** observation while all protocol originals survive. The prior 262 fixtures contained no such failing combination. The new controls supplied bare rows and signed observations at the storage boundary to model mixed pre-capture and captured history. An end-to-end product sequence producing these exact combinations has not been demonstrated. I traced the activation and joined-device paths in source; I did not run the complete promotion or enrollment UI, establish how often these combinations occur naturally, or inspect a user account. [Controls and results](results.json) · [Reproduction](reproduce.md)
