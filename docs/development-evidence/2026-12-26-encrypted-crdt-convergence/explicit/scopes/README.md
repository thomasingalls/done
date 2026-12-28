# Phase 1038 · An independently authorized field stays usable

Patches 0433–0439 · [Multiplayer objective](../multiplayer-amendment.md) · [Initial design](1032-boundary.md) · [Results](results.txt)

**Q opened and remained editable while P's deletion was withheld.** Dana independently replayed Q, saved an offline edit, reopened, exchanged concurrent writing with Carol and converged. The earlier [whole-document gate](../dana/1030-release.md) would have blocked both. The new reader received no P package during that wait.

P initially refused an inventory omitting a registered deletion despite an older authentic witness image. When the evidence came back, P opened showing the competing y, with x still deleted. Carol's late z anchored to x exactly. The unchanged complete and local readers agreed on the structural result. In an integrated split, Q accepted further work after P recovered without a Q rekey or vote.

## What counts as an agreed boundary

For this experiment a deletion can be saved offline and immediately change the local view. A **registration receipt** records a stronger promise for a particular upcoming reader grant. Three out of four designated witnesses have signed that they will include a set of authenticated old records in that field's next decision. Once a witness votes on the grant, it will never make additional registration promises for that parent. An offline, unregistered deletion can still arrive and remove the letter later. It cannot retroactively prevent disclosure.

The membership authority can nominate the transition. Three votes over the exact inventory, interpretation, scope, reader capability and key are required before the honest releasing reader makes any new package. Every registered record must occur in every successful grant, including when Dana never obtains the receipt herself. The receiver checks the grant, votes, proofs, facts and visible openings independently. The committees coordinate at the membership boundary. They do not sequence ordinary edits. Registration itself needs communication. A field without a reachable quorum can have local progress but cannot promise a new private join.

This is conditional on at most one faulty witness position over the lifetime of that field's parent, including resets to older backups. Four test credentials are an explicit modeling choice. They are **not** evidence that today's participants can supply four independent fault domains. One owner restoring a backup containing multiple positions can exceed the bound. The experimental authority cannot substitute a different committee. The initial parent, committee, authority credentials, verifier parameters and independent private channels must already be genuine.

## Findings by phase

| Phase | Result |
|---|---|
| [1032](1032-boundary.md) | Reuse the earlier intersection argument. Separate witness registration from admitting the new reader |
| [1033](1033-votes.md) | One restored witness and one uninformed witness could give only two stale votes. Direct solicitation could still lock the field two against two |
| [1034](1034-two-fields.md) | Q continued through both recoverable P preflight and a forced split. Stale, wrong-scope, misbound and damaged controls refused |
| [1035](1035-limits.md) | Zero acknowledgments, two with one rollback, or three with two rollbacks could all disclose x. Reusing the eventual grant key on a rejected draft exposed x even after the reader refused it |
| [1036](1036-reconsider.md) | A registered omission can prove an earlier vote impossible. All 20 correction schedules succeeded, including 12 with two old votes. Two fully covered competing proposals still stalled |
| [1037](1037-invariant.md) | Lean checked coverage and uniqueness with all historical signatures available and at most one unconstrained position |

The 20 schedules cover every group of three registrants crossed with no fault or one of four restored positions, then removal of the faulty signer. They are neither an exhaustive network model nor probabilities. Progress required delivery of the missing rows and the registration proof to disqualify a previously signed proposal. Permanent censorship, unavailable witnesses or withholding that proof can still prevent P from completing. Reconsideration never treats silence as consent.

## What the experiment leaves open

* **Separation.** The scopes have different roots, edit grants, predecessor identities, committee keys, recipient channels and encryption keys. They have no cross-scope parent, move, dependency or global withdrawal. Combining a common authority across them requires an explicit new argument. Q still depends on its own evidence being available.
* **Metadata and secrets.** The new reader can learn its field's graph, grants, commitments, tombstones and allowed values. Witnesses see structural history to validate it. A relay can observe timing, size and routing. A previous reader can deliberately leak old content. Keep drafts encrypted only with unreleased keys. Key distribution is modeled with pre-provisioned channels, with no confidential transport implementation for the committee calls.
* **Verification.** Earlier proof-of-letter limitations and setup assumptions in [phase 1024](../dana/1024-proof.md) remain. A recipient rejecting a wrong package is defense against an incorrect view. Only sender behavior and the key lifecycle can prevent a premature disclosure. The Lean proof abstracts over authentic signatures, deterministic row names and correct serialized logs. It does not certify the surrounding Scala, durable storage or availability.
* **Cost.** The experiment retains all signed structural rows. Proposals and registrations recheck whole field inventories and the voter keeps row names. This is intentionally a small decision experiment. No constant-space, service, production key-management or device-performance claim. P and Q use ready direct operations. The isolated [gap handling](../dana/1028-isolation.md) remains independent evidence.

**Recommendation.** Keep independent field release and the registration distinction as the candidate. Keep ordinary writing independent of the transition. Treat the committee as an executable safety assumption, pending a practical source of durable coordination. The plaintext behavior includes quorum intersection, field isolation and graph convergence. The encryption-specific result is the separation of decryption capabilities, including protection against early disclosure and the rejected-draft counterexample.

**Next falsifier.** Use two valid invitations for the same recipient and parent with different keys. Drop a reply, restart the inviter and replay both in opposite orders. Test whether a durable invitation identity and resumption can prevent an accidental split. Keep deliberate equivocation as a control. If even two genuinely competing valid transitions must recover automatically, investigate an established agreement protocol scoped to membership. The exclusion evidence here gives no permission to unlock either choice. The separate product question is whether an offline deletion may remain unprotected for new readers until registration.

## Reproduce

Follow the [earlier runner environment](../dana/README.md) with the pinned Scala 2.12.21 and BFT RGA export, Java 27.0.1.1, Go 1.27.5 and Lean 4.26.0-rc2. Use `set -o pipefail` and `bash run.sh | diff -u results.txt -`. The [runner](run.sh) checks the source hash, builds in a temporary directory, runs both Lean files and executes the original `Split` counterexample plus `Votes`, `JoinFields`, `Limits` and `Reconsider`. To repeat one case supply its name. Two fresh setups produced the same recorded lines. The three generated set warnings are the same finite-set caveat as in the earlier reader. Only generated accounts and documents. All previous implementations remain unchanged.
