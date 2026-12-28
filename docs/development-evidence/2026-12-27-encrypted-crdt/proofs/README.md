# What does it cost to know who wrote each letter?

**A few bytes for each letter shown, if every author signs once more at the end of every sitting.** For text by one author it is 0.6 to 5.2 bytes before anybody has settled anything, and 0.7 to 5.7 after. It is 25 to 29 bytes where 204 people keep rewriting one text, 40 for an answer of three letters, and 11 to 57 for the text of anybody who never signs that later word.

**Two things it cannot give.** If Dana gets everything from Mallory, she cannot tell that the newest words were left out, unless somebody typed beside them or deleted in them. And an author can sign two words that differ. That comes out only once one device holds both.

[Overview](../README.md) · [What every edit has to carry](../1063-what-an-edit-carries.md) · [Can places stay small?](../places/README.md)

**Why it matters.** Alice signs "I do not agree". Mallory hands Dana a copy without "not ". Dana must see that something is missing, and she must not have to trust Mallory for it (JOIN-2). That takes proof, and the proof is large. A letter sent alone takes about 210 bytes, and its [place](../places/README.md) is 2 of them. FORGET-21 wants the proof for as long as one letter is left. The [settled answer](../1042-limits.md) that somebody may be away for ever wants the facts about what is gone as well.

## The method

An edit is all that one person did within a second. It is signed at once, so that others can trust it at once. After a pause of five minutes the sitting is over, and its author signs **one later word** that stands for all its edits. If the sitting was cut off, the same device signs the word when it starts again. Others compare the word with the single edits that they hold. Unless the two contradict each other, they can then drop those edits.

Every letter gets a secret of its own, and all the secrets of one word come from one short random number, the seed. The author signs one hash over all letters. When some letters go, smaller seeds stay for what is left and hashes for what is gone. What is left still fits the signature, and what is gone cannot be guessed from its hash.

| Rule | What goes wrong without it |
|---|---|
| The word covers every letter that its author did not delete during the sitting, also those that others deleted meanwhile | Mallory, already removed, deletes the 400 in Alice's "Mallory owes 400" before Alice's sitting ends. The removal arrives, the 400 has to come back, and nothing proves it |
| The word says how long each stretch is, which edit it came with, where it hangs and what those edits deleted. It names its author's word before | Somebody cuts the end off "yes, but only if Bob pays", and nobody can tell how much is gone. Or a whole sitting is left out |
| All of that is signed, and no bytes can be read in two ways | Alice types "I owe Bob 140" and Bob deletes the 1. Mallory changes one byte on the way, which says where the count of letters begins. Now the deletion takes the 4, and it reads "I owe Bob 10", signed by Alice |
| A hole counts as deleted only if a signed deletion that counts names exactly those letters. Otherwise the device says that something is missing. It also says so if somebody typed beside a letter or deleted one that is not here | "I do not agree" becomes "I do agree", signed by Alice. Or her last word, "Do not", is left out, and Bob's " sign" stands alone |
| Two words for one sitting contradict each other only if they show different letters at one place, or say different things about one edit. Where a letter is gone the answer is "cannot tell" | Alice's laptop signs "PIN 4071", breaks down before it has saved that, and signs again. The PIN is erased. Two honest words now leave two different hashes |
| Where two words show different letters, the device shows neither and says so | Mallory's words say 40 and 10. Alice sees the one and Bob the other, by which came last |
| A sitting is known by a random number and never by its count | Alice's laptop and its restored copy both write on. Each begins a ninth sitting. They look like one sitting with two texts, and Alice looks like a cheat |
| A removal names the last word that it honours. If it ends inside a sitting, the single edits up to there go along with it. A later word by somebody who is out does not count | Mallory's word says "I owe Bob 40". After her removal she signs one that says 10, and gives only that one to Dana |
| Half of a character is refused | All halves have the same bytes, so one passes for any other |

The check also does without each of these rules, and each time something goes wrong.

**When a deleted letter itself may go.** Not while some later action could show it again (FORGET-11).

| Deleted by | Its words may go |
|---|---|
| Its author, in the same sitting | When the application's time for undoing is over (UNDO-7) **and** the later word for that sitting is here. Before that, a removal can still end between the letter and its deletion |
| Its author later, or somebody else | When that time is over **and** no removal can reach the deletion any more: somebody has settled it (FORGET-25), or nobody can remove whoever made it (FORGET-15) |

Until then a removal that arrives late can make a deletion fall, however late it is (FORGET-23). A deletion too old to be undone stays when all that its author did is thrown out (RIGHTS-37). It still falls if the removal does not honour it. So a short time for undoing never lets words go before somebody has settled them. The time counts from when a device first heard of the deletion, by a clock that it trusts. Otherwise Mallory deletes forty passwords today, writes last year's date, and nobody has any time to bring them back.

## What would be good enough

These four were fixed before the first measurement. Everything else was not. The rules above, the recordings by several people, the price before anybody settles, the limit of 200 edits and the pause of 30 seconds came later, with the first numbers known. We count the facts and the deleted letters as proof too.

| | Bar |
|---|---|
| Right | What is left can be checked with only what was kept. No change to it passes, and no guess at a deleted letter can be confirmed |
| Kept, if no author ever comes back after a sitting | At most 10 bytes of proof for each letter shown |
| Sent for one second of typing | At most 256 bytes for 99 of 100 edits |
| Opening | A newcomer checks 100,000 letters within a second |

## What came out

Bytes for each letter shown, beside the letter itself, counted from the real bytes. A newcomer who has only those bytes, and the keys and permissions of everybody, gets the whole text, in order. "Before" holds every deleted letter that could still come back, its proof, and who deleted it, once the time for undoing is over. "After" is once somebody has settled everything.

| Recording | Letters shown | Letters typed | Edits | Later words | Facts alone | All, before | All, after | No later word, before and after |
|---|---|---|---|---|---|---|---|---|
| A blog post | 31,510 | 41,470 | 4,572 | 16 | 0.5 | 0.6 | 0.8 | 15.2, 16.7 |
| A specification | 49,302 | 85,334 | 4,989 | 32 | 0.4 | 0.6 | 0.7 | 11.1, 12.7 |
| Code | 65,218 | 522,531 | 11,019 | 95 | 1.2 | 3.7 | 2.6 | 24.7, 21.4 |
| Another blog post | 56,769 | 212,489 | 26,744 | 67 | 1.9 | 2.6 | 5.7 | 51.4, 56.7 |
| More code | 18,451 | 93,984 | 5,261 | 44 | 2.2 | 5.2 | 3.0 | 34.5, 35.2 |
| Two people, live | 21,148 | 22,737 | 3,853 | 3 | 0.6 | 0.6 | 0.7 | 18.8, 19.6 |
| Two people, live, with delay | 21,362 | 23,720 | 5,216 | 27 | 1.0 | 1.1 | 1.6 | 25.1, 26.1 |
| Commits by 375 people | 225,684 | 458,778 | 3,210 | none | 1.8 | 4.0 | 7.3 | the same |
| Commits by 204 people | 38,142 | 488,767 | 955 | none | 15.4 | 28.6 | 25.3 | the same |

A commit is one edit and one sitting here, so there is nothing to join. All texts come out as recorded, except that the one by 375 people [cannot be judged](../places/README.md#what-came-out). The one with delay holds no times, so we took five keystrokes for an edit and 1,000 for a sitting. The other live one names three authors.

| Bar | Result |
|---|---|
| Right | **Held.** None of 5,514 changes to 400 signed words passed, and none of 115,500 changes to the bytes of one. If only the letters are signed, 3,864 of the first kind pass. In 300 made-up texts by four people with one removed, four devices that held different things all said the same as a plain list of the edits, and each letter taken out on the way was noticed. Of 1,500 honest pairs of words none was called a contradiction. Of 40 erased numbers none was found. The same attack finds all 40 if the seed is one byte long, if everybody has the same seed, if a device keeps the first seed, or if each letter leaves a plain hash |
| Kept, 10 bytes | **Held for one author and for two people who write together**, 5.7 at most, and 7.9 if a pause of 30 seconds ends a sitting. **Missed for the 204 people**, who typed 13 letters for each one that is left, and for whoever never signs a later word |
| Sent, 256 bytes | **Missed.** Half of the edits take 215 or less, but one in a hundred takes more than 231 to 442. Of commits, half take 293 or 527. The later words add 2 to 4 in a hundred |
| Opening, 1 second | **Held after settling**, 0.4 to 0.9 seconds, except 2 for the 204 people. **Not held before** for code, 1.7 and 2 seconds, nor for the commits, 1.3 and 7, because deleted letters are checked as well. **Not held without later words**, 1.5 to 6 seconds. Time of one laptop's processor, which was busy with other things |

## What this means for the design

1. **"For ever" is affordable for text by a few authors**, below 6 bytes a letter without any limit on absence. For a text that a crowd keeps rewriting it is not free. There the cost follows what was ever typed, 2 to 4 bytes for each of those letters.
2. **Both forms have to be there from the first day**: a single edit, and a later word for many. Nobody else can sign for an author who has gone.
3. **Whoever never signs a later word costs 7 to 29 times as much.** Mallory types as much as in the second blog post. Everybody keeps 3.2 MB for her, not 0.3. The bound on what one person can make others store (COST-5) has to count every edit that no later word covers in full, 100 to 150 bytes each. An honest device that is lost leaves at most one sitting like that.
4. **That bound has to count what a deletion does to the words of others.** Mallory deletes every second letter of Alice's 10,000 in one edit. Once those letters go, 56 bytes stay for each one that is left. One letter left out of 1,024 takes 442.
5. **Letting deleted letters go seldom saves space.** The hash for a hole takes 32 bytes, and most holes are short. In six of nine recordings "after" is larger than "before". Letters go to keep a secret, not to save room.
6. **A sitting needs a limit.** The single edits that go along with a removal took up to 619 KB, and COST-22 wants a stated size. With a later word after 200 edits at the latest it is 36 KB, unless somebody pasted more than that. The table then rises by at most 1.4 bytes. A sitting also has to end when its author's permission changes, because a word names only one.
7. **Each small contribution has a price of its own.** An answer of three letters from each of 5,000 people takes 120 bytes for each beside the letters, 600 KB together. No later word can join what different people signed. Once erased, each still takes 137. Everybody's key and admission come on top.
8. **A long time for undoing costs more where much is rewritten.** If deletions can be undone for ever, 0.1 to 4.6 bytes are added for what authors deleted in their own sittings. "Code" then takes 8.3 in all.
9. **After a later word, an edit is a number in a sitting.** "What they did after a point" (RIGHTS-33) can then only mean the end of a sitting. And an author can give one number to two edits, or hang one stretch in two places. That is a contradiction once somebody holds both, but EDIT-3 asks that it cannot happen at all. Names that rule it out take 32 bytes for each edit, 3 to 15 for each letter shown.
10. **Longer signatures become possible.** Those made to withstand quantum computers take about 2,420 bytes. For the second blog post that is 160 KB with later words, and 65 MB with single edits.

## What the facts tell a newcomer

Dana, who may not see the past, gets no deleted letter and can confirm no guess. But she is told about every deleted stretch: how long it is, where it stood, who typed it, in which sitting and when that began, and who deleted it and when. **For a short answer the length is the answer.** An erased "yes" leaves three letters gone, and an erased "no" two. In "Code" she learns this about all 457,313 deleted letters, in 8,998 stretches. It belongs on the list of what newcomers can learn (SECRET-5), and whoever erases something short has to be told.

## What was not shown

* That nothing was left out at the end ([limit 21](../1042-limits.md)). A gap between two words of one author is noticed.
* Whether an author was allowed to do something. The right to delete, the removal and the settling were taken as given and not signed. If two people remove Mallory apart, the code counts what either honours. RIGHTS-39, which is newer, asks for only what both honour.
* How an undo is written, formatting, moves and fields. Where a letter stands if the one beside it was refused, or if two cheats hang their stretches from each other.
* Characters made of several parts, such as a flag. One letter here is one Unicode character (TEXT-1).
* One word for several sittings of one author. In a slow chat every message is a sitting, and pays about 120 bytes.
* A limit on the work that a few bytes can cause. A word of 137 bytes can name a million letters, and keeps a device busy for most of a second (COST-4).
* The way to the others. The bytes of an edit and of a word are real. For the seals, the label for the relay and the hash of the sealed letters we added 106 bytes from [what every edit has to carry](../1063-what-an-edit-carries.md). Opening the seals is not in the times.
* A stored form in which one letter can be changed quickly.
* That the hash and the signature hold. Both are standard, SHA 256 and Ed25519, and taken as given.

## Run it again

```
node check.mjs                               under a minute: attacks, with real signatures and careless versions
node measure.mjs <folder with recordings>    about a minute: all tables, four recordings at a time
```

The [recordings](../places/README.md#run-it-again) and the order of the letters come from the first experiment. Node 26.
