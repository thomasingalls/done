# A general-purpose encrypted CRDT · requirements first

**This is not a finished library.** A first small program exists, and it is there to learn from. It gives the same answers as the proved model, and it is slow. This folder lists what an end-to-end encrypted, offline-first, multiplayer replicated-data library must do, for any application, and then states those requirements exactly, in Lean. It assumes no engine and no earlier construction. The [earlier experiments](../2026-12-26-encrypted-crdt-convergence/explicit/README.md) are unchanged and are used only as a supply of failures.

| Read | For |
|---|---|
| [Scope and words](1039-scope.md) | What is being built, twenty lines to start with, and how a line earns its place |
| [Making edits](requirements/1-editing.md) · [Agreeing](requirements/2-agreeing.md) · [People](requirements/3-people.md) · [Keeping](requirements/4-keeping.md) · [Using](requirements/5-using.md) | The requirements. Each has a small story of what goes wrong without it |
| [Particular types](1041-types.md) | What text, sets, totals, moves and trees each owe, the choices that every kind of data has to make, and how much history each needs |
| [Limits and decisions](1042-limits.md) | Forty-seven things that cannot hold together, twenty decisions for the project owner, six of them settled, assumptions, and what must not be claimed |
| [Coverage](1043-coverage.md) | Where the list came from, what attacking it changed, and what published work already covers |
| [How we will know](1044-showing.md) | Promises about our own work |
| [Can places stay small?](places/README.md) | The first experiment, on ten recordings of real editing. Not in full, but by reference they cost 23 bytes for a run |
| [Who wrote each letter?](proofs/README.md) | The second experiment. Proof takes 1 to 6 bytes for each letter shown if every author signs once more after a sitting, and 25 to 29 where a crowd keeps rewriting one text |
| [Shutting people out](keys/README.md) | The third. People can be removed apart, offline, and stay shut out, on three conditions |
| [What will it take?](model/README.md) | A model of bytes, storage and time for a given application, device and network. For a thousand people the amount of text is the tight limit, not the number of people |
| [The first small library](library/README.md) | Real bytes, signatures and seals in the small world of the Lean model, and compared with it: 159,000 cases without a difference where the two are meant to agree. What it takes, and what it taught |
| [What every edit has to carry](1063-what-an-edit-carries.md) | Seven things that cannot be added to old edits |
| **[One complete model](whole/README.md)** | **Where this is going.** One vocabulary for all 377 lines, 142 statements in it, 111 of them kept by one library at once and nearly all broken by something bad. The first of ten layers and [the fourth, people](whole/FOURTH.md), are built, were attacked by people who had not built them, and are repaired but for one fault that is known. Ten questions |
| [Managers who are all equal](equal/README.md) | A rule in four sentences, proved, for managers who all have the same rights whenever they joined. An application can choose that it takes two, or that one person owns the document. What no such rule can do, and what is still to decide |
| [In Lean](lean/README.md) | The exact statements, one small library that keeps the main ones together, what stating them turned up, and what is still open |

## Ten findings that change the direction

1. **What an edit records matters before what survives.** Several of the worst known failures happened with complete history still in hand, because the edit never said what its author had seen.
2. **Showing cannot be undone, and accepting can.** So reading and writing need opposite safety rules. A single notion of "equivalent histories" cannot express both.
3. **How much history must be kept depends on the ways of taking things back**, more than on the type of data. Undo, exclusion and withdrawal turn a type that needs almost nothing into one that needs everything.
4. **Much of the waiting in the earlier experiments followed from one choice**: placing a letter by reference to its neighbour. If a letter carries its own place, a deleted or forbidden neighbour no longer decides its fate. That moves the cost elsewhere, into the size of places. One such method keeps simple cases of all the order lines at once. [Measured](places/README.md) on real editing, its places are too large to send in full and cost little when sent by reference.
5. **A deletion must not depend on what it deletes.** If it does, removing one person can bring back a note of somebody else's that was deleted in the same act. The first version of our own specification had this fault.
6. **Nothing can be decided by who came first.** Devices hear things in different orders. Whatever has to come out the same, such as who is in, which code works or which edits fit a bound, has to follow from the set of what was heard, or somebody entitled has to say.
7. **"Somebody may be away for ever" has a price, and somebody has to be able to end it.** Without a limit, what ordinary members deleted or erased stays on every device, hidden, because a removal nobody has heard of yet could bring it back. A limit takes effect only when somebody named says that what is older is settled.
8. **Much of the rest is a decision about the product, for each kind of data.** The [table of choices](1041-types.md#choices-that-every-type-has-to-make) lists sixteen.
9. **Two people who act apart are not in any order, and numbers only hide that.** A restored phone that had not heard of a removal let somebody back in, because its number happened to be higher. What counts is who had heard of what (RIGHTS-39).
10. **When something is sent matters as much as when it was written.** News can come in between. So a message says what its sender had heard, and stays shut until that is there (SECRET-40).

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
| 0460 | 1060 | What a fifth round changed in the lists, and a table of choices for each kind of data |
| 0461 | 1061 | In Lean, for whole libraries: an edit names its permission, and comparing tells nobody about parts they may not read |
| 0462 | 1062 | In Lean, smaller statements: settling, late work, closings, and devices that shut each other out |
| 0463 | 1063 | The second and third experiments, and what every edit has to carry |
| 0464 | 1064 | The guide and the record of the fifth round |
| 0465 | 1065 | Three more answers from the project owner, and a model of what things take |
| 0466 | 1066 | The first small library, held against the proved model |
| 0467 | 1067 | What the first program changed in the lists: eight new lines and 16 reworded. A sealed message waits for news, rights have no numbers, and what an edit carries |
| 0468 | 1068 | The same in Lean: 114 statements for whole libraries and 150 smaller ones, a tenth step model, and the record of the sixth round |
| 0469 | 1069 | A quick library in Lean that keeps what it has worked out, proved to answer exactly as the model does |
| 0470 | 1070 | The amendment that asked for a general-purpose library, which had never been in a patch |
| 0471 | 1071 | The quick library says what changed, proved to leave nothing out and to add nothing |
| 0472 | 1072 | Several managers, ranked, in the statements about whole libraries: 116 statements, all met by the one model. The quick library stays at one manager until the model is complete |
| 0473 | 1073 | The beginning of one complete model: every line has its place in it, one library keeps 52 hard statements from all families together, and 161 places where lines could not hold together are named, 17 of them still open |
| 0474 | 1074 | Managers who are all equal: a rule, what it promises, and what no such rule can do, in Lean |
| 0475 | 1075 | Two choices for equal managers, as full as the plain rule: it takes two, and one owner |
| 0476 | 1076 | The first layer of the one model, what counts: 92 statements, each broken by something bad, 66 kept by one library, for managers in ranks and for equal ones behind one interface, and a judge that runs |
| 0477 | 1077 | What proving changed in the lists: 24 lines reworded, seven new ones about managers who are all equal, and two more things that cannot be had together |
| 0478 | 1078 | The fourth layer of the one model, people: 45 statements about devices, invitations, leaving and handing over, kept by one library together with the first layer, for managers in ranks and for equal ones. Two attacked it, nine reports were fatal, and all but one fault is mended |
