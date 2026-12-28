# Phase 1041 · What each kind of data owes its users

Patch 0442 · [Scope and words](1039-scope.md) · [Lines for every type](requirements/1-editing.md) · [What cannot hold together](1042-limits.md)

**How much history a type needs depends less on the type than on the ways of taking things back.** A plain total needs little once none of its changes can be excluded. The same total with "take back Alice's part" needs every part. So obligations belong to a type *together with* its undo, exclusion and return rules.

## Promises of particular types

| ID | Must hold | Broken when | Against | Shown by |
|---|---|---|---|---|
| SEQ-1 | One order covers every element ever inserted, deleted ones included, and every view agrees with it. Only a move changes where something stands. | One reader sees a x b. After x is deleted another sees b a. | everyone | Lean |
| SEQ-2 | A new element appears exactly where its author put it among the elements the author saw, until somebody moves one of them. | The text is pX. Bob types Y between them and others see pXY. | honest | Lean |
| SEQ-3 | In a type whose items are placed by hand, runs typed forwards at one place at the same time, by any number of people, are never mixed. | "milk" and "eggs" become "meiglgks". | honest | Lean |
| SEQ-4 | Items one person adds one above another are not mixed with items others add there at the same time, wherever some order avoids it without mixing runs typed forwards. | Alice puts three tasks at the top of a list, each above the last. Bob does the same offline. The merged list alternates hers and his. | honest | Lean |
| SEQ-5 | An insertion beside a deleted element lands between that element's surviving neighbours. | The text is a x b. While x is being deleted, Carol, offline, types ! after it. Her ! appears before a. | absence | Lean |
| SEQ-6 | Deleting a stretch removes only elements its author had seen, unless the deletion openly covers what is added meanwhile (TYPE-19). | Alice deletes a line while Bob types a word inside it offline. After syncing, his word is gone. | honest | Lean |
| SEQ-7 | Something typed in place of what its author just deleted stands where that stood, in front of what others typed behind it meanwhile. | Alice corrects the full stop in "90s." to a comma while Bob types " The" behind it. The page reads "90s The,". | honest | Lean |
| SEQ-8 | In a type that orders its items by time, nothing stands above something its author had seen. Things made apart stand in order of the times they state, as far as that allows, and the same everywhere. | Bob's phone is an hour slow. He answers Alice's question, and his "Yes, do it" stands above it. | honest | Lean |
| TEXT-1 | No accepted edits leave part of a character that was typed as one. | Deleting half an emoji leaves a broken symbol. | cheating member | Lean, test |
| MARK-1 | Formatting never changes which characters the text holds. | Alice makes a word bold while Bob corrects a letter in it, and the word appears twice. | cheating member | Lean |
| MARK-2 | Formatting on a range covers text inserted strictly inside it at the same time, even after all its original text is gone, unless that kind of mark says that it covers only what its author saw. | Alice makes a phrase bold while Bob types "brown" in the middle of it. "Brown" is the one plain word. Or she marks "Dana may sign" as approved while he puts in "not", and that is approved too. | absence | Lean |
| MARK-3 | Text typed at the edge of a mark joins it exactly when that kind of mark says so. | Links are declared to end where they end. Bob types after one and his words join it. | honest | Lean |
| MARK-4 | Two marks of one kind on the same text both stay exactly when that kind of mark allows it. | Alice's and Bob's comments cover the same word, and only one comment is left. | honest | Lean |
| MARK-5 | Where two marks that cannot coexist overlap, only the overlap is decided. Each keeps its effect on the rest of its range. | Alice colours "The fox" red while Bob colours "fox jumped" blue. The merged text has no red at all. | honest | Lean |
| REG-1 | A write replaces every value its author had seen. | Alice sees red, sets blue, and everyone settles on red. | relay | Lean |
| REG-2 | A field that keeps rivals shows every value that no accepted write had seen and replaced. | Two prices are set at once and Carol is shown one. | everyone | Lean |
| REG-3 | If the winning value is excluded, every replica then shows the same remaining value. | Blue replaced red, and blue is then excluded. One device kept red and shows it. Another had dropped it and shows nothing. | removed member, cheating member | Lean |
| SET-1 | A removal takes away every addition its author had seen. | Alice and Bob each add milk. Carol sees both and removes it, and it stays. | relay, restored copy | Lean |
| SET-2 | An application chooses whether an addition or a removal made at the same time prevails. | Alice bars a guest while Bob adds the same guest. This application needs barring to win, and the library always lets the guest in. | honest | Lean |
| MAP-1 | Changes to different entries never affect each other, unless the type declares that they belong together (TYPE-8, TYPE-9). | Moving an image undoes its resizing. | everyone | Lean |
| MAP-2 | When two people create the same entry at once, everything each put under it is kept, and rival single values can both be read. | Both create today's page offline, and one page is gone. | honest | Lean |
| SUM-1 | A total is its start plus every change that counts, each counted once. | Alice adds three and Bob seven. The total is seven. | everyone | Lean |
| SUM-2 | After a contribution is taken back, the total is what it would be without it. | Alice adds three, Bob seven, and Alice's part is taken back. One device still shows ten. | removed member | Lean |
| MOVE-1 | An item moved to two places at once ends in exactly one. | A card shows in both lists. | everyone | Lean |
| MOVE-2 | An edit to an item reaches it wherever it has moved, if its author may change it there. New readers see it only as SECRET-37 allows. | Alice moves a slide while Bob edits its title. The moved slide has the old title. | honest | Lean |
| MOVE-3 | Text typed inside a passage while someone else moves that passage arrives with it, or the application is told that it did not. | Alice moves a paragraph up. Bob, on the train, adds a word to it. His word is left alone in the old place. | honest | Lean |
| MOVE-4 | Work that goes to another part, moved or brought along (GO-24), can be checked and read there from what people there may be told. It shows who made it, tells them nothing more about the part it came from, and uses the bound of whoever brought it. | Alice moves a note from the board's part to the staff's. Carol, who had not heard, corrects a word in it. Every reader in the staff's part learns that she works with the board, or waits for ever for news they may not have. | limited reader | Lean |
| TREE-1 | No accepted moves put an item inside itself. | A goes into B while B goes into A. | cheating member | Lean |
| TREE-2 | A move never makes an item disappear for anyone who may read both places. | A goes into B while B goes into A, and both folders vanish from the outline. | everyone | Lean |

## Choices that every type has to make

Much of what happens when two people work apart is a decision about the product, and it differs from one kind of data to the next. TYPE-28 asks every type to answer each row. The columns on the right are what we expect to surprise people least. The project owner agreed with them on 28 December 2026 as a starting point. Nobody has tried them on users.

| # | Choice | Running text | List of tasks | Chat | Ledger | Lines |
|---|---|---|---|---|---|---|
| 1 | Two people change one value apart | The letters merge | One shows, the other is offered | Only its author edits a message | Both show, marked | REG-2, APP-4 |
| 2 | Two people make equal things apart | Two | Two | Two | Two, or one if the bank's number is equal | TYPE-10, TYPE-11 |
| 3 | The order of things made apart | Each run whole | Each run whole | By time | By time | SEQ-3, SEQ-8 |
| 4 | Something is deleted while another adds inside it | Only the new words stay | A task returns. A list keeps only the new task | It goes, and the author is told | It returns, marked | TYPE-12, TYPE-13 |
| 5 | Which changes save a deleted thing | New words | New words and subtasks, not a tick or a drag | None | A new amount | TYPE-13 |
| 6 | Whether "clear" covers what is being added | No | No | No, but a moderator can | No | TYPE-19, SEQ-6 |
| 7 | Who may look up what was deleted | Everybody | Everybody | Nobody | Everybody | SECRET-39, SECRET-34 |
| 8 | Whether a deletion leaves a mark | No | No | "Message deleted" | Yes, and both lines stay | KNOW-8 |
| 9 | Votes and approvals of someone who is gone | A sign-off stays, marked | A task stays with them, marked | Reactions stay | Used ones stay, others lapse | TYPE-27 |
| 10 | "All they did goes": which acts | What they typed, not what they deleted | What they made, not ticks or moves | Messages and reactions | Entries that are not final, shown as taken back | RIGHTS-33 |
| 11 | And what others put inside it | Stays | Stays, and so does the list | Replies stay under "message removed" | Entries stay | TYPE-12 |
| 12 | Undo when somebody has changed it since | Takes out one's own letters | Leaves theirs | One's own message | Writes an opposite entry | UNDO-6 |
| 13 | What a vote, tick or approval answered has changed | A sign-off lapses | A tick stands | A reaction stands, with "edited" | An approval lapses | TYPE-27, OPEN-6 |
| 14 | A change after something was closed | Not closed | Not closed | A closed poll refuses it and says so | Refused for that month, offered for this one | GO-23, GO-25 |
| 15 | An erased item in totals and quotes | Nothing is left | No longer counted | The quote goes blank | The amount stays, the words go, and whoever erased is told | TYPE-26 |
| 16 | What a reference to a range covers | What comes to stand inside it | The whole list | Not used | Everything dated in the month | UNDO-8, MARK-2, MARK-3 |

One row is the same for every kind of data, because the project owner settled it: whoever is let back in takes the group's history as it is (RIGHTS-36).

## What the familiar constructions need and reveal

This table is background, not requirement. It describes well-known ways of building each type, and another construction may need or reveal less. The last column is about whoever does the merging. A reader is bound to learn only what changes an answer they may see ([limits](1042-limits.md) 1 and 15).

| Type | Later edits can depend on | An old value matters again when | What an ordinary merge shows whoever runs it |
|---|---|---|---|
| Sequence of sealed items | Which elements exist, their places, and whether each was deleted, excluded or never seen | A deletion is undone or its author excluded | How many items there are, their order, when they changed, and often where others were deleted |
| Text | The same, plus the insides of characters made of several units | The same, or a comment points at deleted text | The same, and every run's length |
| Formatting marks | Which competing mark ranks higher, and both edges of each mark, even over an emptied range | The winning mark is excluded, or someone types into an emptied range | Which ranges carry competing marks |
| Single value | The current winner and each write's rank. Reporting that a value was hidden unseen (KNOW-11, APP-4) also needs what each write had seen | The winner is undone or excluded | That a value was replaced, and how often |
| Rival values | Exactly which values each write had seen | Undo can bring back several at once | Which writes replaced which, and how many rivals there are |
| Set by content | Which additions each removal had seen, and **which contents are equal** | A removal is excluded | Equality of hidden contents, to whoever does the matching |
| Set by identity | Which additions each removal had seen | A removal is excluded | Which additions each removal took away |
| Map | What each deletion of an entry had seen, and which creation holds the entry now | Someone was editing inside a deleted entry | Which items share an entry |
| Total | **Which changes it already includes**, and the amount of each that could still be excluded or taken back | A change is excluded or taken back | Any single amount, to someone who sees the total before and after |
| Movable list | Which move ranks highest and, where places are given by reference, the places items have left | The winning move is excluded or, where places are given by reference, someone inserts beside an old place | Where items used to be |
| Tree | Every move that an earlier-ranked one could still cancel or revive, and where each item came from | An earlier-ranked move arrives late, or a deleted subtree contains something moved out at the same time | Whether a move would have made a loop, including through hidden folders |
| Nested document | Which creation of the container each edit was made in | The container returns, and its whole inside with it | The shape of the nesting |
| Conditional operation | Whatever its condition reads | Any edit changes the condition | Whether the condition held |

Two entries correct the framing this began from.

* **An add-only total is not enough by itself.** A device that kept only "10" cannot tell a resent +3 from a new one.
* **Whether a late letter depends on a deleted neighbour is a choice.** It follows from placing a letter *by reference to* its neighbour. If each letter carries its own place, a late insertion beside a deleted letter needs no record of that letter. The cost moves into the letters that remain. Their places can grow with the deletions around them, gaps between places show where something was deleted, runs can mix unless the places are made to prevent it, and a place must never be used twice. [Published work](https://software.imdea.org/~gotsman/papers/editing-podc16.pdf) proves that some space in proportion to deletions cannot always be avoided for lists that send and apply every edit at once.
