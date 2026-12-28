# Phase 1039 · What is being enumerated, and how a line earns its place

Patch 0440 · [Types](1041-types.md) · [Limits and decisions](1042-limits.md) · [Coverage](1043-coverage.md)

**The thing.** Several copies of a document, each changed alone and offline by people who may have different rights and may cheat. They exchange sealed messages through parties that may drop, delay, repeat, reorder, alter or withhold them. Any copy may be put back to an earlier state. Old material is eventually thrown away. The library makes this usable for applications nobody has thought of yet.

It is not specific to the to-do app in this repository. No application, engine, service or stored format is assumed. The earlier experiments are used only as a supply of failures. No line rests on one, and none of their constructions is carried forward.

## Start here

Twenty lines decide most of what a person would notice. They are bold in the lists.

| If it fails | Lines |
|---|---|
| You lose writing | LOCAL-2, LOCAL-6, EDIT-2, EDIT-4 |
| You are stopped from working | LOCAL-1, GO-1, GO-13, JOIN-13, FORGET-15 |
| Someone reads what they should not | SECRET-1, SECRET-7, SECRET-17 |
| Someone acts as you, or beyond their rights | EDIT-10, RIGHTS-1 |
| People see different documents | MERGE-2, RIGHTS-5, FORGET-1 |
| The screen says something untrue | KNOW-2, KNOW-10 |
| It gets slower with age | COST-1 |

| List | Lines |
|---|---|
| [Making edits](requirements/1-editing.md) | EDIT, TYPE, UNDO, CLAIM |
| [Agreeing](requirements/2-agreeing.md) | MERGE, KNOW, GO, CHEAT |
| [People](requirements/3-people.md) | RIGHTS, SECRET, JOIN |
| [Keeping](requirements/4-keeping.md) | LOCAL, FORGET, COST, EVOLVE |
| [Using](requirements/5-using.md) | APP, OPEN |
| [Particular types](1041-types.md) | SEQ, TEXT, MARK, REG, SET, MAP, SUM, MOVE, TREE |

## Words

| Word | Meaning here |
|---|---|
| Edit, act | One thing a person or agent did, which others can receive, judge and refer to |
| Item | Something an edit created: a typed letter, a card, a value |
| Identity | What every replica calls one edit or item, so that all of them mean the same one |
| Replica, device | One copy of the document. A person may have several |
| Evidence | What a replica holds and can check for itself |
| Needs, rests on | An edit needs the item it changes or was made inside, its author's right, and any condition its author declared. It rests on whatever those came from. A deletion only has to know what it covers. Whether that still counts makes no difference to it. A type can say that a container stays for the sake of what others put in it (TYPE-12). An act on several items loses only its effect on those that are excluded, unless its author said that it makes sense only as a whole. Having seen something, or being written beside it, does not count either |
| Accepted, refused, waiting | A replica's three answers about an edit |
| Excluded | Once accepted, and now neither accepted nor counted, because of later evidence |
| Takes effect, counts | Has an influence on what is shown. Only an accepted edit does |
| At the same time | Neither author had seen the other's edit. It says nothing about clocks |
| Contradiction | Two signed statements by one person, or by holders of one exclusive right, that cannot both hold and of which neither names the other. It proves nothing about the person, because somebody with a restored device can sign both in good faith |
| Ending | A statement that takes a right away: a removal, shutting out a device, leaving, handing over the first place, or withdrawing an invitation |
| Seal | What closes one message or page for certain people. Whoever sends or passes something on seals it, which may be long after it was written |
| Type | The rules for one kind of data, such as text, a total or a set |
| Declared | Written down by the application or the author of a type before anyone relies on it |
| Sealed | Unreadable to anyone not entitled to it, by whatever means |
| Secret, key | Something whose possession lets a person read or act. Used only where the harm is that one was stolen, copied, lost or wrongly added |
| Relay | Anyone who stores or passes on sealed messages. It may be absent, faulty or hostile |
| Removed | Having lost a right: every right, or only the right to read, change or manage one part |
| Newcomer | Someone admitted later, perhaps without the right to read the past |
| Limited reader | A member who may read only some of the document |
| Restored copy | A device put back to an earlier state, or cloned. It holds the same secrets and cannot tell that this happened |
| Forgetting | Any way of replacing history with something smaller, any number of times |
| Summary | The smaller thing that stands in for history |
| Supported absence | How long away a device may be and still have its edits decided |
| Delete, erase | Delete stops something being shown and can be undone. Erase makes it unreadable for good. Content whose declared time is up counts as erased, also for its author |
| Settled | Said to be beyond change by someone the rules name for that. A removal, a refusal or a late edit no longer reaches it |

A letter in these stories is always one typed character. Many of them have someone type beside a letter that was deleted, forgotten or forbidden. That is the commonest hard case: the new letter needs a place, and what marked the place is gone.

Alice, Bob, Carol and Dave are honest. Dana joins late. Mallory cheats, and can send anything her secrets allow, not only what our software would produce.

## How a line earns its place

1. **It names a harm someone would notice.** The "broken when" column is the reason for the line. If the harm is not worth preventing, delete the line.
2. **It names no mechanism.** If a different construction could make users just as happy while breaking the sentence, it is a design choice. Fixed positions per author, voting groups, a particular list algorithm and a second approving device were all rejected on this rule.
3. **It is one claim.** It can fail by itself in a real system. Some lines follow from others in the abstract and are kept because they fail separately in practice. The Lean step says which.
4. **It says who it holds against.** Cheating member, relay, removed member, newcomer, limited reader, thief, outsider (anyone else), hostile code, restored copy, absence (someone is away or never returns), interruption (a crash, a lost reply, a restart), flood, old software, or our own mistakes. "Everyone" means all of these, however many cheat. "Honest" means that it is only promised between honest people.
5. **It says how it will be shown.** *Lean* checks proofs about one history or a pair of histories. *Veil* is built on it and checks what happens step by step, including crashes and "eventually". *Argument* rests on cryptography being hard to break, which neither tool settles. *Test* tries to make the real thing fail. *Example* shows that something can be done. *Measure* and *review* are what they sound like. A "never" or an "every" needs more than an example.

## Four questions for every later edit

The note before this work asked what must survive when history is replaced. That is one of four questions.

1. **Was it recorded when the edit was made?** Several of the worst failures happened with all history kept, because the edit never said what its author had seen.
2. **Does it still exist somewhere?** That is a question about all holders together, not about one replica.
3. **Can the one who needs it read it, and may they?** Keeping a fact and being able to read it are different. A device can hold a sealed fact that opens only when an edit needs it.
4. **Can they check it without trusting whoever supplied it?**
