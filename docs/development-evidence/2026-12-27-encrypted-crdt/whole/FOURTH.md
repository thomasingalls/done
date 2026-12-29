# The fourth layer: people

[The whole plan](README.md) · [The first layer](FIRST.md) · [The words](Words.lean) · [What whoever decides has to promise](Behind.lean) · [Who keeps all of it](Everybody.lean) · [Managers who are all equal](../equal/README.md)

**One library keeps every line of the first layer and 45 statements about people together**, with managers in ranks, and with managers who are all equal, in every choice that an application has (`everybody`). In front of them stand, one behind the other, whoever left, everybody's own devices with agents and the recovery secret, that it takes two to settle, room that managers raise, invitations, and for ranks a first place that can be handed on or pass to a successor. Every step was proved once, for whatever stands behind it.

**One fault is known, shown to everybody, and not mended.** Where all managers are equal, somebody who is put out can come back for certain a year later, by one word that he kept back and had named beforehand in another ([11.1](clashes.tsv), [KeptBack](../equal/KeptBack.lean)). Every device can see that something is named which nobody has (`Deciding.Complete`). As long as that is so the library never says that a removal is beyond dispute, and once it says so it is so, whatever turns up, but for what people say about their own devices (question 9). One who manages can see to it that this is never said. With managers in ranks he gets nothing by it. What a cure has to look like is worked out below.

Five people built the pieces at the same time, each on their own copy, one of them only to break what the others stated. A sixth joined them. **Then two who had built nothing attacked it, one as a cheat and one as a club that lasts for twenty years.** [They found 24 faults, eight of them fatal](#what-the-attack-found), all but one shown in Lean, and most of them in the very library that keeps every line. A seventh mended what could be mended here.

```
python3 check.py /path/to/lean/bin         compiles everything, and says whether the tables, the statements, the bad libraries and the proofs agree. A minute and a half
python3 mk.py /path/to/lean/bin /a/folder [file ...]     compiles these files into that folder, with what they need, and nothing that has not changed
```

## The row

| From the front | What it does | File |
|---|---|---|
| `people` | Whoever left has no right any more but the place among those who manage, and nobody seals to them | [Coming6](Coming6.lean) |
| `devices` | Whatever was not signed on a device of theirs, or by an agent for just that, is no evidence. A device that is out says nothing any more but what is listed or for good | [Devices](Devices.lean), [Sieve](Sieve.lean) |
| `twoSettle` | Settling for good, and letting go of news, take a second person who may settle too, always | [TwoSettle](TwoSettle.lean) |
| `raising` | Managers can say that more is kept of somebody, and nobody that there is less | [Raising](Raising.lean) |
| `entries` | People who came by an invitation | [Coming1](Coming1.lean) to [Coming5](Coming5.lean) |
| `placed`, or `equal` | Managers in ranks whose first place changes hands. Or managers who are all equal | [Placed](Placed.lean), [Hands](Hands.lean), [Equals](../equal/Equals.lean) |

Where all are equal `noHands` stands behind the devices, and puts every word aside by which an owner would hand the document on ([Handing](Handing.lean)).

**Two kinds of step carry.** One puts evidence aside, so that whatever stands behind never hears of it (`Sieve`). The other lets something count on top (`entries`), and has to know a little more of what stands behind (`Deciding.Ground`). What a step may ask besides the laws, and hands on itself, is `Deciding.Inner`. That devices stand in front of all others is not a matter of taste: behind them every device is anybody's.

There are 46 laws now, and ten more about what people can do in a quarrel (`Deciding.Clear`). Every step keeps all of them.

## What is kept

| | Statements | File |
|---|---|---|
| What people can do | RIGHTS_4, RIGHTS_17 with RIGHTS_17_can, RIGHTS_18, RIGHTS_20_devices, RIGHTS_29, COST_5_raise, CLAIM_8 | [Layer4p](Layer4p.lean), [Layer4d](Layer4d.lean) |
| Coming and going | RIGHTS_6, 8, 23, 24, 33, 36, 37, RIGHTS_31_leaves, RIGHTS_31_devices, RIGHTS_31_gone | [Layer4c](Layer4c.lean), Layer4d |
| One's own devices | RIGHTS_30, RIGHTS_30_after, RIGHTS_30_lets, RIGHTS_20_first, JOIN_14, JOIN_14_keeps, RIGHTS_34_shown, CHEAT_8, TWO_SETTLE, APP_7 | Layer4d |
| What people are told | Screen, SECRET_35_told, RIGHTS_14_told, 19, 41, 42, 44, 45, 46, RIGHTS_45_devices | [Layer4](Layer4.lean) |
| In ranks | RIGHTS_13_row, RIGHTS_15, RIGHTS_34, and RIGHTS_44_wished, which is RIGHTS-44 as the list words it | Layer4p, Layer4 |
| All alike, where all are equal | RIGHTS_40, RIGHTS_31_stops, RIGHTS_34_stays | Layer4, Layer4p |

RIGHTS_13_line and RIGHTS_39_line are shown of ranks by themselves. For the whole row the law `Deciding.Held` says the same of both kinds. Five are only stated. RIGHTS_30_wished is a line word for word, and no rule keeps it (`no_rule_for_both`). TYPE_27, RIGHTS_31_written, RIGHTS_37_written and RIGHTS_8_awaited belong to other layers now, and nobody has written down anything bad for them yet. For all the others something bad is known that breaks them, a mistake that somebody could make ([breaks.tsv](breaks.tsv)).

## What was found

Nobody had built any of this before, and most of these are stories that somebody played before the proof.

| Found | Now |
|---|---|
| **A phone that Alice put out five years ago says that she leaves.** Its buyer signs one word, all her devices are out, and with her everybody who lives by a word of hers | A device that is out says nothing about leaving, unless it shows the secret (`Mine.Gone`) |
| **Alice names Dave to follow her, and dies.** Somebody finds her phone and writes on it that the laptop is out, on which she had named him. Dave had never come, and whoever holds the phone stands first | Every word on which a place rests stays (`Word.lasts`, `first_stays_with_devices`) |
| **More than half of the devices decide, so the thief invents four.** Then he is Alice for certain, and she is not | No count comes into it. A word that puts a device out holds if, once it does, the device on which it was said is still in |
| Mallory's device wrote "Alice" into the word by which devices come in, or began again with a number that he made up, and was Alice | Only a device that came to be hers lets in another, and only a secret that came to be hers counts (`Came`, `RIGHTS_34_shown`) |
| The thief lets her own laptop in once more on a device of his. She shuts the phone out, and her own word spares his device | A word spares only what it lists |
| Alice sold her first phone and put it out on the second. That one is stolen, she puts it out, and the first one is hers again | It stays out if she lists that word, and the library asks |
| Bob is put out, finds last year's link, a friend says it was he, and he is in again. Whoever may only let people in pushes Dana out by withdrawing with an old date | Neither (`RIGHTS_23`) |
| With Bob, who had invited her, Dana's year of work was gone | His invitation is due, like his acts (`Record.also`) |
| Somebody signs `raise Bob 0`, or that a phone is theirs, and there is less room for others | There is never less than at the beginning (`Deciding.Frank.floor`) |
| Alice's father handed her the record, and "is there for certain" for ever, because nobody spoke against him. One of three who are asked says yes to two words, and a year later it was never hers | He went himself (`Went`). How many may lie is said when the document begins (`Founding.liars`) |
| An application could not ask who is here, who could put out whom, what waits, or between whom a quarrel is. For 18 of its 26 questions no line asked | Seven questions with a reader (`Library.place`, `people`, `can`, `waits`, `crossed`, `firm`, `whose`), and `Screen` |
| Alice and a thief shut out each other's devices, and the law promised that somebody who manages has one | Somebody does once they have begun again (`Deciding.Again`) |

These and others have a [row](clashes.tsv) each, 11.1 to 11.18.

## What the attack found

In each of these the library kept every line, and somebody got what they should not get, or did not get what they need. The rows 11.19 to 11.34 have all of them.

| Found | Now |
|---|---|
| **One sheet of paper turned back all work for good.** Her father, who had begun Alice's health record and was put out years ago, settled an empty list with his own recovery sheet. A photograph of a sheet that was replaced did as well | It always takes two different people (`TWO_SETTLE`). Nobody can settle alone, not even while they are alone, because that would hold ten years later (`alone_is_for_ever`). The working default was the sheet, so this is asked in question 8 |
| **Whoever began a document alone had it again with one word, for certain and for ever.** So did whoever found the phone that a founder had sold, and a founder who left in anger took everybody along | No rule can tell that from a theft that is undone. Whoever puts such a person out is told first (`RIGHTS_45_devices`, `Small.Founder.founder_sweeps`). Question 9 had named a wrong price, and has a third answer now: people who vouch |
| **A photograph took the document from its owner**, where all are equal, and also in ranks if nobody was named to confirm. And whoever had handed one over took it back a year later | In ranks it takes people who confirm, always (`Handed`, `Small.Confirm.nobody_asked`). Where all are equal nobody can be named for it yet, so nobody takes a document from its owner, and she hands it to nobody (`RIGHTS_34_stays`, 11.21) |
| **Whoever is put out stopped the document for good, by leaving out what he had heard.** Alice began it alone, let in Bob and then Mallory, and everybody had confirmed everything. A year later he signs that both are out, and names only the word that let him in. All places were open, nothing was missing, and all the others together could not end it. That was so in 270 of 333 documents that one person began, as nearly everybody does | Whoever names somebody's change has heard all that this one had heard (`Equal.Past`). So his own words say that they are later (`OneBegan.nothing_by_it`). And what one person did while they managed alone, and who still manages, is beyond dispute with all the rest (`Deciding.SecondedBy`, `RIGHTS_42`) |
| **A bot that may only add things decided who manages.** What it said that it had heard counted as the testimony of whoever it works for | Only what somebody signed themselves is testimony, or confirms a removal (`Deciding.Frank.testimony`, `Deciding.Knows`) |
| Dana could read by an invitation of Dave's. Alice ended that he may let people in, Dana was out, no message had to say so, and she read on. So did whoever left and said that they had heard of nothing | Both are endings that everybody has to hear of (`Endings`) |
| It takes two, and Bob left. He stayed on the list of managers, and Alice could do nothing any more, for ever. An owner who had left was still the owner | Whoever says that they manage no more is off the list at once, alone (`RIGHTS_31_stops`). To leave does not say that, so a library signs both (`RIGHTS_31_written`). And whoever leaves last is told so, whoever is still on the list without a device (`RIGHTS_14_told`) |
| The daughter who was to follow was one of the three who are asked, and so she never could | To take over is her yes, and somebody else has to say it too (`Took`) |
| Letting in a new phone cost Alice all that she had done, by a rule that kept every line. By another one every phone was everybody's first one | `RIGHTS_30_lets`, and `RIGHTS_20_first` with an assumption that has a name now (`FirstApart`) |
| A library that never says that a removal is beyond dispute kept RIGHTS-42 where one person had begun the document | It says so exactly if it is so |
| Beginning again was promised only on a device that nobody had ever used | Also on the family's tablet, and on her own old laptop (`JOIN_14`, `Mine.Unused`) |

**Two answers in the tables were wrong and are put right:** whoever left with their secret does come back by themselves (3.3), and RIGHTS-15 and RIGHTS-34 are kept in full only where managers have ranks.

## Where two had changed the same

| | Taken | Why |
|---|---|---|
| `Deciding.Spared`, what an ending has to list | The longer one: of what anybody else did nothing changes, whether it is here or turns up later, and a list is due wherever that person did something, **or an agent for them** | Otherwise an agent's act that it had not been let in for stood between front and back |
| Leaving | A matter of devices, and a mask in front of them. Not an ending inside | Bob lets in Carol and leaves, and Carol lets him in again. His old words have to count, and his old permission must not |
| Lending | An agent is let in like a device, with a list. `Word.lend` does nothing any more | A loan does not say on which device the agent signs |
| `Deciding.Knows`, who has confirmed something | Whoever signed something that is evidence | It asked whether the device is theirs today. So whoever bought a new phone had confirmed nothing |
| What turns up late (`Deciding.Late`) | Without words about one's own devices, and without words by which a first place goes on | The first are question 9. The second are said by people who need not manage |
| RIGHTS_34 and RIGHTS_15 | Said of any way of deciding that answers like such ranks (`LikeRanks`), with what of a history is evidence | They were said of ranks alone, so of nothing that an application gets |
| RIGHTS_31_leaves, RIGHTS_30, JOIN_14_keeps: "nothing else changes for anybody" | For anybody else, and for herself as long as she has a device | Whoever left has no rights. That is what leaving is for |
| RIGHTS_41, while two are in a quarrel | For whoever came by an invitation it says only whether they manage | 11.12 |
| Three versions of the laws, and names that two had used | One. `HasLeft`, `Entrance` and `Succession` are new names for `Left`, `Desk` and `Line`, which something else had already | All files are now compiled and looked at together |

**Besides, two halves were stated that were missing:** RIGHTS_17_can, that somebody can be let in for one thing in one part, and `RIGHTS_13_row`.

## What is open

**1. The word that was kept back** (11.1). Mallory signs `x`, "Alice is out", and shows it to nobody. He shows `k`, which names `x`. Alice puts him out by `n`, and her device names all words that it has, also `k`. So `x` came before `k` and `k` before `n`, and once he shows `x` there is only one order. RIGHTS_42 and RIGHTS_44 say now what is so: they ask that nothing is missing where the managers are listed, and what the library calls beyond dispute is that without any condition. To be rid of it two things have to be so:

* **A word that names something which is not here waits**, with whatever names that word. That is a step like `devices`, but one more word can bring evidence by it that has nothing to do with devices. So `Sieve.Good.rest` has to allow that, and `say` and `tells` have to say so.
* **Nobody names what waits.** So `Deciding.Proper` has to ask only for words that are evidence, and for no others, and a way of deciding has to say which these are. `Able` and `mends` let whoever agrees name anything (`E`), and would have to say what.
* **And whoever signs a word on a device names by what that device came in.** Otherwise he signs `x` on a phone that nobody knows, everybody names it because it does nothing, and he lets that phone in afterwards (`KeptBack.phone_too`). The step for devices asks that already (`Mine.Way`), so such a word names something that is missing, and every device sees that.

It costs something: whatever such a word names has to arrive with it. Another way was thought through and not tried: that it only counts as heard what somebody had heard with all that this one had heard. Then nothing would have to wait, and Mallory would not come back for certain. But he could still take back, for certain, what he himself had once decided.

**The other half of this is mended** (11.19): whoever leaves out what a word had named that he names gets nothing by it. That needed no waiting, because all of it is here.

**2. Whoever is out takes back what others live by, by saying that their laptop had been stolen** (11.3, 11.29, 11.30, question 9). People can be told, and no more, until a document names people who vouch. **3. How much one record does** (8.20): a million things in one record are one record. **4. Words about every part at once for ranks** (11.16), and **taking an ending back** (3.11). **5. What an ending keeps in an open quarrel** (9.6). **6. Who came by an invitation in a quarrel** (11.12), **and who comes by one after an ending** (11.28). **7. Handing over and successors where all managers are equal** (11.21, 11.24). They need the people who vouch as well. **8. Who is asked, once those have died who were named for it** (11.22, question 10). None of these was begun. Nor is it said anywhere that nobody undoes alone what two have done, where it takes two (RIGHTS-46): with devices in front that is question 9.

**For other layers.** The second: `Piece` has to name its device (11.5), a page has to go by `ShowsBy` (RIGHTS-29), and TYPE_27 needs an answer whether an entry still counts. The third: whatever is told beforehand is done once somebody says so again, with just the list that they chose (RIGHTS-19, RIGHTS-33, RIGHTS-37), and what a library lists when a device is shut out: by which words its own device came in, what that one had put out, whom it had let in that is still used, and a leaving that it had heard of. That whoever leaves says first that they manage no more (RIGHTS_31_written), that whoever is asked to say yes to a successor sees every other naming (11.23), and that whoever names one where nobody can follow is told so (11.24). The fifth: that a list is still on its way (RIGHTS_8_awaited), that somebody may be told why they are out (11.15), and KNOW-18. The sixth: that whoever was out still sees what they wrote.

## Changed in the files of the second layer

Things, Shape, Places, Meant, Meets1, Meets2 and Meets3 are as they were. In `Spec.lean` there are three changes:

1. **`JOIN_13`**: a copy opens only with a key whose device is still theirs and that was not replaced. The library of the first layer keeps it, and no proof changed.
2. **`RIGHTS_30`** has left. It stands in `Layer4d`, in full.
3. **`RIGHTS_34`** has left. It stands in `Layer4p`, in full.

Others that both layers use: `Words.lean` (`leave` and `takeBack` have a list, `letIn` can have one, `Before.couldDispute`, `Before.couldTake`, `FirstApart`, `Place`, `Aim`, and seven questions at the end of `Library`, each with an answer that says nothing), `Behind.lean`, `Layer1.lean` (`with_devices` takes the secrets), `World.lean` (one pattern), `check.py`, `mk.py` in the place of the lists in `mk.sh`, and the four tables.

## Sentences that the lists need

| Line | What has to be added |
|---|---|
| RIGHTS-30 | What is out can shut out nobody but the device that did it, **and one on which that one rests** |
| RIGHTS-31 | **Whoever manages and leaves says first that they manage no more.** Without a word that declares it beforehand, whatever they do not list goes, also what others live by. If one device alone said so, they can take it back with their recovery secret, **or by putting that device out on another one**. And whoever shuts a device out is asked about a leaving that was said on it |
| RIGHTS-42 | **Of each change up to that one**, or that it was made while one person managed alone, who still does. And as long as nothing is named there that nobody has. If something is, the library says so, and who signed it |
| RIGHTS-44 | Where managers are equal: as long as nothing is named there that nobody has, and each change was made by somebody who had heard of those before it |
| RIGHTS-45 | Whoever began the document alone, or let others in, can also take that back by a word about their own devices. That is told as well |
| RIGHTS-41 | Whoever completes a list that others have signed is not alone |
| RIGHTS-15 | **Settling for good takes a second person, and a recovery secret does not take their place.** Somebody follows only where the document names people who confirm it when it begins. It takes more than half of these, each on a day that is late enough, or phones that were ever theirs. That whoever stood there was silent is what they vouch for |
| RIGHTS-34 | It takes people who were named for it when the document began. If there are none the place stays where it is. It is for good as long as no more people say yes to two such words than the document allows for |
| RIGHTS-23 | Until somebody who manages has said which of two it was, both are in. After that one of them loses, and is told |
| RIGHTS-18 | An agent does things, and says nothing about anybody's rights. What it had heard of is not what its owner had heard of. To read is not lent |
| APP-7 | What was brought in from elsewhere is shown with whoever brought it |
| COST-5 | Nobody can say that there is less room than at the beginning |

## What it cost

The laws went from 45 to 46 and ten, and the Lean of this folder and of `../equal` from 32,000 lines to 46,500. A check of everything takes a minute and a half, as before, because files that do not need each other are compiled side by side, and because a dozen steps were found in which Lean spent half a minute on something empty (`none_some`). What people pay is said in the lines: a second person to settle anything, a recovery secret once a phone was stolen, a question or two when somebody shuts a device out.
