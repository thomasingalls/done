# Account history management

2026-10-11 clock follow-up: a physical phone was 656–717 ms ahead of the service and repeatedly
received 409 / `unavailable` for history reads while its uploads worked. A +700 ms disposable
reproduction fails before and passes after shortening all history request lifetimes to 30 seconds
inside the unchanged 60-second verifier bound. This newer repair is not deployed. See the
[incident and focused evidence](./performance-experiments/2026-10-11-sync-recovery/README.md).

2026-10-11 follow-up: history reads now restart their existing bounded verification loop when a
later empty-stream or checkpoint-cut capture observes a concurrent append. The original implementation
mistook those snapshot races for `unavailable`, intermittently preventing an already certified second
device from opening. Witness comparisons, full re-verification, four-attempt limits and authority/
integrity refusals remain. See the [reproduction and repair evidence](./performance-experiments/2026-10-11-enrollment-history-race/README.md).
That snapshot-race repair is deployed in `203a0655`; the older deployment chronology below remains historical.

2026-11-28 follow-up (phase 570; not deployed; its security review is pending): publish, admit,
discard and prune no longer start over when an upload lands while they are being verified. An
upload appends decisions to one publisher's ledger and moves that ledger's witness, and nothing
else. The service now commits across it only once it has proved it: the rows past the verified
end are checked by continuing that ledger's census under the same authority, through the exact
current ordinal, commitment and witness, outside the write transaction; inside it, the complete
capture must be exactly the verified view plus the proved rows and witnesses (the authority
header, the publishers by identity, every earlier row in order, every unchanged witness, the
catalog, retained records, the discard row and the sources). A publisher's first decision (a new
stream), any other change, or a ledger still moving after eight proofs (counted so since phase 572)
starts the attempt over as before, at most four times, then `state-changed`. Missing, stale or
mismatched witnesses refuse. Reads keep the exact comparison above. A committed mutation's signed
reply names each publisher's tip as verified, which can be older than at commit; the released
client only checks those heads against the roster. See the [phase 570 record](./development-evidence/2026-11-27-post-release-repair/570-service-history-proved-append/README.md).

2026-11-28 follow-up (phase 572; not deployed; the security review of these fixes is pending):
four fixes to the phase 570 change, three from Codex's security review of it and one from the
coordinating session's own review. Until they land, the phase 570 change is not to be deployed.
(1) A publish, admit, discard or prune checks again, inside its final write transaction and before
any write, that no ledger it relied on is quarantined: the original device's and every publisher
it verified, including one that never published. Quarantine is kept in the service's memory until
it restarts, even after damaged bytes are restored, so the stored bytes the comparison reads cannot
show it. A quarantined ledger refuses `ledger-integrity` and nothing is written. This also refuses
the ordering with no upload at all, where the code before phase 570 committed too; that tightening
is deliberate. (2) An attempt proves at most eight times and, after its last proof, compares once
more, so that proof can commit: at most eight proofs and nine write transactions an attempt, four
attempts. (3) The continued census accepts only a complete census of the same ledger, under the
same authority object. (4) If the append view could not be built, the attempt uses the exact
comparison, as before phase 570; no capture can produce that case today. Reads already check
quarantine at their commit and are unchanged. See the [phase 572 record](./development-evidence/2026-11-27-post-release-repair/572-service-history-review-fixes/README.md).

2026-11-28 follow-up (phase 571; not released): a new history snapshot holds exactly what the
service accepted up to its signed cuts, on top of the previous admitted snapshot and the handoff
sources it names. Create builds it from the independent accepted replay alone and no longer reads
this device's own saved writing; that writing stays on the device and uploads as usual. The
verifying device still refuses a proposal that omits accepted writing, and now also one whose state
differs from its own replay (`sameDocState`: the same insertions and deletions and the same content
under them; content deleted on both sides is not compared). That refusal has its own code and
sentence (`history-unaccepted-writing`). Snapshots admitted before stay valid and a snapshot built
on one inherits what it holds. The add-a-device handoff still merges the source device's own
document. Sections below that describe owners adding local originals to a snapshot, or
snapshot-only writing surviving the loss of every device, describe snapshots made before this
change. A finding first reported with this phase, that recovering a never-paired account lost
accepted writing, came from the test's own timing (investigation 571j); what is real is a separate
receiving refusal on such a recovered device, in the release too (HIST-RECOVERED-EPOCH2-RECEIVE in
the backlog). See the [phase 571 record](./development-evidence/2026-11-27-post-release-repair/571-exact-history-snapshots/README.md).

2026-12-26 follow-up (phase 884; not released): creating and verifying a snapshot now refuse an
accepted history in which two originals describe different writing under one Yjs identifier. The
cold replay both share (`readHistorySource`) compares each original with its own copy of every
earlier distinct claim before applying it (rewritten in phase 886, because the rebuilt document can
hold less than it was given). Until now it kept the one it met first, so the two devices agreed, and pruning
then removed the only evidence. The refusal has its own code (`history-identity-conflict`) and uses
the approved contradiction sentence. Automatic history stops for the session and shows it.
Difference the retained content cannot settle is not a contradiction. The add-a-device handoff
replays the same way and opts out (`acceptContradictions`): it replaces nothing at the service, and
a refusal would keep a person from adding a device. A device without this change still proposes and
verifies as before, so where creating and verifying are done by two devices, one updated device that
replays the originals is enough to stop a new snapshot. **An update does not cover earlier work:** a
saved proposal or signed admission is resumed without a replay, a replay starts from the latest
snapshot and never reads what it covers. So a prune looks for itself (phase 887): right before it is
sent, by hand or automatically, the device reads every upload the service still has and compares them
with each other and with the latest snapshot. A contradiction refuses with the same code and sends
nothing. A failed read is retried like the prune. Uploads under a generation key the device never had
are linked and passed over. Stored progress is unchanged.
Phase 889 adds one signed history request, `retained`, with the same payload as a prune. The answer
names, for each publisher in the order of `heads`, the last upload a prune removed and its link
(`removed`; position 0 when none was). The reading starts there and goes to the signed `heads`, then
once more to the heads signed after it. Each slice of an automatic prune asks again and compares only
what is new, from memory that the owner drops when the prune ends. A read answered `unavailable` never
counts as a removed upload. A service without the request refuses it as malformed, and then no prune is
sent, so **the service is updated before the app**. See the [phase 889 record](./development-evidence/2026-12-26-encrypted-crdt-convergence/hold/889-review.md), the
[phase 887 record](./development-evidence/2026-12-26-encrypted-crdt-convergence/hold/887-before-pruning.md), the [phase 886 record](./development-evidence/2026-12-26-encrypted-crdt-convergence/hold/886-review.md) and the
[phase 884 record](./development-evidence/2026-12-26-encrypted-crdt-convergence/hold/884-snapshot-check.md).

2026-10-09. Bounded product implementation, with unsigned intermediate commits authorized.
Release validation remains paused until after a version is published and the operator resumes it.
The retained :8443 installation now serves `95433108`, schema 26. The personal history walkthrough is deferred.

## Contract and sequence

Before this phase, the retained schema-24 installation stored every accepted envelope and reconstructed recovery from genesis,
all handoff snapshots and every publisher stream. Repeated membership changes work, but they do
not provide general history retention. Existing acceptance ledgers also authenticate refusal/retry
history: deleting their rows as though they were merely ciphertext would break those guarantees.

Implement in this order:

1. Repeatable checkpoint proposal and semantic admission, independent of enrollment. Bind the full
   publisher cut vector (including finalized publishers), current membership, generation and exact
   previous checkpoint. Recompute both Yjs insertion and deletion coverage after decrypting. A sole
   eligible device may self-admit; with another eligible device, a different device must admit.
2. Durable service exchange and client preparation/retry. Serialize advancement against the admitted
   parent, preserve exact retries after lost replies, and recheck current authority at commit. A
   pending proposal must not block editing or membership changes.
3. Reader installation and recovery from the new baseline plus its suffix. Commit content and the
   accepted-head baseline together; preserve local unaccepted originals and refuse unresolved
   dependencies. Exercise an offline returning device and lost-device recovery.
4. Retention and pruning only after those readers work. Keep at least two admitted checkpoints and
   every suffix needed by either. Separate retained decision evidence from removable ciphertext;
   neither a producer signature nor a largest sequence number is permission to delete history.

These follow [row 7](./selections/row-7-checkpoint.md). Generation-key retirement, destructive Yjs
compaction/attribution retirement, public deployment and release qualification remain separate.
No historical key is dropped in this phase. The existing snapshot/output bounds remain explicit
until the reader path has been changed and exercised; publishing a larger carrier alone does not
remove the application's activation limit.

## Current increment

The development build now supports explicit snapshot creation/admission, recovery and handoff readers,
ordered native installation with authenticated receive cuts, and explicit covered-history pruning.
Pruning retains the latest two admitted snapshots and every suffix needed by either, preserves full
refusal evidence and all decision rows, and replaces eligible ciphertext with authenticated compact
records. Older snapshot completion receipts preserve exact retries after lost replies. Both returning
editor and lost-device recovery checks pass after actual service pruning.

Schema 26 requires an explicit offline upgrade from schemas 24/25. The retained :8443 service now runs
build `95433108`, schema 26, after the verified offline upgrade recorded below. The operator deferred
the personal history walkthrough; publication preparation is next.
Automatic cadence, key retirement, local baseline replacement/ledger trimming, output-bound expansion,
SQLite file shrinking/backup retention and release qualification remain separate. The upgrade did not
create snapshots or prune personal history; those remain explicit authenticated actions.

## Checkpoint primitive checkpoint

`history-checkpoint` v1 is a separate, closed carrier; existing genesis, enrollment and recovery
encodings remain unchanged. Its signed metadata binds the membership head, lineage, generation,
producer, monotonically numbered checkpoint parent, complete publisher cuts, ciphertext digest,
and separate insertion/deletion coverage. Fresh salt/nonce derive a per-snapshot encryption key.
`history-checkpoint-admission` v1 binds the complete proposal hash and rederived coverage under the
certified admitting credential. Eligibility comes from verified membership, including early
single-device accounts. Finalized publisher cuts cannot advance or disappear.

The content helpers capture their inputs before asynchronous work, refuse pending dependencies,
reopen their own ciphertext, and require the admitter's independent accepted replay to be contained
in the snapshot (since phase 571, to equal it). They do not authenticate how the owner obtained that replay/cut pair; the upcoming
native owner must derive it from verified durable state and accepted streams. They grant no install
or trim permission. Six focused tests pass, including genuinely signed false coverage, both
self-admission flag directions, deletions, missing accepted content and finalized publishers.
TypeScript, scoped lint/format and diff checks pass.

## Durable service exchange checkpoint

Schema 25 adds a signed catalog and immutable checkpoint/admission records. Schema 24 requires an
explicit offline upgrade; the retained development service remains schema 24 until a backed-up switch.
The catalog distinguishes latest, previous and one pending proposal. Admission advances it atomically
against the exact parent. Publication does not block ordinary writes; proposed cuts are verified
prefixes of complete authenticated ledgers, so later accepted edits remain suffixes. Missing catalog,
checkpoint or ledger evidence refuses rather than reconstructing a plausible replacement. Since
phase 570 a publish, admit, discard or prune commits across such later edits only once it has
proved them, and restarts on any other change (2026-11-28 follow-up above).

`/account/history/v1/checkpoint` requires a remembered session's workspace grant and the current
certified device signature. Requests are nonce-bound and short-lived; responses and catalog pointers
are signed by the pinned service. Retrying an already retained proposal/admission returns its exact
bytes without advancing the catalog again or emitting another notification. Stale pending proposals
cannot be admitted after membership changes; a current device can discard such a proposal and rebuild.
Historical admitted checkpoints are verified against their actual historical membership.

Ten focused service checks pass, including precommit rollback, lost committed replies and restart for
both publication and admission, false prefixes, damaged catalog/records, competing proposals, authority
changes, transaction-time grant refusal and HTTP session enforcement. Thirteen affected schema tests
pass across retained predecessor versions, plus a service rotation case that changes admission
eligibility while keeping the removed publisher's accepted ciphertext. The first schema-24 fixture
closed its database twice; it now upgrades a separate backup. One legacy expected-version assertion
also needed updating to 25. TypeScript and scoped lint/format/diff checks pass.

The operator chose an explicit Account-menu action for the initial usable flow. Automatic cadence
remains off until maintenance cost is observed. Native preparation/progress, the menu flow, baseline
installation and pruning still follow; this service archive alone does not reduce retained history.

## Client attempt checkpoint

The serial client coordinator saves and cold-reads exact proposal/admission bytes before sending;
network requests receive fresh nonces/lifetimes on retry. It pins the authenticated catalog sequence
and refuses rollback or same-sequence fork. Inspection never prepares another snapshot. A lost reply
can be reconciled even if a different eligible admitter won. Membership changes preserve the stale
attempt for explicit cancellation; they do not silently rebuild it.

Cancellation exposed a service gap: forgetting an unpublished proposal locally allowed a delayed
request to recreate it. Schema 25 now retains a signed cancellation tombstone scoped to the requesting
credential and proposal hash. The client saves cancellation intent before sending and resumes that
operation after a lost reply. A different proposal can reuse the cancelled, unadmitted sequence.
Existing admitted records are not removed. This remains an undeployed schema-25 increment.

Seven focused client checks pass against the real service and crypto helpers, including lost replies,
failed storage, wrong-owner progress, untrusted replies, signed catalog rollback, async owner change,
stale cancellation and delayed publication. The ten service and thirteen predecessor-upgrade checks
pass again. The coordinator's test persistence is deliberately an owner seam; native custody, source
replay and the Account-menu integration remain next, followed by installation/readers and retention.

## Native progress custody checkpoint

A separate encrypted `history` field now holds checkpoint progress in the authenticated custody
record. It shares the durable seal reservation counter but has a distinct encryption domain; it
cannot install/release generation keys or change enrollment/rotation progress. Original and joined
accounts use the same slot-owned compare-and-replace adapter. Existing custody MAC/marker updates
remain atomic. Older parsers fail closed on the new field. Scoped Local clear already deletes this
record, so history progress does not add an unclassified database to clear.

The focused packaged two-browser test passes for both owner kinds: save/reopen, interrupted save
after reservation, no nonce reuse, wrong-owner/stale compare-and-replace refusal, preservation of
prior enrollment, and subsequent two-way editing. The first probe compared its pre-parser object
against normalized JSON with different key order; it now compares the saved normalized value. One
later rerun timed out during the existing device-pairing setup, before the history assertions; the
unchanged rerun passed in 21.8 seconds. The custody metadata tests also cover field removal, ciphertext
mutation and malformed reservation/framing. TypeScript, build and scoped static checks pass.

The next source adapter must authenticate every retained enrollment/recovery snapshot as well as
accepted streams. It must also fence a handoff snapshot published between preparation and admission.
No menu action, baseline installation or pruning is enabled by the custody adapter itself.

## Handoff source inventory checkpoint

Checkpoint signatures and AEAD now bind the exact ordered inventory of retained handoff snapshots.
A subsequent checkpoint must preserve every previously covered source reference. The session-scoped
exchange can return one requested source, bound to the signed request/catalog and its inventory hash.
Both initial publication and admission compare the proposal's inventory to a fresh service census;
a late handoff publication forces explicit cancellation/rebuild instead of silently omitting writing.
Exact retries of already admitted records remain readable after later source changes.

This extends the still-undeployed history carrier; existing genesis/enrollment/recovery carriers are
unchanged. A real service test publishes an original handoff between history proposal and admission,
observes refusal, then rebuilds successfully and continues through rotation. Additional primitive
checks bind inventory to ciphertext and forbid dropping a covered handoff. The bounded browser
transport checks the pinned service, signed actor/request scope, stream bounds, truncation, forgery
and cancellation; scoped access now recognizes the history route.

Seven primitive, seven retained-client, two browser-transport, ten service and one real handoff-race/
rotation checks pass. Native cold replay of these sources and Account-menu wiring are still next;
source inventory alone is not evidence of plaintext coverage, installation or safe pruning.

## Cold replay primitive checkpoint

The cold history source now verifies its actual membership timeline, admitted baseline (or genesis),
every newly covered handoff ciphertext and every accepted stream prefix through the requested cuts.
It returns plaintext only after complete Yjs integration and actor validation. Removed publishers and
deletions remain part of the replay. A subsequent admitted history checkpoint permits replaying only
its suffix and newly covered handoffs; it does not permit ignoring unaccepted local originals.
Owners will add those originals only after this independent accepted-source pass succeeds (until
phase 571; since then no owner adds local originals to a history snapshot).

The reader retains explicit event/byte bounds and erases temporary key/plain buffers on failure.
Four focused source checks pass, including handoff-only writing, finalized publisher updates,
baseline reuse, an epoch-one single-device suffix, unavailable/false/incomplete sources, missing
openers, substitution and cancellation. The fixture now injects the same bundled Yjs implementation
instead of loading two copies. Sixty-seven affected inbound checks and the existing replacement-source
checks pass. TypeScript and scoped static checks pass.

This is a cold content primitive, not the native Account-menu owner. With no admitted history
baseline, it currently requires the genesis opener; recovered/replacement devices that lack it need
their verified installed-baseline adapter. Likewise, a history checkpoint from a generation this
device never held needs the later membership/checkpoint handoff integration. These cases refuse and
retain all source material. Native owner composition must settle those routes before exposing the
maintenance action. Installation, recovery reader cutover and actual pruning remain unimplemented;
none of the new checkpoints yet authorizes deleting accepted ciphertext or generation keys.

## Native owner and explicit menu checkpoint

The Account menu now exposes explicit history inspection, creation, peer verification, exact resume
and cancellation in the development build. The owner holds the actual slot permit, obtains installed
keys and the verified membership timeline, independently retrieves the prior snapshot's admission,
replays accepted writing and retained handoffs, and adds authenticated journal-inclusive local writing
(until phase 571; since then it adds nothing to the replay).
The admitting device performs its own accepted-source replay. No editor document or UI-supplied key,
publisher cut, membership credential or installation claim enters that preparation.

Progress writes refresh the active editor's custody fence only for the authenticated history field
and its shared nonce reservations. Any unrelated authority/custody change closes the owner. The
original replacement/wrapping paths keep their certified-baseline prerequisites; early sole-device
accounts gain a verified history route without changing their stored spool authority.

Disposable packaged-app checks cover repeated sole-device snapshots, an actually committed publication
with its reply lost, lock/reopen/exact resume, independent two-device admission in both directions,
and later editing/delivery. The second two-device verification exceeded Playwright's default five-second
assertion window twice; a diagnostic rerun allowed fifteen seconds (individual HTTP requests already
have ten-second deadlines) and completed. The final observation was 7,167 ms and recorded HTTP 429 backoff/retry; no timeout
or service rate limit was loosened in the application. This is functional evidence, not a latency-gate pass or a
claim about an automatic maintenance cadence. The final check retains request-path/status/timing-only
evidence. Existing membership custody and replacement-source regressions are checked alongside it.

The screen explicitly says space reclamation is not enabled. Devices without the required historical
openers still refuse source preparation; current-generation replacement/recovery baselines need the
next adapter. Recovery must consume admitted history snapshots, including originals not separately
uploaded as updates, before deployment. Atomic reader installation and witnessed-evidence retention/
pruning follow that reader work. The personal installation remains build `34035330` / schema 24.

## Recovery reader checkpoint

Lost-device recovery now requests the latest admitted history checkpoint through its existing fresh
passkey/recovery-code bootstrap. The bounded response contains the exact proposal and admission;
service and client verify historical membership, identity and admission. The client cold-opens that
snapshot, skips its authenticated accepted prefixes and covered handoffs, then merges the suffix and
new handoffs. Pending proposals are not recovery baselines. Snapshot-only originals and deletions
therefore survive loss of all devices without needing separate update uploads. (Since phase 571 this
holds only for snapshots admitted before that change; a new snapshot holds no snapshot-only writing.)

The recovery preparation fence now includes the retained history catalog and admitted records. A
changed snapshot requires fresh preparation. Recovery intents additionally sign the exact history
checkpoint used, and commit checks it against the frozen archive. This closes an old-client gap:
a correctly signed recovery that omits existing admitted history must refuse rather than silently
revert to a genesis-only replay. Existing intents without a history field remain readable, and a
new commit without it remains possible when no admitted history exists. The resulting recovery
successor carries that reference for subsequent baseline work.

Twenty-seven focused history/recovery/read/commit/source checks pass. A final ten-case run repeats
the four new history cases alongside six recovery-transition checks. The packaged never-paired
recovery walkthrough now blocks ordinary update uploads, records a snapshot-only edit, verifies the
accepted-row count did not increase, recovers that writing, and admits a subsequent device that also
receives it. It passed after repairing a refactor regression: the original-device minimum epoch guard
must not reject a recovered sole device at epoch two. Build, TypeScript and scoped lint/diff checks pass.

Still open: maintenance using only a replacement/recovered device's current-generation baseline;
atomic adoption of admitted history into normal local receive/startup; later membership handoffs;
retention/pruning of ciphertext while preserving witnessed decision evidence and two checkpoint
suffixes. Recovery and activation output limits remain unchanged; this reader increment does not
claim to remove the existing 4 MiB recovery/activation output limit. No generation keys or history
have been deleted. The retained service is still unchanged and release qualification remains paused.

## Current-key recovered-owner checkpoint

Recovery intents now sign the exact handoff source inventory reconstructed during recovery. The service
compares it with the actual retained inventory under the existing preparation/commit fence; omitting or
substituting a source refuses before membership changes. Legacy intents remain verifiable, but a baseline
without explicit coverage cannot authorize the new replay shortcut. Reference parsing is separate from
payload parsing to avoid a membership/checkpoint module-initialization cycle found by the focused checks.

Native history preparation can cold-open an installed recovery baseline using only its available key,
prove that it covers the exact previous admitted history checkpoint, retain every signed source and
accepted cut, and replay only the later suffix. It also covers the recovery snapshot itself, which is a
retained source. This is a cold preparation adapter, not local baseline replacement or deletion permission.

Twenty-six focused history-source/recovery/transition checks pass. The added case covers with/without
prior history, snapshot-only originals, new-generation accepted edits/deletions, refusal of missing or
substituted coverage, and a further recovery. The packaged never-paired recovery walkthrough now creates
snapshot 2 from the recovered device before admitting another device; it passes in 24.1 s. The first new
source fixture used a synthetic clock for the real inbound service, which intentionally uses wall time;
correcting that fixture made the existing request freshness check pass. Typecheck, scoped lint/format,
affected inbound checks and build pass. Evidence is retained in the development log.

Next: carry admitted history into subsequent membership handoffs and support current-key replacement
baselines, then ordinary reader installation and safe retained-history pruning. The live `34035330`
installation, schema 24, all existing ciphertext and generation keys remain unchanged. No release
qualification or generalized fault campaign was resumed.

## History-aware replacement handoff checkpoint

The native replacement producer now reconstructs the admitted history baseline, exact accepted suffix
and retained handoffs before adding its own authenticated local originals. A new optional, signed and
AEAD-bound field records the prior history hash and exact source inventory in the replacement carrier.
The service compares that coverage with the admitted archive and actual source rows before first
publication, fences both at commit, and refuses an older client that omits an admitted history baseline.
An immutable, already-published snapshot still resolves byte-for-byte after lost replies and later
history advancement. A known history-change refusal before publication durably clears only the unsent
snapshot so retry can rebuild it; uncertain replies retain the exact proposal, and a delivery already
saved can never be rebound to different content. The approval/code ceremony is preserved.

An installed replacement can use that baseline for later history preparation using its current key
only. The adapter checks the actual membership certification's snapshot hash and recipient admission,
previous history hash/cuts and full covered source inventory; it does not accept a detached signature
as evidence of installation. Legacy carriers remain readable but cannot assert this new shortcut
without explicit coverage. Legacy slots lacking it may require refresh from a suitable survivor; no
such migration is silently performed by maintenance.

Fourteen focused parser/crypto/source cases, two publication-service cases and eight retained-handoff
coordinator cases pass. The publication case covers omission, stale preparation, source omission and
lost committed replies/restart. The native recovery custody case passes with the new history exchange.
Both packaged recovery/lifecycle cases pass. The final expanded case creates history from an actual
replacement slot with no generation-one key, obtains independent peer admission, then rotates/removes
that device and recovers writing held only in its history snapshot (1.3 min). The peer was checked not
to have received that blocked-upload edit in its ordinary editor. Static checks and final build pass.
The new service fixture initially used wall-time expiry against its synthetic service clock; that
fixture was corrected without changing protocol request freshness rules.

This closes current-key replacement preparation, not normal reader baseline installation. Ordinary
startup/receive and generation-one later-enrollment reading still need installation of admitted history
plus suffix. A history baseline whose accepted cuts exceed an already fixed enrollment admission cut
still refuses: it cannot be relabelled as covering an earlier cut. Safe pruning, bounded reader/output
size work and live upgrade remain open. No ciphertext/key is deleted and the retained service is unchanged.


### 2026-10-09 — Additive reader-installation ledger

A new encrypted `heads` event retains the admitted checkpoint and its exact admission, bound to
this local root, workspace, reader and installation epoch. It shares the existing completeness
witness with outbound/delivery/inbound events. Cold replay verifies actual historical membership,
signatures, decryption and full insertion/deletion coverage against durable content. Missing content,
wrong scope, non-advancing sequence and an inconsistent immediate parent refuse. The verified
membership timeline retains its historical branded states; input capture precedes all async work.

This is deliberately additive: it does not advance receive prefixes, establish outbound acceptance,
replace the original custody root or authorize pruning. Sequence gaps can be merged as admitted
content without making an ancestry/deletion claim. The current 4 MiB atomic admission limit applies
to the combined plaintext update and proof, with refusal before writes. Larger installation and
baseline/suffix skipping remain separate work. No active native installation entry point in this
foundation commit; ordered receive integration follows.

Focused checks: four new installation cases plus seven checkpoint and fifteen affected membership/
successor cases pass (26 total), including mutable-input capture, local originals, compacted content,
missing-content refusal and historical certification. TypeScript and scoped formatting/lint pass.
Evidence is in `development-evidence/2026-10-09-account-history.log`. No live change or release campaign.


### 2026-10-09 — Ordered editor installation and offline reopening

Ordinary composed editors check a signed catalog after their inbound catch-up pass; service hints and
idle repair reuse the existing scheduler. The new `read: catalog` selector authenticates pointers
without returning snapshot ciphertext. Only a new admitted pointer triggers a full read. A missing or
changed latest pointer cannot overwrite the installed sequence/hash. Catalog and latest responses are
request-bound; a competing installed membership makes the in-flight read retry against fresh authority.
A recovery/replacement's already-authenticated, explicitly covered history hash avoids attempting to
open that inherited snapshot with an unavailable historical key.

The exact proof enters the existing ordered admission FIFO. The native owner decrypts/validates it,
commits its update, evidence and completeness witness in one strict IndexedDB transaction, cold-checks
the new state, then promotes the update into the editor. Local journal/originals and all prior decision
records remain intact. Failures before commit publish nothing; a failure after durable commit closes
the owner so reopening is the only continuation. No snapshot is captured as a new local edit. The
existing combined 4 MiB admission bound now reports the receive-size halt; it has not been increased.
Network interruption is retryable, whereas invalid authenticated evidence remains a refusal.

*Amended 2026-11-29 (phase 591), awaiting the operator, who approves it by committing that phase's
patch.* An installation that does not make a reduction due no longer enters the ordered admission
FIFO for its whole length. It is validated, committed and cold-checked in one storage task while
the page keeps taking input, and enters the FIFO only for the final promotion, as a receipt does.
The order stated above (validate, commit, cold-check, promote) is unchanged. An installation that
would make a reduction due enters the FIFO first, as before. See the amendment of the same date in
[the prepared-handoff design](account-prepared-remote-handoff-design.md).

Focused evidence:
- Six installation cases pass, including input/key capture before awaits and a real encrypted snapshot
  whose proof fits but whose combined plaintext/proof exceeds the native bound.
- Thirteen service/HTTP cases pass, including catalog selection and unchanged history retention; the
  final two transport cases separately verify abort classification and forged-reply refusal.
- The sole-device packaged case passes. The expanded two-device case passes (1.1 min): both ordinary
  uploads are blocked, one device proposes snapshot-only writing, the other independently admits it,
  and a fault aborts the actual content+heads transaction after its content add. The editor does not
  receive the snapshot; reopening retries successfully, preserves the second device's independent
  unsent original, then opens both offline. Restored uploads and another snapshot/peer admission pass.
- The packaged recovery/replacement/rotation walkthrough passes (1.5 min), now positively requiring
  snapshot-only writing in the ordinary recovered editor before removal/rotation and recovery again.
- TypeScript, scoped format/lint and production bundling pass. An initial later snapshot action exceeded
  the old 5 s assertion; the focused test uses the existing 15 s allowance for history actions. Catalog
  checks were also moved out of per-update processing to the end of catch-up. This is functional
  evidence, not a performance qualification.

This closes **additive** editor installation. It does not yet establish a new receive starting cut,
skip old acceptance records, migrate the remaining generation-one handoff reader, widen activation/
recovery output limits, reclaim service or local history, retire keys, or prune Yjs/attribution state.
Next: authenticated receive-cut/suffix installation and the remaining handoff reader, then exact
retention/pruning while preserving two admitted checkpoints and needed suffixes. Live build `34035330`
and schema 24 remain untouched; schema 25/history UI are still undeployed. Release validation remains
paused. Unsigned intermediate commit.


### 2026-10-09 — Authenticated receive starting points

New `history-install/v2` events commit snapshot content and its receive starting cuts together under
one native witness. Cold replay preserves existing receipts and later suffixes, rejects overlapping
link conflicts, and verifies this device's skipped prefix against the exact locally retained upload
attempts that existed at installation. Upload acknowledgements/refusals remain independently verified;
checkpoint installation never creates an outbound acceptance or removes an unsent original. Since
phase 571 this is what keeps a producer's unsent writing: its own snapshot no longer carries it.

Version-one additive events keep their original semantics. An existing v1 installation can append a
v2 installation for the same authenticated checkpoint exactly once; it is not silently reinterpreted.
New reads cannot request positions below their installed starting point. The receive loop checks for
new snapshots before trying older suffixes, with throttled catalog repair and immediate checks after
service hints/authority refresh. This order is necessary for a returning device after future pruning.

Seven focused installation cases pass, including peer cursor advancement, preservation of later
receipts, overlapping fork/missing-self-stream refusal and v1-to-v2 upgrade. Both packaged history
checks pass (1.2 min), retaining the actual IndexedDB abort/retry, offline reopening, original edits
and repeated peer admission. TypeScript and production build pass. No deletion or live switch.
The remaining handoff reader and retention/pruning follow in this authorized sequence.


### 2026-10-09 — History-aware generation-one handoff readers

Fresh later-device admissions now use the certified snapshot handoff at the existing generation,
including generation one. The snapshot includes admitted history, exact admission cuts and retained
handoff sources. It does not rotate a key or alter the comparison ceremony. Already-saved version-two
deliveries remain byte-for-byte resumable, including a joining client upgraded before reading them.

Original and retained generation-one readers keep their original binding and receipts, authenticate
an admitted historical snapshot, and start suffix reads at its cuts. Cold replay verifies older
receipts independently and requires their writing to be contained in the baseline; it emits only
post-cut receipts into the native ledger. A newer snapshot must preserve prior snapshot content and
cuts. Interrupted progress writes leave the preceding factor-sealed tuple available. Native activation
and offline reopening rederive the baseline; the existing 4 MiB output bound remains.

The three-device check exposed an existing membership-boundary defect after sole-device upload:
later adoption assumed every original ledger event was minted at epoch three. The verifier now
preserves the witnessed epoch-one/two boundaries through later adoption and rotation. Directed tests
refuse missing, changed and reordered early witnesses. The initial failing browser run is retained
as diagnostic evidence; temporary error-message instrumentation was removed.

Focused handoff/parser/crypto/reader and membership-boundary checks pass. The saved-reader case covers
an interrupted snapshot save, old receipts, a further checkpoint and a later suffix. Both packaged
checks pass (2.1 min): a third device receives snapshot-only writing and all three edit/reopen; a first
joining device consumes a sole-device history baseline and reopens offline. The three-device run
observed substantial HTTP 429 backoff but completed; this is functional evidence, not a latency claim.
Static checks and production bundling pass. Safe pruning follows; no service ciphertext, keys or live
state have been changed. Live build `34035330`, schema 24 and paused release validation are unchanged.


### 2026-10-09 — Explicit covered service-history pruning

The signed maintenance request names the exact latest/previous snapshot pair. The service verifies
both admissions against historical membership, their ancestry, all publisher decision chains and the
actual accepted cuts before preparing any removal. The commit compares the complete captured state
and rechecks the live workspace grant; stale authority, a changed snapshot pair or lost authorization
refuses. (Since phase 570 that state may differ only by uploads the prune has proved; they convert
nothing, because every accepted position they add lies above the verified tips and so above the
older snapshot's cut.) Publication, admission and pruning remain explicit Account-menu actions.

For accepted positions covered by the older retained snapshot, ciphertext is replaced by a bounded,
service-signed conversion record. It retains the publisher's envelope/header and submission signatures,
original wire/response hashes, refusal-parent identity and precise workspace/publisher/ordinal scope.
The original hash feeds the unchanged ledger witness, so deleting/reordering decisions, changing a
signature or dropping an issued refusal remains detectable. Refusal rows and response bytes remain
intact. Exact original upload retries still return the original decision. Reads below the removed
prefix refuse rather than returning an empty or discontinuous suffix.

Older admitted snapshots retain signed completion receipts and their original admissions; exactly the
latest two admitted snapshot ciphertexts (and any pending proposal) remain. A delayed publication retry
supplies its own exact ciphertext and is verified against its completion receipt. An admission retry
can receive a request-bound completion acknowledgement without old ciphertext; the client verifies
that admission against its own retained snapshot before clearing progress. This does not turn a
completion receipt into a readable baseline. Native source/handoff ciphertext and generation keys
are retained. Ledger metadata still grows with decisions; pruning is not forensic erasure or a
promise that the SQLite file immediately shrinks.

Schema 26 explicitly excludes older writers before these new carriers can be used. Schemas 24 and 25
require the existing offline backup/upgrade operation. The live schema-24 installation was untouched.

Focused evidence: 30 service/client/HTTP checks pass, including deletion boundaries, retained suffixes,
refusal-parent completeness, restart after before/after-commit interruption, changed compact records,
revoked commit authorization, explicit upgrade, old snapshot retries and uncertain prune replies.
The returning-editor browser check passes (42.2 s): its normal catalog reader is held back while
explicit peer admission completes; after physical SQL carrier replacement it installs the admitted
cut, retains an unsent original, receives new writing and reopens offline. The never-paired recovery
walkthrough also passes after actual pruning, then creates a further current-key snapshot and admits
another device. An initial returning-editor run timed out in the shared unbounded service-worker
setup wait, before pruning; that wait now has a bounded activation assertion and preserves the original
failure during cleanup. Its focused rerun passed. This is not a diagnosis or fix of an application
service-worker defect, and release validation was not resumed. Typecheck, scoped lint and production
build pass. Evidence is retained in the development log. Unsigned stage.


### 2026-10-09 — Retained-service upgrade and publication handoff

The operator authorized the upgrade, deferred the personal history-management walkthrough, and kept
release validation paused until after a version is published. Verified the two existing process identities,
stopped them gracefully and observed release of the retained-state lock. The existing offline upgrader
created `.dev/account-enrollment-tailnet/backups/schema-24-AmOFlk` before moving schema 24 to 26.
Backup row hashes match the stopped source. All 69 existing rows in 28 account tables and the authority
row are unchanged after migration and restart. Integrity checks pass with no foreign-key violations;
the original pin and operator key match the backup. Three empty history tables were added.

The packaged artifact is frozen at `.dev/account-enrollment-tailnet/builds/95433108`. The API and app
run independently on loopback 53220/53219 behind the unchanged `https://mbp.tail0e0d4.ts.net:8443/`.
Actual-origin checks verified all 34 precache URLs and exact worker bytes, app/deep-link shells,
session configuration, refusal of unauthenticated history/content requests, and private-path exclusion.
No personal writing was opened and no history maintenance was invoked. Existing browser caches
activate the new build through the normal waiting-worker policy; personal browser uptake was not tested.

Local operation records are `history-upgrade-plan.json`, `history-upgrade-result.json`,
`history-build.json` and `history-runtime.json` under the retained state directory. Runtime logs:
`/tmp/done-account-service-95433108.log` and `/tmp/done-account-app-95433108.log`. The backup belongs
to the previous schema and must be treated as a complete account/authority/identity set. An older
binary must not open the upgraded database, and restoring this backup after new accepted work would
require explicit reconciliation rather than silently discarding that work.

Next is the first-publication hosting/operations design: public origin and passkey RP identity,
retained-account disposition, durable process/data ownership, HTTPS/proxy streaming, service-secret
custody, backup/restore and application/schema update procedure. Multi-instance Redis fanout is not
part of this upgrade. The account lifecycle implementation is usable within its documented limits;
this serving check does not claim public production readiness or release qualification.
