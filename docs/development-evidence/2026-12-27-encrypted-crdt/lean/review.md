# What three rounds of review found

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

**The pattern.** The first round found gaps in what a library *shows*, the second in what it *keeps*, the third in what it *writes*. Each is a kind of output that the round before had not thought to list. Whoever tests a real library should list all its outputs first, including sizes, labels, order and repetition.

## Other corrections

* **Statements that a do-nothing version met.** About a dozen of the smaller ones had this fault at some point, among them "a deletion removes only what it lists" (met by never deleting), "nobody is told twice that they won" (met by telling nobody), and "a time is called supported only with a witness" (met by never saying so).
* **False when first written.** An act that does not count can still set another free that was waiting to hear of it (MERGE-9). A final answer stays final only if names are unique (KNOW-7).
* **Contradicted each other.** TYPE-20 first said that a condition may not depend on what the judging device knows. APP-6 needs exactly that. TYPE-20 now asks for the same answer from the same evidence.
* **Step models in which the danger could not happen.** A flood that used nothing up, a device that never sent anything twice, and a tidying during which only one thing ever arrived. All three now happen.
* **Claims in comments.** "One way of placing letters keeps all five order lines" was too much. It keeps simple cases of all five. For SEQ-4, people who started between different neighbours can still have their items mixed.
* **Lists.** RIGHTS-10 was reworded, SEQ-4 now yields to SEQ-3, and "needs" was made precise for deletions.

## Where it stopped

A fourth round would probably find something again, since each has. We stopped because what is left lies inside this small world. Finding it would sharpen the specification and not change what is built first. The next real test is a working library checked against these statements, output by output.
