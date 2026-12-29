# Building on it

[Words, rules and columns](../1039-scope.md).

## For the application

| ID | Must hold | Broken when | Against | Shown by |
|---|---|---|---|---|
| APP-1 | A different collaborative application can use the library without changing the library's own rules. | A planning app has several teams and no single owner, and the library works only for documents with one owner. | honest | example |
| APP-2 | Documents can nest and combine types, including shared text inside lists, maps and trees. | Shared text cannot sit inside a list item, so every document is one flat text. | honest | example |
| APP-3 | An application can have chosen edits take effect together, or only after the edits they answer, accepting that they may wait. | An app moves money between two entries. Bob sees one half, and the library offers no way to prevent it. | relay | Lean |
| APP-4 | The application can learn that a shown value was chosen over another made at the same time, and get the other one. | Two people each rotate a shared password. The screen shows one, and the other working password cannot be found. | honest | Lean |
| APP-5 | A document can be opened, read and edited in part. What comes along is what shared acts and declared links need, and a little for each person who ever wrote there, however often they did. | Reading today's 50 messages means checking five years of conversation. Or Dana opens a note of five letters, and her phone first fetches 41 MB of signed words about other notes. | honest | Lean, measure |
| APP-6 | An edit can be made to depend on what its author had seen, and fail if that was out of date because of something that counts. If such edits stop each other, at least one stands, the same one everywhere, whatever unrelated things happen. | An agent closes a ticket because tests passed. Bob had recorded a failure the agent had not received, and the ticket stays closed. Or two people each give a job away "if nobody has it", and nobody gets it. | honest | Lean |
| APP-7 | An edit can be marked as made by an agent for a person, and then never passes as made by that person. | A bot approves an expense and the ledger says Alice did. | cheating member | Lean |
| APP-8 | After a removal the application can list the surviving content that person had been able to read, including what others who had not heard sealed to them afterwards. | A contractor leaves and nobody knows which of 200 shared passwords to change. | removed member | Lean |
| APP-9 | The application can show someone the document as it stood at a point it chose to keep, and who changed what since, as far as they may read what was there. What was erased or thrown out since is shown as that. | A clause differs from last week. Nobody can see what it said or who changed it. | honest | Lean |
| APP-10 | The changes an application is told about, applied in order to what it last had, always give exactly what the library now shows that reader. | Alice's editor is told of a catch-up and of a deletion at places that do not fit each other. From then on each letter lands one place beside her cursor. | interruption, honest | Lean, test |
| APP-11 | Where a choice is the application's or a type's to make and nobody made it, the library says so before the first document exists. It never quietly picks the answer that loses writing or shows it to more people. | The maker of a club app never says whether the past is shared. Dana is admitted and reads two years of deleted remarks about her. | our own mistakes | test |
| APP-12 | A person can hand over a report from which a wrong or stuck result can be produced again. It holds no content they did not choose to include, and says which content is needed if it cannot do without. | Alice's total says 40 and Bob's 47. The developer can make neither happen, and asks them both for the whole ledger. | our own mistakes | test |
| APP-13 | What was declared for a document is part of it. Everyone in it can see it, every device goes by the same answer, and only someone entitled can change it. A change never shows more of what was written before it, or loses any of it. | The club's past is hidden. In March an update of the app declares it shared. Dana joins in April and reads a remark that Alice was told no newcomer would see. | our own mistakes, old software | Lean |
| APP-14 | A type can name a small part of each item, such as its title. Whoever may read the items can fetch, check and order these alone. A list never shows another title than the item does, and one that is missing is shown as missing. | Dana opens one of two thousand notes on her phone. The list beside it has two thousand rows without a name, or the phone fetches all the notes to find out. | honest | Lean |

## Must stay possible

Each is something an application will need. Nothing the library stores or sends may make it impossible, because these are very hard to add later. All fourteen are shown by review of the first stored form.

| ID | Must stay possible | Ruled out when |
|---|---|---|
| OPEN-1 | Adding entries without being able to read the others, as in a form or an intake sheet. | Anyone who can add an entry can also read the rest. |
| OPEN-2 | Contributions that readers cannot link to one person, where an application offers it. | Every record must carry a lasting author name. |
| OPEN-3 | Hiding from a relay that two uploads came from the same unnamed sender. | The relay must check each upload against a lasting label. |
| OPEN-4 | Sharing a chosen summary with someone who may not read what it summarizes. | A reader of any result must hold all its inputs. |
| OPEN-5 | Proving one record's author and content to an outsider without opening others. | Checking one record needs the right to read the whole chart. |
| OPEN-6 | A sign-off that keeps covering exactly what the person was shown. | A sign-off can only point at "the note", which later edits change. |
| OPEN-7 | An audit that shows a reader whether an earlier entry was left out. | An export of entries 1 to 13 and 15 to 20 checks as complete. |
| OPEN-8 | Taking back everything one agent run did, without touching others' work. | Nobody can tell which edits came from that run. |
| OPEN-9 | Large attachments that share the document's rights, erasure and checking. | Attachments are plain links outside the library. |
| OPEN-10 | Protection, from the day it is added, against a future quantum computer. | The stored form has no room for larger keys and signatures. |
| OPEN-11 | Live signals such as cursors that are as secret as content. | The relay has to read them to pass them on. |
| OPEN-12 | A person finding out that they were served different software from everyone else. | Whoever stores the documents also supplies the program, and nothing lets two people compare. |
| OPEN-13 | Changing or erasing the name a person goes by, everywhere, without touching what they wrote or whether it can be checked. | Every edit carries the name. Dana changes hers, and each old comment goes on showing the former one. |
| OPEN-14 | A document that anyone may read without joining, where a reader can check what they see and costs the members nothing. | Reading needs admission. A town publishes a flood notice, and every volunteer's phone has to keep forty thousand names. |
