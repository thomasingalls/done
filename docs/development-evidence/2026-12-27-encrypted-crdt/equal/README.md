# Managers who are all equal

[The lists](../README.md) · [One complete model](../whole/README.md) · [What others do](others.md) · [Questions for the project owner](#questions-for-the-project-owner)

One of the two choices that an application has, and the one that most will want. The other is managers in ranks. Here everybody who manages has the same rights, whenever they joined and whoever let them in, and the present list is all that anybody has to know.

Three people designed this apart from each other, two attacked all three designs, one settled on a rule, and one who had seen none of it checked that.

**State of 29 December, after somebody who had not made it checked it.** One mistake in the rule itself was found and mended: whoever began a document alone, and was put out, could take the whole document with three late words, and nothing would even have been shown as open. What was found and changed is [at the end](#what-the-check-found).

## The rule

1. **Read the changes one after the other.** Whoever is not on the list when their change comes up has no say. A manager lets in and puts out anybody, also whoever let them in. The last one cannot be put out.
2. **Where nobody can say which of two came first, read them both ways.** Everything signed names what its maker had heard of, so mostly this is known. What comes out the same either way counts. The rest is *open*.
3. **What more than half of the managers have confirmed, and at least two, is fixed.** They confirm a change by signing something that names it, before they had heard of anything against it. Whatever turns up later and says that it is older is read after it.
4. **What is open is decided by people.** Whoever is on the list either way decides it alone, by saying of everybody whose place is open whether they are in. If nobody is, more than half, and at least two, sign the same list. Or all of them say that all stay.

No clock, no order of arrival, no name, no age and no height comes into it. `Rule.lean` is this and nothing more, about 90 lines.

## How to say it to somebody

"Everybody on the list may let people in and put people out, also each other. If two put each other out and nobody can say who was first, both stay, and any other manager decides. Once more than half have confirmed a change, nobody can dispute it any more."

And one more sentence where it matters: "**Whoever began a document alone can always dispute that you put them out, and so can one of two. To be rid of them for certain, begin a new document.**"

## The hard case

Alice, Bob, Carol and Dave manage. On a train without network Alice puts Bob out. At home Bob, who has not heard, puts Alice out. When all is exchanged, everybody sees:

> Alice and Bob have put each other out. Nobody can say who was first. Both can write, and neither can change who manages. **Carol or Dave can decide.**

Carol presses "Alice stays, Bob goes". Then Alice, Carol and Dave manage, and nothing is open. If Bob gives way instead, he says "Alice stays". She is certain then, and can let him in again.

Two years later Bob is still angry, and his old tablet says that he had put Dave out on that same day too. Nothing happens. More than half had confirmed what Carol said before they ever heard of that.

Had Bob signed "Alice, Carol and Dave are out", nobody would be left who can decide alone. Then the screen says "Three of you have to sign the same list. Alice has signed. Two more are needed."

Had there been only Alice and Bob: "You two have to agree, or one of you gives way. You can also begin a new document." After a removal it says "Mallory is out. Carol has not confirmed yet. One more makes it final."

## What is proved

In Lean, for any histories and any number of people, without `sorry` and without axioms of our own (`Check.lean` looks at every theorem). "Shows L" means that nothing is open and L is the list.

| Wish | Theorem | Says |
|---|---|---|
| E1 | `names` | Give all people other names, and the answers are the same with those names. |
| E1, E3 | `equal`, `lets_in`, `puts_out`, `others_cannot` | Whoever is on the list gets exactly what they say, at once, and nothing else changes. Whom somebody let in stays when they go. Nobody else can do anything. |
| E1, E3 | `apart` (new) | The same for what several people do who had not heard of each other, as long as none of them puts out one who is doing something there. All of it works, and nothing is open. |
| E2 | `today`, `present_list` | Whatever people sign who have heard everything, also apart from each other, it goes on as if the document had begun today with the people on the list. So two histories with one list have one future. |
| E2 | `today_acts`, `present_acts` (new) | The same for whether what they type counts. |
| E3 | `removal_keeps`, `late_act`, `acts_count` | A removal takes away what its person did and it does not name, and nothing of anybody else. |
| E4 | `same_evidence`, `out_wins` | Only what is there matters. In and out, apart: out, until somebody who knows both lets them in. |
| E5 | `stays_fixed`, `out_is_out`, `in_a_row`, `a_year_later` | If at each step more than half of those who managed then, and at least two, are honest and have confirmed it, nothing that people sign who are not on the list changes anything. |
| E5 | `goes_on` (new) | And honest people go on meanwhile, some of whom have heard the lies, as if nobody had ever told one. |
| E5 | `at_worst_open`, `alone_takes_nothing` (new) | **Where too few have confirmed, or nobody.** As long as those who sign late words were never more than half of the managers, or were alone, the list that was there stays one of the possible ones. They can open a quarrel. They cannot come back for certain, and cannot put anybody out for certain. |
| E5, E8 | `as_if_silent`, `strangers` | As long as the point stays fixed at which somebody is out, it is as if they had signed nothing since. What strangers sign never matters. |
| E6 | `somebody`, `alone`, `together` | Every list that can come out has somebody on it. One who is on all of them settles everything alone. More than half together, and at least two, settle everything. |
| E6 | `quarrel`, `everybody` (new) | The hard case, for any number of managers: exactly two lists are possible, one without each. And if all whose place is open say that all stay, nothing is open, whatever had happened. So a document is stuck only as long as somebody refuses, or cannot be found. |
| all | `lists_right`, `stays_right` (new) | The program `Runs.lean` works out exactly what the rule says, who manages and what counts. So the stories in `Stories.lean` are results. |

Assumed: there are finitely many things, and nobody names one before it exists. Where somebody manages alone it is also assumed that whoever names something names with it what that had named (`Closed`), and `at_worst_open` is for changes that were made one after the other.

**E2 has three exceptions.** Late words of people who had not heard everything (one such exception is proved necessary, `present_list_needs_an_exception`). Which old edits count. And what is open belongs to the present state, so it has to be shown, with who is asked.

**Could something plainly bad keep all of this?** `Bad.lean` has fourteen rules that somebody could really make, and for each the story in which one of the statements is false for it: whoever comes first alphabetically wins, whoever began wins, whom somebody let in goes with them, nobody puts out whoever let them in, every removal counts, and so on. Two got past all the older statements. One left everything open that two people do apart. The other was our own rule as it was.

## What was tried

Two programs, `rule.py` and `Runs.lean`, agreed on 60,000 random histories, on who manages, what is open and which acts count. 8,725 of them had something open. The statements above were also tried with `rule.py`: 17.1 million random histories, none against them but in the row about decided quarrels, and 2.4 million more by whoever checked it (`checked.py`).

Not proved, only tried:

* **`at_worst_open` for histories in any mixture**, and not only for changes made one after the other: 2 failures in 837,655. In both the list had been settled by signing one list together, and somebody who had signed it, and was not on it, later signed something from before the last signature. So signatures on a list should be confirmed as soon as they are complete.
* **A quarrel that was open, was decided for everybody, and was confirmed by all honest people**, with late lies after it: 29 failures in 192,305 (`why.py`). In 28 of them honest people had been half or fewer at some moment, because somebody had let a friend in. In the one that is left everybody honest was certain, and one word ends it.
* **The founder who cheats.** One began the document alone, let in two to four honest people, was put out, and all confirmed. As the rule was at first he took the whole document in 241 of 95,274 histories. Now in none.
* **What that costs.** An honest founder lets in people on two devices apart, and one of them turns bad. As the rule was, 90 of 100 of these histories stayed as they were. Now 57, and the rest are open. Nobody is thrown out in either.
* **One bad manager who makes one to four friends first**, and is put out with them, and all confirm: he takes the document in 16,182 of 32,522. Where it takes two to let in a manager, one cheat changed nothing in 1.4 million histories after two had put him out, nor in 2.6 million while he was still there.
* **One owner**: 1.1 million histories. Somebody always manages, strangers change nothing, and the owner stays.

**Beside the best of the others,** on the histories and attacks of the sceptic for cheats. Mallory, or Mallory and Nick, have just been put out and answer with twelve lies each time. How often somebody honest was thrown out or a cheat came back (3,970 histories without a relay; the founder is always honest in these; the programs for this are not kept here):

| | heard, mended | this rule |
|---|---|---|
| More than half had confirmed (1,276) | 4 | 3 |
| Only more than there are cheats (1,027) | 0 | 0 |
| Fewer (1,667) | 63 | 60 |

The price is the same as for `heard`: in the second and third row things are mostly open until more than half sign together. In about 14 of 100 histories not even that was possible. Mostly Mallory had been one of only two managers at some time and had never confirmed the next. **Where a relay shows silent people only the lie, all rules fall about equally often**: 141 of 473 where only more had confirmed than there are cheats, and 629 of 801 where fewer had.

## What it cannot do

Proved for every rule that prefers nobody (`Cannot.lean`, most of it by the design `deciding`):

* **Two managers alone.** Alice puts Mallory out, and he never confirms. A year later he says that he had put her out first. That cannot be told from the true story. Both stay, and the places of all whom she let in since are open too, however many they are by then. **So this is so in every document that one person shared with one other manager.**
* **Whoever began a document alone** is believed about the time when they were alone, because nobody else was there. If they are put out later, they can bring in a friend from then. That friend's place is open, and Bob and Carol, who manage, can end it with one word. If the friend at once puts out both of them, nobody can decide it any more, and they have to go on in a new document.
* **One bad manager who makes friends first** (`friends`, new). Mallory lets in four people who exist only on his phone. Alice puts out all five at once, and Bob and Carol confirm it. A year later the five sign from back then that Alice, Bob and Carol are out. Now the document is theirs, for certain. That follows from E1 and E2 alone: a friend whom he let in counted as much as whoever began the document. The brief wants E5 also against "friends or people invented beforehand", and that cannot be had together with E1 and E2 where one manager is enough to let in another. It can where it takes two.
* **Half is not enough.** Whoever is safe against the late words of the others is more than half.

Not proved, but so:

* **A document can be frozen, for changes of managers only.** Twelve manage and four ever sign. Then nothing is ever fixed by more than half, and somebody who is put out can still open a quarrel. If he names all, seven have to sign. The other way round, where more than the others is enough, two cheats who were just put out can take a document of seven.
* **Alice, honest and alone, lets in Bob on her phone and Mallory on her laptop,** apart from each other. If Mallory turns bad, he can say that he had heard only of the laptop, and freeze it. This is the price of not believing one alone. The two stories have the same shape with other names, so no rule can protect Alice here and stop a founder who was put out.
* **A relay together with somebody who is out** can show others his side first. Until more than half have confirmed, that can win. The others then put him out again, openly.
* **One manager who turns bad** can openly put out everybody at once. That is what equal means.
* **Eve goes to sea and puts Bob out on the first day.** When she is back, whom Bob let in stays, because the others had confirmed that. What he typed does not, because a removal names what it keeps. Anybody who manages can take it in again with one word, and the application should offer that at once.
* **It is not known to be quick.** Both programs try every order of what is not fixed yet. In Python 40 lies by one person took a hundredth of a second and 300 honest changes 3 seconds, but many people who all say things apart can make it as slow as they like. A library needs a better way, and a limit on how much one person can leave unfixed. What strangers sign, or people who are out by what is fixed, is skipped without a look.

## What an application chooses

| Choice | Default | What the other costs |
|---|---|---|
| One owner whom nobody else can put out, and who alone is asked what came first | no, but offer it where two people share | Not all are equal. It cures the case of two alone, as long as the owner is not the cheat. |
| Two needed to let a manager in or put one out | one | No single bad manager can do any harm, before he is put out or after, with or without friends (tried). Of two managers neither can act alone. |
| Devices confirm a change of managers by themselves | yes | Without it a removal becomes final only when enough others next sign something about the whole document. |
| How many managers a document begins with | three, or one and an owner | With one or two the document can be frozen until all of them have confirmed a third, and by whoever began it alone for ever. |
| Parts with a list of managers of their own | one list for all | Two who quarrel can end up managing one part each. |
| Ranks instead of equals | equals | People have to know who came from whom. |

**With one list for the whole document, what people type confirms nothing by itself.** A verdict about one part may never hang on another part, so who manages the whole document can only be confirmed by a record about the whole document. A device has to add one to the next message that it sends, or send one at once.

The first two run in `rule.py` as small options and were tried, not proved. Whoever decides something open names those who go first and those who stay after that. Otherwise invented people can be on the list for a moment and be counted.

## Behind one interface with ranked managers

`Equals.lean` shows that this rule keeps every law of `Deciding.Lawful`, as it stands in [the beginning of the one model](../whole/Behind.lean).

**It now keeps them closely.** The last three laws ask only about a word or an act that "tells nothing" or "has no say". Before the check every act that named anything told something, so these laws, and GO-1 and RIGHTS-9 with them, promised nothing for equal managers. Now an act tells something only if its maker had heard of one of two changes of managers that were made apart, and not of the other. So none does in quiet times (`calm`), none by somebody who had heard all (`heard_all`), and none at all in a part whose managers are those of the whole document (`no_testimony`). A word concerns whoever it is about, or everybody if it is about who manages.

### The interface accepts what nobody wants

`Laws.lean` has two ways of deciding that keep every law, also those about writing: **everybody may do everything** (`anybody_lawful`), and **nobody but the first person can ever do anything** (`onlyOne_lawful`). So three laws are missing, and RIGHTS-2, 4, 8, 20 and 36 lean on them:

| Law | Equal | Ranked |
|---|---|---|
| A group to whom nobody else ever gave anything has nothing (`Deciding.Given`) | `equal_given` | `ranked_given` |
| Whoever is let in, by somebody who manages for certain, is in | `lets_manager`, `lets_other` | to do: RIGHTS-36 of today |
| Whoever is put out is out | `ends_manager`, `ends_other` | to do: RIGHTS-8 of today |

### Could ranked managers really stand behind it?

They keep `Lawful` (`ranked_lawful`). But what stands there is not today's managers:

* **Nobody but the first person can put anybody out** (`ranked_stops`). `Word.stop` says nothing about how high its maker stands, so every ending is read as one from the very top, and by anybody else it never counts. `Word.stop` needs a `place`, as `Word.give` has.
* **`Writes.held` is false for them** (`ranked_not_held`). Alice ends Bob's right to add, and then gives him the right to change, naming that ending. Today both are one right, so he can add again. The law has to speak of any permission that gives this right. Said like that it holds (`ranked_held`). `cited` holds as it is (`ranked_cited`). `spared` is not shown.

### What equal managers cannot keep

* **"A word that does not count changes nothing"**, the first version of `idle` (`Cannot.no_idle`). Alice puts Mallory out. Then he says that she is out. If neither word counted, both would change nothing, so both would be out. If one counts, the other does, and nobody is left. It has to be possible that a word is *open*: not in force, and still making a difference.
* **"What is settled stays settled" for every manager's word** (`Cannot.settling_needs_names`). Otherwise Mallory, who is out, settles things today with an old date. So whoever settles is named when the document begins.

### Laws and questions that have to change

* `Writes.cited`: whoever acts names all that they had heard, also what is refused or open. And changing who manages takes a place that is not open (`equal_cited`). In a quarrel between the only two the interface says that both manage now, and what either signs about managers waits (`equal_waits`).
* `Writes.spared`: only for a removal that names all that its maker had heard. Carol and Bob put each other out. Alice has heard only Bob's word, and puts Bob out. Now Carol's does not count any more. That cost somebody something in 29 of 621,274 random histories, and in none of 504,415 where the removal named everything.
* `Writes.held`: as above.
* Two more questions: whether a right is open (`open_`), and to whom one device seals (`sealsTo`). While a quarrel is open Mallory is on the list again, so a device that goes by the list alone would seal Alice's next line to him after a year. `sealsTo` goes by what the owner of that device last signed (`not_brought_back`). **SECRET_26, as it stands in `whole/Spec.lean`, says that a device seals to exactly those who may read now. That has to go by `sealsTo`.**

### What has to move behind it

In `Words`: `Rule.level`, `Rule.seat`, and the seat in `letIn` (they become `place`, which nothing else reads). In `Meaning`: `Rule.On` (its last two parts), `Over`, `GoesOn`, `Reaches`, `Through`, `Stands`, `Within`, `Counts`, `Backed`, `Fallen`, `Ending`, `Granted`, `Barred`. What stays outside asks only: counts, may, out, now, once.

Eleven of the 116 statements compare heights. What they would say instead:

| Statement | Instead |
|---|---|
| RIGHTS_6, RIGHTS_7 | An act is refused if its maker had no right whichever came first (`out`). If it is open it waits. |
| RIGHTS_8, RIGHTS_33 | A removal takes effect if whoever makes it manages. Not: stands above. |
| RIGHTS_11, RIGHTS_12 | A permission that names every ending sets them aside. An older one gives nothing back. |
| RIGHTS_13 | Nobody gives or takes anything who does not manage. Ranks add: and nobody touches somebody above them. |
| RIGHTS_16 | Without the right to manage a word changes nothing. "Claims a higher place" goes behind the interface. |
| RIGHTS_36 | The permission that the library writes names all endings. With it the person is in, if whoever gives it manages. |
| SECRET_17 | Nothing new is sealed to somebody who is out, nor by those who knew that they were (`sealsTo`). |
| EDIT_15 | An act cites a permission that holds. Which one is for the way of deciding to say (`cites`). |

Six more only hand a seat through (MERGE_3, RIGHTS_38, SECRET_7, SECRET_15, FORGET_5, LOCAL_13). Twelve speak of the founder: KNOW_6, RIGHTS_4, RIGHTS_13, RIGHTS_16, RIGHTS_17, RIGHTS_20, RIGHTS_36, SECRET_17, SECRET_30, EDIT_15, FORGET_15, FORGET_16. They would speak of whoever the beginning names for settling and erasing, or of whoever manages.

Statements that say that some act or word changes nothing (GO_1, GO_3, GO_5, GO_6, MERGE_9, COST_23, RIGHTS_9, RIGHTS_10, RIGHTS_24, CHEAT_3, CHEAT_5, CHEAT_8) hold for an act that is no testimony, and for a word that has no say. And RIGHTS_38 has to say that people also name what is refused or open.

## What the check found

| Found | Now |
|---|---|
| **Whoever began a document alone, and was put out, could take it.** She lets in Nick "from back then", and Nick puts out all others. That worked at once and nothing was shown as open. She was the only one who could be asked what came first, so her word was enough. The attacks that had been tried never had a founder who cheats | It takes at least two to say what came first, as it already did for signing a list. The friend's place is open. All proofs were done again |
| No statement would have noticed | `at_worst_open` |
| Nothing said that two people who do things apart, which do not touch, both get what they want | `apart` |
| The hard case was only worked out in stories, and that everybody together can always go on was not said | `quarrel`, `everybody` |
| For equal managers every act that names anything was testimony, so GO-1 and RIGHTS-9 promised nothing | `no_testimony`, `calm`, `heard_all` |
| **"Two needed" never let two do anything.** The second was only looked for among what was read together with the first. Every test passed, because no test asked that anything happens | Mended, and tested for that |
| The interface accepts "everybody may do everything" | `Given`, and what `lets_` and `ends_` show |
| Ranked managers behind the interface are not those of today, and one law is false for them | Said above. It is being changed with the first layer of the one model |
| One bad manager with invented friends can come back for certain a year later | Cannot be cured in the rule (`friends`). It is a choice for the application |

## Questions for the project owner

Until they are answered the recommendation is built.

1. **What happens when somebody is put out who began the document alone, or was one of two?** Mallory began the club's page, let in Alice and Bob, and was thrown out. For ever after he can sign something that claims to be from the first day, and then nobody can change who manages any more. No rule for equal managers prevents that (proved). *Recommended:* whoever puts such a person out is told so, and is offered to go on in a new document that takes everything along. Where two people share, an application should offer one owner instead.
2. **May one manager alone let in another?** Mallory lets in four friends who exist only on his phone. All five are thrown out, and the others confirm it. A year later the five sign from back then, and the document is theirs. If it takes two to let a manager in or put one out, one bad manager never got anywhere in 4 million random histories. But somebody has to wait for a second person, and where only two manage neither can put out the other. *Recommended:* one is enough unless the application says otherwise, because a bad manager can throw everybody out anyway while he is there. "It takes two" is built as a full choice, for whoever shares with people they do not know.
3. **May a device confirm a change of managers by itself?** Until more than half have confirmed that Mallory is out, he can dispute it. If a device waits for the next thing that its owner sends, that can take weeks. If it confirms at once, others can see that it was on at that time. *Recommended:* at once, for changes of managers only, and applications say so beforehand.
4. **How many have to confirm: more than half of all managers, or more than those who object?** Twelve manage and four ever sign. With the first, a late lie can open a quarrel that somebody has to end. With the second, two cheats who were just put out can take a document of seven before the others have signed. *Recommended:* more than half of all. A document that stands still can be left for a new one, and one that was taken is lost.
5. **What happens to edits that whoever removes somebody had not received, though most others had?** Eve goes to sea and puts Bob out on the first day. At home all work on with him for five months. *Recommended:* what he typed since is out, and the application at once offers "keep what Bob did until today", which takes one word.

## Files

`Rule` the rule. `Facts`, `Later`, `Talk`, `Again`, `Alike` what follows from it. `Keeps`, `Settles`, `Apart`, `Worst`, `Names`, `Acts` the wishes. `Cannot` what no rule can do. `Runs` the program, `Right` that it is the rule, `Stories` the stories, `Bad` the bad rules. `Equals` the interface, `Laws` what the interface lacks. `Check` looks for anything assumed. In `play`: `rule.py` the rule as a program, `tries.py` and `checked.py` random histories, `same.py` whether the two programs agree, `why.py` decided quarrels, `cost.py` how long it takes.

```
LEAN=/path/to/lean/bin/lean BUILD=/some/folder ./mk.sh                       compiles all of it in a quarter of a minute, and says if anything is assumed
LEAN=/path/to/lean/bin/lean BUILD=/some/folder python3 play/same.py 1 2500   the two programs, on 2,500 histories
python3 play/tries.py 1 40                                                   random histories against the statements, for 40 seconds
python3 play/checked.py 1 40                                                 the same by whoever checked it
```

`checked.py` calls it a failure when `worst` finds one of the rare histories named above. There is about one in 100,000 to 400,000.
