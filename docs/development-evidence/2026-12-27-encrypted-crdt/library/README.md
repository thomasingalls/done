# The first small library

**It gives the same answers as the proved model, whether a device holds single edits, later words, a mixture, or only one note.** That held for 1,600 groups of people playing by chance and 6,400 heaps of false and odd records, 159,000 cases in all. A note of 1,152 letters out of 103,000 opens with 25 KB in 40 milliseconds. Everything takes 819 KB and 1.7 seconds.

**It keeps more than the [experiment](../proofs/README.md) did, and one decision explains most of it.** For text by up to three authors who sign later words, a newcomer keeps 7 to 22 bytes beside each letter shown, and somebody who may see what was deleted 4 to 26. In the experiment it was 0.7 to 5.7. Here nobody can give one name to two edits (EDIT-3). That costs about 1 to 20 bytes for each letter. Two more hide which letters a sealed text is made of.

[Overview](../README.md) · [What every edit has to carry](../1063-what-an-edit-carries.md) · [Proof of who wrote what](../proofs/README.md) · [What will it take?](../model/README.md)

## What it is

It lives in the small world of [Spec.lean](../lean/Spec.lean). One person began the document and alone gives and ends rights, for each part, to read or to change. A part holds notes, and a note holds letters. People add notes, type, delete and bring back. The founder erases for good. One person is one device. It is 1,110 lines for Node 26, with nothing but `node:crypto`.

1. **What a device holds is a set of signed records and of letters given for them.** Every answer follows from the set. The order of arrival makes no difference.
2. **A record's name is a hash over all it says.** So nothing can refer forwards. A letter is known by the edit that typed it and its number in it.
3. **Places** are those of [the first experiment](../places/README.md). An edit says which letter it hangs from.
4. **Locks** are those of the second: one hash for the letters of an edit, a secret for each letter, and only a hash for what is gone.
5. **Everybody with a right in a part gets its records. Only readers get letters and secrets.** Each message has a key of its own, sealed to each person. A relay sees a label and a size in steps of 2,048 bytes.
6. **Anything can arrive.** Nothing that we sent made it throw, stop or lose anything.

`replica.mjs` is one device: what arrives, what leaves and what its owner does. `judge.mjs` says what counts and what is lacking, `records.mjs` what is signed, `rows.mjs` how it is written short, `sealing.mjs` who can open it, `locks.mjs` what each letter's secret is, and `order.mjs` where things stand.

## A record, field by field

Bytes for one letter typed behind another. The text is what is signed. Only rules are sent and stored like that. An edit that travels alone is a row of its own. In a longer row only what is not as expected is written.

| Field | Text | Alone | In a sitting | What it says |
|---|---|---|---|---|
| kind, doc, author, part | 178 | 70 | 0 | What it is, where, by whom |
| permits, under | 75 | 38 | 0 | The permission it was made under, and its number |
| nonce | 13, first 33 | 0, first 24 | 0 | Chance, where a sitting begins |
| before, count | 65 | 3 | 0 | Its author's edit before it in this part, and how many there were |
| after | 56 | 35 | 0 | An edit in the same note that its author had seen |
| heard, despite | 75 | 39 | 0 | The last rules its author had heard, and their highest number |
| makes, lock | 63 | 33 | 1 | How many letters, and the hash that stands for them |
| place, needs | 124 | 40 | 0 | What it hangs from, and the note it stands in |
| hides, reverses, erases, undoes | 51 | 0 | 0 | What it deletes, brings back or erases: nothing |
| Which of these are not as expected | | 4 | 1 | |
| signature | 92 | 65 | 0 | Only the last edit of a row has one |
| **Together** | **792** | **327** | **2** | |
| Its letters, sealed apart | | 108, and 6 each | 3 each | The name of the edit and a seed go with them when it is alone |

A name takes 32 bytes the first time, and then 1 to 3. A row takes 100 to 200 bytes beside its edits. **A later word** says which edit was the last of the sitting (`before`), which came before the first (`from`), and which notes were touched (`touches`). At the end of its sitting it takes 5 bytes more than none. In a reply that leaves its edits out it takes about 120.

## What a later word is for

Each edit names the one before it, so the signature under the last one stands for all. Whoever has those edits can drop the other signatures. **That needs no later word, and works for an author who never comes back.** Two things do need one. **It brings one seed for all letters of the sitting**, not 16 bytes for each edit. That goes out only now, or people could test guesses at what comes next. Whoever may not have all the letters gets only what is left of it. **And it says which notes the sitting touched.** Without that nobody could open one note alone. `rest()` signs it when the owner pauses, also for sittings that a crash cut off. It signs nothing for a sitting that changed something which is not here, as on a phone that has only one note. Bob's new phone does not know in which note the letter stood that his old one deleted.

| Rule of the experiment | Here |
|---|---|
| A word covers what its author did not delete meanwhile, and names the word before | It stands for every edit. A reader puts each together again to the last letter, or the signature does not fit |
| Two words that show different letters contradict each other | Cannot happen. Other letters make another name, so it is another edit |
| A removal inside a sitting takes the single edits along | Not needed. A removal lists names, and each edit keeps its own. Those that are refused still vouch for the ones before them |
| A later word by somebody who is out does not count | The same, unless whoever ended the right honours the last edit it stands for. Then nothing else that it names is looked for, unless it was honoured as well |
| A sitting is known by chance, and a restored device begins a new one | The same. It also ends after 256 edits, or sooner if some are large |

**Two edits under one number (EDIT-3).** Mallory signs "40" and "10", both as her first edit. They have two names. Alice got one and sees 40. Bob got the other and sees 10. Carol deletes the 10, and that never touches the 40. Once somebody has both, both stand on the page, for everybody alike. Nobody has to notice anything, and nobody can call it cheating, because an honest device and its clone look the same.

## One note without the rest (APP-5)

`give(you, note)` sends one note, `judge.page(part, note)` shows it, and `judge.lacking(part, note)` names what is not here and may change it.

**What comes along:** all rules, and every sitting in which something touched the note, or on which such an edit rests. Of every other sitting only the later word. If there is no such word, its edits. Whatever else would seem to be lacking over there comes along as well, for example what somebody deleted elsewhere in the same sitting. So nothing is called lacking that the giver has.

**How a device notices.** Alice's "do not" gets lost, and Dana sees "I agree". Then Bob corrects a letter in it. His deletion names something that Dana does not have, so it is on her list. Whatever changes a thing names it, and every edit names its author's edit before it. The list has each name that is not here. It leaves out what its author's later word puts in other notes only. While the list is not empty, an application may not call the note complete.

**An empty list does not say that the note is complete.** It cannot tell

* that the newest edits or rules are missing, as long as nothing here names them ([limit 21](../1042-limits.md)), or that somebody lied in a later word about what they did themselves, until that arrives;
* that an edit is missing which touched two notes, if only work in the other note names it;
* that an honoured edit is missing which only the end of a right names, while other sittings of that person are not here either;
* what somebody wrote under a permission that is not here, if they have no other. It waits. Anybody could cite anything.

Whoever was given everything can ask `judge.missing()` as well. It has the second and the third of these.

**Nor can such a device end a right and honour everything.** It does not know everything. If Alice did that on a phone with one note, Bob's work in all others would be refused. So `dismiss` and `shut` throw as long as something by that person is known not to be here. Then she fetches it, or says what to keep.

## How it was checked

* `compare.mjs` plays groups of three to five people. They write, cheat, lose messages, clone devices, end sittings, begin again with one note, and tidy up. The [proved model](oracle/oracle.mjs) gets the same evidence and has to give the same answers. What the library does otherwise on purpose stands at the top of that file, and is held against something worked out there. 3,054 times somebody asked for one note, and 2,328 times they got less than everything. It has to look as if all the rest were there. 2,728 times an edit was held back that had to be on the list, and 2,199 of these were the note itself. 2,278 times one was held back that nothing named, or that did nothing in the note, and it must not be on the list.
* `check.mjs` tries real bytes: 23,000 changes to records and rows, edits put in front of genuine ones, guesses at letters with every seed that somebody was given, sizes, clones, floods and stories.
* Both read messages with a second program, `by-hand.mjs`. Of 253 careless versions of the library each was noticed, 176 by the first and 77 by the second. A few show only after 100 to 300 groups.

## What it takes

Real editing, one note for each recording. The text came out as recorded, except the one that [cannot be judged](../places/README.md#what-came-out). Bytes for each letter shown, beside the letter itself, without rules. First for somebody who may see what was deleted and so keeps it, then for a newcomer who may not.

| Recording | Edits | As they were sent | In rows, no later word | With later words | The experiment, with and without later words |
|---|---|---|---|---|---|
| A blog post | 5,669 | 84 | 6.5, 7.6 | 4.1, 6.8 | 0.8, 16.7 |
| A specification | 6,523 | 65 | 6.9, 7.2 | 5.4, 6.9 | 0.7, 12.7 |
| Code | 17,052 | 162 | 28.9, 11.8 | 25.8, 11.7 | 2.6, 21.4 |
| Another blog post | 34,158 | 280 | 22.5, 22.2 | 15.1, 21.6 | 5.7, 56.7 |
| More code | 8,182 | 227 | 24.4, 17.7 | 18.9, 17.7 | 3.0, 35.2 |
| Two people, live | 4,679 | 103 | 8.2, 9.0 | 4.8, 7.0 | 0.7, 19.6 |
| Two people, live, with delay | 6,851 | 145 | 10.4, 11.4 | 5.7, 8.6 | 1.6, 26.1 |
| Commits by 375 people | 19,966 | 55 | 9.6, 10.6 | 8.7, 10.4 | 7.3, the same |
| Commits by 204 people | 27,543 | 449 | 66.9, 47.2 | 56.1, 46.8 | 25.3, the same |

Of each number in rows, 2.0 is there so that the size tells no letter, and 1 to 5 are for the facts. The rest is what became of deleted letters. Whoever may see them keeps 3 bytes for each. A newcomer keeps 32 for each edit whose letters are all gone, and 32 and a seed or two for each hole in another one. The experiment let an author sign anew what was left and forget what they had deleted themselves. A name that nobody can use twice does not allow that. **An author who never signs a later word costs at most 1.8 times as much to keep here, and up to 29 times as much there.** But all that they ever wrote comes along with every note.

**Sent.** Half of the edits take 470 to 520 bytes, and 99 in 100 at most 530 to 3,000. A message to three people is 2,048 bytes for half of them and at most 4,096 for 99 in 100. The experiment had 215 and a goal of 256.

Milliseconds of one laptop's processor, which was busy with other things. A newcomer checks what comes, judges it, and shows the first note.

| Document | Everything: size, to give, to check, to judge, to show | The first note alone: the same | One more letter in it: to make, to receive |
|---|---|---|---|
| One note of 1,083 letters | 12 KB, 26, 21, 4, 8 | | 11, 4 |
| One note of 10,449 | 84 KB, 115, 135, 41, 60 | | 76, 35 |
| One note of 31,510 | 250 KB, 341, 397, 114, 152 | | 242, 122 |
| Three notes, 101,963 letters | 809 KB, 1,322, 1,244, 455, 151 | 31,510 letters: 258 KB, 660, 380, 82, 119 | 444, 313 |
| Four notes, 103,116 letters | 819 KB, 1,338, 1,349, 363, 8 | 1,152 letters: 25 KB, 126, 32, 1, 4 | 297, 265 |

The experiment opened 100,000 letters in 0.4 to 0.9 seconds, and here it takes 2. **What is slow is that every change has everything judged anew.** One more letter in a small note takes 297 ms with 102,000 letters beside it, and 11 without them. A second program has to keep what it worked out, and judge again only what a new record names. On the phone and the line of [the model](../model/README.md) the small note is there in less than a second, the one of 31,510 letters in 4 and everything in 12.

## What was learned

1. **Opening in part needs a promise by each author, not by whoever passes things on.** The lists ask a device to say that something is missing when it knows (KNOW-9). APP-5 should ask that it can know.
2. **Whoever has only a part must not speak for the whole.** That holds for a later word, and for the end of a right that honours everything. RIGHTS-8 keeps what whoever removes somebody "had already received". It should say what that means on a phone that has only one note.
3. **EDIT-3 can be kept in full.** Whether that is worth the price is for the project owner. Longer edits make it cheaper.
4. **A removal could name one edit instead of all (COST-22)**, because that one names those before it. Here it still lists each.
5. **What an edit says that its author had seen should be in the same note.** Otherwise every note seems to lack something.
6. **Whatever cannot be turned into bytes and back in one way has to be refused at once.** Otherwise it is kept, and lost when it is passed on. Half a character in the name of a part was enough.
7. **A list of notes with their titles should be a note itself.** Whoever opens one note learns only the names of the others.
8. **The model of costs is too low.** It takes 212 bytes for an edit and 1.5 for each letter ever typed. Here it is 470 and 1.5 to 8.

## What it does not do

* Limit what one person makes others keep. A stranger who knows the document can send 10 KB that take 1.2 GB and six seconds (COST-4, COST-5, COST-7).
* Notice a copy of a running program's memory. Whoever opens a stored copy begins a new sitting. Two copies in memory would go on in one, and two acts could then have one name (EDIT-2).
* GO-20 against a cheat, and TEXT-1 for characters made of several parts. EDIT-12 holds only if an application saves before it sends.
* What the screen showed (EDIT-14), what an act will change (UNDO-5, RIGHTS-33, SECRET-11, SECRET-14), who has not heard (RIGHTS-35, SECRET-31), leaving (RIGHTS-31), closing (GO-23 to GO-26), successors, new keys, times, or an end to absence (FORGET-22 to FORGET-25). So deleted letters stay for ever with those who may see them.
* Crashes while saving, two windows on one device, real relays and other platforms were not tried.

## Run it

This folder needs `../places`, `../proofs` and `../lean` beside it, and Node 26. Lean 4.36.0 compiles the model the first time. The recordings are those of [the first experiment](../places/README.md#run-it-again).

```
node compare.mjs <folder with lean and leanc> [first group] [how many]    150 groups by default, a minute
node check.mjs                                                            half a minute
node measure.mjs <folder with recordings> sizes                           a minute
node measure.mjs <folder with recordings> times                           a minute
node compare.mjs <folder with lean and leanc> careless 0 4                the first four careless versions, a minute or less for most
node check.mjs careless 0 2                                               the same for the other list, two in a minute
node oracle/check.mjs <folder with lean and leanc>                        whether the model is asked in the right way, ten seconds
```
