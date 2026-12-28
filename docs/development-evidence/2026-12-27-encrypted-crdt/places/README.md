# Can letters carry their own places without the places growing?

**Not in full. But they need not be sent in full.** Written out, a place is too large on every recording, and it grows with every sitting. No method avoids that. Said as "this far into a run you already know", it takes 23 bytes at most, once for every 17 to 77 letters typed. A device then keeps one small record per run that is still in use, and nothing for a deleted letter.

[Overview](../README.md) · [The order statements in Lean](../lean/Order.lean)

**Why it matters.** If each letter carries its own place, a late edit beside a deleted letter needs no record of that letter. Nothing waits for something that was thrown away or may not be read. The known price is size. If ordinary use makes places large, the design has to change now.

## Decided before measuring

The method is `paths` from the Lean order file, written down in a shorter way. A person who types on without interruption makes a **run**. A place is a list of steps, each saying "from here, so many letters into that run, below or above". Three conditions are stricter than in published work:

* A deleted letter is forgotten. Whoever types beside it sees only the letters that are left.
* A device that restarts never continues an old run, because a restored copy could then use one place twice. In the main measurement a device starts afresh after every 1,000 letters.
* A run's name is random and 16 bytes long, so that nobody has to agree on names.

It is good enough if, on every recording of real editing:

| | Bar |
|---|---|
| Right | The text that comes out is the recorded text, and one order holds for all letters ever typed |
| Place in full | At most 256 bytes for 99 of 100 letters typed |
| Place by reference to a run the reader knows | At most 40 bytes for the first letter of a run, and at most 2 for the others |
| Kept after everything unneeded is dropped | At most one run record for every ten letters ever typed |
| Hostile typing | One edit lengthens a place by at most one step |

If the first row fails, the method is wrong. If the second fails and the third holds, places have to be sent by reference and something must be kept for late edits. If the fourth fails, carrying places saves nothing.

## What came out

A fresh sitting after every 1,000 letters. "After every 100" is a harsh test, close to a phone that is opened for one message at a time.

| Recording | Letters typed | Text right | Full place, bytes, 99 of 100 | The same, after every 100 | New run by reference, bytes, most | Letters in a run | Letters typed for each run kept | Deleted letters that show |
|---|---|---|---|---|---|---|---|---|
| Commits by 204 people, rebuilt | 488,767 | yes | 436 | 2,249 | 23 | 18 | 155 | 43,900 of 450,625 |
| Commits by 375 people, rebuilt | 458,778 | cannot tell | 400 | 848 | 22 | 25 | 41 | 85,070 of 232,970 |
| Two people, live | 22,737 | yes | 442 | 1,114 | 23 | 25 | 27 | 500 of 1,589 |
| Two people, live, with delay | 23,720 | yes | 568 | 1,330 | 23 | 17 | 18 | 884 of 2,358 |
| A paper | 182,315 | yes | 445 | 1,524 | 22 | 32 | 47 | 20,294 of 77,463 |
| A blog post | 41,470 | yes | 795 | 2,241 | 21 | 34 | 39 | 2,566 of 9,960 |
| A specification | 85,334 | yes | 783 | 2,337 | 21 | 42 | 58 | 13,055 of 36,032 |
| Code | 522,531 | yes | 1,533 | 13,866 | 23 | 77 | 330 | 97,197 of 457,313 |
| Another blog post | 212,489 | yes | 1,447 | 3,373 | 21 | 23 | 40 | 30,790 of 155,720 |
| More code | 93,984 | yes | 436 | 3,216 | 21 | 30 | 291 | 21,188 of 75,533 |

| Bar | Result |
|---|---|
| Right | **Held**, after one fault was found and mended. One recording cannot be judged: at 383 places two authors typed at one spot unseen, and what they did next depends on the recording's own choice of who comes first. All letters ever typed stand in one order in every recording |
| Place in full, 256 bytes | **Missed** on every recording. With a list of sources that everybody shares, three pass |
| Place by reference, 40 bytes | **Held.** 23 at most. It would be about 39 with the longer names described below |
| Kept, one run for ten letters | **Held.** One for 18 to 330, and one for 15 to 164 in the harsh test |
| Hostile typing, one step | **Held**, and [proved](../lean/Growth.lean) |

## The fault that a recording found

In one recording a person corrects the full stop in "90s." to a comma while the other goes on with " The". Merged, that could read "90s The,". The comma had been typed after the full stop was forgotten, so nothing said on which side of " The" it belongs. Both people's views were kept, and the page was still wrong. No line in the lists forbade it, so there is one now, SEQ-7. A device remembers what it deleted until the sitting ends, and puts a replacement directly in front of it.

It showed for about half of the random names only. One run of each recording would have missed it.

## What this means for the design

1. **Send a place by reference, and keep the full one for whoever needs it.** Somebody who was away may type beside a run that others have dropped. They still know where that run hangs, and can say so together with their edit. That costs up to a few kilobytes, once, and only then.
2. **A run's name should vouch for where it hangs.** Otherwise a member can tell one reader that a forgotten run hangs here and another that it hangs there, and their pages differ for good. If the name is computed from the place, a false record does not fit it. Names of 32 bytes are safe for that, and 16 are not enough against somebody who prepares two records for one name.
3. **Hostile typing costs little by reference and cannot be undone.** Ten thousand hostile edits between the same two letters lead to a place 5,000 runs deep. Alice's next edit there still takes 22 bytes. But her letters hang from those runs, so those 5,000 small records stay as long as her letters do, also after Mallory is removed. COST-6 will need its own answer for that.
4. **Places give something away.** From the letters that are left a reader can count part of the deleted ones, between one in ten and two in five, and see where they were. It is never what they said. Where an application hides the past from newcomers, this belongs on the list of what they can learn (SECRET-5).
5. **Growth itself cannot be designed away.** For any method in which places never change, somebody who types *n* letters can force a place of *n* − 1 bits. That is [proved](../lean/Growth.lean) and is now row 31 of the [limits](../1042-limits.md).

## What was not measured

Speed. Finding out which of two places comes first takes longer the deeper they are. Real designs avoid the question by keeping letters in a tree, and that has to be shown. Nothing here is encrypted or signed, and no record was lost, late or false except in the small checks. The recordings hold no moves, no formatting and no permissions.

## Run it again

```
node check.mjs /path/to/lean/bin      seconds: tries to break the places, and compares 600 with the Lean definition
node measure.mjs <folder>             half a minute: every recording
node measure.mjs <folder> 100         the harsh test
```

The recordings are not in this repository. Eight are from [editing-traces](https://github.com/josephg/editing-traces) at `762fa6c5` (the six in `sequential_traces` that are not made from the live ones, saved as `seq-*.json.gz`, and both in `concurrent_traces`, as `con-*.json.gz`). The two rebuilt from commits are `A1.json` and `A2.json` from the datasets of the [Eg-walker paper](https://github.com/josephg/egwalker-paper) at `4d9bef55`, compressed. [recordings.sha256](recordings.sha256) has their checksums.

Growth of unchanging labels has been known since [Cohen, Kaplan and Milo](http://www.cohenwang.com/edith/Papers/sicomp2010.pdf) and [BOXes](https://www.cse.ust.hk/~yike/boxes/icde05.pdf). The nearest published method, [position-strings](https://github.com/mweidner037/position-strings), reports 111 characters on average for the paper above with a new source after every 1,000 edits, using 8-character names. Ours takes 243 bytes there, with 16-byte names and deleted letters forgotten.
