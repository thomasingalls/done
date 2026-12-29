# Making edits

What an edit is, what each kind of data must promise, and what undo and exclusive claims mean. [Words, rules and columns](../1039-scope.md). Bold marks the twenty lines to read first.

## An edit

Several of the worst failures known happened with complete history still in hand. The edit had not recorded enough when it was made.

| ID | Must hold | Broken when | Against | Shown by |
|---|---|---|---|---|
| EDIT-1 | An edit keeps one identity however often it is resent, re-encrypted, regrouped or stored again, by anyone. | Alice adds milk, the confirmation is lost, and her phone sends it again freshly encrypted. Bob's list shows milk twice. | cheating member, relay, interruption | Lean |
| **EDIT-2** | Two separate acts never share an identity, even on two restored copies of one device with equal content and history. | A laptop and its restored backup each type B. Deleting one deletes both. | restored copy | Lean |
| EDIT-3 | One identity never stands for two different edits, even if its author tries. | Mallory gives two edits one identity and sends x to Alice and y to Bob. Carol deletes that item, and the two screens lose different letters. | cheating member | argument |
| **EDIT-4** | An edit acts only on the items it names, or that its declared range covers, on every replica, for ever. | Bob deletes the first letter of a word. On Carol's device another letter has just arrived in front of it, and that one goes instead. | cheating member, relay, restored copy | Lean |
| EDIT-5 | What an edit refers to is fixed when it is made. Nothing learned, restored or cleaned up later changes it. | Offline, Bob deletes B. Before his message goes out someone's A arrives in the same spot, and the message now says he deleted A. | restored copy, interruption | Veil |
| EDIT-6 | Everything in its author's view that an edit's effect depends on is recorded in it when it is made. | Two notes are both called Work. Alice moves a card into the second. Her message only says "Work", and Bob's device puts it in the first. | honest | Lean |
| EDIT-7 | An edit, approval, invitation or key made for one document, part, person and purpose is never accepted for another, unless what it changes has openly moved there and its author may write there. | Dana's genuine permission to read Q is replayed as permission to read P. | relay, cheating member | Lean |
| EDIT-8 | An edit that says something false about what it does, or whose work it changes, is refused. It is never accepted as a different kind of edit. A stated time is only a claim (KNOW-17). | Mallory says she is undoing her own sentence and points at Alice's. Bob's device notices, and deletes Alice's sentence anyway. | cheating member | Lean |
| EDIT-9 | Changes an author groups to happen together take effect together or not at all, for every reader entitled to all of them. | A paragraph is moved. Bob applies the removal without the insertion and the paragraph is gone. | relay, interruption | Lean |
| **EDIT-10** | Nobody can change who an edit is shown to come from, including while merging, repairing, recovering or acting as an agent. | Mallory's device passes on Alice's sentence during a repair, and from then on everyone sees Mallory as its author. | cheating member, relay | Lean, argument |
| EDIT-11 | An honest device never issues two different versions of one act. | The app crashes while sending and afterwards sends the same change with different details. Others see two conflicting edits and drop both. | interruption | Veil |
| EDIT-12 | When an application repeats a request under the same request number, it takes effect once. | A bot records an expense, crashes before the reply, and records it again. | interruption | Veil |
| EDIT-13 | Every message that is accepted has exactly one meaning, the same on every build and platform. | Two builds read the same signed bytes as deletions of different letters. | cheating member | test |
| EDIT-14 | An edit counts its author as having seen only what the application had shown them, not everything their device had received. What the device had heard about who may do what is stated apart from that (RIGHTS-38). | Carol is composing a Japanese word, so her price field is held still. Bob's new price arrives behind it. Her edit says she had seen his, and his is gone. | honest | Lean |
| EDIT-15 | The edit that goes out says what the person did and nothing they did not do. | Carol types a word in one note. What her device sends also hides two others. | our own mistakes | Lean |
| EDIT-16 | When one of many items an edit changes is excluded, the edit keeps its effect on the rest, unless its author said that it only makes sense as a whole. | Alice arranges 3,000 objects at once. One is a dot by somebody just removed. The dot goes, and all the others jump back. | cheating member, removed member | Lean |
| EDIT-17 | Typing can be shown to others at once and become a lasting edit some seconds later. What its author takes back before that leaves nothing to keep or to find. No edit refers to it until it lasts. The application sets the time, or none. | Alice types her password in the wrong window and deletes it two seconds later. A year on Dana, who may see what was deleted, reads it there. And every phone still keeps a hundred bytes for each slip of Alice's fingers. | honest, newcomer | test, measure |

## Every data type

| ID | Must hold | Broken when | Against | Shown by |
|---|---|---|---|---|
| TYPE-1 | Each type has a written meaning, separate from its code, that gives one result for every possible history. | Everyone agrees on a paragraph with two people's letters mixed, and nothing says that is wrong. | our own mistakes | Lean |
| TYPE-2 | When no two edits overlap in time, the result is what the ordinary unshared version would give. | Alice adds milk, Bob removes it, Alice adds it again. The set stays empty. | honest | Lean |
| TYPE-3 | What is shown always equals the written meaning applied to exactly the edits that count now. | After a catch-up a flag that both people turned off shows on. | everyone | Lean |
| TYPE-4 | Where one change to a thing replaces another, a change made after seeing an earlier one prevails over it, wherever the later one can take effect. | Alice moves a note to P, then to Q. Another device shows P. | relay | Lean |
| TYPE-5 | Accepting an edit changes what is shown only in objects it names, or that a declared link joins to them, or whose move would make a loop with it. | A late edit to note two turns note one from xy into yx. | everyone | Lean |
| TYPE-6 | Combining types keeps the promises of each, except those the combination declares it loses. | Both devices create the counter "groceries" and add to it. One shows 5, the other 3. | everyone | Lean |
| TYPE-7 | Parts declared independent both survive changes made at the same time. | Alice drags a shape while Bob recolours it. The colour goes back. | honest | Lean |
| TYPE-8 | Values declared inseparable never appear in a combination nobody wrote. | "5 mg" and "50 mcg" merge into "50 mg". | honest | Lean |
| TYPE-9 | Parts declared to exist together are always all present or all absent. | Alice deletes a task while Bob ticks it done. What remains is a tick with no title. | honest | Lean |
| TYPE-10 | Equal content made separately stays separate, unless the type says that entries with equal labels are one item. | Two people each record "coffee 3.00". The ledger shows one coffee. | honest | Lean |
| TYPE-11 | Where a type says equal labels mean one item, people who make that label separately end with one item, counted once. | Two offline laptops import the same bank payment, and the budget counts it twice. | honest, interruption | Lean |
| TYPE-12 | The author of a type chooses what deleting, clearing or excluding something does to what others put into it, whoever made that, and every replica follows. What was only moved in at the same time goes back to where it was, unless the container stays. | Mallory made the list "Groceries", and the family put three hundred things in it. Mallory is thrown out with everything, and their three hundred go too. Or a list that is cleared every evening swallows each old card that is dragged into it. | honest | Lean |
| TYPE-13 | A container that returns brings back what its type says: everything in it that was not itself deleted, or only what nobody who deleted it had seen. Moving a container never empties it. Nobody who may not see the past brings any of it back. | Bob deletes a folder while Carol moves it elsewhere. The folder survives and is empty. Or Dana, admitted without the past, types into a deleted note, and reads it. | honest, newcomer | Lean |
| TYPE-14 | No accepted change to content can leave something that permitted people can no longer change. | Mallory writes a value dated the year 9999. Nobody's later change ever takes effect. | cheating member | Lean |
| TYPE-15 | A type states which facts about sealed content it needs in order to show, merge or report something, and it needs no others. Accepting an edit never needs any. | A guest list marks duplicate names and never says that it must read them. Dana's device cannot, and shows a list without a mark where Alice's has one. | newcomer, cheating member | Lean |
| TYPE-16 | A type states which later actions need old material. | A total lets someone take back one contribution, and nothing says this needs each amount. A phone that kept only the total shows a wrong sum. | honest | Lean |
| TYPE-17 | The library refuses a type whose operations need information some intended reader may not have, unless it arrives with the operation and is declared. | Dana may not see old amounts, yet anyone may take one back. When Alice does, Dana's device cannot work out the total. | honest | Lean |
| TYPE-18 | A new type, with its own rule for changes made at the same time, can be added without changing the shared rules. | A recipe app needs "scale every amount, including ones being added now" and has to patch the library. | honest | example |
| TYPE-19 | An operation over a range or collection declares whether it covers things added at the same time. | Alice doubles a recipe while Bob adds flour. Everything doubles except the flour. | honest | Lean |
| TYPE-20 | A condition attached to an operation is judged the same way everywhere. | Alice's device tests "assign Bob if nobody is assigned" when it arrives. Carol's tests it as the author saw it. They show different people. | relay | Lean |
| TYPE-21 | A faulty type or application rule never takes unrelated content down with it. | One malformed chart entry makes its merge code fail and the workspace will not open. | cheating member, our own mistakes | example |
| TYPE-22 | Replicas that disagree because of a faulty type or application rule find out. | An application rounds differently on phone and laptop. Each shows a different total, and nobody is told. | our own mistakes | example |
| TYPE-23 | The library never calls a rule guaranteed if two edits, each valid alone, can combine to break it. | The documentation promises no double booking. Two offline phones each book the last room. | honest | Lean |
| TYPE-24 | When edits that were each valid alone combine to break a declared rule, every replica holding them reports the same breach. | The calendar shows both bookings and nothing marks the clash. | honest, cheating member | Lean |
| TYPE-25 | For a type that an application supplies, the library states only the promises that type has been shown to keep. | An application's merge depends on arrival order and the library still reports that replicas agree. | our own mistakes | review |
| TYPE-26 | A type says what erasing an item, or its time being up, does to everything made from it, such as totals, formulas and quotes. Whoever erases is told what the result still gives away. | A ledger holds 40, 300 and 60. Alice erases the 300, for the clinic. The total still says 400, and anyone can take the other two away from it. | cheating member | Lean |
| TYPE-27 | A type whose entries speak for a person says whether each still counts once what it answers has changed, whether it does once the person is gone, and whether anyone may adopt it. Readers see which no longer count. | Alice approves an expense of 40. Bob changes the amount to 400, and it is paid on her approval. | cheating member | Lean |
| TYPE-28 | A type states its answer to every choice in the [table of choices](../1041-types.md#choices-that-every-type-has-to-make) before it is used, and the library names any that is missing. | A poll type never says what becomes of a late vote. Two applications each assume something else and announce different winners. | our own mistakes | test, review |

The promises of each particular type are in [the table of types](../1041-types.md).

## Undo, and saved places

| ID | Must hold | Broken when | Against | Shown by |
|---|---|---|---|---|
| UNDO-1 | Undo reverses only acts of the person and session asking, never received edits or the library's own upkeep. | Alice presses undo and the sentence Bob just wrote disappears. | honest | Lean |
| UNDO-2 | With no other change to the same thing in between, undoing some steps and redoing as many restores what was there. Undo gives what would be there now if that step had not been taken. What others did meanwhile stays. | A box goes from red to blue to green. Alice undoes once and redoes once, and it is red. | honest | Lean |
| UNDO-3 | Undo and redo keep pointing at the same items after other people's edits, repair or forgetting. | Alice types y, a late edit arrives, she presses undo and someone else's letter goes. | everyone | Lean |
| UNDO-4 | Undoing a deletion returns the same object, so edits others aimed at it still apply. | Bob deletes a paragraph, Carol adds a word offline, Bob undoes. Carol's word never appears. | honest | Lean |
| UNDO-5 | Whoever asks for deleted content back is told first which readers were never shown it. If it comes back through a change by someone who had not heard of the deletion, the application is told the same at once. | Bob brings back what Alice deleted, for the sake of one sentence. With it Dana, who joined since, reads "the new editor is a bore". | honest | Lean |
| UNDO-6 | The author of a type can say what undo does when someone else has since changed the same thing. | Alice turns a black shape red, then Bob turns it green. Alice presses undo, it goes black, and the application had no say. | honest | example |
| UNDO-7 | A person can bring back what someone else deleted or replaced, if they may read it, within a declared time and their own rights, as the same items by the same authors. | On his last evening Mallory types x over forty shared passwords. The family can have them back only by throwing out all he ever did. Or Dana, admitted without the past, brings a deleted remark back in order to read it. | cheating member, newcomer | Lean |
| UNDO-8 | A reference to a place or an item keeps meaning that place or item, or is reported as pointing to something deleted. | A formula refers to row 7. Bob inserts a row above and it now reads a different row. | everyone | Lean |
| UNDO-9 | A saved place stays between its surviving neighbours when what it pointed at is deleted. | Alice's cursor follows "cat" at the top of a page. Bob deletes "cat", and her next letter lands at the end. | honest | Lean |

## Exclusive claims and strict limits

Offered to applications that need them. Ordinary editing never uses them. "Decider" means whoever the application names to say that a claim is final.

| ID | Must hold | Broken when | Against | Shown by |
|---|---|---|---|---|
| CLAIM-1 | Two conflicting uses of one exclusive right are never both in effect on a replica that knows of both, unless both were settled. How much there is of something is said in the part that it is in. | Bob hands the one role of chair to Carol on his phone and to Dave on his restored laptop. Alice's device lets both act. Or one seat is given to Bob in one part and to Carol in another, and every device knows of both. | cheating member, restored copy | Lean |
| CLAIM-2 | Two different people are never both told that they finally hold the same exclusive thing, while no more deciders fail than declared. | Two offline phones both show "seat 12A is yours". | cheating member, restored copy, absence | Lean, Veil |
| CLAIM-3 | No set of changes that counts takes an amount past a limit declared strict. A type that keeps such a change, and reports the breach instead, does not call its limit strict. | One console is left. Two offline sellers each sell it, and stock is -1. | cheating member, absence | Lean |
| CLAIM-4 | A claim that never became final stops blocking others on recorded evidence, under a rule fixed before it was made. | A phone claims the last ticket and falls into a lake. It can never be sold. | absence | Veil |
| CLAIM-5 | While a claim waits, its author can keep making edits that do not depend on it. | A booking is pending and the guest cannot type a note in the same document. | absence, relay | Lean |
| CLAIM-6 | If the deciders a claim's rule needs can keep exchanging what they know, some claim to the thing becomes final. | Two people want seat 12A. Both phones show "pending" for ever, though everyone is online. | relay | Veil |
| CLAIM-7 | A result is reported final only when everything it rests on, its author's permission included, is final too. | Mallory restocks one console and its sale is reported final. Her restock is then excluded, and stock is -1. | cheating member, removed member | Lean |
| CLAIM-8 | Where a rule counts people, one person counts at most once, however many devices and agents act for them. Whether an agent's word counts at all is for the rule to say. | An expense needs two approvals. Mallory approves, then her bot approves for her, and it is paid. | cheating member, restored copy | Lean |
