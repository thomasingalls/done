# What four rounds of review found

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

## Whether to go on

The project owner asked for the reviews to continue. The fourth round found more than the third, because it was the first to compare statements with each other. The question to repeat is that one: **which two of these can no library keep?** After that, the next real test is a working library checked against these statements, output by output.
