> Filed by the coordinating session at the review of phase 569, as it was written on 2026-11-28 and given to the reviewer; unchanged below the line. The operator had asked "Would it be worthwhile to get a review on the plan before coding?" and then "Go ahead and write it now. Point me at the files and I'll pass the location to codex". The files it says are "beside this file" were session scratch: `investigation-569i.md` is `investigation.md` in this folder, the two prototypes are `plan-review-evidence/prototype-service-narrowed-check.diff.txt` and `prototype-out-of-queue.diff.txt`, and the source copies in `at-5dcce8a60/` are the named files at commit `5dcce8a60`. Its question 2.2 rests on a wrong premise, as the review says: `authority.check` re-reads the custody inventory on every check.

---

# Plan review: keeping sync running during service-history work

Written 2026-11-28 by the coordinating Claude session for an independent reviewer.

## What this is

A request to review a design before its code is written. The design's safety rests on two claims. Each is a statement about code that exists today, so each can be confirmed or refuted now, with file and line. Everything else in the plan is out of scope here.

Nobody has checked these two claims except the investigation that proposed them. That is why this review is being asked for.

## Where to read

- Repository `done`, commit `5dcce8a60` on branch `claude/history-size-and-sending`. The branch is three commits ahead of `origin/main` and is not pushed.
- A builder is editing the worktree `/Users/thomasingalls/Code/done/.claude/worktrees/l2-onboarding-863db1` right now, so files under `src/crdt/` there are in flux. Read at the commit (`git show 5dcce8a60:<path>`), or use the copies in `at-5dcce8a60/` beside this file. **Every line number below is a line in those copies.** Please change nothing in that worktree; any probe belongs outside it and outside `test/`.
- `investigation-569i.md`, beside this file: the design investigation. Sections 2 to 5 and 8 matter. Its lab timings were taken on a desktop and have not been re-run by anyone.
- `prototype-service-narrowed-check.diff` and `prototype-out-of-queue.diff`, beside this file: lab prototypes against an older base, with temporary instrumentation. They show intent. They are not the code that will ship.

Copies in `at-5dcce8a60/`:

| Copy | Path at the commit |
|---|---|
| `service-historyCheckpoint.ts.txt` | `account-service/historyCheckpoint.ts` |
| `service-delivery.ts.txt`, `service-rotation.ts.txt`, `service-lostDeviceRecovery.ts.txt` | `account-service/delivery.ts`, `rotation.ts`, `lostDeviceRecovery.ts` |
| `accountReceive.ts.txt` | `src/crdt/accountReceive.ts` |
| `historyOwner.ts.txt`, `membershipSource.ts.txt`, `historyCustody.ts.txt`, `accountProgressCustody.ts.txt`, `historyReceiveFence.ts.txt`, `historySource.ts.txt` | same names under `src/crdt/` |
| `crdt-historyCheckpoint.ts.txt` | `src/crdt/historyCheckpoint.ts` |
| `historyMaintenance.ts.txt` | `src/account/historyMaintenance.ts` |

## Background

Service-history maintenance is four commands: Create a snapshot, Verify it on a second device, Resume, Prune. On the device, a command runs as one task in the serialized storage queue that sending and receiving share. While it runs, that device sends and receives nothing: about 12 s at 2,207 uploads with no network delay, about 52 s at 150 ms (lab). Almost all of that time is waiting on the network.

The operator wants this maintenance to run automatically, and has set a rule for that: work the app starts by itself must not put an unskippable pause on input. A second rule of theirs applies throughout: a limit may slow critical work but never block it.

The plan, in the order the operator approved:

1. Service: new uploads stop restarting publish, admit, discard and prune. **Claim 1.**
2. Device: restructure the command into explicit storage steps, behaviour unchanged. Being built now; not under review here.
3. Device: run the command beside sync, with only the short storage steps in the queue. **Claim 2.**
4. Pace the command's reads so sync keeps its share of the service's request allowance.
5. Progress text.
6. Let the automatic scheduler start under continuous typing.
7. A lab gate before anything is switched on.

On 2026-11-28 the operator adopted the investigation's recommendations for steps 1 and 3, including that content keys and the signing key may be held outside the storage queue during a snapshot. A finding here can reopen any of that.

Two people use the product. Both are on the 2026-11-27 release. Step 1 ships to the service before any device change, so claim 1 must hold for the released client as well.

---

## Claim 1 (service)

> A publish, admit, discard or prune may commit even though uploads were appended after it captured its view of the account, provided everything it captured is still there unchanged.

### Today

All in `service-historyCheckpoint.ts.txt`, function `exchangeHistoryCheckpoint`.

- `capture()` (144–213) reads the authority snapshot (`original`), one stream per publisher with all of its rows, the handoff sources, the catalog, the discard row and the retained checkpoint records.
- The loop (222) captures, then verifies against that capture: authority and membership (229–235), catalog and checkpoints (270–365), each publisher's ledger (382–423), each checkpoint's cuts (`verifyCuts`, 424–453).
- Then the action's own checks: publish (471–487), admit (488–517), discard (518–530), prune (533–601).
- It signs the catalog and the reply page (602–615). The page carries `heads: currentHeads` (611): each publisher's tip as of the capture.
- At 617–624 it opens a write transaction, captures again, and compares the two captures byte for byte. Any difference rolls back and starts over. After four attempts the answer is `state-changed` (694).
- For these four actions `fast` is undefined (138), so the comparison covers every row and both kinds of witness (`promotion.delivery_witness`, `publisherWitness`).
- The writes are at 633–675; the request's lifetime is re-checked at 677.

One upload from any device during the verification changes a stream and its witness, so the whole attempt is discarded. In the lab, with a card typed every 0.4 s, publish and admit were refused; with a card every 1.5 s, prune ran into the 10 s request limits six times out of six (`src/account/historyHttp.ts:106`, `account-service/scoped-http.ts:245`). This happens in today's manual flow too.

### Proposed

At 621, for publish, admit, discard and prune only, accept the second capture when it differs from the first only by:

- rows appended after the captured rows of a stream, and
- `promotion.delivery_witness` and `publisherWitness`.

Everything else captured must still be byte-equal: the authority snapshot, every captured row in order, the number and identity of streams, the handoff sources, the catalog, the discard row and the checkpoint records. Reads keep today's check. The four-attempt bound stays as a backstop. No message, stored format or log changes. `prototype-service-narrowed-check.diff` is the lab version.

### Questions

**1.1 Checks made against the earlier view.** For each of the four actions, is every check that passed against the captured view certain to pass against the view at commit? In particular: the accepted-prefix check in `verifyCuts` (424–453); `same(checkpoint.sources, before.handoffs.sources)` (482, 508); prune's choice of rows at or below the floor (567–598). Does anything other than an append change a captured row in place, and would the narrowed comparison still see it?

**1.2 Writes computed from the earlier view.** Are the writes at 633–675 exactly the writes that would be computed at commit time? Prune's updates are keyed by ordinal (637–646).

**1.3 The signed reply.** The page is signed before the commit and states the publishers' tips as of the capture. After the change it can be returned for a commit made when the tips have moved on. Does any device decision treat the heads in a publish, admit, discard or prune reply as current at the commit? The device uses a reply's heads at `historyMaintenance.ts.txt` 330 and 407. The answer has to hold for the released client.

**1.4 Witnesses.** The proposal ignores a moved witness on the ground that only an appended row moves it. Found while writing this brief and not analysed: witnesses are also written outside the append path (`delivery.ts` 1271, 1275), in `contentTransfer.ts` 175, `lostDeviceRecovery.ts` 436 and 441, `membership.ts` 305 and 315, `membershipCancellation.ts` 207 and 217, `membershipTransfer.ts` 282 and 296, `rotation.ts` 208 and 214, and `successor.ts` 218. Can any of these change a witness while leaving every other captured field and every captured row unchanged? If one can, what could then commit that should not?

**1.5 Authority.** Can appended rows by themselves change what the requester is allowed to do: a membership change, a device removal, a key rotation, a new epoch? Put the other way: could a request verified under the earlier membership (229–235) commit after its signer was removed, with the only visible difference being appended rows and moved witnesses? Note `issuer.check` at 626 uses the first capture.

**1.6 Streams.** A device's first upload adds a stream, which the lab version treats as a change. The list of publishers comes from a `UNION … LIMIT` with no `ORDER BY` (153–157), and the lab version compares streams by index. Is the order stable across the two captures? If not, is the only consequence an unnecessary restart?

### What would prove it wrong

A sequence of requests, in order, ending in a committed publish, admit, discard or prune, or in a signed reply, that today's code would have refused or restarted, together with what is then wrong: a device accepts something it should not; a snapshot becomes the latest without covering what its heads claim; prune removes bytes a device still needs; a removed device's request commits.

---

## Claim 2 (device)

> The history command can run beside sync, with only short storage steps in the queue, if a fence checked at every guard and every storage step refuses the command once this device's local authority has moved.

### Today

- `devices.history` (`accountReceive.ts.txt` 3472–3540) is one `runCaptureTask`. It runs `assertCurrent` (3474; body 440–468), refuses if a received update is still being handed to the editor (`pendingPromotions`, 3478), runs the whole command (`historyOwner.ts.txt` 68–260), and then `refreshCustody` (3479–3524) re-reads the custody record, requires that only `seal_reserved`, `history` and `mac` moved, and makes the result receive's new expected record.
- Nothing else can run in that queue until it ends. That is the pause, and it is also what makes the command's view of custody, membership and generation stable.
- The source is opened once (`membershipSource.ts.txt` 59–), holding the root key derived at unlock for the whole command (95). Custody holds a second copy (`accountProgressCustody.ts.txt`, through `historyCustody.ts.txt` 13–).
- `runHistory` (4033–4049) counts `historyFlights`. Local reduction (4208) and the automatic scheduler (4283) wait for zero.

### Proposed

`prototype-out-of-queue.diff` is the lab version; `investigation-569i.md` sections 2 and 4 give the reasoning.

- The command runs in a network task, outside the storage queue.
- Storage happens only in short steps, each its own queued task: open the source and custody and copy out what the command needs; load progress; save progress; read this device's own saved writing.
- Every step starts with `assertCurrent` and the fence. Every write step ends with `refreshCustody`.
- The fence refuses with `history-authority-changed`, and no later write happens, when `handoff` is set, when `base` has been replaced, or when `expectedRecord` has been replaced by anything other than the command's own writes.
- A write step that finds `pendingPromotions` non-zero waits and tries again.
- One history command at a time.
- Copies of the generation keys and the non-extractable signing key are held in the Account Worker for the length of the command, outside the queue. The root key exists only inside a step.

Where local authority changes at this commit (`accountReceive.ts.txt`):

| Where | What changes |
|---|---|
| `adoptSuccessor` (2638–) | `base` replaced (2739), `expectedPayload` (2744) |
| `installMembership` (2769–), generation change | `handoff` set (2817) |
| `installMembership`, otherwise | `expectedPayload` (2914, 2939), `base` replaced (2945) |
| `devices.remove` (3541–) | `handoff` set (3551) |
| history's own refresh | `expectedRecord` (3510), `expectedPayload` (3512) |

### Questions

**2.1 Is the fence complete?** Is every change to custody, membership, generation or route that matters to a running history command visible as one of the three signals? The fence does not look at `expectedPayload`; at this commit each change to it outside history is followed by a replaced `base`. Is there any path that changes the stored custody record or marker without changing one of the three: another tab, the page, local reduction, recovery, a change arriving from another device?

**2.2 What a step re-verifies.** With authority reuse on, `assertCurrent` calls `authority.check(task)` (445–448) and does not re-read custody. For a write step that follows seconds or minutes of unqueued work, are that check, the fence and `refreshCustody`'s comparison enough, or does a write step need the full re-read?

**2.3 Stale copies.** After the open step, signing and replay use the copied source and the timeline verified from it. If the fence is complete a stale copy never reaches a write. Can it still matter without a write, for example a publish or admit request signed and sent between an authority change and the next guard? What is the worst such a request can do, given the service's own checks?

**2.4 Own saved writing.** Create adds this device's saved writing to the replayed cut (`historyOwner.ts.txt` 198–221; `local()` at `membershipSource.ts.txt` 215–). The verifying device requires only that the snapshot contains everything it replayed (`crdt-historyCheckpoint.ts.txt` 181–201, "omits accepted writing"). With receive running during Create, `local()` can be read after updates from other devices were saved. What can the snapshot then contain that it cannot contain today? Does anything depend on it not containing that: the verifier, a device installing the snapshot, a later prune's floor, recovery?

**2.5 Waiting on received updates.** Can a steady stream of received updates keep a write step waiting without bound? The lab version gives up after 200 tries of 25 ms; that is lab code. The operator's rule is that a limit may slow this work but never block it.

**2.6 Keys outside the queue.** Receive already holds the generation keys and the signer for the whole session (581–582, 633–638; erased at 1028–1030). Does anything rely today on the history command's copies existing only inside a storage task, for example lock, page hide or owner close finishing only after the queue drains, so that the keys are known to be gone? Which events must abort the command and erase its copies, and does the network task's signal fire on each?

**2.7 Other users of the queue.** Does any other task assume that no history command is between its steps: device removal, local reduction, a second history command, the receive handoff wait in `historyReceiveFence.ts.txt`?

### What would prove it wrong

A sequence of local events (a receive commit, a rotation, a removal, a lock, a second tab) interleaved with named history steps, after which a history save or a signed request happens that today's single task would have prevented, together with what is then wrong.

---

## Not in scope

The restructuring step now being built, pacing, progress text, the scheduler's start rule, the lab gate, test design and style.

## What has been checked, and by whom

- By the coordinating session, against the code: the service's request allowance, the client's retry after a 429, the four-attempt loop, the two 10 s limits, and every line reference in this brief.
- By nobody but the investigation: both claims above, and all lab timings.
- Question 1.4's list of witness writers was found while writing this brief. It is a list, not an analysis.

## How to answer

For each numbered question: holds, fails, or cannot tell from the code, with the file and line that settles it.

For each failure, one finding written as a bug report: the claim that fails; where; the sequence of events and the wrong outcome; one snippet. Verified against the commit, not from memory. If a question is badly posed, say so and answer the better one.
