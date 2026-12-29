# The first layer: what counts

[The whole plan](README.md) · [The words](Words.lean) · [The statements](Spec.lean) · [The rest of this layer, in Lean](Layer1.lean) · [Managers who are all equal](../equal/README.md)

**The first layer is finished, and has been attacked.** All 20 lines that belong to it are stated in full, and one library keeps them, together with 47 statements of later layers. (One of the 20, that no kind of data has a say, speaks of two libraries, and is shown beside them.) That holds with managers in ranks and with managers who are all equal, however many of these have to say the same and whether or not somebody owns the document. Every one of the 92 statements written so far has something plainly bad that breaks it. The verdicts can also be worked out by a program, and it is proved that this gives the answers of the definitions.

Four people built it at the same time, each on their own copy, and a fifth joined the pieces. Then two people who had built nothing attacked it, with two questions: which bad library still passes, and which two of these can no library keep? **They found 42 faults, seven of them fatal, and [every one has a row](clashes.tsv)** (8.1 to 8.47, with what came up in the repair). [What the attack found](#what-the-attack-found) is below. All seven that were fatal are repaired. What is left is for later layers, but for one that nothing can repair.

**Then managers who are all equal were put behind it with all that an application can choose for them.** They keep every law now, also those about what a device writes, and two of these had been holes in their design (7.5, 7.6). [What that changed](#what-equal-managers-changed).

```
python3 check.py /path/to/lean/bin                   compiles everything, and says whether the tables, the statements, the bad libraries and the proofs agree. A minute and a half to two
LEAN=/path/to/lean/bin/lean ./mk.sh                  compiles all but the bad libraries, in half a minute. With names, only those files
python3 run/play.py /path/to/lean/bin 0 30000        the judge against the model of today, on 30,000 histories made at random. Half a minute
python3 run/play.py /path/to/lean/bin mistakes       the same with 93 planted mistakes, one at a time
```

## What holds now

| | Theorem | Says |
|---|---|---|
| One library | `first_layer_for` | It keeps 66 statements at once: with managers in ranks, whichever rights are given together, and with equal managers, whoever they are at first, however many it takes, and whether or not somebody owns the document. For any kinds of data |
| Two lists | `GO_1`, `RIGHTS_9` | One more act or word changes nothing for a record that is not on the list. Where nothing sets a condition, these two lists hold all that can ever change a verdict. `TYPE_20` says the same for conditions |
| Reasons | `KNOW_5` | Every reason that is given is true, there is one for every answer, and nothing is refused because something has not arrived |
| Limits | `CLAIM_1`, `CLAIM_3`, `COST_5` | Whoever cheats, no bound is exceeded, no seat is given twice, not in two parts either, and no more is sold than there is. The one excuse is that each of two claims was settled by somebody else apart |
| After a split | `CHEAT_5` | Whatever counted on one side counts still, but for five reasons that are named |
| Who decides | `ranks_lawful`, `ranks_writes`, `Equals.equal_lawful`, `Equals.equal_writes` | Both kinds of managers keep all 18 laws of the interface, and the nine about what a device writes. Managers in ranks also keep RIGHTS_12, RIGHTS_13 and RIGHTS_39 |
| And says so truly | `ranks_frank`, `Equals.equal_frank` | Both keep 17 more laws, about what a way of deciding says of itself: which word has a say, which act is testimony, how much room there is, that nothing is refused for what is only missing, when something is disputed, who is there for certain meanwhile, and that it can be ended. Without these the lines above could promise nothing |
| Nobody is somebody else | `both_with_devices`, `with_devices` | With devices in front of either kind of managers, whatever a device signs for somebody whose device it is not is no evidence of anything. All laws hold as before, those about what a device writes as well, and the one library keeps all its lines |
| Whatever happens to a device | `LOCAL_3`, `COST_18` | After any requests, crashes and looks at the clock it is as if only what it remembers had come. So all lines about a device that nothing was asked of hold for one whose owner writes |
| The judge | `verdict_right`, `meant_runs` | A program gives every record of any history its verdict and the reason, and these are what the one library answers, whatever happened to the device |
| Nothing is lost | `Equals.nothing_lost` | Whoever manages as an equal can put somebody out and lose nothing of what is here, in however many parts it lies. Or they can throw out all of it (`Equals.kitchen_gone`) |
| Nothing is empty | `each_line_breaks`, `each_law_alone`, `each_frank_alone` | For each statement something bad that breaks it. Each law for whoever decides forbids something that no other of these laws forbids. For five of the 44 that is not so, or not known: `Joins`, `housed`, `shown`, `turns` and `mends` |
| The hard stories | `Played.crossed_equal`, `Played.one_part`, `Played.two_and_two`, `Played.handed_over`, `Played.forged` and others | Two crossed removals, somebody thrown out with all they did or with a list in one part only, two who have to agree, an owner who hands over, a signature in somebody else's name. Each is worked out through the interface, with equal managers and where it makes sense with ranks too, by programs that are proved right |
| Nothing hides | `same_verdicts`, `same_screen` | Two libraries that keep six of the lines count the same, hold the same back, and show whoever may read the same, as long as nobody sets a condition |

`check.py` says that 4,892 theorems rest on the three axioms of Lean itself and on nothing else. What is assumed of the world stands in `Words.lean`: records are genuine, a name stands for one record and one thing, and nothing is named before it exists.

## What the attack found

It compared the layer with what the lists promise, and not with itself. A third of this was in definitions, so that every library that was proved right would have done it. What is repaired is proved again, and each bad library that had passed is now an example that some statement or law refuses ([Breaks29](Breaks29.lean), [Breaks30](Breaks30.lean), [Breaks31](Breaks31.lean), and more stories for the judge).

### What would have gone wrong for everybody

| Found | Now |
|---|---|
| **Mallory's device signed as Alice.** A record says for whom it was signed, and nobody asked whether that device is one of theirs. So he put Bob out in her name, and read all that was sealed for her | A device is somebody's if it is their first, or if one of theirs let it in. That goes in front of ranks and of equals alike ([Devices](Devices.lean)), and `Deciding.Owned` asks for it. **By themselves ranks and equals still do not ask.** Whoever builds on them has to put `devices` in front |
| **A library could go blank as soon as its owner had typed something and then a message came**, or accept whatever anybody signed, and keep every line. All of them left out a device whose owner had asked for anything | `LOCAL_3` says that whatever was made for a request is as good as a message that came, for good. The line about a crash and this one are one |
| **A list that was once cleared swallowed every old card that was moved into it**, for ever, and nobody could bring it back if it had been emptied for good. A clearing went by who had *made* the card | It goes by who put it there (`TYPE_12`). In 3,000 histories played, 72,936 things were put into cleared boxes, and none was lost. By the old rule more than one in nine was |
| **Mallory, who may only add, erases his own list with Carol's milk on it.** The milk stays, and every device had to destroy the word, and to give it to whoever may read. No library could | What is destroyed is what the erasure takes away, and that is shown to nobody any more (`took_away_unseen`) |
| **Dana, who may only read, stopped Bob's work on every phone that had not got the newest release**, by signing something that nobody there can read | Whoever may only read, look back or add stops nobody but themselves (`Clouds`) |
| **One seat was given to Bob in one part and to Carol in the next**, and every device knew of both | How much there is of something is said in the part that it is in (`Terms`, `CLAIM_1`) |
| **A stranger signed "I leave", and Bob could open nothing any more that Alice wrote.** He signed that her key was old, and she was sent nothing. He named his own key for a device of hers | An ending counts for others only if there was something to end, and only she says which keys are hers (`Endings`, `OpensWith`) |
| To empty a stretch of one note took letters out of other notes as well. Nobody had reported this one. It came up in the repair | It takes what stands in that stretch now (`Amid`) |

### What a way of deciding could say of itself

The lines of this layer leave something out where a word has a say, where an act is testimony, or where there is no room. So whoever decided could take the promise out of all of them. Seven bad ways of deciding kept every law there was. Five more kept all of them once equal managers stood behind the interface. Now there are [17 more laws](Behind.lean) (`Deciding.Frank`).

| Somebody could | Now |
|---|---|
| Say that everything is testimony, and have everybody's work refused because a stranger typed one letter | An act is testimony only between two words that were said apart |
| Say that every word has a say about everybody | It has one about those it is about, and about whatever rests on it |
| Say that there is no room for anybody, or none from Monday on | Whoever may add something has room, and only a word that says so of them changes how much |
| Say that Dana may not erase, and let it count when she does (`sly`). Or let her erase because she signed that she may (`brazen_refused`) | What a record may do its maker has from the beginning, or from a word that gives them that, by somebody who had that right and could say this word (`Deciding.Had`) |
| **Refuse what only came too early. The equal managers did that themselves** | It waits, as it does with ranks (`Rooted`) |
| Call it "waiting" for ever when somebody signs who was put out a year ago | An ending is a ground |
| Say that no device is anybody's, or let a stranger say so | Somebody who can manage has a device, and nobody else says which are yours |
| Show two managers, or one, as if nothing had happened, when they have put each other out (`hushed`), or when two have put out one of two others who had put out one of them | A dispute is shown, and so is whatever depends on which of two endings came first |
| Give no answer to whose the document is (`nobodys`), or say that it is Mallory's because he was let in (`squatter`) | There is always one, and it is theirs whose it was at the beginning, or to whom such a person handed it |
| Say from the first day that nobody knows whose it is, so that less is promised (`undecided`). Or that all is disputed, because a stranger signed twice (`stranger_opens`) | If something is open, two words were said apart by people who were let in to manage by somebody who could |
| Show everybody as disputed as soon as two words have crossed, until somebody says more (`jumpy`) or for good (`stubborn`). Then nobody can be put out or let in any more | Whoever nobody spoke against is there for certain. And there is always a way out |
| Freeze who manages for good, because Dana was let in on the phone while Eve was let in on the laptop (`touchy`) | Where one manager is enough that opens nothing, unless one of the two words ends that somebody manages, or hands the document over. And one word by itself never opens anything |

### Statements that no library could have kept, or that said something wrong

* **Undo** had to give back what was there before, also a note whose folder Bob had deleted meanwhile. It gives what would be there if one had not done it (`UNDO_2`).
* **Shutting out a stolen phone** shut out the laptop too, was impossible if that phone had once let go of some news, and made a phone on which somebody had begun again theirs for ever (`RIGHTS_30`). Whoever was handed the first place could never leave it (`RIGHTS_34`).
* **Alice states a wrong height in a removal** and waits for ever for a permission that nobody can give. A word that counts in no history whatever is refused as untrue (`KNOW_5`).
* Whoever lost their place because somebody else did could not be told so (`JOIN_2`, `SECRET_35`). Nobody could be told that the storage is full (`LOCAL_3`). A clock that was wrong once hid things for good (`COST_18`). Half a password that was typed and taken back stayed on every screen (`EDIT_17`). A legal hold on a folder held nothing that was in it (`OnDuty`). No word was ever final (`KNOW_6`), and something final could turn into something refused (`FORGET_5`).
* Alice takes a room "if nobody else did anything with it", types a comment there, and had lost it (`Record.seen`).

### What is left of it

* **A device that was shut out goes on** (8.29). `devices` knows how a device comes in, and not how it goes. That, the recovery secret and invitations are for the layer of people. That whoever has a device can still write there is shown (`devices_writes`).
* **A closing has to name what was deleted from the accounts**, or somebody takes the deletion back (8.16). That is for the library that writes it. If the records said by themselves what was ever in the accounts, a stranger could stop all work on anybody's card.
* A copy holds nothing of a message that is still shut, and no drafts (8.33). An older release opens nothing that names a word it cannot read (8.38). Nobody is shown their own work once they are out (8.36). A bound counts records, and one record can hold a million notes (8.20).
* Nothing helps against somebody who draws names until theirs is the greatest (8.21). What must not be lost is claimed with somebody who decides, or settled.

Played once more on 60,000 other histories after the two folders were brought together, the judge and the older model differed in nothing that is not explained. In 12 of them one name stands for two acts and somebody takes back a deletion of that name. The older words do not say which one is meant, so there is nothing to compare.

## What was found before that

Most of it was in statements and definitions that had looked right. Three ways of looking found it: saying a line in full and proving it, trying to build a bad library that passes, and playing the judge against the model of today.

### Mistakes that a library proved against it would have had

| Found | Now |
|---|---|
| **Nobody could sell from their own share.** Ten consoles, and two shops may sell five each without asking. Nothing is left to award, so every sale was refused | What others were given speaks only against a claim outside its maker's share (`Lost`) |
| **A settled seat could be given away again**, once whoever had awarded it was put out | What is settled stays taken (`Spent`) |
| A seat was called final while its award could still fall. A settled record with a broken piece in it was called final and refused at once | `Firm` asks for all that a claim rests on, and for a whole record |
| An act without any condition could be refused with no true reason, because it lay in a circle with others | It fails only with something that it needs (`Judged`) |
| "Assign Bob if nobody has it", and Eve brings back Carol's name, which had been deleted there. Nobody noticed | To bring it back is to do something to that field (`StoodIn`) |
| **Nobody but the founder could ever put anybody out**, where managers have ranks. And about half of the founder's own endings would never have counted, by the chance of a name | Every word says how high its maker stands (`Record.place`), and names need no order |
| Only the founder could close anything, decide about a claim, or say what day it is. So a quorum of two could never be had | Whoever has the right may, and each right can be given by itself (`ranks .each`) |
| What a newer release wrote was on no list when its author was put out, so it fell everywhere although it had been received | It is due (`Due`) |

### Statements that said less than their line

| Found | Now |
|---|---|
| **In a text `GO_1` and `RIGHTS_9` promised almost nothing**, because every letter names the one before it. As soon as somebody in that text was put out, nothing was promised to whoever had typed below them | They go by what a record needs, and not by what it names (`Under`) |
| Mallory contradicts herself about one seat, and nothing was promised to anybody in that part | A word concerns only those it is about (`Regards`) |
| **A library could do something else than it was asked.** Alice deletes one line and the page goes. She lets Dana in, and Mallory comes in too | `EDIT_15` says that what goes out is what was asked |
| A look at the clock could be taken for a crash, and at midnight all was gone that was not written down | `COST_18` |
| Whoever may not read could be told what is there, where it lies and what was deleted. And whoever is let in somewhere could be given the heads of all other parts | `SECRET_35` |
| Dana is let in, gets every record, and every note is empty. One line noticed, by accident | `JOIN_12` |
| A copy sealed to nobody passed, and so did sending all records, rights and secrets to Mallory | `JOIN_13`, `SECRET_17` |
| A library could wait for messages that never came | `GO_14` |
| Two people with the same messages were not asked to agree on verdicts | `MERGE_2` |
| A library could change its mind about who got a job whenever anybody typed a letter | `TYPE_20` |

### Laws that were missing for whoever decides

| Somebody could | Forbidden by |
|---|---|
| **Let a stranger close the accounts, decide who gets the seat, and say what day it is**, where these rights cannot be given to anybody | `given` |
| Let whoever may read also write | `reading` |
| Suspend everybody's words as soon as one person contradicts themselves | `steady` |
| Believe a stranger who says that there is no room for Bob | `bound` |
| Let no word ever count, or let only the founder do anything | `Said`, `Able` |
| Call everything disputed, or seal to people who are out | `apart`, `readers` |

Two of the three laws about what a device writes were false for ranks. Bob signs a word, Alice ends his right and honours all that she was told to, and his word was gone. There are nine now. For eight of them there is something plainly bad that this law alone forbids, and what breaks the ninth (`Joins`) breaks `Spared` as well ([RanksBreak](RanksBreak.lean)).

### Lines that no library could have kept together

* **Whoever settles could have made anybody a manager**, by listing a permission that this person wrote for themselves (FORGET_26 against the law that no word counts without a right). It counts only if it had counted by what whoever settled had heard. And the point up to which all is settled is said in that part, not in another. A small way of deciding shows that the line can be kept now (`lasting_keeps_FORGET_26`). Ranks and equal managers do not keep it yet.
* **"I do not want this here."** The phone has the words no more, and had to go on showing them, because whatever was done for a request was as good as a message with just that in it (LOCAL_2 against LOCAL_22). A wish is no evidence, and is left out.
* RIGHTS-12 says "never", and RIGHTS-13 asks for one exception. Carol ended Bob's right, and knew only of a seat below her. Then an older permission by Alice turns up that had put him beside Carol. He is in.

All of these, and what is not solved, have a row in [clashes.tsv](clashes.tsv) (7.1 to 7.15).

### What the play found

30,000 histories, with up to four managers at up to five heights, against `docs/lean/Model.lean`. 28,768 were compared in full, and 1,232 with a circle only for whether the order of arrival matters. **No difference is unexplained, but the two models differ in ten things, and not in one as this file had said.** Each is a switch in [Compare](run/Compare.lean). In brackets, how many of 158,744 acts one of them alone explains:

| Here | Today |
|---|---|
| The note that a word was typed into has to be known, and need not count (5,202) | It has to count |
| Whoever may write may erase their own (3,097) | That was malformed, or took a right |
| A name is looked up in the act's own part, so whatever names something elsewhere waits (2,502) | It was refused, or counted |
| A deletion that says it needs something is malformed (2,015) | Allowed |
| To call something a deletion that is none is false (1,706), and so is naming a thing that was never made (202) | Not called false |
| Whoever lost the right to read and takes back somebody else's deletion is refused (1,100) | They waited for ever |
| What it needs waits, and what it needs is missing, are told apart (1,072) | One answer |
| What is brought back has to be here, and not only its deletion (298) | Only the deletion |
| Whoever undoes their own work need not say what it was (201) | They had to |

For settled points, closings, seats, conditions, bounds and newer releases today's model has no words. There 140 small histories with the verdict that they should have stand in [Stories](run/Stories.lean). All 93 planted mistakes were noticed: 41 by the play, 76 by the stories, 24 by both.

## What equal managers changed

Equal managers kept three of the eight laws that there were about what a device writes, and only for the plain rule. Now they keep all nine, for every choice. [Their own page](../equal/README.md#behind-the-interface-of-the-whole-library) has it in full.

* **What an ending keeps is what it names, and what stands on a list that it names** (`Honoured`). Such a list lies in one part, and says what stays there of one person. The ending is said once for all parts, and names a list for each. So Bob's recipe stays, and nobody who reads the garden notes learns what he did in the kitchen. And what somebody had merely read does not stay by that. So all that somebody did can be thrown out (RIGHTS-33). Where it takes two to put somebody out, something goes only if two let it go (`one_keeps` in `../equal/Several.lean`). Managers in ranks say every ending part by part, and nothing changes for them.
* **A device names every word that it has heard and that is near, also what is refused or open** (`Deciding.Proper`). What was promised to somebody who leaves something out was too much.
* **It may take several**, and there may be an owner. So `Able` lets others say the same, and does not ask that an owner can be put out.
* **Where who manages is disputed, less is promised**, for equal managers. So it had to be said when something is disputed, or a way of deciding could always say so. Seven of the 17 laws in `Frank` do that.
* Every bad way of deciding that was refused is refused still, and eleven more are ([Breaks30](Breaks30.lean), `narrow_alone`). Five of these had kept every law [until somebody looked for them](../equal/README.md#what-the-check-behind-the-interface-found).
* **Who once had a right** is asked in one way (`Deciding.Had`): from the beginning, or by a word of somebody who once had it and could say that word. Before, it was enough that there was such a word, whoever had signed it.

## What was settled when the pieces were joined

* **The small version of equal managers is gone, and the real one took its place.** `../equal/Equals.lean` keeps all 18 laws, whatever is chosen, so everything that is proved of the one library holds for them.
* The interface asks three more things. Whom the beginning names (`first`). Whether a right is disputed (`open_`), and then the library is asked too. And to whom one device seals (`sealsTo`), because while two equals dispute, somebody can be on the list again of whom Carol had heard that they were out. `SECRET_26` and the laws for sealing speak of that now.
* **Where managers have ranks, each right is given and ended by itself** (`ranks .each`) unless an application says otherwise. `ranked` has the three rights of today and is kept for the comparison. Everything is proved for both.
* Where two had changed one thing, these were taken: conditions from the judge, because what everybody can work out is better than one right answer picked by an axiom. Which acts are lost, final or concerned from whoever wrote the reasons, because each came with the story that needs it. Ranks from whoever built them, on records and without the files of today.
* The proposals of whoever built the bad libraries became lines under numbers that the lists already had: GO_14, JOIN_12, SECRET_35 and COST_18, and more in EDIT_15, JOIN_13 and SECRET_17. RIGHTS_2 is new.
* `shut` in the library names only what is shut, and its copy opens for its owner. Both were faults of the one library itself.

## What it cost

* **Time**: the four worked side by side for two hours, and joining took more than one more. The attack and the repair took about as long again.
* **Size**: 5,350 lines of Lean became 22,400, and 9,600 for equal managers with all their choices. 10,700 of the first are bad libraries and what is needed to show that they are bad. 2,400 are the judge, its proof and its play. The words grew by one field for records, one question for the library and one number for half a word.
* **Waiting**: a check of everything takes a minute and a half to two, and it was 20 seconds. Most of that is the bad libraries. Whoever works on one file compiles only that.
* **Things that people would notice.** Two claims to one seat, each settled by somebody else apart after one person gave it away twice, both stand. A refused record uses up room, because others had to keep it to know that. And the judge is slow: 120 letters in a row take 0.7 seconds, and about eight times as long when there are twice as many. It is written to be right, and a quick one belongs to the tenth layer.

## What is not in it

* **What equal managers keep of somebody's work while they quarrel.** Two have put each other out, nobody can say who was first, and a third puts one of them out. What that ending keeps no law says (9.6). As soon as nothing is open, all is promised again.
* The judge runs for managers in ranks only. For equal ones there is `Ask.lean` in `../equal`, which answers what the interface asks, and not whole verdicts.
* No law says that the words of every manager do something, only that there is always one person whose words do (`Able`), if not all who manage are in a quarrel. For ranks RIGHTS_13 says the rest, and for equals `Equals.managers_agree` and `Equals.equal_said`.
* 18 statements are only stated. For 15 of them nobody has shown a library that keeps them, so it is not known yet that all 92 can be kept at once. The attack found two that could not (`SECRET_30`, `TYPE_2`), and four pairs. That the repaired ones can be is shown for none of them as a whole.
* When something has to be called disputed is said for two endings that were said apart where nothing was open. For three in a ring, or a document that was handed to two people, no law asks for it. Whoever hides every dispute is refused by `Able` as well where two are alone (`Played.hushed_not_able`). Whether something is refused by `shown` or by `turns` alone is not known.
* Where it takes two, one word waits for another. The interface has no question for what waits.
* Seven statements say nothing about a library that `TYPE_3` had not said (`follow_from_TYPE_3`), and RIGHTS_14 follows from RIGHTS_5. They are good tests of the definitions.
* Fourteen answers are asked for by no line yet: gap, before, title, standing, puzzled, everRead, unconfirmed, changes, log, drafts, export, compares, held, wire. `carelessly_keeps` shows a library that lies in all of them.
* Which of several acts stands that stop each other, and which of several true reasons is given, is left open on purpose. The judge settles both in one way.

## What the second layer needs

Layer 2 is about what is shown. Of its 62 lines 15 are kept, 5 are stated and kept by nobody yet (TYPE_2, TYPE_5, MAP_1, SUM_1, MOVE_1), 30 are said in part, and 12 are not here: EDIT-8, TYPE-6, TYPE-8, TYPE-10, TYPE-23, TYPE-24, UNDO-8, MARK-1, GO-18, RIGHTS-11, APP-2 and OPEN-6.

1. **Say new lines of the scene where that is possible.** Whatever library keeps MERGE_14, RIGHTS_5, TYPE_3, KNOW_8, REG_1 and MARK_2 shows the same as any other that does. So a line about where things are and what is on view follows for every library once it is proved in `Things`, as SET_2 is. Only `view`, `fate`, `credits` and what the application is told are not covered by that.
2. **`view` for every kind in our lists**, first of all. The one library answers `fault 0`. No statement asks yet that a kind keeps `Kind.Lawful`. SUM_1 has to ask for it, or a kind may use words that its reader has not got and say nothing.
3. **`KNOW_4` has to ask for everything around the box.** Mallory's folder is out, Bob had put a card into it, and Carol types on that card. The card counts, so she is told that her word works, and it shows nowhere. That was so for 110 of 654 such acts in the play.
4. **What the application is told about moves** (`Notice.notMoved`). TYPE_5 and MOVE_1 rest on it, and the one library tells nothing.
5. **Two questions that are open there.** The closed accounts stay as they are, and somebody deletes the folder that they lie in (6.23). And `OnView` does not ask yet for the word of whoever is named to settle whether something shows (`Word.shown`, 3.24).
6. **A lemma like `GO_1` for the page**: one more act that is about nothing in a box leaves that box alone, however deep things lie in each other. In the first layer everything else became short once that was there.
7. **The bad libraries from the first day.** Put each new line into `Line` in [Frame](Frame.lean). Then Lean says at once which of the bad libraries it notices, and which not. Three kinds of mistakes are worth trying first: what is shown to whoever may not read, what is told, and what comes of two moves.
8. **A program for the scene**, and a play against today's `Model` for `cell` and pages. In this layer the play was what showed that two models thought to differ in one thing differ in ten.
9. Equal managers from the first day. Whatever goes by `out` or by who is above whom has to come from `Deciding`.

## What this left for other layers

* **3, writing.** A closing has to name what was deleted from what it closes, and the moves that took something out (8.16). Whoever writes into something names each act with a condition that was on their screen (8.18). How many names a record may hold (8.20). A closing by somebody who knew of another closing of the same thing counts and changes nothing. The library has to say so before Alice signs it. Whoever puts out an equal writes first, in each part, what stays there, and names these lists (`Equals.Written`). To choose `Record.above` a device takes only numbers that it could check, or Mallory's false one takes Alice's change along.
* **4, people.** To shut a device out, to begin again, and to come in by an invitation, as more of [Devices](Devices.lean). RIGHTS_30 and RIGHTS_34, which neither kind of manager keeps yet. What an ending keeps in an open quarrel (9.6), and what is told as long as a list of what stays has not arrived (9.5). Then successors, invitations, helpers and leaving. `Favours` has their words already.
* **5, messages and readers.** A copy that takes along what is still shut, and one more kind of fact for what is true of this owner only (8.33). `credits` and `lacks` name no reader. Nothing ties the keys that a library uses to a `Sealing`.
* **6, settled.** What is shown to the author of something that was cut off (8.36). FORGET_26 for both kinds of managers. Then a permission that somebody settled can be called final.
* **8, many devices.** Two claims that were each settled apart (CLAIM-2).

## Sentences that the lists need

These lines meant something slightly else once they were proved. Patch 0477 has taken into the lists whatever changes what a person would notice. The rest is a matter of how the model says it, and stands only here.

| Line | What has to be added |
|---|---|
| RIGHTS-8, RIGHTS-33 | What stays is what whoever puts somebody out names, and not what they had read. Where all managers are equal it is named in each part by itself, and what stands on a list shows once that list is there |
| RIGHTS-26 | And if two put each other out and nobody can say who was first, both are shown as undecided |
| RIGHTS-12 | But for a permission that shows that whoever ended the right could never have done so |
| GO-6 | Or by it more is over somebody's bound than was before |
| CLAIM-1 | Unless both claims were settled. And how much there is of something is said in the part that it is in |
| TYPE-20, APP-6 | And nothing unrelated turns the answer. Whoever wants to win a tie can draw names until they do. So what must not be lost is settled, or claimed with somebody who decides |
| LOCAL-2 | But for a wish of one's own, such as that something should not be on this device, and unless the storage itself loses a piece |
| FORGET-26 | What is settled counts for good if it had counted by what whoever settled it had heard |
| SECRET-26 | The list can be shorter than the permissions: nobody seals to somebody of whom they had heard that they are out, only because that is disputed later |
| RIGHTS-38 | They name also what they had heard and what is refused or open |
| KNOW-4, RIGHTS-9 | An act in a note that is out counts, and nothing of it shows |
| KNOW-6 | Nobody's work is final by itself |
| FORGET-15, FORGET-16, SECRET-30 | Destroyed once settled, and not while a duty holds it |
| GO-14 | One rule for all ways in which a message opens |
| CHEAT-1 | Noticed until both sides are settled |
| RIGHTS-33 | What is settled stays |
| FORGET-5 | But for what may go |
| TYPE-12 | To clear a box covers what was put there by somebody who had not heard of it, whoever made it |
| TYPE-13, UNDO-7 | Whoever could not have read it saves nothing |
| TYPE-5 | But for moves that would make a loop |
| RIGHTS-30 | Once for every part, and once in each. Whoever begins again with the secret is in on that device until a later word shuts it out |
| UNDO-2 | It gives what would be there now if one had not done it. What others did meanwhile stays |
| GO-3 | A change rests on the one that it is counted from. If that one is lost for good, it waits until somebody settles it, and the next one does not |
| GO-23 | A closing keeps out what it names. It has to name what was deleted from there as well |
| EVOLVE-12 | By a right with which somebody can take away what others did |
| RIGHTS-15 | Not for settling, or whoever is named can settle on the first day, and that is for good. It always takes two different people (question 8) |
| JOIN-13 | A recovery secret is let in like one more device |
| EDIT-17 | Of each device only the last one shows |
| COST-5 | What one record may do has a bound as well |
| RIGHTS-2, RIGHTS-3 | And whoever signs for somebody signs on a device of theirs. Their first one is known by their name, which comes from its key |
| FORGET-23 | Settling something makes nobody late |

## What is there

| File | What it holds |
|---|---|
| [Words](Words.lean) | Everything that is signed, sent, asked and answered. **Do not add to it without asking why it was missing** |
| [Behind](Behind.lean) | Who may do what, places, kinds of data, sealing, and the laws of each |
| [Counts](Counts.lean) | `Stage`, the one list of grounds, `Good` and `Bad`, conditions, which messages open, what a device remembers |
| [Core](Core.lean), [Said](Said.lean) | A part answers for itself. One more act, or one more word, that has no say changes nothing |
| [Stopping](Stopping.lean), [Settle](Settle.lean), [Settling](Settling.lean), [Turning](Turning.lean) | What a right answer is for acts that stop and carry each other, one way to it, that everybody finds the same, and that nothing unrelated turns it |
| [Things](Things.lean), [Shape](Shape.lean), [Places](Places.lean) | Belong to the second layer |
| [Spec](Spec.lean), [Layer1](Layer1.lean) | The statements about one library: 75 in the first, and the 13 that needed more in the second, with their proofs |
| [Ranks](Ranks.lean), [Ranked](Ranked.lean), [RanksMeet](RanksMeet.lean), [RanksSure](RanksSure.lean) | What it means that managers stand in ranks, that they keep the laws, what a device writes, RIGHTS_12, RIGHTS_13 and RIGHTS_39, and which word is for good or never counts |
| [Frank](Frank.lean) | What both kinds of managers say of themselves is so |
| [Devices](Devices.lean) | What goes in front of either, so that nobody signs for somebody else |
| [RanksToday](RanksToday.lean) | `ranked` counts the same rules, holds the same permissions and shuts out the same as the definitions of today |
| [Equals](../equal/Equals.lean), [Laws](../equal/Laws.lean), [Open](../equal/Open.lean), [Written](../equal/Written.lean), [Ask](../equal/Ask.lean) | Managers who are all equal keep the laws, for every choice, and those about what a device writes and what is disputed. `Ask` works their answers out. The rule itself stands beside them |
| [Played](Played.lean) | The hard stories, with both kinds of managers |
| [Meant](Meant.lean), [Meets1](Meets1.lean), [Meets2](Meets2.lean), [Meets3](Meets3.lean), [Claims](Claims.lean), [One](One.lean), [Sealed](Sealed.lean) | The library that answers by the definitions, the proof that it keeps 53 statements of `Spec`, and one way of sealing |
| [Run](Run.lean), [RunRight](RunRight.lean), [run](run) | The judge, the proof that it is right, and the play |
| [breaks.tsv](breaks.tsv), [BreaksAll](BreaksAll.lean) | For each statement what breaks it. The bad libraries stand in `Breaks1` to `Breaks31` and `RanksBreak`, those of the attack in the last three, and what they are built from in `Answers`, `Goes`, `World`, `Saying`, `Frame`, `Seen` and `Told` |

## Where today's words went

| Today | Here |
|---|---|
| `Edit`, `Rule` | One `Record`. Its body does things, or says one `Word` |
| `needs`, for the note that a word was typed in | `Spot.box`. It has to be known and need not count. What is shown says whether it is there |
| `needs`, for what an act answers | `Record.needs` |
| `hides`, `reverses`, `erases` | `Does.hide`, `Does.lift`, `Does.erase` |
| `permits`, `heard`, `after`, `undoes` | `under`, `heard`, `after`, `undoes` |
| `level`, `seat` | The numbers in `Word.give`, and for every other word `Record.place`. Only `Ranks` reads them. `past` is the right `recall` |
| A name is larger than what it names | `Grounded`. Names are drawn. A record may name what it makes itself (`Record.near`), and that is left out of `Record.names` |
| `Straight`, `Separate` | Gone. A name is looked up in the record's own part |
| `Uses`, `Touches`, `Wakes`, `Concerns` | One list, `Concerns`, in `Counts` |
| `founder` | Gone. Whoever asks, asks `Deciding` |
| `L.on h`, `live me`, `taken` | `L.on me h`, `L.run me l`, `held a me l`. The events have to be `Calm` |
| `dismiss`, `discard`, `letIn`, `write`, `remove`, `bringBack`, `erase` | One question, `ask` |
| `cell` | `look` for a thing, `fate` for one thing that a record did |
| Tidying up among the events of every statement | `Calm` leaves it out, `Quiet` has it, and `FORGET_5` says how far the one holds for the other |

## The 116 statements of today

39 are kept here under their own number. Another 48 are said in part by one that stands here, named in brackets. 29 are not here yet, or stated and not shown. Each is carried over in its layer, and today's files stay until the last one is.

| Layer | Kept | In part, and by which | To do |
|---|---|---|---|
| 1 | EDIT-1, MERGE-6, MERGE-13, MERGE-14, KNOW-3, KNOW-6, KNOW-7, GO-1, GO-3, GO-4, GO-5, GO-6, CHEAT-3, RIGHTS-3 |  |  |
| 2 | TYPE-1, MERGE-12, KNOW-4, CHEAT-5, CHEAT-7 | EDIT-4 (TYPE_3, MOVE_1), SEQ-1 (TYPE_3), MERGE-4 (MERGE_2), MERGE-5 (MERGE_2), MERGE-7 (MERGE_2), MERGE-9 (TYPE_3, TYPE_1), MERGE-10 (MERGE_2), KNOW-1 (KNOW_8), CHEAT-6 (MERGE_2, CHEAT_7, TEXT_1), RIGHTS-10 (EDIT_16) | EDIT-8, GO-18, RIGHTS-11 |
| 3 |  | UNDO-1 (LOCAL_1, UNDO_2), UNDO-4 (UNDO_7, UNDO_2), MERGE-3 (MERGE_2), RIGHTS-7 (MERGE_14) | EDIT-15, LOCAL-1, COST-23, LOCAL-8 |
| 4 | RIGHTS-9, RIGHTS-1, RIGHTS-5, RIGHTS-2, RIGHTS-12, RIGHTS-13 | CHEAT-8 (GO_1), RIGHTS-20 (RIGHTS_2, SECRET_26, SECRET_17), RIGHTS-24 (RIGHTS_9), RIGHTS-4 (RIGHTS_2), RIGHTS-8 (Deciding.Spared, Deciding.Listed), RIGHTS-36 (Deciding.Joins, Deciding.Able), RIGHTS-33 (Deciding.Held, FORGET_25) | RIGHTS-6, RIGHTS-17 |
| 5 | KNOW-8, SECRET-7, SECRET-26, JOIN-2, JOIN-13, EDIT-10, SECRET-13, GO-14, SECRET-35 | EDIT-7 (EDIT_17), GO-16 (MERGE_12), CHEAT-2 (CHEAT_1), SECRET-8 (SECRET_7), SECRET-9 (SECRET_7), JOIN-3 (JOIN_2, JOIN_12), LOCAL-13 (EDIT_17), RIGHTS-16 (RIGHTS_13), SECRET-1 (SECRET_17, SECRET_35), SECRET-3 (SECRET_17, SECRET_35), SECRET-19 (JOIN_2) | SECRET-17, EDIT-9, MERGE-8, KNOW-12, CHEAT-4, RIGHTS-38, SECRET-2, SECRET-4, SECRET-15, LOCAL-7 |
| 6 | CHEAT-1, FORGET-5 | MERGE-11 (JOIN_13), GO-13 (MERGE_14), FORGET-1 (FORGET_5), FORGET-2 (FORGET_5), FORGET-3 (FORGET_5), FORGET-4 (FORGET_5), FORGET-6 (JOIN_13, FORGET_5), FORGET-10 (CHEAT_1), FORGET-11 (SECRET_30), FORGET-15 (SECRET_30), FORGET-16 (SECRET_30) | UNDO-7, SECRET-30, GO-15, FORGET-21, LOCAL-6 |
| 7 | KNOW-5 | EDIT-2 (LOCAL_2) | JOIN-8 |
| 8 | JOIN-12 | GO-20 (SECRET_40, JOIN_2, JOIN_12), JOIN-10 (JOIN_2, JOIN_12), RIGHTS-32 (JOIN_2) | KNOW-2, FORGET-8 |
| 9 | MERGE-2 | MERGE-1 (MERGE_2) | EVOLVE-1, EVOLVE-5 |

## Before that: three faults that only a proof found, and four that only an attack found

From the time before this layer was built out. They are kept because each shows a way in which a statement can look right.

* `JOIN_2` asked something of parts that are not near `everywhere`. There are none, so it asked nothing.
* The chance that seals a content was read as a number without a sign, because of where a plus stood. Where that chance was negative, no lock could be opened.
* `RIGHTS_9` promised that a word about somebody else changes nothing, and `Ranked` said of every word in that part that it might have a say. So it promised nothing. Now only words count that are about that person, or about somebody on whose word their place rests. The first equal managers said it of every act as well.
* `LOCAL_1` asked nothing of a library that says there is never any room. `asMeant`, which signs nothing, kept it.
* `LOCAL_2` promised that what was saved is there after a crash, and left out whatever its owner had typed. That a request is not carried out twice was said, and not that anybody remembers it was carried out.
* `RIGHTS_34` and the law for what is settled could not both hold, whoever decides, as soon as somebody who had handed over had settled anything.
* An interface can be kept by somebody who lets everybody say everything: no law asked that a word needs a right. Now one does (`Deciding.Lawful.entitled`).

What is shown now can be played on small random histories:

```
cd play
python3 blind2.py 0 2500     what comes on view because of somebody let in without the past. Nothing
python3 blind.py 0 2500      the same with the rule as it was before the attack. About a hundred leaks
python3 t2b.py 0 4000        moves that get lost
python3 t5c.py 0 2500        somebody deletes a new card, and other things vanish with it
python3 undo.py 0 2500       undo and redo that do not give back what was there
python3 clear.py 0 3000      lists that are cleared, and what is put into them later. With `old`, by the rule before the second attack
```
