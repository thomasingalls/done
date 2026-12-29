# Managers who are all equal

[The lists](../README.md) · [One complete model](../whole/README.md) · [It takes two](#it-takes-two) · [One owner](#one-owner) · [Which choice for whom](#which-choice-for-whom) · [What others do](others.md) · [Questions for the project owner](#questions-for-the-project-owner)

One of the two choices that an application has, and the one that most will want. The other is managers in ranks. Here everybody who manages has the same rights, whenever they joined and whoever let them in, and the present list is all that anybody has to know.

Three people designed this apart from each other, two attacked all three designs, one settled on a rule, and one who had seen none of it checked that.

**State of 29 December, after somebody who had not made it checked it.** One mistake in the rule itself was found and mended: whoever began a document alone, and was put out, could take the whole document with three late words, and nothing would even have been shown as open. What was found and changed is [at the end](#what-the-check-found).

**On the same day the two choices became as full as the plain rule:** [it takes two](#it-takes-two), and [one owner](#one-owner). There is still one rule and one set of proofs. The plain rule is the case in which one is enough and nobody owns the document, and it answers as it did before (`Simple.lean`, and 1.2 million random histories with the program as it was before the choices and as it is now).

**Then somebody who had not made the two choices checked them.** Two faults in the rule for one owner were mended: an owner who had died could make a group of four helpless, and an offer outlived being thrown out. One recommendation was wrong: where it takes two, two people at the beginning are not enough. [What that check found](#what-the-check-of-the-two-choices-found).

## The rule

1. **Read the changes one after the other.** Whoever is not on the list when their change comes up has no say. A manager lets in and puts out anybody, also whoever let them in. The last one cannot be put out.
2. **Where nobody can say which of two came first, read them both ways.** Everything signed names what its maker had heard of, so mostly this is known. What comes out the same either way counts. The rest is *open*.
3. **What more than half of the managers have confirmed, and at least two, is fixed.** They confirm a change by signing something that names it, before they had heard of anything against it. Whatever turns up later and says that it is older is read after it.
4. **What is open is decided by people.** Whoever is on the list either way decides it alone, by saying of everybody whose place is open whether they are in. If nobody is, more than half, and at least two, sign the same list. Or all of them say that all stay.

No clock, no order of arrival, no name, no age and no height comes into it. `Rule.lean` is this and the two choices, and nothing more: about 130 lines, of which 86 were there before the choices.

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

This is for the plain rule. Most of it holds for the two choices as it stands, and where it does not, their sections say what holds instead. In Lean, for any histories and any number of people, without `sorry` and without axioms of our own (`Check.lean` looks at every theorem). "Shows L" means that nothing is open and L is the list.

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
| E5 | `at_worst_open`, `alone_takes_nothing` (new), and `at_worst` for the two choices | **Where too few have confirmed, or nobody.** As long as those who sign late words were never more than half of the managers, or were alone, the list that was there stays one of the possible ones. They can open a quarrel. They cannot come back for certain, and cannot put anybody out for certain. |
| E5, E8 | `as_if_silent`, `strangers` | As long as the point stays fixed at which somebody is out, it is as if they had signed nothing since. What strangers sign never matters. |
| E6 | `somebody`, `alone`, `together` | Every list that can come out has somebody on it. One who is on all of them settles everything alone. More than half together, and at least two, settle everything. |
| E6 | `quarrel`, `everybody` (new) | The hard case, for any number of managers: exactly two lists are possible, one without each. And if all whose place is open say that all stay, nothing is open, whatever had happened. So a document is stuck only as long as somebody refuses, or cannot be found. |
| all | `lists_right`, `stays_right` (new) | The program `Runs.lean` works out exactly what the rule says, who manages and what counts. So the stories in `Stories.lean` are results. |

Assumed: there are finitely many things, and nobody names one before it exists. Where somebody manages alone it is also assumed that whoever names something names with it what that had named (`Closed`), and `at_worst_open` is for changes that were made one after the other.

**E2 has three exceptions.** Late words of people who had not heard everything (one such exception is proved necessary, `present_list_needs_an_exception`). Which old edits count. And what is open belongs to the present state, so it has to be shown, with who is asked.

**Could something plainly bad keep all of this?** `Bad.lean` has fourteen rules that somebody could really make, and for each the story in which one of the statements is false for it: whoever comes first alphabetically wins, whoever began wins, whom somebody let in goes with them, nobody puts out whoever let them in, every removal counts, and so on. Two got past all the older statements. One left everything open that two people do apart. The other was our own rule as it was.

## It takes two

An application can say that letting in a manager, or putting one out, takes two (`takes`). The plain rule is `takes` 1.

### What it changes

1. **What one manager says waits.** Everybody sees "Alice wants Mallory out". Nothing has happened yet.
2. **As soon as a second manager says the same, having heard the first, it is done.** Nothing else is needed.
3. **A word waits until its maker takes it back, or has gone, or until it is over.** Alice takes it back by saying the opposite. Whatever was said for or against somebody before they were let in or put out is over then.
4. **Whoever wants to leaves alone. Whoever is the only manager acts alone.**

In `Rule.lean` this is one question, `Enough`: have as many as it takes said the same, or all who are there? Letting in asks it, and so does putting out. To answer it, one more thing is remembered: what somebody has said and still stands by (`said`). Reading in order, asking what came first, and signing lists stay as they are.

### How to say it to somebody

"It takes two managers to let a manager in or to put one out. If you want it, everybody sees that, and it happens as soon as another one says so too. Until then you can take it back. You can always leave."

And where it matters: "**If only two of you manage, neither can ever put out the other. Begin a new document instead.**"

### The questions

| Question | Answer |
|---|---|
| **What has the second one heard?** | The word of the first. So two never do something together without knowing it, and it makes no difference in which order one reads (`apart_waits`). A signed list already works like this. |
| **What if the two said it apart?** Alice and Bob are on two trains, and each says that Mallory is out. | Both words wait. As soon as anybody who has heard both says it again, it is done (`said_apart`). That can be Alice's own device, by itself, because she has said so. If both words counted at once, more would be open: 12,155 of 433,090 random histories of honest people, instead of 7,360 (`heard.py`). |
| **Nobody answers, for years** | The word stands. There is no clock in the rule, so it cannot run out. The application shows how old it is and offers to take it back. Whoever takes it back is as if they had never said it (`taken_back`). |
| **Its maker has gone meanwhile** | Then it counts no longer. Only managers wait for managers (`waits_there`). If Alice left just when Bob agreed, nobody can say whether she was still there. Carol says it too, and that ends it. |
| **Two managers** | Neither can put out the other, and neither can let in anybody alone. Nobody gets around one who refuses (`refuses`), or who has died. |
| **Three, and one is away for a year** | Then the two who are left are as two alone, until she is back. |
| **One manager** | Acts alone (`alone_there`). That is how a document that one person began is shared at all. |
| **Who leaves alone?** | Everybody, as long as somebody stays (`leaves`). |
| **Something is open** | Two who are on every list end it together, by saying the same of everybody whose place is open (`settle`). One alone cannot. If there are no such two, more than half sign the same list (`together`), or all say that all stay (`everybody`). |
| **Can one cheat hold everything up?** | Not where two others are there for certain and want the same. They need nobody else (`two_let_in`, `two_put_out`). Where only he and one other manage, yes. And where a half word lies about that he can use ([first ask, then sign](#first-ask-then-sign)). |
| **Is a word gone once it was taken back?** | For everybody who has heard of that, yes. But one other manager can say that he had agreed before he heard it. That is open until more than half have confirmed that it was taken back. |
| **A friend whom two honest people were deceived about** | Is a second Mallory, and the two can do everything, at once and openly. Nothing about it can be undone by the rule. So the application shows who proposed somebody, and asks the second one whether they know this person themselves. |
| **Ordinary members** | One manager is enough for them, also with this choice. If Mallory throws out a member, any manager lets them in again with one word. If he lets in a stranger, that one can read, and that cannot be taken back. Where that is the danger, taking two for managers does not help against it. This is a [question](#questions-for-the-project-owner). |
| **Why two, and not a number?** | It is a number, and that is no harder to build: almost every proof is for any number. But it is harder to use. **Where it takes three, three managers can never put one of them out.** There have to be at least as many honest managers as it takes, besides whoever is put out. Recommended: offer one and two. |

### First ask, then sign

**Whatever somebody has once signed is half of what it takes, for ever, for anybody else who manages.** Five manage, and Dave and Eve are away for a year. In spring Alice says "Bob should go", nobody answers, and she takes it back. In autumn she and Bob throw out Mallory. He says that he had agreed with her in spring, before he heard that she took it back. Nobody can say. Bob's place is open now, Alice alone is there for certain, and it takes two. They are stuck until Dave or Eve is back. He could do that in 1,098 of 1,113 random documents of this kind, and in none of 1,560 in which nobody had ever changed their mind.

No rule can prevent it. The same story with the names exchanged is that of a cheat who says that he had taken his own word back before the other agreed (`Cannot.taken_or_done`). Whoever believes the one is helpless against the other. So this is what a library should do about it:

* **It asks first, and signs then.** If Alice wants Bob out, her device sends Carol a question, which is no word about managers and gives nobody anything. When Carol has said yes, Alice's device signs the first word and Carol's the second, by themselves. Then no half word lies about, and nobody waits any longer than otherwise. (What remains is somebody who was once put out and let in again. That can be brought up again in the same way.)
* **It says when a half word is dangerous.** "You had said that Bob should go, and took it back. Dave and Eve have not confirmed that yet. Until one of them has, any other manager can bring it up again."
* **Whoever lets in somebody confirms it**, also the one who said it first. A device does that by itself. "Bob is in. Mallory was the first to say so, and has not confirmed it yet."

### The hard case

Alice, Bob, Carol and Dave manage. Alice and Bob put out Carol. Meanwhile Carol and Dave, who have not heard of that, put out Alice. When all is exchanged everybody sees:

> Alice and Bob have put out Carol. Carol and Dave have put out Alice. Nobody can say who was first. All can write. **Bob and Dave can decide together.** Neither has said anything yet.

Dave says "Carol goes, Alice stays". That waits. Bob says the same, and nothing is open.

### What is proved

For any histories, and for any number that it takes.

| Wish | Theorem | Says |
|---|---|---|
| | **`one_alone`** | **One alone can do nothing, and neither can fewer than it takes.** Mallory signs whatever he likes, whenever he likes, with whatever friends he invents. He may have been there in the beginning, or honest people may have let him in later, who were deceived. What they do otherwise is not restricted: they may act apart from each other, and be in the middle of a quarrel. Then on every list that can come out nobody is on it whom no honest person let in, and nobody is off it whom no honest person put out, unless they left. He must not have managed alone at some time: somebody honest was there from the beginning and stays. |
| E5 | **`late_nothing`**, `two_were_enough` | **Nobody undoes alone what the others have done, and nobody has to confirm anything for that.** After changes made one after the other, whatever he and his friends sign a year later changes nothing, and nothing is even open. Three exceptions: he says what somebody else had once wanted, he says that he had taken back a word of his own on which another had relied, or he says that he had left before. |
| E5 | **`at_worst`** | **And once he is out it is at worst open with those three.** Whatever people sign late who are not on the list, as long as they were at no moment more than half of the managers, or were alone, the list that was there is still a possible one. So nobody comes back for certain, and nobody is out for certain. For every choice, and nobody has to be honest or to have confirmed anything. |
| | `two_let_in`, `two_put_out`, `they_let_in`, `they_put_out` | Two who want the same get it, at once, and nothing else happens. |
| | `first_word`, `apart_waits`, `said_apart`, `taken_back`, `waits_there`, `leaves`, `alone_there` | What the table above says. |
| E1, E4, E8 | `names`, `same_evidence`, `strangers` | As for the plain rule. |
| E2 | `from_today`, `same_future` | As for the plain rule, if nobody waits for a second word. **What waits belongs to the present state,** like what is open, and has to be shown. |
| E3 | `they_put_out`, `ending_keeps` | Whom somebody let in stays when they go, and so does what they did, as far as the last of those who put them out had heard. |
| E5 | `fixed_row`, `out_is_out`, `going_on` | What more than half have confirmed is fixed for good, also against several cheats together, as long as they are out, and also against the three exceptions. Those who confirmed it need not all be honest: the cheats among those who were asked must not be more than half, or must be one alone. So of two both have to confirm it, and then it is fixed though one of them lies later. |
| E6 | `somebody`, `settle`, `together`, `everybody` | As the table above says. |
| | `lists_right`, `stays_right` | The program works out exactly this. |

`Bad.lean` has eight ways to build it that somebody could really choose, and the statement that refuses each: the second is looked for only among what is read together (so nobody can do anything, as in the first sketch), words are counted instead of people, strangers count, nothing can be taken back, words of those who have gone still wait, leaving takes two, one who is alone can let in nobody. The eighth lets two agree who have not heard of each other, and is not bad, only more often open.

**One mistake was in this rule while it was being made, and no random history had noticed it.** Alice wanted Dave in, and took that back. "Dave is out" had no effect, because he had never been in. So her first word still stood, and Bob alone got Dave in. It was found while proving `late_nothing`. Now there is the theorem `taken_back`, and `chosen.py` works out every history in a row a second time in another way, which finds it at once.

### What was tried

`chosen.py`, with one, two and three, with and without an owner: 3.1 million histories for what is proved, without a failure. And five statements that are **not proved**:

* **`late_nothing` for changes made in any mixture**, and not one after the other, as long as somebody honest always stays: no failure in 365,874.
* **`at_worst` for changes made in any mixture**, for cheats who are out and are fewer than it takes: no failure in 177,244.
* **`late_nothing` with a relay** that shows some honest people the lies and not what the others had said, who then sign something: no failure in 424,818.
* **RIGHTS-39.** Some put out Bob and let him in again, while as many others, who had not heard, put him out. He is out, whichever came first: no failure in 415,343.
* **A quarrel that as many as it takes had decided, and that all who stayed had confirmed**, with late lies after it. This one is false: open again in 5 of 17,890, and in 1 of 10,127 when it was checked. Of those who managed when the quarrel began, too few had stayed to confirm it.

The two programs agreed on 28,400 histories, 1,761 of them with something open.

### What it cannot do

* **Two managers, one of whom refuses.** Proved: nobody gets around them (`refuses`). For equal managers there is no better way: either each of two can put out the other, or neither can (`either_or_neither`).
* **Two cheats together** can do all that one can where one is enough. They put out everybody openly, or sign late words together.
* **A document that one person began alone is worse off than with the plain rule.** Mallory began it, let in Alice and Bob, and was put out. A year later he says that he had let in Nick on the first day. Then there would have been two, and he could not have let in Alice alone. So now nobody is certain, and nobody can end it. He could do that in each of 1,515 documents. An honest founder is in danger too: if she lets in Bob on her phone and Carol on her laptop, only one of the two can have been alone, and all three have to end that together.
* **Two at the beginning are not enough either.** Mallory and Alice began it. He was the first to say that Bob comes in, she said so too, and he has never confirmed that. Later Alice and Bob put him out, with everybody else. Then he says that he had taken his word back before she agreed. Only the two of them were there at that time, so only the two can be asked. It is open, only Alice is certain, and it takes two. **Not even all others together can end it.** That was so in 25 of 335 documents, and it is so whenever somebody means to do it from the beginning. It was so in none if he had confirmed it once, in none if he had been the second to say it, and in none of 557 that three began. **So where it takes two, a document begins with three, or both confirm everybody who comes in as long as only two were there.**
* **He repeats what somebody honest had wanted.** Alice had once said that Bob should go, and nobody had answered. Then Mallory is not alone with it, and says a year later that he had agreed. That is open until two decide who are certain, or more than half. Alice takes back what she does not want any more, but that helps only once more than half have confirmed it ([first ask, then sign](#first-ask-then-sign)).
* **He had been one of the two.** Mallory and Alice put out Dave. Later he says that he had taken his word back before she agreed, or that he had left before. That is open too, unless more than half had confirmed it.
* **A relay together with him** can show most others his late word first. If they then sign anything, it is they who say that it came first. What he can win with that are again only the three exceptions (tried).
* **Somebody has to be awake.** A stolen phone of a manager stays in until a second manager has seen the message.

## One owner

An application can say that the document belongs to one person (`owner`). Everybody else is equal.

### What it changes

1. **Nobody else puts the owner out.**
2. **The owner is asked first what came first.** The others are asked only where the owner has said nothing, or has said both. Then it takes more than half, as in the plain rule. **An owner who has said nothing is not counted.** So when she has died the others go on as if she were not there.
3. **The owner can hand the document over.** The other one has to say yes. An offer is over when that person is put out.
4. **When the owner has left, the document is nobody's, and all are equal.** If somebody lets them in again they are a manager like everybody else.

In `Rule.lean` these are: who owns it now (`owner`), one condition in `May`, one in `these`, the first line of `Says`, whose voices are counted (`Voices`), and handing over (`hand`). If it also takes two, the owner's word alone is enough.

### How to say it to somebody

"The document is Alice's. Everybody else on the list is equal. Nobody can put Alice out, and if nobody can say who was first, she says it."

### What the others get from it

* **Two people can share.** Alice puts out Mallory. A year later he says that he had put her out first. He is out, nothing is open, and nobody had to confirm anything (`two_with_owner`). For two equal managers that is impossible.
* **Invented friends do not help.** Mallory lets in four friends, and they are more than all others. Alice puts out all five, and that is final once she has signed anything after it, for good (`owner_fixes`). For equal managers that is impossible as well.
* **Nothing stays open** as long as Alice answers. She ends every quarrel with one word (`owner_settles`).
* **One confirmation is enough.** Twelve manage and four ever sign. With Alice among the four, everything becomes fixed.

### The hard case

Alice's father started her health record. At eighteen she is to have it. He offers it, and it is still his. She takes it, and it is hers. He still manages, and she can put him out.

> This document is Alice's. Her father has not confirmed that yet. Until he has, he can still say that he had changed his mind.

He confirms it with the next thing that his device sends. If he says a year later that he had given it to Nick before, he has said both, so the others are asked, and nothing happens if more than half of all managers had confirmed it. She and he are enough, if there are only the two.

### If something happens to the owner

| | |
|---|---|
| **Leaves** | All others are equal from then on, as if there had never been an owner (`leaves`, `all_equal_now`). She is told so before, and is offered to hand it over instead (RIGHTS-14). Once more than half have confirmed that she left, she cannot come back (`fixed_row`). |
| **Hands over** | Two steps, so that nobody gets it by a slip or against their will, and it is never left with somebody who is not there. The offer alone changes nothing, and she can take it back (`hands_over`, RIGHTS-34). |
| **Hands over twice** | She says herself which came first. If she had said both, and the others cannot say either, it is open whose it is until one of the two gives way. Who manages is not open. |
| **Dies, and had made an offer** | An offer can be years old. Whoever it was made to takes it when it is needed (RIGHTS-15). But they can take it at any time, also while she lives. So she offers it to somebody whom she trusts with that. If she puts them out it is over, also if she lets them in again (`offer_over`). |
| **Dies, and had not** | Nobody can ever put her out, and nobody becomes the owner (`owner_stays`). The others go on as if she were not there: they let people in and put people out, and more than half **of the others** fix things (`after_her`), or sign a list together (`together`), on which she has to be. What remains is a name on the list. **If only two others are left, they are as two equals,** and one who cheats cannot be got rid of for certain. If it also takes two, she counts among those who are there, so one other who is left alone can do nothing any more. |
| **Loses every device** | The same. But if somebody finds one, the document is theirs, and nobody can put them out. Only a new document helps. So an owner needs a way back (RIGHTS-30), more than anybody else. |
| **Was away for months** | What more than half had fixed meanwhile was fixed without her. If she had said something before that speaks against it, it goes by what she says. |
| **Is the cheat** | Then the others have nothing. She can put out everybody, and nobody can put her out. They can only go on in a new document, which takes everything along. What she had confirmed she cannot take back later, if more than half of all managers had confirmed it too. |

### What is proved

| Wish | Theorem | Says |
|---|---|---|
| | **`owner_stays`** | Whatever anybody signs, and however many they are, the owner is on every list and it is theirs in all of them, unless they leave, hand over, or sign a list without themselves. |
| E5 | **`owner_fixes`**, `two_with_owner` | An honest owner has signed something that names all changes. Then nothing that people sign who are out changes anything, however many they are, and whomever they had let in. |
| E5 | `fixed_row` | The same for whoever is asked. If the owner is silent, more than half of the others are enough. If she had confirmed it and lies later, more than half of all are. So one who has gone cannot come back. |
| E5 | **`after_her`** (new) | Alice has died, and Bob, Carol and Mallory are left. Bob puts out Mallory and Carol has confirmed it. Then nothing that he signs later changes anything, whomever he invents. |
| E5 | `at_worst` | Late words of people who are out, among whom the owner is not, can at worst open something. |
| E6 | `owner_settles` | The owner ends whatever is open alone. |
| E6 | `together` | More than half of the others can end it together, without her, if she is on the list that they sign. |
| | `hands_over`, `offer_over`, `leaves`, `all_equal_now` | As above. |
| E1 | `names` | Among the others nobody is preferred: give everybody other names, the owner too, and the answers are the same. |
| E2 | `from_today`, `same_future` | The present list, and whose it is, are all that anybody has to know, if no offer is waiting to be taken. An offer that waits has to be shown. |
| E3, E4, E8 | `ending_keeps`, `same_evidence`, `strangers` | As for the plain rule. |
| | `lists_right`, `stays_right` | The program works out exactly this. |

`Bad.lean` has seven bad ways to build it: an owner who has said nothing is counted with those who have not confirmed, an offer outlives being put out (these two were in our own rule), only the owner is ever asked (then nothing can be fixed once she is dead, and she can open everything again after she left; that was the first sketch), the owner has one voice among all, whoever began as the owner is it for ever, an offer needs no yes, and the others can sign a list without her.

**Tried** (`chosen.py`): 809,487 histories for what is only about an owner, a third of them where it also takes two, and an owner in half of those above that are not about cheats. No failure. And in 1,124,764 histories it was the same with an owner who never says anything as if she were not there and nobody owned it (`silent`), apart from two things: the last of the others cannot be put out if she is not there, and she has to be on every list that is signed.

## Which choice for whom

Mallory manages with some others, behaves for a while, and is thrown out by those who are awake, who all confirm it. Then he lies: in each document 60 different attempts of up to four late words, with a friend whom he invents. `groups.py` counts the worst that he gets, and tries out whether those who are awake get their list back.

| Group | One is enough, nobody owns it | It takes two | Alice owns it |
|---|---|---|---|
| **Two people** | Whoever is thrown out can stop the document for good | Nobody can ever throw out the other. If one dies, the other can let in nobody | He gets nothing |
| **Three or four, all awake** | Nothing | Nothing | Nothing |
| **Three, one away for a year** | He can stop it for good (all of 11,525) | He cannot be thrown out before she is back, and can do nothing to the managers until then | Nothing, if Alice is there. If it is she who is away, the two are as two equals |
| **Four with one away, or five with two away** | He can stop it for good (4,011 of 4,031) | Nothing (3,187). If one of the two who are awake had once changed their mind, he can stop it until one of the others is back (1,098 of 1,113) | Nothing (4,106) |
| **Alice has died, three others** | | Nothing | Nothing (2,992). As the rule was at first, he could stop it for good in 1,807 of 1,809 |
| **Alice has died, two others** | | Nobody can throw out the other | He can stop it for good |
| **Mallory began it alone** | He can stop it for good | He can stop it for good | It is his |
| **Mallory and one more began it** | 93 of 910 could be stopped for good, and none of 11,302 if he had confirmed the others | 25 of 335, and none if he had confirmed the third or had been the second to say it | |

"Stop it for good" means that nobody can change who manages any more. Everybody goes on reading and writing, and those who are left begin a new document.

**So, in one sentence each:**

* **Two people:** one owner, and she offers the document to the other for the day when she is no longer there. That offer can be taken at any time. If neither is to be above the other, one is enough, and they know that they have to begin a new document if they part.
* **A family, a club, a team in which most people hardly ever sign anything:** it takes two, if at least three are awake and nobody is let in as a manager lightly. Or one owner who is awake.
* **A group in which more than half are awake all the time:** one is enough, and nobody has to wait.
* **An owner helps only as long as she is there.** So she names somebody else while she is. And if she is the cheat, the others have nothing.

## What was tried

This is about the plain rule. For the two choices see above.

Two programs, `rule.py` and `Runs.lean`, agreed on 60,000 random histories, on who manages, what is open and which acts count. 8,725 of them had something open. The statements above were also tried with `rule.py`: 17.1 million random histories, none against them but in the row about decided quarrels, and 2.4 million more by whoever checked it (`checked.py`).

Not proved, only tried:

* **`at_worst_open` for histories in any mixture**, and not only for changes made one after the other: 2 failures in 837,655. In both the list had been settled by signing one list together, and somebody who had signed it, and was not on it, later signed something from before the last signature. So signatures on a list should be confirmed as soon as they are complete.
* **A quarrel that was open, was decided for everybody, and was confirmed by all honest people**, with late lies after it: 29 failures in 192,305 (`why.py`). In 28 of them honest people had been half or fewer at some moment, because somebody had let a friend in. In the one that is left everybody honest was certain, and one word ends it.
* **The founder who cheats.** One began the document alone, let in two to four honest people, was put out, and all confirmed. As the rule was at first he took the whole document in 241 of 95,274 histories. Now in none.
* **What that costs.** An honest founder lets in people on two devices apart, and one of them turns bad. As the rule was, 90 of 100 of these histories stayed as they were. Now 57, and the rest are open. Nobody is thrown out in either.
* **One bad manager who makes one to four friends first**, and is put out with them, and all confirm: he takes the document in 16,182 of 32,522. Where it takes two, or where there is an owner, he takes none, and that is proved.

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
* **A word that was taken back, or a word that was relied on** (`taken_or_done`, new). Where it takes two, a cheat can bring up again what somebody had once wanted, or undo what he had agreed to. Whoever prevents the one allows the other. Our rule leaves both open until more than half have confirmed it.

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
| [One owner](#one-owner) whom nobody else can put out, and who is asked first what came first | no, but offer it where two people share | Not all are equal, and everybody has to trust the owner for good. It cures the case of two alone, and that of invented friends, as long as the owner is not the cheat. |
| [How many](#it-takes-two) have to say the same to let a manager in or put one out | one. Two for whoever shares with people they do not know | With two no single manager can let in or put out a manager, before he is put out or after, with or without friends (proved). Of two managers neither can act alone, and somebody has to wait for a second person. |
| Devices confirm a change of managers by themselves | yes | Without it a removal becomes final only when enough others next sign something about the whole document. |
| How many managers a document begins with | three, or one and an owner. **Three also where it takes two** | With one or two the document can be frozen until all of them have confirmed a third, and by whoever began it alone for ever. |
| Parts with a list of managers of their own | one list for all | Two who quarrel can end up managing one part each. |
| Ranks instead of equals | equals | People have to know who came from whom. |

**With one list for the whole document, what people type confirms nothing by itself.** A verdict about one part may never hang on another part, so who manages the whole document can only be confirmed by a record about the whole document. A device has to add one to the next message that it sends, or send one at once.

The first two are proved as fully as the plain rule, and can be chosen together. Then the owner's word alone is enough. Whoever decides something open names those who go first and those who stay after that. Otherwise invented people can be on the list for a moment and be counted.

## Behind one interface with ranked managers

`Equals.lean` shows that this rule keeps every law of `Deciding.Lawful`, as it stands in [the beginning of the one model](../whole/Behind.lean), **whatever an application chooses** (`Choice.takes`, `Choice.owner`).

**It now keeps them closely.** The last three laws ask only about a word or an act that "tells nothing" or "has no say". Before the check every act that named anything told something, so these laws, and GO-1 and RIGHTS-9 with them, promised nothing for equal managers. Now an act tells something only if its maker had heard of one of two changes of managers that were made apart, and not of the other. So none does in quiet times (`calm`), none by somebody who had heard all (`heard_all`), and none at all in a part whose managers are those of the whole document (`no_testimony`). A word concerns whoever it is about, or everybody if it is about who manages.

**The two choices in records.** A second manager writes the same record as the first, `give` or `stop`, and names it. A handing over is `hand`, once by the owner and once by whoever takes it. Both choices are about who manages. The other rights are given and ended by one manager, whatever was chosen (question 7).

### The interface accepts what nobody wants

`Laws.lean` has two ways of deciding that keep every law, also those about writing: **everybody may do everything** (`anybody_lawful`), and **nobody but the first person can ever do anything** (`onlyOne_lawful`). So three laws are missing, and RIGHTS-2, 4, 8, 20 and 36 lean on them:

| Law | Equal | Ranked |
|---|---|---|
| A group to whom nobody else ever gave anything has nothing (`Deciding.Given`) | `equal_given` | `ranked_given` |
| Whoever is let in, by somebody who manages for certain, is in | `lets_manager`, `lets_other`, and where it takes several, or by an owner, `managers_agree` | to do: RIGHTS-36 of today |
| Whoever is put out is out | `ends_manager`, `ends_other`, `managers_agree` | to do: RIGHTS-8 of today |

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

## What the check of the two choices found

| Found | Now |
|---|---|
| **An owner who had died could make the others helpless.** She was counted among those of whom more than half have to confirm something, and nobody can ever put her out. With three others, one of whom cheats, three of four were needed and there were only two. So he could stop the document for good, with one late word against each of them. In a group in which nobody was the owner the same two are enough | She is not counted as long as she says nothing (`Voices`), also not for a signed list. `after_her`, `together` |
| **An offer outlived being thrown out.** Alice offers the document to Mallory, throws him out, and lets him in again a year later. He takes the offer, and it is his. The page said that whatever was said for somebody is over when they are put out, and no statement noticed that this was not so | It is over then (`Does.favours`). `offer_over` |
| **"Where two begin it, he can do nothing" was wrong.** Whoever of the two is the first to say that a third comes in can stop the document for good, as long as he has not confirmed it. The histories that had been tried counted this as "one honest person decides alone", although it takes two | It is said now, with three as the recommendation. `groups.py` tries out what the honest people can really do |
| **A word that nobody answered is dangerous also after it was taken back**, wherever half are away. The page said that taking it back is enough | [First ask, then sign](#first-ask-then-sign), and `taken_or_done`, why no rule can prevent it |
| `one_alone` spoke only of cheats who were there in the beginning. If two honest people let in Mallory later, it said nothing about him | It speaks of all whom honest people ever let in, as long as they are fewer than it takes |
| What happens in the exceptions of `late_nothing` was only tried | `at_worst`, for every choice. The older `at_worst_open` is one case of it, and is not proved a second time |
| A third exception of `late_nothing` was not on the page: he says that he had left before | It is |
| What was confirmed was only fixed if more than half of all were honest and had confirmed it. So nothing was proved for two of whom both have confirmed something and one lies later | It is enough that more than half have confirmed it and that not more than half are cheats, or one alone (`Firm`) |

## Questions for the project owner

Until they are answered the recommendation is built.

1. **What happens when somebody is put out who began the document alone, or was one of two?** Mallory began the club's page, let in Alice and Bob, and was thrown out. For ever after he can sign something that claims to be from the first day, and then nobody can change who manages any more. No rule for equal managers prevents that (proved). *Recommended:* whoever puts such a person out is told so, and is offered to go on in a new document that takes everything along. Where two people share, an application should offer one owner instead.
2. **May one manager alone let in another?** Mallory lets in four friends who exist only on his phone. All five are thrown out, and the others confirm it. A year later the five sign from back then, and the document is theirs. If it takes two to let a manager in or put one out, one bad manager can do nothing at all (proved). But somebody has to wait for a second person, and where only two manage neither can put out the other. *Recommended:* one is enough unless the application says otherwise, because a bad manager can throw everybody out anyway while he is there. [It takes two](#it-takes-two) is a full choice, for whoever shares with people they do not know.
3. **May a device confirm a change of managers by itself?** Until more than half have confirmed that Mallory is out, he can dispute it. If a device waits for the next thing that its owner sends, that can take weeks. If it confirms at once, others can see that it was on at that time. *Recommended:* at once, for changes of managers only, and applications say so beforehand.
4. **How many have to confirm: more than half of all managers, or more than those who object?** Twelve manage and four ever sign. With the first, a late lie can open a quarrel that somebody has to end. With the second, two cheats who were just put out can take a document of seven before the others have signed. *Recommended:* more than half of all. A document that stands still can be left for a new one, and one that was taken is lost.
5. **What happens to edits that whoever removes somebody had not received, though most others had?** Eve goes to sea and puts Bob out on the first day. At home all work on with him for five months. *Recommended:* what he typed since is out, and the application at once offers "keep what Bob did until today", which takes one word.
6. **It takes two: how many have to be there when a document begins?** Mallory begins the club's page alone, lets in Alice and Bob, and is thrown out. A year later he says that he had let in a friend on the first day. Then nobody is certain any more, and nobody can end it. If he and Alice begin it, he can still do that, if he is the first to say that Bob comes in and never confirms it. If three begin it, of whom two are honest, he can do nothing. *It costs* that an application goes on in a new document at the moment when the third person comes, once, and takes everything along. Until then it belongs to whoever began it. *If one or two may begin it*, nobody notices anything, until somebody who was there at the beginning is thrown out and wants revenge. Then the others need a new document anyway. *Recommended:* three names at the beginning wherever it takes two, and the library does the step by itself.
7. **It takes two: also for ordinary members?** Mallory is one of five managers of a support group. He cannot let in a manager alone. But he can let in a stranger as an ordinary member, who then reads everything, and he can throw out members, whom any other manager lets in again. *If it takes two for them as well*, every new member waits until a second manager is awake, and the interface has to be extended for it. *Recommended:* one is enough for ordinary members, and an application that fears strangers gives the right to let people in only to those whom it trusts.
8. **One owner: may the others go on without her?** Alice owns the plan of the neighbourhood, and has died. Bob, Carol and Mallory are left. Bob throws out Mallory, and Carol confirms it. Later Mallory says that he had thrown out both before. *If only the owner is ever asked*, that is open for ever. *If more than half of all are asked and Alice is counted*, two of four are not enough, and it is open for ever too. *If she is not counted as long as she says nothing*, it is fixed. The cost: if she was only away, two of the three can have fixed something meanwhile that she does not like. She undoes it with one word for each person when she is back, and what she had said before she went still goes first. *Recommended:* she is not counted. It is built like that.

## Files

`Rule` the rule. `Simple` what is left of it in the plain case. `Facts`, `Later`, `Talk`, `Again`, `Row`, `Alike`, `Rest`, `Noise` what follows from it. `Keeps`, `Settles`, `Apart`, `Worst`, `Names`, `Acts` the wishes. `Several` where it takes two or more. `Owner` one owner. `Cannot` what no rule can do. `Runs` the program, `Right` that it is the rule, `Stories` the stories, `Bad` the bad rules. `Equals` the interface, `Laws` what the interface lacks. `Check` looks for anything assumed. In `play`: `rule.py` the rule as a program, `tries.py` and `checked.py` random histories for the plain rule, `chosen.py` for the two choices, `groups.py` what one cheat gets in groups of different sizes, with people who are away or have died, `heard.py` whether the second has to have heard the first, `same.py` whether the two programs agree, `why.py` decided quarrels, `cost.py` how long it takes.

```
LEAN=/path/to/lean/bin/lean BUILD=/some/folder ./mk.sh                       compiles all of it in a quarter of a minute, and says if anything is assumed
LEAN=/path/to/lean/bin/lean BUILD=/some/folder python3 play/same.py 1 2500   the two programs, on 2,500 histories
python3 play/tries.py 1 40                                                   random histories against the statements, for 40 seconds
python3 play/checked.py 1 40                                                 the same by whoever checked it
python3 play/chosen.py 1 55                                                  the two choices, with cheats
python3 play/groups.py 1 55 -v                                               what one cheat gets in real groups, and the shortest story of each
```

`checked.py` calls it a failure when `worst` finds one of the rare histories named above. There is about one in 100,000 to 400,000.
