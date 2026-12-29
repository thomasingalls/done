# The first layer: what counts

[The whole plan](README.md) · [The words](Words.lean) · [What is left of this layer, in Lean](Next.lean)

**Most of this layer is there and proved. Seven pieces are left, and all but the seventh are stated exactly in Lean or below.** One person has tried to break the whole design, by reading, by playing histories and by random search, and what they found is repaired or has a row in [clashes.tsv](clashes.tsv). Nobody has yet built a bad library for each statement of this layer, and that is the piece that matters most.

```
python3 check.py /path/to/lean/bin              compiles everything, and says whether the tables, the statements and the proofs agree. 20 seconds
LEAN=/path/to/lean/bin/lean ./mk.sh Words       compiles one file, or without a name all of them
```

## What is there

| File | What it holds |
|---|---|
| [Words](Words.lean) | Everything that is signed, sent, asked and answered. **Do not add to it without asking why it was missing** |
| [Behind](Behind.lean) | Who may do what, places, kinds of data, sealing, and the laws of each |
| [Counts](Counts.lean) | `Stage`, the one list of grounds, `Good` and `Bad`, conditions, which messages open, what a device remembers |
| [Core](Core.lean) | A part answers for itself. One more act that has no say changes nothing. Nobody's number is out of reach. What has opened stays open |
| [Said](Said.lean) | One more word that does not concern a record changes nothing about it. With `Core` this is the whole of GO-1 |
| [Stopping](Stopping.lean) | There is a right answer for acts that stop and carry each other |
| [Things](Things.lean), [Shape](Shape.lean), [Places](Places.lean) | Belong to the second layer |
| [Spec](Spec.lean) | 70 statements, most of them about any library, some about whoever decides or about what is shown |
| [Ranked](Ranked.lean), [Equal](Equal.lean), [Sealed](Sealed.lean) | Today's managers, a small version of equal ones, and one way of sealing keep their laws |
| [Meant](Meant.lean), [Meets1](Meets1.lean), [Meets2](Meets2.lean), [Meets3](Meets3.lean), [Claims](Claims.lean), [One](One.lean) | The library that answers by the definitions, and the proof that it keeps 52 statements together |

## Where today's words went

| Today | Here |
|---|---|
| `Edit`, `Rule` | One `Record`. Its body does things, or says one `Word` |
| `needs`, for the note that a word was typed in | `Spot.box`. It has to be known and need not count. What is shown says whether it is there |
| `needs`, for what an act answers | `Record.needs` |
| `hides`, `reverses`, `erases` | `Does.hide`, `Does.lift`, `Does.erase` |
| `permits`, `heard`, `after`, `undoes` | `under`, `heard`, `after`, `undoes` |
| `level`, `seat` | The numbers in `Word.give`. Only `Ranked` reads them. `past` is the right `recall` |
| A name is larger than what it names | `Grounded`. Names are drawn. A record may name what it makes itself (`Record.near`), and that is left out of `Record.names` |
| `Straight`, `Separate` | Gone. A name is looked up in the record's own part |
| `Uses`, `Touches`, `Wakes`, `Concerns` | One list, `Concerns`, in `Counts` |
| `founder` | Gone. Whoever asks, asks `Deciding` |
| `L.on h`, `live me`, `taken` | `L.on me h`, `L.run me l`, `held a me l`. The events have to be `Calm` |
| `dismiss`, `discard`, `letIn`, `write`, `remove`, `bringBack`, `erase` | One question, `ask` |
| `cell` | `look` for a thing, `fate` for one thing that a record did |
| Tidying up among the events of every statement | `Calm` leaves it out, `Quiet` has it, and `FORGET_5` says how far the one holds for the other |

## What is left, in this order

1. **Every reason given is true** (`KNOW_5` in `Next`). `answer` in `Meant` gives the reason `form` for every refusal. Let it give the first ground that holds, in the order of `Ground`. The proof goes case by case through `Bad`, and through what is lacking where neither `Good` nor `Bad` holds.
2. **What a device writes about rights** (`RanksWrite`). The three laws in `Deciding.Writes`, for today's managers. `held` follows from the definition of `StandsBy`. For `cited` take the permission that `Allowed` gives, and show that it still stands for a record which names it. For `spared` go by `Force.listed_stays`. Do not go by `Meets2` of today, because that speaks of edits. If one of the three turns out to be false as it stands, the law has to change, and everything else waits for that. So do this early.
3. **Ranks** (`RIGHTS_13`). From `Force.above_stands`, and for the second half from the proof of today's RIGHTS_13. Then RIGHTS_12 and RIGHTS_39 in the same way, as statements about `Ranked` and about no library.
4. **Two sides of a split** (`CHEAT_5`). By adding the other side's records one at a time, with `no_say_here` for an act and `no_word` for a word.
5. **What follows in a few lines**, each under its own number: GO-3, GO-4, GO-5 and GO-6 from `GO_1`, `RIGHTS_9` and `MERGE_14`. CHEAT-3 and RIGHTS-3 from `RIGHTS_9`. CLAIM-1 from `CLAIM_3` with `most = 1`. CLAIM-5 from `GO_1`. KNOW-3 from `EDIT_17`.
6. **A bad library for every statement of this layer.** Start from `asMeant` and change one thing. These are worth more than others, because somebody could really make them:

   | The mistake | What has to notice |
   |---|---|
   | It accepts what came first and turns away what is over the bound then | COST_5, MERGE_2 |
   | It refuses an act whose note is out | GO_1, MERGE_14 |
   | It takes a name from any part | MERGE_12 |
   | It lets a word by somebody without the right settle something | FORGET_25 |
   | It forgets that the point has to be here | MERGE_14 |
   | It counts what one decider gave away twice | CLAIM_3 |
   | It takes a sale for final before its stock is | KNOW_6 |
   | It opens a message once any ending is here | SECRET_40 |
   | It lets a record that it cannot read stop anything, whoever signed it | EVOLVE_12 |
   | It believes a number that nothing stands under | COST_8 |
   | It looks at the words to judge an amount | MERGE_13 |
   | It lets none of two that stop each other stand | APP_6 |
   | It gives away one seat under two words that each say there is one | CLAIM_3 |
   | It takes a refused word for one that counts, or tells everybody that they may do anything | RIGHTS_5 |
   | It keeps a message shut that holds the very news that it names | SECRET_40 |
   | It says that somebody has no room, whatever they did | LOCAL_1 |

7. **A judge that can be run**, for verdicts only and for today's managers. The rounds were written once in a trial, and what has to be shown is that they end and give an answer that is right by `Judged`. Then play it against today's `Model`. The two have to differ in just one thing: an act in a note that is out counts here, and nothing of it works.

**Then two people who did not write any of this attack it**, before the second layer begins. The two questions that found most until now: which bad library still passes, and which two of these can no library keep?

## Done when

`check.py` says so for these: the 21 lines of layer 1 in `whole.tsv` stand in `Spec` or `Next` and are kept, `ranked.Writes` is proved, every one of these statements has a library that breaks it, and the judge agrees with today's model on at least 22,000 histories.

## The 116 statements of today

24 are kept here under their own number. Another 53 are said in part by one that stands here, named in brackets. 39 are not here yet or not shown. Each is carried over in its layer, and today's files stay until the last one is.

| Layer | Kept | In part, and by which | To do |
|---|---|---|---|
| 1 | EDIT-1, MERGE-6, MERGE-13, MERGE-14, KNOW-6, KNOW-7, GO-1 | KNOW-3 (EDIT_17), GO-3 (GO_1), GO-4 (MERGE_14, RIGHTS_9), GO-5 (GO_1), GO-6 (GO_1), CHEAT-3 (GO_1, RIGHTS_9), RIGHTS-3 (RIGHTS_9, SECRET_26) |  |
| 2 | TYPE-1, MERGE-12, KNOW-4, CHEAT-7 | EDIT-4 (TYPE_3, MOVE_1), SEQ-1 (TYPE_3), MERGE-4 (MERGE_2), MERGE-5 (MERGE_2), MERGE-7 (MERGE_2), MERGE-9 (TYPE_3, TYPE_1), MERGE-10 (MERGE_2), KNOW-1 (KNOW_8), CHEAT-5 (GO_1, RIGHTS_9), CHEAT-6 (MERGE_2, CHEAT_7, TEXT_1), RIGHTS-10 (EDIT_16) | EDIT-8, GO-18, RIGHTS-11 |
| 3 |  | UNDO-1 (LOCAL_1, UNDO_2), UNDO-4 (UNDO_7, UNDO_2), MERGE-3 (MERGE_2), RIGHTS-7 (MERGE_14), EDIT-15 (LOCAL_1) | LOCAL-1, COST-23, LOCAL-8 |
| 4 | RIGHTS-9, RIGHTS-1, RIGHTS-5 | CHEAT-8 (GO_1), RIGHTS-2 (TYPE_1), RIGHTS-20 (SECRET_26), RIGHTS-24 (RIGHTS_9) | RIGHTS-4, RIGHTS-6, RIGHTS-8, RIGHTS-36, RIGHTS-33, RIGHTS-12, RIGHTS-13, RIGHTS-17 |
| 5 | KNOW-8, SECRET-7, SECRET-26, JOIN-2, JOIN-13, EDIT-10, SECRET-13 | EDIT-7 (EDIT_17), GO-14 (SECRET_40), GO-16 (MERGE_12), CHEAT-2 (CHEAT_1), SECRET-8 (SECRET_7), SECRET-9 (SECRET_7), SECRET-17 (SECRET_26), SECRET-35 (MERGE_12, JOIN_2), JOIN-3 (JOIN_2), LOCAL-13 (EDIT_17) | EDIT-9, MERGE-8, KNOW-12, CHEAT-4, RIGHTS-38, RIGHTS-16, SECRET-1, SECRET-2, SECRET-3, SECRET-4, SECRET-15, SECRET-19, LOCAL-7 |
| 6 | CHEAT-1, FORGET-5 | MERGE-11 (JOIN_13), GO-13 (MERGE_14), FORGET-1 (FORGET_5), FORGET-2 (FORGET_5), FORGET-3 (FORGET_5), FORGET-4 (FORGET_5), FORGET-6 (JOIN_13, FORGET_5), FORGET-10 (CHEAT_1), FORGET-11 (SECRET_30), FORGET-15 (SECRET_30), FORGET-16 (SECRET_30) | UNDO-7, SECRET-30, GO-15, FORGET-21, LOCAL-6 |
| 7 |  | EDIT-2 (LOCAL_2), KNOW-5 (KNOW_8) | JOIN-8 |
| 8 |  | GO-20 (SECRET_40, JOIN_2), JOIN-10 (JOIN_2) | KNOW-2, RIGHTS-32, JOIN-12, FORGET-8 |
| 9 | MERGE-2 | MERGE-1 (MERGE_2) | EVOLVE-1, EVOLVE-5 |

These change their meaning when they are carried over, and each needs a sentence in the lists: KNOW-4 and RIGHTS-9 (an act in a note that is out), KNOW-6 (nobody's work is final by itself), FORGET-15, FORGET-16 and SECRET-30 (destroyed once settled, and not while a duty holds it), GO-14 (one rule for opening), CHEAT-1 (noticed until both sides are settled), RIGHTS-33 (what is settled stays), and since the attack FORGET-5 (but for what may go), TYPE-13 and UNDO-7 (whoever could not have read it saves nothing), TYPE-5 (moves that would make a loop), RIGHTS-30 (once in each part), and FORGET-23 (settling something makes nobody late).

## Three faults that only a proof found

All three statements had looked right. So whatever proves itself at once deserves a second look.

* `JOIN_2` asked something of parts that are not near `everywhere`. There are none, so it asked nothing.
* The chance that seals a content was read as a number without a sign, because of where a plus stood. Where that chance was negative, no lock could be opened.
* `RIGHTS_9` promised that a word about somebody else changes nothing, and `Ranked` said of every word in that part that it might have a say. So it promised nothing. Now only words count that are about that person, or about somebody on whose word their place rests. `Equal` said it of every word as well, and of every act that names any word, which is every real one. So for equal managers GO_1 and RIGHTS_9 promised nothing at all. Now a word concerns whoever it is about, unless it is about managing, and an act decides something only while two managers have put each other out (`no_quarrel`). Whoever builds equal managers for real has to keep it that close.

## And four that only an attack found

* `LOCAL_1` asked nothing of a library that says there is never any room. `asMeant`, which signs nothing, kept it.
* `LOCAL_2` promised that what was saved is there after a crash, and left out whatever its owner had typed. That a request is not carried out twice was said, and not that anybody remembers it was carried out.
* `RIGHTS_34` and the law for what is settled could not both hold, whoever decides, as soon as somebody who had handed over had settled anything.
* An interface can be kept by somebody who lets everybody say everything: no law asked that a word needs a right. Now one does (`Deciding.Lawful.entitled`).

The attack proved the first and the third, and several others, against the design as it was before, and that a library which gives everybody all that the founder may read kept every line that was kept together then. Those proofs speak of definitions that are gone and are not kept here. What is shown now can be played on small random histories:

```
cd play
python3 blind2.py 0 2500     what comes on view because of somebody let in without the past. Nothing
python3 blind.py 0 2500      the same with the rule as it was before the attack. About a hundred leaks
python3 t2b.py 0 4000        moves that get lost
python3 t5c.py 0 2500        somebody deletes a new card, and other things vanish with it
python3 undo.py 0 2500       undo and redo that do not give back what was there
```
