# Phase 1063 · What every edit has to carry

Patch 0463, rewritten in 0467 · [Limits and decisions](1042-limits.md) · [Places](places/README.md) · [Proof of who wrote what](proofs/README.md) · [Keys for a changing group](keys/README.md) · [The first program](library/README.md)

**Seven things have to be there from the first day, because nobody can add them to old edits.** This page is not a design. It is what our attempts to keep all the requirements at once put into an edit, so that we know what is fixed early and what can wait. The first version of this page came from sums. Then a program was built from it, compared with the proved model and attacked, and four of the seven rows changed.

## What cannot be added later

| Every edit has to carry | Because without it | Lines |
|---|---|---|
| Its own secret for hiding each piece of its content. All those of one sitting come from one short random number | Whoever sees what is left of a half-erased sentence can guess the other half. A PIN takes 10,000 tries. And with 16 bytes for each edit the secrets are larger than the text | SECRET-8, SECRET-30, SECRET-12 |
| The name of the permission it was made under | Nobody can tell what somebody wrote while they were out from what they write now. A number can be guessed in advance | RIGHTS-36, RIGHTS-33 |
| One hash that stands for what its author did so far: what the edits of that sitting said and what their letters are locked with, and for each note that they ever touched in that part, their last edit there. It is part of the edit's own name | Two different edits can have one name. Or each edit in a sitting needs a signature or 32 bytes of its own for ever. Or nobody can open one note and know that nothing else touches it. Something signed later will not do, because somebody who is out can sign a false one | EDIT-3, FORGET-21, KNOW-19, APP-5, RIGHTS-8 |
| Its author's own count of their edits in that part | Which edits fit a person's bound would depend on which arrived first, or on which parts somebody may read, and two devices would differ for ever | COST-5, OPEN-7 |
| What its author had seen of the thing it changes | Nobody can tell a change made knowingly from one made apart | EDIT-14, REG-1, KNOW-11 |
| Which changes of rights in that part its author's device had heard of, in its own words | A deletion that was refused, and is taken in later, hides what others wrote since. And nobody learns that news is being kept from them | RIGHTS-11, RIGHTS-38, KNOW-12, RIGHTS-35 |
| A random number where a sitting begins | A laptop and its restored copy delete the same letter. The two acts are equal to the last byte and get one name | EDIT-2 |

**All of this is for one part of a document.** If an edit named its author's last one in another part, readers of this part would learn that they work elsewhere (SECRET-35).

**A permission or a removal carries** its maker's own right, and which changes of rights in that part they had heard of. It has no number. With numbers a restored phone let somebody back in by accident (RIGHTS-39).

**A seal carries** the names of all endings of rights in that part that whoever seals it has heard of. It is made when something is sent or passed on, which can be long after it was written. Whoever opens it needs to have all of them (SECRET-40).

**A draft has no name until it is shared.** Its count and its place in the sitting would show that there had been a draft (SECRET-15).

## What changed after the first program

| The first version said | Now |
|---|---|
| An edit gives the number of its permission as well | No numbers. An edit whose permission is not here waits |
| The edit before is signed but is not part of the edit's own name | It is, by way of the hash for the sitting. So nobody can give one name to two edits |
| Room is needed for one later signature that stands for many edits | No. The signature under the last edit vouches for all before it, also if its author never comes back |
| What its author had heard about who is in belongs to the edit | To the edit, to show what it went past. For secrecy to the seal, because news can come between writing and sending |

## One letter, sent alone

| | Bytes |
|---|---|
| By the sums of the first version, for one letter with everything around it | 208 |
| In the first program, for half of all edits in real editing | 470 to 520 |
| As a message to three people there, sealed and filled up so that its size says little | 2,048 |

The program writes names out in full whenever an edit travels alone. The sums assumed short pointers. How much of the difference has to stay is a question for the next program.

| Other edits, by sums | Bytes |
|---|---|
| Deleting a thousand letters that stand together | 380 to 800, by how many stretches they were typed in |
| Changing a field | 216, and the value |
| Removing somebody | 244, and 32 more for each further device |
| Admitting somebody | 1,200 on average and 2,600 at most, without the page itself |
| The first message after somebody was removed | 1,600 more, with two people out of 40,000. About 5,000 for a hundred people if each device is sealed to |

## What is kept for each letter shown

For a newcomer who may not see what was deleted, beside the letter itself, on [recordings of real editing](places/README.md). The two columns in the middle are not in any program yet. They were worked out on the same recordings, and the scripts for that are not kept here, because the next program has to measure them for real.

| Recording | First program | With one hash for the sitting so far | The same, and an edit gathers five seconds | [Second experiment](proofs/README.md), where one name can stand for two edits |
|---|---|---|---|---|
| A blog post | 6.8 | 6.2 | 4.5 | 2.8 |
| A specification | 6.9 | 6.2 | 5.0 | 2.7 |
| Code | 11.7 | 7.1 | 5.6 | 4.6 |
| Another blog post | 21.6 | 15.3 | 11.5 | 7.7 |
| More code | 17.7 | 8.4 | 6.2 | 5.0 |
| Two people, live | 7.0 | 7.0 | 3.9 | 2.7 |
| Two people, live, with delay | 8.6 | 8.5 | 4.8 | 3.6 |
| Commits by 375 people | 10.4 | 10.2 | does not apply | 9.3 |
| Commits by 204 people | 46.8 | 38.7 | does not apply | 27.3 |

Two bytes in each column hide which letters a text is made of. The hash has to be there from the first day. The five seconds (EDIT-17) can come at any time.

## What is still open

1. **Facts about deleted things.** Whether a phone can leave them with a relay, in sealed pages, and keep one hash for each. For text by a few authors it hardly matters. For a text that a crowd keeps rewriting it is most of what is kept.
2. **How a relay learns who may send without learning who belongs together.** The label is on the list of what it sees (SECRET-3, SECRET-4).
3. **How the news that a seal names stays small** once hundreds have left. One hash can stand for the whole list, if whoever lacks something can ask for the list.
4. **Which notes a sitting touched, in the hash.** The first program has a later word for that, which somebody who is out can still sign falsely. The hash has not been built with it.
5. **Everything that [the first program](library/README.md#what-it-does-not-do) leaves out.**
