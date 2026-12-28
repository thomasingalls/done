# A general-purpose encrypted CRDT · requirements first

**Nothing here is a design, and no code exists yet.** This folder lists what an end-to-end encrypted, offline-first, multiplayer replicated-data library must do, for any application, and then states those requirements in Lean. It assumes no engine and no earlier construction. The [earlier experiments](../2026-12-26-encrypted-crdt-convergence/explicit/README.md) are unchanged and are used only as a supply of failures.

| Read | For |
|---|---|
| [Scope and words](1039-scope.md) | What is being built, twenty lines to start with, and how a line earns its place |
| [Making edits](requirements/1-editing.md) · [Agreeing](requirements/2-agreeing.md) · [People](requirements/3-people.md) · [Keeping](requirements/4-keeping.md) · [Using](requirements/5-using.md) | The requirements. Each has a small story of what goes wrong without it |
| [Particular types](1041-types.md) | What text, sets, totals, moves and trees each owe, and how much history each needs |
| [Limits and decisions](1042-limits.md) | Thirty things that cannot hold together, thirteen decisions for the project owner, assumptions, and what must not be claimed |
| [Coverage](1043-coverage.md) | Where the list came from, what attacking it changed, and what published work already covers |
| [How we will know](1044-showing.md) | Promises about our own work |

## Four findings that change the direction

1. **What an edit records matters before what survives.** Several of the worst known failures happened with complete history still in hand, because the edit never said what its author had seen.
2. **Showing cannot be undone, and accepting can.** So reading and writing need opposite safety rules. A single notion of "equivalent histories" cannot express both.
3. **How much history must be kept depends on the ways of taking things back**, more than on the type of data. Undo, exclusion and withdrawal turn a type that needs almost nothing into one that needs everything.
4. **Much of the waiting in the earlier experiments followed from one choice**: placing a letter by reference to its neighbour. If a letter carries its own place, a deleted or forbidden neighbour no longer decides its fate. That moves the cost elsewhere and is worth testing early.

| Patch | Phase | What it adds |
|---|---|---|
| 0440 | 1039 | Scope, words and entry rules |
| 0441 | 1040 | 296 requirements for editing, agreement, people, keeping and use |
| 0442 | 1041 | 26 promises of particular types, and what familiar constructions need and reveal |
| 0443 | 1042 | What cannot hold together, decisions, assumptions, and what must not be claimed |
| 0444 | 1043–1044 | Coverage, published work, how each line will be shown, and the checker |
