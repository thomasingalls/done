# What will it take, on these devices and this network?

**The library sets no limit because a phone is small or a line is slow. An application does, and this model tells it which limit it meets first.** It takes people, habits, devices and a network, and gives bytes, storage and time. It repeats what the three experiments measured: the size of a new secret within 6 percent in 15 cases, and how many are needed in a day within 6 percent in 4.

[Overview](../README.md) · [Places](../places/README.md) · [Proof of who wrote what](../proofs/README.md) · [Keys](../keys/README.md)

**Why it matters.** A school puts 3,000 pupils into one document on old tablets. Whether that works depends on the tablets, the line and what the pupils do, and the library cannot know any of these. It can say what it takes (COST-20).

## Five applications on a slow phone

The phone is five times slower than the laptop we measured on. The line gives 250 KB a second and answers after 0.3 seconds. The application allows 50 MB received in a day, 500 MB kept, five minutes of work in a day, and ten seconds until somebody new sees the first pages.

| Application | A new secret, by branches or to each device | One device receives in a day | It keeps at the end | Somebody new sees the first pages after, and has everything after | Tightest limit, and how much of it is used |
|---|---|---|---|---|---|
| Five people, a shared notebook for ten years | 212 B, 500 B | 54 KB | 16 MB | 2 s, 4 min | First pages, 18% |
| Ten authors, a book in a year | 212 B, 836 B | 793 KB | 16 MB | 2 s, 2 min | First pages, 20% |
| A thousand people, a notice board: fifty write ten times a day | 5 KB, 72 KB | 168 KB | 20 MB | 4 s, 5 min | First pages, 45% |
| A thousand people, each hands in one form of 300 letters | 404 B, 72 KB | 530 KB | 1.3 MB | 4 s, 20 s | First pages, 40% |
| A thousand people, a chat: each writes twenty messages a day | 13 KB, 72 KB | 12 MB | 2 GB | 5 s, 9 hours | **Kept, 394%** |

## What this says

1. **A thousand people are not the tight limit. The amount of text is.** In four of the five, everything fits on a slow phone. The chat does not, and it would not with ten people who wrote as much.
2. **Opening in part decides whether it feels fast.** Fetching and checking everything takes minutes to hours. The first pages take seconds. So APP-5, which asks for that, is not a refinement. The first program has to be built around it: a page can be checked without the rest.
3. **Of those four seconds, most go to finding out who belongs.** Somebody new checks a thousand admissions, 408 KB.
4. **For a thousand people, sealing by branches takes 1 to 13 KB for each new secret and sealing to each device 72 KB.** Both work on this phone. The second is far simpler. The stored form should allow both, and an application that changes its members often will want the first.

## What it leaves out

What a relay stores and does. Attachments, formatting, moves and fields. Lost messages, and a line that breaks. Battery. Many documents on one device. A day is eight hours in which people write at random moments, and real days are not so even.

What is kept for each letter is a high estimate and not a prediction: 1.5 bytes for each letter ever typed, and 3.7 where a crowd rewrites one text, the dearest of the recordings of each kind. Most kept less than half of that. Work is worked out from single operations, on one laptop.

## Use it

```js
import { costs, limits } from './costs.mjs'
limits({ people: 1000, writers: 50, edits: 10 }, { slower: 5, receives: 50e6, sends: 20e6, keeps: 500e6, works: 300, joins: 10, waits: 3 }, { bytes: 250e3, wait: 0.3 })
```

`node check.mjs` compares the model with the measurements and prints the table, in a second.
