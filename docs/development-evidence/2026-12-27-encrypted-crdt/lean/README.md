# The requirements in Lean

[The lists](../README.md) · [Limits and decisions](../1042-limits.md) · [What reviewers found](review.md)

**264 of the 325 requirements have an exact statement that a machine checks.** They are all but three of those marked Lean or Veil. Nothing here is a design, a plan for storage, or code for an application.

"Carried" means that a small case of the line is stated exactly, that one version keeps it, and that another version, usually a mistake somebody has really made, breaks it. Many statements are simpler than their line. Where that matters, the comment above the statement says what is left out. It does not mean that a real library has been proved to do any of this.

## How to read one

```lean
/-- Neither a draft, nor any trace that there is one, even to someone who compares, however often the device has tidied up. -/
def SECRET_15 : Prop := … ∀ steps me w, L.give (L.live me L.start (steps.map noDrafts)) w = L.give (L.live me L.start steps) w
```

`L` is any library whatever, and `steps` any mixture of receiving things and tidying up on the device of `me`. Whoever asks, `w`, is given exactly the same things whether or not drafts ever existed there. The number is the line's number in the lists.

| Files | What they hold |
|---|---|
| [Words](Words.lean), [Meaning](Meaning.lean), [Spec](Spec.lean) | The vocabulary, what it is for an act to count, and 104 statements about a whole library |
| [Model](Model.lean) | The smallest library we could find that keeps all 104 together. It can be run on examples |
| [Breaks](Breaks.lean) | For each of the 104, a library that breaks it. At the end, two that reviewers built to pass an earlier version while misbehaving |
| [Kinds](Kinds.lean), [Order](Order.lean), [Trees](Trees.lean), [Marks](Marks.lean), [Types](Types.lean) | Fields, sets and maps. Text and lists. Moves. Formatting and undo. What any type promises |
| [Roles](Roles.lean), [Members](Members.lean), [Reports](Reports.lean), [Use](Use.lean), [Costs](Costs.lean) | Permission and claims. Joining and leaving. What a copy may be called. What an application is told. Growth and tidying |
| [Survive](Survive.lean), [Limits](Limits.lean) | What must be kept and what can stay hidden, for any type at all. Rows of the table of limits, proved |
| [steps](steps) | Nine models in Veil that go step by step through crashes, lost messages, floods and lying relays |
| [Correct](Correct.lean), [Tools](Tools.lean), [Change](Change.lean), [Meets1](Meets1.lean), [Meets2](Meets2.lean) | The proofs that the model keeps the 104 |

## What stating it exactly turned up

1. **A deletion must not fall with one of the things it deleted.** Alice deletes Bob's note and Carol's in one act. If her deletion rests on both, removing Bob brings Carol's note back. The first version of this specification had that fault, and so may other systems in which an edit counts only if everything it names does. A deletion now has to *know* what it covers, and whether that still counts makes no difference to it.
2. **What must be kept has an exact answer.** What is kept is enough exactly when no two pasts that some later edit could tell apart are kept as the same thing (`enough_iff`). A device can work alone and still not know a secret exactly when no later edit ever depends on it (`alone_and_private_iff`). Otherwise somebody who knows has to be there when the question comes (`told_when_asked`). No cryptography gets around this.
3. **A letter can carry its own place, and ordinary typing still never gets mixed.** One method, `paths`, keeps the simple cases of all five order lines at once. A late letter beside a deleted one then needs no record of that letter. Of a deleted letter only its name has to be kept (`own_place_needs_only_the_name`). The price is size: a long run gives long places (`paths_grow`), and sending those in full breaks COST-8. Whether both can be had is the first thing worth trying in code. People who start between different neighbours can still have their items mixed, which SEQ-4 would like to avoid.
4. **A bare total is not even enough for additions.** A resent +3 looks like a new one (`total_forgets_resends`).
5. **Erasing has to reach the draft** the item came from, on the device of whoever erased it.
6. **Comparing notes can give away a draft.** If "do we hold the same?" covers everything a device holds, the answer changes when somebody starts to write.
7. **A library gives things away in what it writes, not only in what it says.** The number of facts it sends, their order, how often one is repeated, the label on a stored copy and the list inside a removal can each carry a secret. Reviewers built a library for each.

## Questions this raised about the lists

They are for the project owner, or for whoever designs the part concerned. None blocks the others.

| Line | Question |
|---|---|
| RIGHTS-11 | Bob deletes a note, is removed, and the note returns. Carol writes in it. Bob is let in again. His old deletion counts again and hides her new writing. The line forbids that, and this specification does not yet |
| SEQ-4 | It can conflict with SEQ-3. The line now says that runs typed forwards come first |
| TYPE-12, TYPE-13 | A folder is deleted while somebody adds one thing to it. Does the whole folder return, or only that thing? The two lines pull different ways |
| RIGHTS-15, COST-18 | Naming a successor who takes over after silence, and invitations that expire, both need a clock the application trusts. Offline there is none |
| RIGHTS-23 | Two people use one invitation, apart. Who is in? |
| RIGHTS-28, CLAIM-6 | If one decider may stay silent, "can keep exchanging what they know" is not enough. [Limit 20](../1042-limits.md) says what else has to be assumed |
| RIGHTS-31 | A thief with Alice's phone can make her leave |

## What is assumed, and what is not shown

* **Assumed throughout:** an act is genuine, a name stands for one act, nobody finds two contents for one lock, locks and comparisons are perfect, and nobody honest gives two rules one number. The other half of EDIT-2, that two acts always do get two names, is assumption 1 and is not shown.
* **One small world.** The 104 are about one document with one founder, who alone can erase and give permission. Seniority, successors and lending are in `Roles` and `Members`. A person is one number, so nothing is said about which of their devices may act.
* **Not shown together.** The 120 smaller statements are each true of some version. Nothing here shows one library that keeps those and the 104 at once.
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

| Line | Why |
|---|---|
| RIGHTS-33 | New, from the project owner's answers |
| SECRET-34 | The same |
| FORGET-23 | The same |
