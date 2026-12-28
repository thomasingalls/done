# The requirements in Lean

[The lists](../README.md) · [Limits and decisions](../1042-limits.md) · [What reviewers found](review.md)

**Of the 362 requirements, 291 are marked Lean or Veil, and each of those has an exact statement that a machine checks.** Nothing here is a design, a plan for storage, or code for an application.

"Carried" means that a small case of the line is stated exactly, that one version keeps it, and that another version, usually a mistake somebody has really made, breaks it. Many statements are simpler than their line. Where that matters, the comment above the statement says what is left out. It does not mean that a real library has been proved to do any of this.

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
| [Words](Words.lean), [Meaning](Meaning.lean), [Spec](Spec.lean) | The vocabulary, what it is for an act to count, and 110 statements about a whole library |
| [Model](Model.lean) | The smallest library we could find that keeps all 110 together. It can be run on examples |
| [Breaks](Breaks.lean) | For each of the 110, a library that breaks it. At the end, three that reviewers built to pass an earlier version while misbehaving |
| [Kinds](Kinds.lean), [Order](Order.lean), [Trees](Trees.lean), [Marks](Marks.lean), [Types](Types.lean) | Fields, sets and maps. Text and lists. Moves. Formatting and undo. What any type promises |
| [Roles](Roles.lean), [Members](Members.lean), [Reports](Reports.lean), [Use](Use.lean), [Costs](Costs.lean) | Permission and claims. Joining and leaving. What a copy may be called. What an application is told. Growth and tidying |
| [Survive](Survive.lean), [Limits](Limits.lean), [Growth](Growth.lean) | What must be kept and what can stay hidden, for any type at all. Rows of the table of limits, proved. How large places have to get, whatever the method |
| [Cover](Cover.lean) | That sealing to whole branches of a tree reaches exactly the people who are in, for the [experiment with keys](../keys/README.md) |
| [steps](steps) | Nine models in Veil that go step by step through crashes, lost messages, floods and lying relays |
| [Correct](Correct.lean), [Tools](Tools.lean), [Change](Change.lean), [Meets1](Meets1.lean), [Meets2](Meets2.lean) | The proofs that the model keeps the 110 |

## What stating it exactly turned up

1. **A deletion must not fall with one of the things it deleted.** Alice deletes Bob's note and Carol's in one act. If her deletion rests on both, removing Bob brings Carol's note back. The first version of this specification had that fault, and so may other systems in which an edit counts only if everything it names does. A deletion now has to *know* what it covers, and whether that still counts makes no difference to it.
2. **What must be kept has an exact answer.** What is kept is enough exactly when no two pasts that some later edit could tell apart are kept as the same thing (`enough_iff`). A device can work alone and still not know a secret exactly when no later edit ever depends on it (`alone_and_private_iff`). Otherwise somebody who knows has to be there when the question comes (`told_when_asked`). No cryptography gets around this.
3. **A letter can carry its own place, and ordinary typing still never gets mixed.** One method, `paths`, keeps the simple cases of all the order lines at once. A late letter beside a deleted one then needs no record of that letter. Of a deleted letter only its name has to be kept (`own_place_needs_only_the_name`). The price is size, and [measuring it](../places/README.md) settled how to pay: say a place by reference, and send it in full only to someone who has dropped what it refers to. Runs that people make apart never mix, wherever each began. Somebody who goes on upwards beside a thing of somebody else's that has arrived meanwhile can still be mixed, although another order would avoid it.
4. **A bare total is not even enough for additions.** A resent +3 looks like a new one (`total_forgets_resends`).
5. **Erasing has to reach the draft** the item came from, on the device of whoever erased it.
6. **Comparing notes can give away a draft.** If "do we hold the same?" covers everything a device holds, the answer changes when somebody starts to write.
7. **A library gives things away in what it writes, not only in what it says.** The number of facts it sends, their order, how often one is repeated, the label on a stored copy and the list inside a removal can each carry a secret. Reviewers built a library for each.
8. **Whoever writes on past a refused deletion has to say so.** Otherwise the deletion, if it ever counts again, hides what they wrote. Their edit states one number, the highest of the rules about that part that they had. If it named each refused deletion, somebody who is out could make every later word carry ten thousand names (RIGHTS-11, COST-23).
9. **An edit has to name the permission it was made under.** Bob is removed, goes on writing, and is let back in later. Without a word about it in the edit itself, nobody can tell what he wrote while he was out from what he writes now. A number is not enough, because he can guess the next one and write under it in advance. A name cannot be known before the permission exists (RIGHTS-36). An edit that brings back what somebody else deleted names a second permission, the one to read it.
10. **"First come" cannot decide anything.** Devices hear things in different orders. A rule such as "the first to use the invitation is in" or "the last code is the right one" makes two devices disagree for ever. The answer has to follow from the set of things heard, or somebody entitled has to say (RIGHTS-23, JOIN-14).
11. **Content is not a ground for refusing an edit.** A reader who may not see it would decide differently. A type can mark, merge or report a clash between sealed values. It cannot refuse one (TYPE-15).
12. **Bringing something back is a way of reading it.** Dana may write but may not see what was deleted. If she can undo Alice's deletion, every honest device then sends her the words. So that needs the right to read what was deleted (UNDO-7).
13. **Shutting out a device must not put out what it had let in.** Alice's first phone let in her laptop. When the phone is stolen and the laptop shuts it out, the laptop would lose its own place. Whoever shuts out has to list what still counts, as in a removal (RIGHTS-30).
14. **A limit in days needs somebody who says that it has passed.** A trusted clock can tell how old something is and not what had arrived by then. If each device decides for itself, one takes a late edit and the next returns it. So somebody named lists what counts, and the rest goes back to its author (FORGET-25, GO-26).
15. **What fits a person's bound has to follow from their own count.** Otherwise two devices that heard the same things in another order keep different ones for ever (COST-5).

## Questions this raised about the lists

They are for the project owner, or for whoever designs the part concerned. None blocks the others.

| Line | Question |
|---|---|
| RIGHTS-15, COST-3, COST-18, FORGET-24 | A successor who takes over after silence, a limit in days, an invitation that expires and content that lasts a year all need a time that can be trusted. Offline there is none. Where does an application get one? |
| RIGHTS-15 | If a manager is heard from again after a successor took over, does what the successor did stand? |
| RIGHTS-28, CLAIM-6 | If one decider may stay silent, "can keep exchanging what they know" is not enough. [Limit 20](../1042-limits.md) says what else has to be assumed |
| GO-24 | One act changes three items, and one of them has moved to where its author may not write. Does the rest of the act count? |
| COST-5 | Does room become free when somebody's things are deleted or settled? If not, whoever writes for years reaches the bound |
| SECRET-39 | "Those who could read it then" needs a record of who could read what at the time. Is that choice worth it? |
| SEQ-8 | One message stamped with the year 9999 must not make everybody else's time count for nothing. The statement rules that out, and with it the simplest method |

## What is assumed, and what is not shown

* **Assumed throughout:** an act is genuine, a name stands for one act, nobody finds two contents for one lock, locks and comparisons are perfect, and nobody honest gives two rules one number. The other half of EDIT-2, that two acts always do get two names, is assumption 1 and is not shown.
* **One small world.** The 110 are about one document with one founder, who alone can erase and give permission. Seniority, successors and lending are in `Roles` and `Members`. A person is one number, so nothing is said about which of their devices may act. Items there never contain each other. There is no time, nothing moves, nothing is settled, and there are no limits, claims, conditions, closings or duties to keep. A library that has them needs more grounds for refusing an act, and `Good`, `Bad` and GO_1 have to grow with it. A record in an unknown form that can take something back (EVOLVE-12) needs a further answer, "cannot decide yet".
* **Not shown together.** The 144 smaller statements are each true of some version. Nothing here shows one library that keeps those and the 110 at once. Reading them side by side found [about seventy places](review.md) where no library could have. Those are settled, and there may be more.
* **Not covered:** the lines shown only by argument, measuring, example or test. COST-1, one of the twenty to read first, is one of them. Nothing is said about speed, timing or real sizes.
* **The step models are bounded.** Each covers every order of events for one or two edits and a few people, and no more.

## Check it

You need Lean 4.36.0, and for the step models a built checkout of [Veil](https://github.com/verse-lab/veil) at `d618dab3`.

```
python3 check.py /path/to/lean/bin                  about 10 seconds
python3 check.py /path/to/lean/bin /path/to/veil    about a minute
```

It compiles every file, refuses unfinished proofs and warnings, checks that each statement is both met and broken, that every theorem rests only on Lean's three standard axioms, that each step model fails exactly where it should, and that this page lists every line not carried.

## Not carried

None of the lines marked Lean or Veil.
