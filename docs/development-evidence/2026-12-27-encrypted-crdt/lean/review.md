# What seven rounds of review found

[Guide](README.md)

Reviewers who had not written the statements tried to break them. The most useful question was: **can you build a library that keeps every statement and is still plainly bad?** Each time the answer was yes. The bad libraries were real Lean code with proofs, so there was nothing to argue about. The best of them stay in [Breaks](Breaks.lean) as permanent checks.

| Round | A library that kept every statement and yet | Cause | Now |
|---|---|---|---|
| 1 | showed nobody anything | Statements said what must not appear, never what must | What is shown, listed and credited is fixed exactly |
| 1 | gave everybody everything from the second parcel on | Statements were about a device that had received one parcel | FORGET-5 carries them to any device state |
| 1 | let one lost act bring back another person's deleted note | A deletion rested on everything it deleted | It only has to know them |
| 2 | tidied up once in its life, then kept erased content for ever | What a device still holds was stated for its first tidying only | Stated for any mixture of receiving and tidying |
| 2 | made empty stored copies, and wrote content into their label | The same | The same |
| 2 | repeated a harmless fact as often as a secret number said | Replies were compared as sets | They are compared as whole lists |
| 2 | gave away that somebody had a draft when two people compared | What a device holds and what it compares were one thing | They are two, and only what is for every member is compared |
| 3 | honoured acts that a removed person had not made yet | Nothing limited what a written removal may list | It lists only acts that are here |
| 3 | told the relay who the members are, through the label on a stored copy | Only content had been varied | The label says nothing about what is inside |
| 3 | turned everybody's page round when a stranger wrote | Nothing said that a page has one order | SEQ-1 is stated for whole libraries too |
| 4 | typed a word for somebody and hid everything else on the page with it | The act that a library writes for a person had to count. Nothing said that it does nothing else | EDIT-15 |
| 4 | told the relay the answer to a poll by how long its reply was | Sizes were compared for parcels and stored copies, and not for replies | SECRET-2 covers replies |
| 4 | told a removed person nothing, so that on their own device all they went on writing looked accepted | What somebody outside is told had an upper limit and no lower one | RIGHTS-32 |
| 4 | threw away what was still waiting when its author was removed | Only what already counted was protected | RIGHTS-8 |

**The pattern.** The first round found gaps in what a library *shows*, the second in what it *keeps*, the third in what it *writes*. Each is a kind of output that the round before had not thought to list. Whoever tests a real library should list all its outputs first, including sizes, labels, order and repetition.

## Other corrections

* **Statements that a do-nothing version met.** About a dozen of the smaller ones had this fault at some point, among them "a deletion removes only what it lists" (met by never deleting), "nobody is told twice that they won" (met by telling nobody), and "a time is called supported only with a witness" (met by never saying so).
* **False when first written.** An act that does not count can still set another free that was waiting to hear of it (MERGE-9). A final answer stays final only if names are unique (KNOW-7).
* **Contradicted each other.** TYPE-20 first said that a condition may not depend on what the judging device knows. APP-6 needs exactly that. TYPE-20 now asks for the same answer from the same evidence.
* **Step models in which the danger could not happen.** A flood that used nothing up, a device that never sent anything twice, and a tidying during which only one thing ever arrived. All three now happen.
* **Claims in comments.** "One way of placing letters keeps all five order lines" was too much. It keeps simple cases of all five. For SEQ-4, people who started between different neighbours can still have their items mixed.
* **Lists.** RIGHTS-10 was reworded, SEQ-4 now yields to SEQ-3, and "needs" was made precise for deletions.

## The fourth round

It looked for four things.

**Libraries that pass and are still bad.** The four above and three more. `meddler`, in [Breaks](Breaks.lean), has several of these faults at once.

**Statements that no library could keep together.** There were 24, and most were one of these four kinds.

| Kind | Example | What gave way |
|---|---|---|
| The answer depended on who was heard first | Dana and Eve use one invitation, apart. Each device admits a different one, for ever | RIGHTS-23, JOIN-14, and the word "heard" in UNDO-2 |
| Only one of two statements knew of something | A removed manager goes on managing. A page with one lost file shows nothing. Redo brings back what somebody else has deleted since | RIGHTS-15, LOCAL-5, UNDO-3 |
| A settled answer had not reached every statement | An application shares its past, and another statement forbids sending deleted text | SECRET-13, and likewise KNOW-11, TYPE-15 and LOCAL-15 |
| Two small worlds, one without something that the other has | Limits, claims, conditions and closing give grounds for refusing that `Good` does not list | The comments, which now say what each world leaves out |

Mending them turned up one more. COST-18 let nothing with a last day be shown without a trusted time, so a teacher on a plane could not read notes that had months to go. The application now says whether a device may go by its own clock.

**Statements that would not have prevented the story beside their line.** There were 16. In RIGHTS-13 the list inside a removal was never used. In COST-5 a bound could not be raised.

**Promises that nobody had written down.** There were 15, among them EDIT-14, GO-24, RIGHTS-34, SECRET-36 and FORGET-24. They came from imagining applications that the lists had not thought of: a school, a flood notice, a calendar that parents share after a divorce.

## The fifth round

Six reviewers, about 110 findings. Four looked again for bad libraries that pass and for statements that no library could keep together, this time also among the lines that have no Lean. One asked of every line whether it is the same for every kind of data. One tried to write down a single design that keeps all of them.

| A library or version kept every statement and yet | Now |
|---|---|
| let a removed person write under the number of their next permission, before it was given. All of it counted on the day they were let back in | An edit names the permission, and a name cannot be guessed (RIGHTS-36) |
| told somebody who may read one part about work in the others, through the list inside a removal and through what a new edit says it follows | RIGHTS-8, EDIT-15, SECRET-35 |
| put a lasting "something is missing" on everybody's screen on a stranger's word | KNOW-12, EVOLVE-5 |
| counted every device in the world as Alice's | JOIN-14, RIGHTS-30 |
| wiped all other passwords when one was written over | UNDO-7 |
| warned everybody from their first word on, or carried ten million discarded comments for ever | COST-5, COST-6 |

| No library could keep together | What gave way |
|---|---|
| "Somebody let in without the past sees nothing deleted" and "anybody who may write can bring back what was deleted" | UNDO-7 |
| "What was stored stays" and "no more than the bound" and "everybody stores the same" | COST-5 |
| "An old release waits for what it cannot read" and "nobody can stop other people's work" | EVOLVE-12 |
| "Whatever is beyond the limit may go" and "late work meets one fate" | COST-3 and FORGET-15, by way of two new lines, FORGET-25 and GO-26 |
| "The one who stands first can hand that on for good" and "the same evidence gives the same members" | RIGHTS-34 |
| "A result called final stays" and "closing leaves out what it does not list" | GO-23 |

Then five writers changed the statements, and after each of them somebody else attacked what they had written and mended it. That second look was as fruitful as the round itself. It found that a laptop which shuts out the stolen phone that once let it in would put itself out, that a version could call a sale final before its stock had arrived, and that an old wish to take back a removal counted on one device and not on the next.

Its other results are the [table of choices](../1041-types.md#choices-that-every-type-has-to-make) that each kind of data has to make, [what every edit has to carry](../1063-what-an-edit-carries.md), and eight more rows in the [table of limits](../1042-limits.md).

## The sixth round, after the first program

[The first program](../library/README.md) was compared with the model in 157,000 cases. Where the two were meant to agree, they did. What did not fit was the lists. Then three sceptics judged the way out that we proposed, and refuted half of it. Three writers changed the statements, and somebody else attacked each of them.

| It kept every statement, or did what one said, and yet | Now |
|---|---|
| two honest people saw different pages for ever, because Mallory had named news that does not exist | The sealed message waits for the news, and not the edit (SECRET-40, `Seals`) |
| a restored phone let Bob back in by accident, in 96 of 200 tries | Rules have no numbers (RIGHTS-39, RIGHTS-12) |
| Alice, who had only restored her laptop, was reported as a cheat | A contradiction proves nothing about the person (CHEAT-2, CHEAT-8) |
| removing Bob a second time brought back a month of refused writing | RIGHTS-8, RIGHTS-36, RIGHTS-10 |
| somebody let in without the past read a deleted note by leaving one rule out of what she had heard, and later by citing a permission that knew better than she said | UNDO-7, stated by itself now, and tried from outside the definition |
| one lost rule took a protection away from everybody who had heard of it | What nobody has does not count against anybody (RIGHTS-11, RIGHTS-38) |
| a device showed nothing at all, and so agreed with everybody | GO-20 says what has to be shown |
| two permissions shared two endings between them, and nobody who gave one knew of both | One permission has to name all (RIGHTS-39) |
| the word that something was settled was tidied away together with it | FORGET-26 |
| an old invitation was withdrawn, and whoever had joined by it was out | The withdrawal lists them (RIGHTS-23) |
| one person's change of mind was treated as two people who disagree | RIGHTS-29 |
| a note that was never opened was called complete, and one liar anywhere switched the promise off for everybody | KNOW-19 and APP-5, for each person apart |
| "Untitled" stood above a note whose title had not come | APP-14 |

Writing the quick library turned up two things more. SECRET_30 compares states, which says nothing about memory, and `holds` is a library's own word, so a library could keep erased content in another table and pass. And keeping only the first act under each name, which we had thought harmless, breaks MERGE_2 (`keepFirst_breaks`).

Adding word of what changed was proved right the first time, and still had five ways to be slow that no statement mentioned. They were found by trying to make it slow. Its comparison with the model also missed two mistakes, because no history had somebody lose their right after going past a deletion, and none had content for a refused act of a shared name. **A proof says that the answers are right. It says nothing about time, memory or what is left behind, and those need attacks of their own.**

**What this round adds to the lesson.** A program finds other things than a reviewer. It asked what happens between typing and sending, and what a restored device does next. Nobody had asked that in five rounds. And the way out of a contradiction needs an attack of its own before anybody builds on it: ours would have let Bob read what Carol wrote on a plane.

## The seventh round, several managers

Until then one founder alone gave and ended rights in the whole library, and only a small file said what happens when several people do. Now anybody can be let in to manage a part. Four people worked on it one after another, and each attacked the one before. These were found on the way.

| It kept every statement, or was what the definitions said, and yet | Now |
|---|---|
| Carol could never let Bob in again after Dave had put him out, because Alice had once put him out and let him in | A permission can go on from an earlier one (RIGHTS-39, and `RIGHTS_39_needs_going_on`) |
| two half pardons by Alice's two devices became a whole one as soon as somebody below her named both | One earlier permission has to deal with all that this one cannot (`RIGHTS_6_needs_one_for_all`) |
| Mallory, who was out, signed a permission that listed Bob's line, and everybody saw that line as refused while it only waited | Only a permission that an act itself names can fall (`KNOW_2_needs_it_made_under_that`) |
| a device wrote a permission without any force for somebody who was in already, and a removal without any force for somebody who could not be put out altogether | What a device writes about rights has all the force that its owner can give it (`Full`) |
| Mallory said in a rule that she stood higher than she does, and no statement about one line alone forbade to believe her | RIGHTS-16 |
| removing somebody who managed took everybody whom they had let in along | RIGHTS-8, `RIGHTS_8_needs_whom_they_let_in` |
| two strangers let each other manage | RIGHTS-4 is stated for the whole library now, and so is RIGHTS-13 |
| "another person's removal changes nothing for you" was false for whoever had been let in by that person | RIGHTS-9, RIGHTS-24 and CHEAT-3 ask on whose word a right rests (`Uses`) |

Two statements had been written down and were false in a rare case, RIGHTS_10 and COST_23, and a third, RIGHTS_36, had become so. That came out only when somebody tried to prove them. And one attack was not mended, because we see no way: [number 26](README.md) in the list of what stating it turned up.

**What it cost.** 20 of the 114 statements have a new text, and there are two more. The proofs of 85 were kept word for word. Which rules count is a chain now. So whatever is said about "one rule more" had to be proved anew, and whatever only asks whether two histories hold the same facts did not. Of about 5,600 lines of definitions, statements, model, proofs and examples 980 went and 2,500 came.

## Whether to go on

Rounds four and five each found more than the one before, because each asked something new. Round six began with a working program, changed 16 lines and added eight. The two questions that paid best are these. **Which two of these can no library keep?** And, right after anything is written: **what bad version still passes?** What is found now lies further from the middle: who tells whom, what happens the second time, what a thief does with two secrets. Up to round five little of it would have changed what is built first. Round six did: how rules are ordered, and what a sealed message carries. So both go on, reviewing and building, and each new program is checked against these statements output by output.
