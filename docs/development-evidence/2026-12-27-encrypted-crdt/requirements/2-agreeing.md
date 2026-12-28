# Agreeing, answering honestly and carrying on

[Words, rules and columns](../1039-scope.md). Bold marks the twenty lines to read first.

## Agreement

| ID | Must hold | Broken when | Against | Shown by |
|---|---|---|---|---|
| MERGE-1 | Replicas that hold the same evidence and understand all of it make the same decision about every edit, whatever order or grouping it came in. | Bob and Carol hold the same ten messages and Bob accepts one that Carol refuses. | everyone | Lean |
| **MERGE-2** | Replicas that hold the same evidence and understand all of it show the same document to equally entitled readers, except what a device hides for a while because its own clock says that its time is up. | One shows ab and the other ba. | everyone | Lean |
| MERGE-3 | They also treat every later edit the same way, not only what is visible now. | Both pages look empty, but only Bob's device remembers a deleted letter. Carol types where it was, and her text appears on Bob's screen only. | everyone | Lean |
| MERGE-4 | Receiving an edit again, alone or inside a larger bundle, changes nothing. | A counter gets +5, then a catch-up bundle containing it, and shows 10. | cheating member, relay | Lean |
| MERGE-5 | Agreement among honest replicas holds however many other participants cheat. | Mallory's altered app sends an edit that no honest app would send. Alice's and Carol's devices treat it differently for ever. | cheating member | Lean |
| MERGE-6 | A decision never depends on who delivered the evidence, or on the word of someone with no declared right to settle it. | Carol hands Bob a valid edit over the local network. Bob refuses it because the storage service did not vouch for it. | relay, cheating member | Lean |
| MERGE-7 | Nobody has to be trusted to put ordinary edits in order. | The relay shows Alice and Bob the same two edits in opposite orders and they never agree. | relay | Lean |
| MERGE-8 | When two honest replicas conclude that they hold the same evidence about what both may read, they do. | Mallory sends A to Alice and B to Bob under one identity. Both note "one edit from Mallory", decide they match and stop comparing. | cheating member | Lean, argument |
| MERGE-9 | An excluded edit shows nothing of its own and never decides which eligible edit wins. | Mallory's title replaced Alice's and was later excluded. It no longer shows, yet Alice's still counts as replaced, and the page has no title. | cheating member | Lean |
| MERGE-10 | Agreement also holds when accepted work is later excluded, or excluded work comes back. | Bob receives a sentence, then learns it is excluded. Dana learns that first. Bob still shows it and Dana does not. | everyone | Lean |
| MERGE-11 | Catching up from a summary leaves a replica giving the same answers, for everything supported and permitted, as one that received every edit. | Bob has typed a letter and not sent it. He catches up from a summary, and the letter lands elsewhere than on Alice's screen. | interruption | Lean |
| MERGE-12 | Holding only part of a document never changes the answer about that part. | A phone holds one folder and shows its items in a different order from the laptop. | honest | Lean |
| MERGE-13 | Whether an edit is accepted never depends on whether the device deciding may read its content. | Mallory seals an illegal value. Alice can read it and refuses. Dana cannot, and accepts. | cheating member | Lean |
| MERGE-14 | A decision uses all the evidence a replica holds, not a convenient part of it. | Bob holds proof that Mallory's permission ended, looks only at her latest edits, and accepts one. | our own mistakes | Lean |

## Honest answers

| ID | Must hold | Broken when | Against | Shown by |
|---|---|---|---|---|
| KNOW-1 | An edit whose effect is not yet settled by the evidence waits. Its effect is never guessed. | A deletion arrives before its target, and the device deletes the nearest matching letter. | relay | Lean |
| **KNOW-2** | Silence, delay, a failed request or elapsed time is never evidence that something does not exist, was removed, was seen or was agreed to. | Fetching an edit times out. The device decides it was removed and deletes the only copy. | relay, absence | Lean |
| KNOW-3 | An edit that waited, or came with damaged evidence, can still be accepted when the right evidence arrives. | One flipped bit makes a deletion refused, and the intact copy sent later changes nothing. | relay | Lean |
| KNOW-4 | A target that was deleted, one that was excluded, and one that is not known yet get three different answers. | Carol changes a card that Bob's device has not received. It treats the card as excluded and refuses her change for good. | relay | Lean |
| KNOW-5 | The application can tell, for every edit a device holds, whether it is unsaved, saved only here, sent, accepted, waiting, refused or excluded, and why. | Carol's edit was refused an hour ago and her screen still says "synced". | relay, cheating member | Lean |
| KNOW-6 | The application can tell a result that later evidence could still overturn from one that it could not. | An app sends a contract as soon as a signature shows as accepted. An hour later the signature is excluded. | everyone | Lean |
| KNOW-7 | A result reported as final never changes, as long as no more of those who decide it fail than its rule allows for. | A shop ships the last item after "final". A week later an older claim replaces the sale. | everyone | Lean |
| KNOW-8 | The application can tell "nothing known here" from "known but not arrived", "not loaded", "deleted", and "you may not read this" where that may be said. | A chart whose allergy note is known but missing says "no allergies recorded". | relay | Lean |
| KNOW-9 | A total, count or search is marked incomplete whenever the device knows that something it should cover is missing. | A budget shows 412 spent while three months are not loaded. | relay | Lean |
| **KNOW-10** | The library never says a copy or a member list is complete or current beyond what its evidence supports, and names whom it compared with and when. | The relay withholds Alice's edits for a week and Bob's screen says "up to date". | relay | Lean |
| KNOW-11 | The application is told which content is hidden when an accepted edit hides something its author had never seen. | Carol deletes an apparently empty note while Bob types in it. Nobody is told. | honest | Lean |
| KNOW-12 | A reader can be told when an edit in effect follows on earlier writing that is missing: something its author had written or seen, shared in a part the reader may read. Nothing outside that part is mentioned. | A chat shows "yes, go ahead" with no sign that the question it answers has not arrived. | relay | Lean |
| KNOW-13 | The application can tell a change it sees for the first time from one replayed after a restart or catch-up. | A bot is reinstalled, reads the history again and sends 2,000 old invitations. | interruption | example |
| KNOW-14 | A stopped, refused or waiting action says which it is: no answer, missing evidence, not permitted, a broken rule, old software, a limit, or someone else's turn. | History cannot be shortened until the laptop is opened, and the phone says "check your connection". | everyone | example |
| KNOW-15 | A restart never makes a device apply something it was holding or had refused, unless the missing evidence has arrived. | Alice's device holds a disputed deletion. It restarts, one request for the explanation fails, and the deletion goes through. | interruption, relay | Veil |
| KNOW-16 | The library never reports more about an edit than it checked. | Mallory's insertion names two letters that were never side by side. Bob's screen says its place was checked. | cheating member | Lean |
| KNOW-17 | The application can tell a time that only the author claims from one that other evidence supports. | Mallory writes today that she warned everyone in March. The screen shows her note dated March. | cheating member | Lean |
| KNOW-18 | A promise that needs several independent people or devices is never shown as given when there are too few. | One person with two devices sees "deletion guaranteed". One backup restores both, and Dana is shown the text. | restored copy | Lean |

## Carrying on

A system that refuses or delays everything satisfies every safety line above. These rule it out.

| ID | Must hold | Broken when | Against | Shown by |
|---|---|---|---|---|
| **GO-1** | An edit is accepted once its targets, its author's right and any condition its author declared are known, whatever else is missing, disputed or excluded, unless it is over a stated bound, later than a stated limit, or made to something closed. | Bob holds Carol's insertion and her permission, and waits for an unrelated letter in that text. | cheating member, relay | Lean |
| GO-2 | Every permitted edit whose needs have arrived is eventually accepted with nobody asking, unless a rival exclusive claim won, its condition failed, or it was over a bound, too late, or made to something closed. | All three edits are present, yet the last one waits for ever. | relay, flood | Veil |
| GO-3 | Losing one edit never costs an author later edits that do not rest on it, however often it happens. | Something Carol relied on is lost, and her device recovers. It happens a second time, and nothing she writes is ever accepted again. | cheating member | Lean |
| GO-4 | An author whose permission is intact needs nobody's approval to go on after an edit is refused, unless it was refused for being over their own bound. | Carol is still a member, but must wait for Alice to approve before her next edit is shared. | absence, cheating member | Lean |
| GO-5 | Having seen someone's faulty edit never makes a person's own unrelated writing unacceptable. | Alice receives Mallory's note, then types elsewhere. The note is excluded and Alice's text disappears. | cheating member | Lean |
| GO-6 | Ordinary work is never refused because its author had not seen someone else's edit, unless that edit ended the author's right, closed what the work changes, or settled everything that old. | Alice deletes a word offline. Bob had typed beside it and she had not seen that. Her deletion is refused for not mentioning his edit. | absence | Lean |
| GO-7 | Edits that wait never stop the thing they are waiting for from being received. | Edits 2 and 3 fill the waiting places and edit 1 is turned away every time. | relay | Veil |
| GO-8 | No amount of input from others, valid or not, stops a participant's valid edits. | A script submits a million valid forms, uses up the space, and staff notes can no longer be shared. | flood | Veil |
| GO-9 | A shared edit accepted by one honest replica eventually reaches every honest replica entitled to it, if honest replicas can still reach each other. | Mallory sends an edit to Alice only. Bob can always reach Alice and never learns of it. | cheating member, relay | Veil |
| GO-10 | People who are never online together still converge, given a store that only has to deliver eventually. | Alice works mornings, Bob evenings, and neither ever sees the other's edits. | absence | Veil |
| GO-11 | Participants can switch to another relay, or exchange directly, without the old relay's help. | The storage company closes. Alice can read her document and never add anyone again. | relay | example |
| GO-12 | A member who was away when the others changed relay finds them again once anyone who knows can be reached. | Carol returns to the old relay, writes for a month, and nobody sees it. | absence, relay | Veil |
| **GO-13** | A contradiction never stops an entitled person from opening, editing, exporting, adding a device or recovering. | One item is disputed. Alice loses her device, uses her recovery code, and recovery refuses. | cheating member, restored copy | Lean |
| GO-14 | Someone the rules name can settle a detected contradiction, so that work held by it can proceed. | Two restored copies hand one role to different people. Work under it is held for years. | restored copy | Lean |
| GO-15 | Settling a contradiction never destroys either version for anyone entitled to read it. | Alice picks one of two versions, and Bob can no longer find the other. | restored copy | Lean |
| GO-16 | A blocked decision in one part of a document never stops reading, editing or joining a part declared independent. | A deletion in P is withheld and Dana cannot open Q, which has nothing to do with P. | relay | Lean |
| GO-17 | An edit that ties two independent parts together is refused, or shown to make one wait for the other. | A paragraph moves from P to Q. P is then blocked, and Q shows old text with no reason given. | honest, cheating member | Lean |
| GO-18 | Missing content for one item does not hide other content that has arrived, unless both were made as one act or declared to exist together. | Dana's device has the first and third sentences of a paragraph but not the second, and shows it blank. | relay | Lean |
| GO-19 | Once shared, an edit can be checked without any further help from its author. | Alice leaves the group. Checking her last edits needs an answer from her device, and it never comes. | absence, removed member | Lean |
| GO-20 | If one honest reader entitled to an item can open it, every honest reader entitled to it eventually can. | Mallory's edit opens for Alice and is unreadable for Bob. Alice builds on it for a month while Bob sees a blank. | cheating member | Veil, argument |
| GO-21 | Every edit the library accepts locally can be sent to and checked by others. | Alice deletes a large paste. Her screen updates, but the message is over the limit. | honest | example |
| GO-22 | A temporary failure, or a race between honest devices, heals without a person. | Two devices shorten the history at once. One gives way, as it should, and never tries again until the app is restarted. | interruption | Veil |
| GO-23 | A document, a part or one item can be closed. What the closing lists stays as it is, unless it is settled otherwise (GO-25), and so do results called final. No new change to it takes effect on any device that knows, except erasing, which takes away content alone. | A club closes its accounts. In March a returning phone adds an expense and the agreed total changes. | absence, cheating member | Lean |
| GO-24 | When something moves to another document, work on it by someone who had not heard goes there too, if they may write there, and new readers see it only as SECRET-37 allows. If they may not, they are told and keep their work. | A club splits its document. Carol, on a train, adds three names to the old list. They reach neither, and her screen says "sent". | absence | Lean |
| GO-25 | If two people close the same thing apart, what either lists counts, until someone the rules name settles it. Whether a closing can be opened again, and by whom, is declared. Whoever changes something after it is told that it was closed. | Two treasurers close the accounts on the same evening, apart. One had the train ticket, the other the hall. Both entries are gone for good. | absence, cheating member | Lean |
| GO-26 | Work that arrives later than a limit the application set meets one fate on every device, also on one that could still decide it. It goes back to its author, and a member can adopt it. What is too late follows from something everyone can check. | The limit is thirty days. Dave was away for forty and changes a card. Alice's laptop, which has not tidied up yet, accepts it. Bob's phone waits for ever. | absence | Lean |

## People who contradict themselves

A contradiction is two signed statements that one person, or one holder of an exclusive right, could not honestly both make. Two people changing one thing at the same time is not one.

| ID | Must hold | Broken when | Against | Shown by |
|---|---|---|---|---|
| CHEAT-1 | Two contradictory statements are noticed by any replica that receives both, in any order, whatever was deleted or merged in between, and whatever was forgotten within the supported absence. Where they differ only in what has been erased, it says that it cannot tell. | Mallory names Carol as her successor, then Dave. A device that tidied up in between receives both and reports nothing. | cheating member | Lean |
| CHEAT-2 | Evidence of a contradiction can be passed on and checked, and names only the person who signed both statements. | Carol passes on Mallory's two statements to warn the others, and is herself reported as the faulty one. | cheating member | Lean |
| CHEAT-3 | A contradiction holds back or excludes only the statements that conflict, and edits that rest on them. | Mallory contradicts herself about one role, and everything other people typed in that document is held. | cheating member | Lean |
| CHEAT-4 | If a relay shows people different histories of what both may read, they find out that something is missing once they compare by another path. | The relay hid Alice's edit from Bob. They later compare directly and see no problem. | relay | Lean |
| CHEAT-5 | When a split is found, all valid work from every side merges, within its authors' bounds, unless it comes too late (GO-26). | Alice and Bob worked apart for a week. The library keeps Alice's half. | relay | Lean |
| CHEAT-6 | Two readers entitled to one item can never be led to accept different contents for it. | One upload opens as "approve" for Alice and "reject" for Bob. | cheating member | Lean, argument |
| CHEAT-7 | What is shown for an item or attachment, whole or in part, is exactly what its author put there. | Storage serves another patient's genuine scan, and the viewer shows it in this chart. | relay, cheating member | Lean, argument |
| CHEAT-8 | An honest device restored from a backup can go on contributing without anyone's approval, and is never treated as proof of cheating. | Alice restores her phone from last week, and nothing she writes counts until Bob approves it again. | restored copy | Lean |
| CHEAT-9 | Malformed or hostile input never changes saved state or stops a device. | Mallory sends a cut-off message and Bob's document will not reopen. | flood | Lean, test |
| CHEAT-10 | An error, reply or silence that anyone could have produced never makes a device drop work or send a changed version of it. | The relay stores Alice's edit and answers "rejected". Her device sends a changed version, and Bob now has two. | relay | Veil |
| CHEAT-11 | Text from which something was taken away without a deletion that counts is shown as incomplete, never as what its author wrote. | Alice signs "I do not agree". Mallory passes it on without "not". Dana reads "I do agree", signed by Alice. | cheating member, relay | test |
