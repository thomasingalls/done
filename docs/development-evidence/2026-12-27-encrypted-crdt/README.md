# A general-purpose encrypted CRDT · requirements first

**Nothing here is a design, and no library code exists yet.** One experiment has been run. This folder lists what an end-to-end encrypted, offline-first, multiplayer replicated-data library must do, for any application, and then states those requirements exactly, in Lean. It assumes no engine and no earlier construction. The [earlier experiments](../2026-12-26-encrypted-crdt-convergence/explicit/README.md) are unchanged and are used only as a supply of failures.

| Read | For |
|---|---|
| [Scope and words](1039-scope.md) | What is being built, twenty lines to start with, and how a line earns its place |
| [Making edits](requirements/1-editing.md) · [Agreeing](requirements/2-agreeing.md) · [People](requirements/3-people.md) · [Keeping](requirements/4-keeping.md) · [Using](requirements/5-using.md) | The requirements. Each has a small story of what goes wrong without it |
| [Particular types](1041-types.md) | What text, sets, totals, moves and trees each owe, and how much history each needs |
| [Limits and decisions](1042-limits.md) | Thirty-two things that cannot hold together, fifteen decisions for the project owner, four of them settled, assumptions, and what must not be claimed |
| [Coverage](1043-coverage.md) | Where the list came from, what attacking it changed, and what published work already covers |
| [How we will know](1044-showing.md) | Promises about our own work |
| [Can places stay small?](places/README.md) | The first experiment, on ten recordings of real editing. Not in full, but by reference they cost 23 bytes for a run |
| [In Lean](lean/README.md) | The exact statements, one small library that keeps the main ones together, what stating them turned up, and what is still open |

## Five findings that change the direction

1. **What an edit records matters before what survives.** Several of the worst known failures happened with complete history still in hand, because the edit never said what its author had seen.
2. **Showing cannot be undone, and accepting can.** So reading and writing need opposite safety rules. A single notion of "equivalent histories" cannot express both.
3. **How much history must be kept depends on the ways of taking things back**, more than on the type of data. Undo, exclusion and withdrawal turn a type that needs almost nothing into one that needs everything.
4. **Much of the waiting in the earlier experiments followed from one choice**: placing a letter by reference to its neighbour. If a letter carries its own place, a deleted or forbidden neighbour no longer decides its fate. That moves the cost elsewhere, into the size of places. One such method keeps simple cases of all the order lines at once. [Measured](places/README.md) on real editing, its places are too large to send in full and cost little when sent by reference.
5. **A deletion must not depend on what it deletes.** If it does, removing one person can bring back a note of somebody else's that was deleted in the same act. The first version of our own specification had this fault.

| Patch | Phase | What it adds |
|---|---|---|
| 0440 | 1039 | Scope, words and entry rules |
| 0441 | 1040 | 296 requirements for editing, agreement, people, keeping and use |
| 0442 | 1041 | 26 promises of particular types, and what familiar constructions need and reveal |
| 0443 | 1042 | What cannot hold together, decisions, assumptions, and what must not be claimed |
| 0444 | 1043–1044 | Coverage, published work, how each line will be shown, and the checker |
| 0445 | 1045 | In Lean: what must survive forgetting, what can stay hidden, and fourteen rows of the table of limits |
| 0446 | 1046 | The vocabulary, what it is for an act to count, and 104 statements about any library |
| 0447 | 1047 | One small library that keeps all 104, with the proofs |
| 0448 | 1048 | A broken library for each of the 104 |
| 0449 | 1049 | Fields, sets, text, lists, moves, formatting, undo, and what any type promises |
| 0450 | 1050 | Permission, membership, reports, what applications are told, growth and tidying |
| 0451 | 1051 | Nine step-by-step models in Veil |
| 0452 | 1052 | The checker, the guide, what three rounds of review found, and corrections to five lines |
| 0453 | 1053 | The project owner's first answers, and three requirements that follow from them |
| 0454 | 1054 | Those answers in Lean. Writing on past a refused deletion now records that it does |
| 0455 | 1055 | The first experiment: how large places get in real editing, what no method can avoid, and a fault it found |
| 0456 | 1056 | What a fourth round of review and the owner's further answer changed in the lists: 22 new lines and 27 reworded |
| 0457 | 1057 | The same for whole libraries, in Lean. An edit now says under which permission it was made |
| 0458 | 1058 | The same for the smaller statements, and an end to 24 contradictions between statements |
| 0459 | 1059 | The guide and the record of the fourth round |
