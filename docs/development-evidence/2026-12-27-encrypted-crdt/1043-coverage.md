# Phase 1043 · Where the list came from, and what attacking it changed

Patch 0444 · [Scope](1039-scope.md) · [Every candidate](coverage.tsv) · [Checker](check.py)

**377 requirements carry 643 candidates from nine readers who could not see each other's work, one list written from the definition alone, eight answers the project owner gave to our questions, four faults found by measuring, fifty-three found in two later reviews, sixteen that came out when a first program was compared with the proved model, and seven about managers who are all equal, which the project owner asked for.** No list like this can be proved complete. What can be said is that three tracing passes found a line or a reason for every candidate, and that a grid of people, stakes and moments, walked by a reader who had seen none of the candidates, added its gaps too.

| Pass | Read | Candidates |
|---|---|---|
| The project owner's words | All thirty messages to the previous agent, the multiplayer amendment, the v2 notes | 73 |
| Experiments, three passes | Every record in the [earlier investigation](../2026-12-26-encrypted-crdt-convergence/explicit/README.md) | 71, 71 and 81 |
| The shipped product | The technical requirements, storage contract, backlog and decisions of this repository | 71 |
| Applications | Fourteen invented applications, from a password vault to a booking system | 71 |
| Replicated-data theory | Published specifications and proofs | 71 |
| Encrypted group systems | Published designs and the attacks on them | 74 |
| Verification practice | Published proofs, tools, and proved systems that were still wrong | 60 |

[coverage.tsv](coverage.tsv) says where each one went. One was dropped on purpose: refusing an edit that leaves out something its author had already acknowledged also refuses an honest device restored from a backup.

## What the attack found in the first version

Three reviewers traced candidates into a first version of 283 lines, and six more attacked it. These were the errors that mattered.

* **Four of fifteen "impossible" rows were false.** A design existed that kept both halves. Seven more held only under a condition nobody had written down. Each row now states its condition.
* **Five lines could not be met by any system**, for example one that promised to protect everything written after a recovery code is replaced, including by people who have not heard.
* **Some lines could be met by a system that does nothing.** A library that never says "final" kept every promise about final claims. CLAIM-6, SECRET-6 and FORGET-2 close that.
* **"Needs" was never defined.** The design that stalled in the earlier experiments, where every edit waits for everything its author had seen, would have passed GO-1. The word now has a meaning.
* **Six stories silently assumed the earlier experiments' naming**, in which one name can end up on two edits. EDIT-2 and EDIT-3 rule that out, so the stories described something that cannot happen.
* **Nobody had asked what a thief can do to the owner**, how a person cuts off their own stolen phone, what floods of *valid* edits do, or whether someone who recovers can write again. JOIN-13, JOIN-14, RIGHTS-30 and GO-8 come from that.
* **The working default for two administrators who remove each other let a removed one return.** Seniority must decide who *can* remove whom. As a tie-breaker it fails.

The exact statements in Lean went through [six more rounds](lean/review.md). After the fourth, and a further answer from the project owner, there were 22 more lines here. After the fifth, and two experiments, there were 14 more again, and 73 had new wording. After the [first program](library/README.md) there are eight more, and 16 have new wording.

## What published work already covers

Nothing published meets a large part of this list, and each system below covers a different slice. The first one appears nowhere in the earlier records of this repository.

| Work | What it gives | Where it stops |
|---|---|---|
| [Acumen](https://www.usenix.org/conference/osdi26/presentation/cottone), July 2026 | A newcomer checks the current text without seeing deleted writing, even against cheating members (JOIN-2, JOIN-6, SECRET-7) | Space is freed only once every user has processed a deletion (FORGET-15). A contradiction forks the group for good (CHEAT-5). The past stays hidden only if no earlier member helps the newcomer. Text only, no permissions |
| [GUARDTs](https://arxiv.org/abs/2611.08083), November 2026 | Permissions without a central authority, against cheating members (RIGHTS-1 to RIGHTS-7) | The record of events only grows (FORGET). An edit needs everything before it (GO-1) |
| [Sal](https://github.com/fplaunchpad/sal), 2026 | Lean proofs for lists, rich text, registers and forgetting | Honest software only. No secrecy or permission. Its authors say the review of what the specifications mean "remains open" |
| [Composing CRDTs](https://programming-group.com/assets/pdf/papers/2026_Composing_CRDTs_Convergent_by_Construction.pdf), 2026 | Lean proofs that combined types still agree (TYPE-6 for agreement) | Whether they agree on the right thing. No cheating, no forgetting |
| [Making CRDTs Byzantine Fault Tolerant](https://martin.kleppmann.com/papers/bft-crdt-papoc22.pdf), 2022 | Agreement with any number of cheats (MERGE) | GO-1, and every line about forgetting, secrecy and permission |
| [Knabenhans and others](https://www.usenix.org/system/files/usenixsecurity26-knabenhans.pdf), 2026 | Secrecy from the relay with a stated list of what leaks (SECRET-1, SECRET-5) | Users are assumed to be honest |

I read the Acumen paper's text myself, and the project page or abstract of Sal and GUARDTs. The rest of the table is a reviewer's reading of the papers. No proof was rerun.

**The gap is the combination.** A newcomer who may not read the past, storage that can be reclaimed while someone is absent, and permissions that change, all with members who may cheat. Parts of it have been approached. No system found here has all of it.

## Check it

`python3 check.py` from this folder reads every table. It checks numbering, that each line has a story and a way of being shown, that no known mechanism is named, that every reference exists, that the twenty bold lines are the ones in "Start here", and that every candidate goes somewhere.
