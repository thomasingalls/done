# Can people be removed apart, offline, and stay shut out?

**Yes, on three conditions: a message is sealed when it is sent and not when it is typed, every public key is signed by whoever it belongs to, and whoever passes a message on has first heard everything that its writer had heard.** Then all who are out, as far as the sender has heard, open nothing, even together, and all who are in open it or are handed its key. It fails if a cheater who is still in helps them. A new secret takes 1.6 KB with two people out of 40,000, but 1.9 MB if somebody who admitted them all cheats, until 13 MB of new places have gone out.

[Overview](../README.md) · [What every edit has to carry](../1063-what-an-edit-carries.md) · [The proof](../lean/Cover.lean)

**Why it matters.** Alice removes Bob while Carol removes Mallory, and neither has heard of the other. Dave hears of both on a plane and writes one sentence. Bob and Mallory must not be able to read it, not even together (SECRET-18). Dave must not have to ask anyone before he writes (LOCAL-1). Dana, who came yesterday, must get to read it (JOIN-12). And a group of thousands must not cost much more than one of ten (COST-21).

## The method

**Who is in.** Signed statements are all that grows. Who is in is worked out from them, so the order in which they were heard makes no difference.

1. The founder stands highest. Nobody can admit somebody to their own height, or remove somebody who stands as high. Whoever admits or removes names the admission that lets them. A device checks that it is one, and theirs. Otherwise Eve, an ordinary member, signs something of her own with a height in it, and throws out Alice.
2. A removal names the person. It ends every admission of theirs, also one that turns up later. The only exception is an admission that says it knew of the removal, made by whoever removed them or by somebody higher. Otherwise Bob, admitted by two people apart, stays in when one admission is ended.
3. Each statement names the one that the same device signed before it, and the last one it had heard. A removal names the last one it accepts, and with it how many places Mallory had given out. Nothing else of hers counts. If two removals accept different amounts, the smaller counts. A number alone is not enough, because she could sign two statements with one number.
4. Whoever removed somebody, or somebody higher, can take that back. Then it is as if it had never been, and what Mallory signed meanwhile counts too. To let in only her, admit her again.
5. People add and shut out their own devices. What is out can shut out nobody. If two shut each other out, both are out. So a thief who answers from the phone puts out every device of that person.

**What a secret is sealed to.** Whoever admits people has a tree with 65,536 places. Whoever is admitted gets the next place, and a secret for each of the 17 branches it is in. All devices of a person share the place. Each also has a key of its own.

6. A place is good if its person is in and no device of theirs was shut out since. That holds for every place of theirs, because a sender may have heard that Dave's tablet is out, and not yet that it ever had the place. An empty place is not good, so whoever gets it later opens nothing old. A new secret is sealed to the largest branches with only good places ([Naor, Naor and Lotspiech](https://eprint.iacr.org/2001/059)), and to the own key of each device that is left.
7. A new place admits nobody. Otherwise a friend whom Mallory let in, and to whom Alice gave a new place, stays when Alice throws out Mallory with all whom she admitted.
8. The tree of somebody who was thrown out is not used again, also when they are let back in, because they may have kept all its secrets. Honest software throws away the secret of a branch as soon as the branch is full. So a stolen phone does not spoil the tree, if its owner can say what was signed before the theft.
9. Whoever owns the tree signs the public key of each branch, and people sign their own. Otherwise Mallory removes Bob, sends keys of her own, and reads everything. Dana compares the keys of her branches with the secrets she was given. If they do not fit, she says so and is sealed to by her own key. If Mallory shows the false key only to Dave, Dana notices when his message does not open.
10. A secret is used again only if the device that made it is still in, it reaches exactly the people one knows to be in, and all its entries are right. Everything in it follows from the secret, so whoever opens it can make it again and compare. Otherwise Mallory seals one to all but herself and is then removed, or spoils Carol's entry.
11. Each message has its own key, which follows from the secret. Whoever knows Dana and can open a message that she cannot gives her that key, if she may read it. Never the secret, because it also opens other messages, and she may be out tomorrow.
12. Each message names the last statements that its writer had heard. Whoever passes it on, or gives somebody a page with it, must have heard them all. Otherwise Bob, whom Dave sealed out, asks Carol, to whom the relay has not shown his removal, and she gives him the key.

**The check.** A judge keeps its own record of which statement reached which device, works out in another way who should be in, and never calls the method. 29 cases have answers written by hand. In 5,000 sets of random statements, most of which no honest software would sign, the two must agree. 27 attacks are played one by one, each with the method and with a careless version. Then groups of six and more admit, remove, lose phones, go back to old backups and cheat, by chance, while a relay gives every sealed thing to anybody and holds back some news. A second check uses real X25519 and Ed25519 keys. That exactly the good places open a sealed secret is also [proved](../lean/Cover.lean), whatever decides which are good.

## What would be good enough

The first two rows were fixed before measuring. The exception in the second, the tablet in rule 6, and rules 7 and 12 were added when a check failed. The sizes were written down after a first run, so they are a description and not a test.

| | Bar | Result |
|---|---|---|
| Closed | All who are out, together, before or after, open nothing. Every careless version is noticed | **Held** in 28,030 messages from 2,000 groups, and in 161,042 from 12,300 more. All noticed |
| Open | All who are in, as far as the sender has heard, open it at once, and in the end everything they may read | **Held, with one exception.** Whoever was given a bad place asks for what was sent before the sender heard of it |
| Two out of 40,000, apart | A new secret of at most 4 KB, and later messages no larger than before | **Held.** 1.6 KB. A later message names the secret and what its writer had heard, 64 bytes |
| Removing or admitting | A message of at most 1 KB | Removing **held**, 244 bytes, and 32 more for each further device. Admitting **missed**, 1.2 KB on average and 2.6 KB at most, without the page |

## What came out

A new secret, in a tree of one person:

| People | Nobody out | 1 out | 2 out | 10 out | 100 out | 1,000 out | Sealed to each person instead |
|---|---|---|---|---|---|---|---|
| 100 | 260 B | 500 B | 692 B | 1.4 KB | | | 4.9 KB |
| 1,000 | 404 B | 740 B | 1.1 KB | 3.0 KB | 12.9 KB | | 48.1 KB |
| 40,000 | 356 B | 1.0 KB | 1.6 KB | 5.6 KB | 37.1 KB | 215 KB | 1.9 MB |

| 40,000 people, admitted by | Nobody out | The tree of one of them is lost | 2 out, after one person gave everybody a new place |
|---|---|---|---|
| 1 | 356 B | 1.9 MB | 1.7 KB |
| 5 | 2.6 KB | 387 KB | 1.6 KB |
| 40 | 15.3 KB | 63.3 KB | 1.7 KB |
| 400 | 77.1 KB | 82.0 KB | 1.7 KB |
| 4,000 | 384 KB | 385 KB | 1.7 KB |

Whoever makes a secret, or goes on with somebody else's, also needs the signed keys that it is sealed to. They take twice as much, once. Who has to make a new secret? Everybody who has not yet received one that they may use. A hundred people write a thousand messages in a day, with 25 out at the start and ten changes:

| News takes, on average | New secrets, 11.7 KB each | For each message | Messages that somebody new has to be handed |
|---|---|---|---|
| A second | 11 | 193 B | Fewer than 1 |
| Ten minutes | 57 | 738 B | 21, together 0.8 KB |
| An hour | 163 | 2.0 KB | 104, together 3.4 KB |
| Nobody hears anything all day | 109 | 1.3 KB | 446, together 14 KB |

On one computer it takes 21 ms to seal a secret to 242 keys, or to compare one, and 0.2 seconds to work out from nothing who is in among 40,000.

## What this means for the design

1. **A first program can leave the trees out.** Sealing to each device costs 4.9 KB for a hundred devices and 48 KB for a thousand. Rules 6 to 9 shrink to "people sign their own keys". The stored form should allow both, because a large group that often changes will want the trees. [The model](../model/README.md) says what each takes for a given application.
2. **Write offline, seal when sending.** A removal heard in between then counts for queued writing too, as SECRET-17 asks. At that moment the device fetches the signed keys it lacks: 3 KB with two out of 40,000, 73 KB with a hundred out, and later only what changed. Or it keeps them all, 193 KB for 1,000 people and 7.7 MB for 40,000. If a key does not come, it seals to the two smaller branches, or to the devices.
3. **Two people without any relay** show each other their own signed keys, 96 bytes, exchange statements first, and seal to these keys only, 164 bytes for one device and 48 for each further one. Whoever gets the message can hand its key on later.
4. **Somebody new** gets the page as it stands, sealed anew. If the past is shared, they also get the key of each older message, 32 bytes each. An old secret would show a hidden past what was deleted. What whoever admitted them had not heard of counts as new, however old it is. To see for themselves who is in, they need 408 bytes for each person ever admitted. That is 41 KB for a hundred people and 16 MB for 40,000.
5. **A lost phone is cheap**, 1.1 KB for each new secret in a group of 40,000, also if it had admitted them all. If nobody can say since when somebody else had it, the tree is lost, and that is the case with 1.9 MB.
6. **A fresh tree for 40,000 is 13.4 MB**, sent once by one device, which first fetches 3.8 MB of own keys. Each person fetches 2.4 KB of it, if the relay can give out parts. After a hundred removals that is 134 KB for each. It is also the cure for many people who admit, and for a cheater among them.
7. **Erasing at a relay that kept everything** works only when no phone holds any of six things: the one-time key of the invitation, the old branch secrets, the old secret, the key of the message, the key of the page somebody began with, and the device's old own key. Text that stays has to be sealed anew first, and every absent device has to come back or be counted as out. Then comes a fresh tree, sealed to new own keys, or a thief who copied a phone earlier opens it as well. New keys for 40,000 devices are 21 MB of statements that everybody gets.
8. **The secrets of a tree must be kept where no backup copies them**, as phones allow. A device put back to an old state then has none, and begins a new tree. Otherwise it gives one place to two people, and removing one of them may not shut them out.

## Lines that it does not keep, or keeps only under a condition

| Lines | What is missing |
|---|---|
| COST-21, COST-2 | Not kept when somebody who admits cheats, when hundreds admit, or for somebody new in a very large group (point 4) |
| COST-4, 5, 8, 9, 22 | No limit yet. Mallory, an ordinary member, adds 10,000 devices. Every new secret grows to 480 KB for everybody, and removing her can take 320 KB. If they arrive in the worst order, 4,000 of them take a device 6 seconds to work through. Devices and admissions need a bound, and this work must not hold up typing |
| JOIN-12, GO-20, RIGHTS-16 | Kept once somebody can be reached who knows the reader and the message and has heard what rule 12 asks. If Mallory names a statement that does not exist, nobody can hand on that message, and whom she left out never reads it. SECRET-40 has since been changed so that nobody opens such a message at all |
| SECRET-17, SECRET-26 | A removal counts once all it rests on has arrived. A device put back from a backup has forgotten what it heard since. A person's new device, which the sender has not heard of, can open too |
| SECRET-12, SECRET-13 | If something in a message was deleted before it is handed on, its key would show that too. It has to be sealed anew. Not tried |
| SECRET-20, SECRET-22 | A new own key counts as a new device, and the old one is shut out. Otherwise the relay goes on giving out the old key. The name of a message must be drawn by chance, or a clone uses one key twice |
| SECRET-29, SECRET-30 | Only under point 7. [Limit 18](../1042-limits.md) says why |
| RIGHTS-30 | A thief who answers puts out all devices of the person, also those that did nothing. The line asks for two |
| RIGHTS-21 | Assumed. If Mallory admits "Bob" with a key she made, only a check by another path helps |
| JOIN-13, JOIN-14, RIGHTS-31 | There is no recovery secret. Whoever loses their only phone comes back as somebody new |
| RIGHTS-19, RIGHTS-36 | A removal accepts all up to a point. It cannot pick single decisions. Taking it back lets in what was signed meanwhile (rule 4), and admitting again does not |
| RIGHTS-14, 15, 17, 18, 22, 23, 33 to 35, SECRET-10 | Left out: who takes over, rights over parts, agents, agreeing to join, invitations used twice, taking out somebody's work |
| SECRET-3, 4, 19, 35 | The statements have to be sealed too. A relay sees how many entries a secret has, and which keys are fetched |

## What was not shown

A cheater who is in can pass on all they can read, and secrets of their own tree. No method prevents that, and the judge does not count it. Names stand for keys in the groups by chance, signatures are taken as right there, and a device's name says whose it is. With real keys, a new device has to sign that too. Those groups are small. The large ones were only measured. Chance finds rare faults badly: nine careless versions did not show in 100 groups, and three of them not in 3,000. Those three rest on one played attack each. Sizes are sums. Only the size of a sealed secret was compared with real bytes. Keys made to withstand quantum computers take about 35 KB for two out of 40,000, and 111 KB of signed keys to fetch first.

## Run it again

```
node check.mjs [folder with lean]     half a minute: who is in, the attacks, groups by chance, erasing
node check.mjs careless               how often each careless version shows in 100 groups
node check.mjs more 10000 5000 100    more groups by chance: the first, how many, how long. Also 30000 1300 250 and 50000 6000 60
node check-real.mjs                   seconds: false and useless keys and spoiled entries, with real keys
node measure.mjs                      half a minute: the tables
```
