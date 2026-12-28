# Phase 1063 · What every edit has to carry

Patch 0463 · [Limits and decisions](1042-limits.md) · [Places](places/README.md) · [Proof of who wrote what](proofs/README.md) · [Keys for a changing group](keys/README.md)

**Seven things have to be there from the first day, because nobody can add them to old edits.** This page is not a design. It is what one attempt to keep all the requirements at once would put into an edit, so that we know what is fixed early and what can wait. Most sizes are sums. The two experiments beside it show which of them have been tried with real bytes.

## What cannot be added later

| Every edit has to carry | Because without it | Lines |
|---|---|---|
| Its own secret for hiding each piece of its content | Whoever sees what is left of a half-erased sentence can guess the other half. A PIN takes 10,000 tries | SECRET-8, SECRET-30, SECRET-12 |
| The name of the permission it was made under, and that permission's number | Nobody can tell what somebody wrote while they were out from what they write now. The number alone can be guessed in advance | RIGHTS-36, RIGHTS-33 |
| The name of its author's edit before it | A removal has to list every edit that it honours. For somebody who has typed for a few weeks that is half a megabyte, sent to everybody | COST-22, RIGHTS-8 |
| Its author's own count of their edits | Which edits fit a person's bound would depend on which arrived first, and two devices would differ for ever | COST-5, OPEN-7 |
| What its author had seen of the thing it changes | Nobody can tell a change made knowingly from one made apart | EDIT-14, REG-1, KNOW-11 |
| What its author's device had heard about who is in | Carol, who has not heard that Bob is out, gives him a message that Dave had sealed around him | SECRET-40, SECRET-17 |
| Room for one later signature that stands for many edits | Proof of who wrote what stays at 11 to 57 bytes for each letter shown, where 1 to 6 would do. Nobody can sign for an author who has gone | FORGET-21, COST-3 |

The name of the edit before it is part of what is signed and not of the edit's own name. If an author holds something back, others may see that a number is missing. An application that must not show even that has to number edits when they are sent (LOCAL-8, SECRET-15).

## One letter, sent alone

| For | Bytes | What |
|---|---|---|
| Everybody with a right in that part | 117 | A signature, 64. What stands for the sealed letter, 32. An edit that it follows on, 5. Its author's count and a stated time, 3 each. Its author, its place and the period in which it was sealed, 2 each. Its form, its kind, its permission and whether an agent made it, 1 each |
| Readers | 17 | The secret, 16, and the letter |
| The way there | 74 | Two seals, 32. Fresh randomness, 24. A label for the relay with proof that it may send, 18 |
| **Together** | **208** | Filled up to 256, so that its size says little |

Names are signed in full and sent as short pointers. A reader who has dropped what a pointer refers to asks for the full names. That can add 64 bytes, for which key the message uses and what its writer had heard, and then 256 is not enough. A new stretch of text adds about 9 bytes, because it has to say where it hangs.

| Other edits | Bytes |
|---|---|
| Deleting a thousand letters that stand together | 380 to 800, by how many stretches they were typed in |
| Changing a field | 216, and the value |
| Removing somebody | 244, and 32 more for each further device |
| Admitting somebody | 1,200 on average and 2,600 at most, without the page itself |
| The first message after somebody was removed | 1,600 more, with two people out of 40,000. About 5,000 for a hundred people if each device is sealed to |

## What this attempt left open

1. **Two edits under one number.** An author can sign them, and it comes out only once one device holds both. EDIT-3 asks that it cannot happen at all. Names that rule it out take 32 bytes for each edit, 3 to 15 for each letter shown. Either the line gives way a little, or that price is paid.
2. **Facts about deleted things.** Whether a phone can leave them with a relay, in sealed pages, and keep one hash for each. For text by a few authors it hardly matters, at 0.4 to 2.2 bytes for each letter shown. For a text that a crowd keeps rewriting it is 15.
3. **How a relay learns who may send without learning who belongs together.** The label is on the list of what it sees (SECRET-3, SECRET-4).
4. **Everything the two experiments left out**, which their pages list. Above all, no single program has yet held places, proof and keys at the same time.
