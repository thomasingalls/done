# The requirements in Lean

[The lists](../README.md) · [Limits and decisions](../1042-limits.md) · [What reviewers found](review.md)

**Of the 377 requirements, 305 are marked Lean or Veil. 298 of those have an exact statement here that a machine checks, and the other seven are about managers who are all equal and are [in a folder of their own](../equal/README.md).** [One complete model](../whole/README.md) takes the place of these files, layer by layer. Nothing here is a design, a plan for storage, or code for an application.

"Carried" means that a small case of the line is stated exactly, that one version keeps it, and that another version, usually a mistake somebody has really made, breaks it. Many statements are simpler than their line. Where that matters, the comment above the statement says what is left out. It does not mean that a real library has been proved to do any of this. [The first program](../library/README.md) is compared with the model by playing thousands of histories on both.

## How to read one

```lean
/-- Neither a draft, nor any trace that there is one, even to someone who compares, however often the device has tidied up,
    and not in the acts and rules it writes either. -/
def SECRET_15 : Prop := … ∀ steps me, let s := L.live me L.start steps; let s' := L.live me L.start (steps.map noDrafts)
    (∀ w, L.give s' w = L.give s w) ∧ SameWriting L me s' s
```

`L` is any library whatever, and `steps` any mixture of receiving things and tidying up on the device of `me`. Whoever asks, `w`, is given exactly the same things whether or not drafts ever existed there. The number is the line's number in the lists.

| Files | What they hold |
|---|---|
| [Words](Words.lean), [Meaning](Meaning.lean), [Spec](Spec.lean) | The vocabulary, what it is for a rule and for an act to count, and 116 statements about a whole library |
| [Force](Force.lean) | What follows about the rules that count: whoever stands lower touches nobody above them, what does not count changes nothing, and with one manager it all says what it said before there were several (`one_manager`) |
| [Model](Model.lean) | The smallest library we could find that keeps all 116 together. It can be run on examples, and a compiled copy judges the first program on small histories. On long ones it takes far too long |
| [Breaks](Breaks.lean) | For each of the 116, at least one library that breaks it. Some were built by reviewers to pass an earlier version while misbehaving |
| [Kinds](Kinds.lean), [Order](Order.lean), [Trees](Trees.lean), [Marks](Marks.lean), [Types](Types.lean) | Fields, sets and maps. Text and lists. Moves, and work brought into another part. Formatting and undo. What any type promises |
| [Roles](Roles.lean), [Managers](Managers.lean), [Members](Members.lean), [Reports](Reports.lean), [Use](Use.lean), [Costs](Costs.lean) | Permission and claims. Whose word prevails when people change permissions apart. Joining and leaving. What a copy may be called. What an application is told, and how one note is opened without the rest. Growth, bounds for each part, and tidying |
| [Agree](Agree.lean) | That `Managers` and the whole library let in the same people, where they speak of the same thing: one part, and one height for each person |
| [Survive](Survive.lean), [Limits](Limits.lean), [Growth](Growth.lean) | What must be kept and what can stay hidden, for any type at all. Rows of the table of limits, proved. How large places have to get, whatever the method |
| [Cover](Cover.lean) | That sealing to whole branches of a tree reaches exactly the people who are in, for the [experiment with keys](../keys/README.md) |
| [steps](steps) | Ten models in Veil that go step by step through crashes, lost messages, floods, lying relays and news that has not arrived |
| [Correct](Correct.lean), [Tools](Tools.lean), [Change](Change.lean), [Meets1](Meets1.lean), [Meets2](Meets2.lean) | The proofs that the model keeps the 116 |
| [Table](Table.lean), [Quick](Quick.lean), [TableRight](TableRight.lean), [Meets3](Meets3.lean) | A library that keeps what it has worked out. `Table` holds the tables and every question, and the beginning of `Quick` says what happens when something arrives. The rest proved that it answers and writes exactly what the model did, when the founder alone managed. **It and the next row know one manager only.** They follow once, when the model is complete, and `check.py` leaves them out until then |
| [Page](Page.lean), [Told](Told.lean) | A page that is kept, and word of what changed. The first proves that whoever does what they are told, in order, has the right page, whatever order it is kept in. The second asks only about the names that an arrival can concern, and proves that nothing else changed and that nothing is told that did not |
| [run](run) | Programs that measure the quick library, and that play it against the model as it was then |

## What stating it exactly turned up

1. **A deletion must not fall with one of the things it deleted.** Alice deletes Bob's note and Carol's in one act. If her deletion rests on both, removing Bob brings Carol's note back. The first version of this specification had that fault, and so may other systems in which an edit counts only if everything it names does. A deletion now has to *know* what it covers, and whether that still counts makes no difference to it.
2. **What must be kept has an exact answer.** What is kept is enough exactly when no two pasts that some later edit could tell apart are kept as the same thing (`enough_iff`). A device can work alone and still not know a secret exactly when no later edit ever depends on it (`alone_and_private_iff`). Otherwise somebody who knows has to be there when the question comes (`told_when_asked`). No cryptography gets around this.
3. **A letter can carry its own place, and ordinary typing still never gets mixed.** One method, `paths`, keeps the simple cases of all the order lines at once. A late letter beside a deleted one then needs no record of that letter. Of a deleted letter only its name has to be kept (`own_place_needs_only_the_name`). The price is size, and [measuring it](../places/README.md) settled how to pay: say a place by reference, and send it in full only to someone who has dropped what it refers to. Runs that people make apart never mix, wherever each began. Somebody who goes on upwards beside a thing of somebody else's that has arrived meanwhile can still be mixed, although another order would avoid it.
4. **A bare total is not even enough for additions.** A resent +3 looks like a new one (`total_forgets_resends`).
5. **Erasing has to reach the draft** the item came from, on the device of whoever erased it.
6. **Comparing notes can give away a draft.** If "do we hold the same?" covers everything a device holds, the answer changes when somebody starts to write.
7. **A library gives things away in what it writes, not only in what it says.** The number of facts it sends, their order, how often one is repeated, the label on a stored copy and the list inside a removal can each carry a secret. Reviewers built a library for each.
8. **Whoever writes on past a refused deletion has to say so.** Otherwise the deletion, if it ever counts again, hides what they wrote. Their edit names the changes of rights in that part that they had heard of. If these leave out something that the makers of the named ones had heard of, and it is here, the edit goes past nothing. Otherwise somebody let in without the past leaves out the one change that took the deletion in, and reads what was deleted. What nobody has leaves no gap, because a cheat could just as well name it. If the edit named each refused deletion, somebody who is out could make every later word carry ten thousand names (RIGHTS-11, COST-23).
9. **An edit has to name the permission it was made under.** Bob is removed, goes on writing, and is let back in later. Without a word about it in the edit itself, nobody can tell what he wrote while he was out from what he writes now. A number that he can guess is not enough, because he could write under it in advance. A name cannot be known before the permission exists (RIGHTS-36). An edit that brings back what somebody else deleted names a second permission, the one to read it.
10. **"First come" cannot decide anything.** Devices hear things in different orders. A rule such as "the first to use the invitation is in" or "the last code is the right one" makes two devices disagree for ever. The answer has to follow from the set of things heard, or somebody entitled has to say (RIGHTS-23, JOIN-14).
11. **Content is not a ground for refusing an edit.** A reader who may not see it would decide differently. A type can mark, merge or report a clash between sealed values. It cannot refuse one (TYPE-15).
12. **Bringing something back is a way of reading it.** Dana may write but may not see what was deleted. If she can undo Alice's deletion, every honest device then sends her the words. So that needs the right to read what was deleted (UNDO-7).
13. **Shutting out a device must not put out what it had let in.** Alice's first phone let in her laptop. When the phone is stolen and the laptop shuts it out, the laptop would lose its own place. Whoever shuts out has to list what still counts, as in a removal (RIGHTS-30).
14. **A limit in days needs somebody who says that it has passed.** A trusted clock can tell how old something is and not what had arrived by then. If each device decides for itself, one takes a late edit and the next returns it. So somebody named lists what counts, and the rest goes back to its author (FORGET-25, GO-26).
15. **What fits a person's bound has to follow from their own count.** Otherwise two devices that heard the same things in another order keep different ones for ever. And it has to be their count in that part alone, or somebody who may read one part keeps what somebody who may read two refuses (COST-5).
16. **Numbers let removed people back in by accident.** A restored phone that had not heard of a removal could hold the higher number. An ending is now set aside only by one permission that names it and every other ending still standing (RIGHTS-39).
17. **A second removal is the dangerous one.** It takes the place of the first. A list of all that is here then brings back what the first had refused, and leaves out what it had promised and what has not arrived. Written rightly, it leaves the page of whoever makes it exactly as it was (RIGHTS-8, RIGHTS-10).
18. **The message has to wait, and not the edit.** If a device opens a message and only declines to pass it on, somebody who names news that does not exist leaves one honest reader with something that no other ever gets (SECRET-40, GO-20). And a phone that is put back must not keep the pages and lose the news.
19. **Whoever opens one note can know that something is lacking only from what each author signed in their own edits.** What an edit says about one note has to be a thing that can be passed on by itself, or nobody notices when it is left out. And the giver has to pass on what each author's newest edit in the whole part says about that note, or opening a second note makes the first look incomplete (KNOW-19, APP-5).
20. **A verdict that is written down need not be worked out again until something arrives that can concern it.** A new act that nobody has mentioned costs one verdict, however long the document (`work_first`). Letting somebody in, or back in, costs none (`work_new`). A removal costs at most what that person did in that part and what rests on it (`work_rule`). Whoever keeps verdicts in this way answers exactly as if everything had been worked out from the beginning (`answers`).
21. **After an arrival only a few items have to be looked at again** (`still_take`). A letter can only bring its item back on view, and a deletion can only hide one. So one more letter in an item on view asks about one name, its own, however long the document (`ask_letter`). A rule that somebody here had heard of before it came can put something back on view although no verdict changes (`late_matters`). But nobody can have gone past a deletion whose author was never refused, unless it rests on something, so then nothing more is asked about (`ask_rule`). An application that began with nothing and did what it was told has exactly what the model shows (`always`), and nothing is told that did not change (`tells_only`). This and number 20 were proved for one manager. With several, a word about somebody who manages can also touch the work of all whom they let in.
22. **"Whoever may manage" needs a height, and nothing else needs a number.** A rule counts if its maker may manage that part, for that very rule, by a permission that counts. That goes up to the founder, and it comes to an end because each permission puts people below whoever gives it. Whoever stands lower touches nobody above them, whether they give or take (`above_stays`, RIGHTS-13).
23. **A removal can wake another one.** Alice puts Carol out, and what Carol had signed goes with her, also that Bob is out. So one more removal can let somebody in, one more permission can put somebody out, and the comfortable sentence "only permissions came, so nothing is lost" is true no longer. Three statements had to say "unless a refusal comes to count" (`Wakes`): CHEAT_5, CHEAT_8 and RIGHTS_8. A removal that the library writes does neither (RIGHTS-8).
24. **Somebody below may not finish what two people above have half forgiven.** Alice's phone and her laptop each put Bob out, and each let him in again and name only their own ending. If Carol, below her, could go on from both, he would be in, and nobody entitled had wanted that. She can go on from one earlier permission that deals with everything she may not set aside herself.
25. **What somebody who is out says about others must not even make their work look refused.** A permission by them that only lists somebody's line is no ground for anything. One that the line itself names is.
26. **Whoever may throw somebody out can see what that person had deleted.** The deletion goes with everything else, and the note is on view. So a manager who may not read what was deleted can have all the same whatever people below them had deleted. The same holds for a manager who lets somebody in and lies about what they had heard of. Nobody can tell that from a letting in on a flight.

## The quick library

This is about the quick library as it was when the founder alone managed, and about the 114 statements of that time. It is not kept up with every change of the model. It follows once, when the model is complete.

One more letter takes about 0.01 ms in a document of 100,000, together with word of what changed. The [first program](../library/README.md) takes 265 to 444 ms for a letter there, because it judges everything anew each time. It also seals, signs and puts letters in order, which this does not. These were measured on a busy laptop:

| Milliseconds, 100,000 letters | Arrival, and then the whole page | Arrival with what changed |
|---|---|---|
| One more letter | 10 | 0.01 |
| One letter deleted | 11 | 0.02 |
| 10,000 letters deleted in one act | 16 | 25 |
| The author of a third is removed, and it goes | 68 | 97 to 104 |
| The page | 10 | 2.3 |
| All taken in, one by one | 327 | 565 |

Compiled, it agreed with the compiled model on 120,000 random histories, asked every question after each of 1.34 million steps, and an application that only did what it was told had the model's page each time. 60 versions with one mistake each were all noticed.

**It is no plan for a real library.** Its names are numbers in order, every act lists all rules that its author had heard of, and a removal lists every act that it still honours. Three things are slow. A large removal is told item by item, which takes longer than asking for the page. Typing in a deleted note whose deleter was once out goes through everybody who typed there, 1.4 ms at 10,000 letters. And a deletion that rests on a long chain which it also deletes takes 0.6 seconds for a chain of 1,000, growing with the square. How many verdicts are worked out is proved. Time and memory are only measured. Two states that hold the same facts in the same order count as one, so nothing is claimed about what memory looks like after an erasure. That what is dropped is gone from every table is proved (`dropped`).

## Questions this raised about the lists

They are for the project owner, or for whoever designs the part concerned. None blocks the others.

| Line | Question |
|---|---|
| RIGHTS-15, COST-3, COST-18, FORGET-24 | A successor who takes over after silence, a limit in days, an invitation that expires and content that lasts a year all need a time that can be trusted. Offline there is none. Where does an application get one? |
| RIGHTS-33, SECRET-12 | May somebody who manages a part, and may not read what was deleted there, throw out somebody's deletions? Now they may, and then they can read them. Or should an ending by them leave the deletions as they are? |
| RIGHTS-12, RIGHTS-39 | An ending reaches only people below whoever made it. So a permission by Alice that puts Bob as high as Carol gives him back what Carol ended, although Alice had not heard of that. Is that wanted? |
| RIGHTS-8 | A manager is put out who had signed a rule under a permission that has not arrived here. An act that waits like that is honoured, and such a rule is not, unless it is listed. Should it be? |
| RIGHTS-13 | A height is a number. Between 1 and 2 there is no place. Should a real library use names such as "above Dave and below Carol"? |
| RIGHTS-15 | If a manager is heard from again after a successor took over, does what the successor did stand? And if somebody was out, is let back in and takes over later, does what they said while they were out count from then on? |
| RIGHTS-28, CLAIM-6 | If one decider may stay silent, "can keep exchanging what they know" is not enough. [Limit 20](../1042-limits.md) says what else has to be assumed |
| GO-24 | One act changes three items, and one of them has moved to where its author may not write. Does the rest of the act count? |
| COST-5 | Does room become free when somebody's things are deleted or settled? If not, whoever writes for years reaches the bound. And what one person can cost is now the sum over their parts. Should whoever gives a right be shown that sum? |
| SECRET-39 | "Those who could read it then" needs a record of who could read what at the time. Is that choice worth it? |
| RIGHTS-11 | Should a deletion be allowed to rest on anything? No library here writes one that does. If none could, nobody could make pages slow with one, and they are also the only ones that two acts of one name can disturb |
| SEQ-8 | One message stamped with the year 9999 must not make everybody else's time count for nothing. The statement rules that out, and with it the simplest method |

## What is assumed, and what is not shown

* **Assumed throughout:** an act is genuine, a name stands for one act, nobody finds two contents for one lock, locks and comparisons are perfect, and nobody can name what does not exist yet. Everything here has been opened: a sealed message that names news which is not here is not yet evidence (SECRET-40). The other half of EDIT-2, that two acts always do get two names, is assumption 1 and is not shown.
* **One small world.** The 116 are about one document with one founder, who alone can erase. Anybody whom they let manage a part can give and end rights there, to people below them, and let others manage below them. **These managers are ranked, which is one of two choices.** The other, managers who are all equal whenever they joined, is what most applications will want, and is not here yet. The founder cannot hand the first place on, and nobody leaves by themselves. Successors, handing over, leaving and lending are in `Roles` and `Members`. That whoever removed somebody is told when a rule of theirs turns up later (RIGHTS-9) is not stated. Records made for another document count as damage and leave no trace (LOCAL-13). A person is one number, so nothing is said about which of their devices may act. Items there never contain each other. There is no time, nothing moves, nothing is settled, and there are no limits, claims, conditions, closings or duties to keep. A library that has them needs more grounds for refusing an act, and `Good`, `Bad` and GO_1 have to grow with it, as they did for several managers. A record in an unknown form that can take something back (EVOLVE-12) needs a further answer, "cannot decide yet".
* **Not shown together.** The 150 smaller statements are each true of some version. Nothing here shows one library that keeps those and the 116 at once. Reading them side by side found [about seventy places](review.md) where no library could have. Those are settled, and there may be more.
* **Every rule and edit here names all rules that count for its maker.** A real one names only the last of them, and which of those before them were lacking. That the two say the same is described in comments and not shown.
* **Not covered:** the lines shown only by argument, measuring, example or test. COST-1, one of the twenty to read first, is one of them. Nothing is said about real sizes, and about time only what is under "The quick library".
* **The step models are bounded.** Each covers every order of events for one or two edits and a few people, and no more.

## Check it

You need Lean 4.36.0, and for the step models a built checkout of [Veil](https://github.com/verse-lab/veil) at `d618dab3`.

```
python3 check.py /path/to/lean/bin                  about 20 seconds
python3 check.py /path/to/lean/bin /path/to/veil    about a minute
python3 run/run.py /path/to/lean/bin                how long things take, half a minute
python3 run/run.py /path/to/lean/bin compare        the quick library against the model on 10,000 histories, half a minute
```

The last two need the files as they were in patch 0471, until the quick library follows.

It compiles every file, refuses unfinished proofs and warnings, checks that each statement is both met and broken, that every theorem rests only on Lean's three standard axioms, that each step model fails exactly where it should, and that this page lists every line not carried.

## Not carried

These are about managers who are all equal, and are shown in [equal](../equal/README.md).

| Line | Shown by |
|---|---|
| RIGHTS-40 | `names`, `present_list` |
| RIGHTS-41 | `quarrel`, `settle`, and the laws `shown` and `turns` |
| RIGHTS-42 | `still_out`, `fixed_row` |
| RIGHTS-43 | `not_brought_back` |
| RIGHTS-44 | `at_worst` |
| RIGHTS-45 | `two_alone`, `begun_alone`. That it is said beforehand is for the one model |
| RIGHTS-46 | `one_alone`, `two_let_in`, `two_put_out` |
