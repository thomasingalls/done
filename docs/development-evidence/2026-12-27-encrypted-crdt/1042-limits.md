# Phase 1042 · What cannot hold together, and what is yours to decide

Patch 0443 · [Scope and words](1039-scope.md) · [Types](1041-types.md) · [Coverage](1043-coverage.md)

**These combinations cannot hold together under the condition each row states.** A first version claimed more, and an attack on it found four rows false as worded and seven true only under a condition nobody had written down. Each row now carries its condition. Most say that two situations look the same to the person who must act, and need different actions. After them come the choices only the project owner can make, the assumptions, and what the library must refuse to claim.

## Impossible together

| # | These cannot all hold | Smallest case | The way out |
|---|---|---|---|
| 1 | A reader works out alone every answer that is asked for, and is never shown a difference those answers depend on. | Alice +3 and Bob +7, or the reverse. Both show 10. Alice's part is taken back and the answer is 7 or 3. | Drop the operation, accept the disclosure when it happens, or keep the fact sealed until the operation opens it. Sealing does not help against a reader who may perform the operation alone. |
| 2 | A new reader is shown all current content without waiting, and never sees anything already deleted. | Carol deleted x offline and nobody reachable knows. Everything Dana receives is the same either way. | Say which deletions count: those recorded with the admission, or all of them with an unbounded wait. Or show at once only what everyone able to delete it has cleared, and mark the rest. |
| 3 | People write offline, others read what reaches them without asking anyone, and a removed reader can open nothing written after the removal. | Alice is on a plane when Bob is removed, and writes a sentence for everyone she knows of. | State it from what the writer knows (SECRET-17). Or make opening new writing need someone who records removals, and then nobody reads it offline. |
| 4 | An honest late edit is accepted, a backdated one by a removed person is refused, and nothing outside shows when each was written. | Bob edits on Monday, is removed on Tuesday, and his edit arrives on Wednesday. Or he wrote it on Wednesday and says Monday. | Refuse whatever the removal does not account for, which keeps RIGHTS-6. Let a present member adopt the late edit. Or get evidence of when. |
| 5 | Several people can each make the same exclusive claim offline, and it is final at once. | Two offline phones take one seat. | Show it as pending, let one decider say, or hand each seat to one phone beforehand. The last two fail if that party cheats or is cloned. |
| 6 | A strict limit holds, and everyone can spend up to it offline and have it count at once. | A balance of 10. Two phones each spend 8. | Show offline spending as pending, or divide the allowance beforehand. A lost phone then strands its share, and two clones can spend one share twice. |
| 7 | A result is final, and work or a removal that arrives later can still overturn it. | Alice's claim is final on Monday. A removal of Alice that Carol made offline on Sunday arrives on Friday. | Wait for everyone who could overturn it, fix in advance that whatever was not counted by then loses, or do not say final. |
| 8 | Storage is bounded, late edits and rival statements of any age are answered, and nobody brings or keeps the missing fact. | Dave may have deleted any of a million letters. Carol, away for years, undoes her own deletion of one. Whether it returns depends on Dave's, which Carol never heard of. | Declare a supported absence, name who keeps the rest, or let a late edit carry its own signed evidence. The last covers only what its author knew. |
| 9 | Erased content is gone everywhere, and its erasure can be undone. | Alice erases "secret". Bob presses undo. | Undo brings back the place without the words. Or whoever erases keeps a private copy for a declared time, and nothing is reported as erased until it goes. |
| 10 | A hidden split or an out-of-date copy is noticed at once, and everything a person receives passes through whoever hides it. | The relay does not mention Alice's edit. Bob's evidence is the same as if she never wrote it. | Show who was last heard from and when (KNOW-10), and notice it on the next contact by another path (CHEAT-4). |
| 11 | A thief holding a copy of a device is refused, its owner holding the same copy is welcomed, and nothing outside that copy is asked for. | Monday's backup is restored, by Alice or by a thief. | Ask for something the copy does not hold, or let a person decide. |
| 12 | Two administrators remove each other, both removals count, nobody else can take over, and someone can still manage the document. | Alice and Bob, the only two, offline. | Break the tie by a rule fixed at the start, or name beforehand who takes over. |
| 13 | A reader can always tell that part of an act was hidden from her, and hidden parts leave no sign. | A card moves from a shared list to a private one. | Tell her that part is hidden, or tell every reader the same thing: you have everything you may read. |
| 14 | Two acts with identical records count as two, and a resend counts as one. | Two exact clones repeat every bit, randomness included. | Assume fresh randomness for each act (assumption 1). |
| 15 | What a reader sees depends on something hidden from them, and seeing it tells them nothing about it. | "Make it blue if it was red." Dana knows the condition, so blue says it was red. | Count that one answer as permitted knowledge, hide the condition too, or refuse the operation. |
| 16 | Any administrator can remove any other, and someone already removed can neither undo that nor take the remover down too. | Bob removes Alice on Monday. On Tuesday she removes Bob and says she had not heard. | Nobody can remove someone placed above them, or both go, or get evidence of when. |
| 17 | An erasure destroys content as soon as it arrives, and content erased by someone who had no right comes back. | Bob, removed an hour earlier, erases a paragraph. Carol's device has not heard and destroys the last copy. | Hide at once, and destroy only when the eraser's right can no longer be overturned. |
| 18 | A lasting secret and a stored copy are enough to recover everything, and erased content can never be recovered. | Alice erases an address. The relay kept last month's sealed copy, and the code in her drawer still opens it. | Say that erasing does not reach copies others keep, or replace the code and destroy the old one. |
| 19 | Honest work in an old form is accepted whenever it arrives, and nobody can use that form once it is unsafe. | A surveyor returns with 300 old records. A forger makes one more in his name. | Say when old-form work stops being taken. Later arrivals wait for a member to vouch for them. |
| 20 | Some claim always becomes final, any one decider may go silent, and nothing is assumed about how long messages take. | Three phones choose between two claims. One is silent, or only slow. | Assume periods when messages arrive in time, use chance, or name one decider who must come back. [Fischer, Lynch and Paterson](https://www.cs.princeton.edu/courses/archive/spr22/cos418/papers/flp.pdf) |
| 21 | A newcomer hears from one person only, and can tell whether anything was left out. | Mallory leaves Carol's deletion out of what she gives Dana. | One honest account by another path (JOIN-6). Until then, say whose word it rests on. |
| 22 | A device fetches one sealed item, the relay does no extra work, and the relay does not learn which. | Carol's late edit needs item 7 of a thousand. | Fetch whole groups, pay for preparation, or list it among what the relay sees. |
| 23 | A later reader can check who wrote something without trusting any member, and no member can prove it to an outsider. | Bob convinces Dana, who joins in June. He shows a newspaper the same thing. | Choose one, or make authorship provable only for a declared time. |
| 24 | An edit affects only the items it names, and moves made apart never form a loop. | A into B, B into C, C into A. Any two are fine. The third undoes a move of an item it never named. | Declare that a move can cancel another in the same chain of folders, and tell the application. |
| 25 | An edit is never shown before everything its author had read, and unrelated work is never held up. | Bob reads Mallory's note, then adds bread to a list. The relay never delivers the note. | Wait only for what an edit needs (GO-1), and mark the gap (KNOW-12). |
| 26 | A device opens with no action from its owner, and a thief with a copy of its storage cannot read it. | Copy every file to another computer and start the same program. | Ask for a separate secret, or use one that cannot be copied. |
| 27 | Content under a duty to keep stays, and an erasure of it is completed. | A note is under legal hold until June. Alice erases her address from it in March. | Say beforehand which wins, and tell the person erasing that it is waiting. |
| 28 | A short public stand-in for sealed content can never be opened two ways by anyone, and never lets anyone, however powerful, narrow down the content. | A deleted letter leaves a code. If every other letter could also explain that code, its author could claim any of them. | One of the two rests on a problem being hard. Choose which. |
| 29 | Messages are as small as possible, and their size says nothing about how many earlier edits they touch. | Deleting a page that was pasted at once names one thing. Deleting a page typed in a hundred edits names a hundred. | Round sizes up to a few steps, and list what still shows. |
| 30 | Every run typed forwards stays whole, and so does every run typed backwards. | Three people add a, b and c apart. Dave saw only a and c and puts x between them. In a b c, x can touch a or c, not both. | Promise it for runs typed forwards, and for the rest wherever some order allows it. [Weidner and Kleppmann](https://arxiv.org/abs/2305.00583) |
| 31 | Places never change, every letter carries its own in full, and every place stays short. | Mallory types each letter between her last two. After *n* letters some place takes at least *n* − 1 bits, whatever the method. | Say a place by reference to something the reader knows, and send it in full only to someone who has dropped that. [Measured](places/README.md) |

## Decisions for the project owner

The first three are settled. The project owner answered them on 27 December 2026. For the others the working default is used so that the Lean step has something to state, and none is locked in.

| Question | What each answer costs | Settled answer, or working default | Lines it changes |
|---|---|---|---|
| What may a newly admitted reader see of what was deleted or replaced before they came? | Everything: right for most writing together, and simple. Nothing: right for a chat, a list of passwords, or a text with a deleted remark about the newcomer. It is harder to check. | **Settled: both.** The application declares which, and an invitation can say less. The document as it stands is always shown, however old. An application whose past is shared needs none of what makes a hidden past checkable. | SECRET-12, SECRET-34, JOIN-2, JOIN-3 |
| What happens to the work of a person who is removed? | It stays: right for a shared text. It goes: right where the person was the problem, such as paid ratings, and then what they had deleted comes back. | **Settled: it stays, and what they write afterwards is refused.** Whoever removes them can choose that all of it goes (RIGHTS-33). Work that arrives after the removal and says it is older cannot be told from backdated work, so it is refused for sharing, the author keeps it, and a member can adopt it with both names shown. | RIGHTS-6 to RIGHTS-8, RIGHTS-33, LOCAL-9 |
| How long may someone be away and still have every edit decided? | For ever: something is kept for every item ever made. Limited: late work comes back to its author undecided. | **Settled: for ever, unless the application sets a limit.** The library has none of its own. | FORGET-2, FORGET-13, FORGET-23, COST-3, CHEAT-1 |
| When administrators remove each other, who prevails? | A fixed order: always resolves, openly unequal, and the first owner can never be removed by others. Both go: fair, and can leave nobody. | A fixed order from the start, nobody can remove someone above them, and a successor can be named. | RIGHTS-13 to RIGHTS-15 |
| What happens to people invited by someone who is later removed? | They go too: simple and safe, and honest people are locked out. They stay: a removed person's friends remain. | They stay unless whoever makes the removal also removes them. They are shown the list first. | RIGHTS-18, RIGHTS-19 |
| Is ordinary deletion also erasure? | Yes: simple and private, and undo is limited. No: two acts to explain. | Two acts. Delete can be undone for a declared time. Erase cannot. | UNDO-4, UNDO-7, SECRET-29, SECRET-30 |
| What does erasing not reach? | Erasing always wins: private, and one person can destroy another's words or evidence. The author and the duty win: nothing is lost, and the content is not gone. | A duty to keep wins until it ends. Erasing someone else's words leaves the author's own copy. The person erasing is told both. | LOCAL-6, SECRET-30, FORGET-22 |
| Does Carol's letter fall when the item she typed beside turns out to be forbidden? | Yes: nothing is left without its context. No: less writing is lost. | No. Edits that change the forbidden item, or were made inside it, fall with it. Their authors keep them. | GO-1, RIGHTS-9, MERGE-9 |
| Can accepted text later disappear when new evidence arrives? | Yes: writing is immediate. No: showing it waits for agreement, and MERGE-10, RIGHTS-11 and most of KNOW-6 fall away. | Yes, and the application can always tell which results are still open. | MERGE-10, KNOW-6 |
| Are exclusive claims part of the library, and who decides them? | Leave them out: simpler. One decider: simple, and everything rests on them. A majority: survives a few failures, and needs most people reachable. Shares beforehand: works offline, and a clone breaks it. | An optional type that ordinary editing never touches. The application names the decider and how many may fail. | CLAIM |
| Is authorship provable to outsiders? | Yes: later readers can check without trusting a member, and so can a newspaper. No: newcomers rely on someone's word. | Yes, and each writer is told before their first edit. | EDIT-10, JOIN-2, OPEN-5 |
| How much may the relay learn? | Sizes, times and a lasting label per sender: abuse is easier to stop. No label: strongest, and strangers are hard to refuse. | A lasting label with no name, listed as visible. Removing it must stay possible. | SECRET-3, OPEN-3, COST-7 |
| Does the library include storage, delivery, keys and recovery? | All: these promises can be shown in one place. Only merging: smaller, and every application must earn them itself. | All. | LOCAL, JOIN |

## Assumptions

1. Every act can draw and save fresh randomness before it is first sent, also on a restored or cloned device.
2. The standard cryptography the library relies on is as hard to break as generally believed, for the number of uses stated.
3. A newcomer gets the document's identity and its starting authority through a path the relay does not control. The same is true of confirming which key belongs to a person.
4. Except where a line names a thief, a restored copy or damage, an honest device keeps its secrets, runs the released software, and its storage keeps what it confirmed.
5. Progress promises assume that some reachable honest holder eventually supplies each needed fact and that each ready step gets a turn. A claim or membership decision that must complete while a decider is silent needs one thing more: periods in which messages arrive in time, or the use of chance. Safety promises never use this.
6. No device knows the true time. A stated time is a claim unless the application supplies a source it trusts.
7. The application says what the person did, such as a move or an undo, and names the exact item. It also says which text came from someone else.
8. A device has room for what its owner writes while away.

## What the library must not claim

* That it knows what a person meant, that an author has reported everything they saw, or that a named human pressed the key.
* That it can stop a reader from copying what they can read, or take back what someone has seen.
* That a copy is complete or current in any absolute sense.
* That an edit goes ahead when the only holder of something it needs never supplies it.
* That sizes, timing and network addresses are hidden, unless a measure for that is added and measured.
* That every data type can keep its history hidden, or that an existing type can be sealed unchanged and keep its behaviour.
* That it can wipe a device it does not control, that a relay deleted what it was asked to, or that erased content leaves no trace in freed disk space.
* That anything stays secret on a device an attacker controls while it is unlocked.
* That content can be recovered when every copy, or every way of opening it, is lost.
* That ties are settled fairly. An author who tries can influence which one wins.
* That merged writing makes sense, or that two documents started separately can be joined into one.
* That runs typed backwards are never mixed.
* That a payment or email sent from the application happens exactly once.
* That a proof rules out leaks through a device's timing or power, or shows how fast it runs.
