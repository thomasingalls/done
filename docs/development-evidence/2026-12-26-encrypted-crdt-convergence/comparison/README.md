# Phase 860 · Agreement on the affected creation

**Keep both checks in the candidate specification.** Replicas need a common way to decide which creation owns a slot. They also need to tell whether a later edit refers to that creation. These obligations can be met by one construction if it excludes reuse even across restore. This investigation chose no protocol or format.

26 December 2026 · patches 0259–0261 · [question](../README.md) · [independent Account observations](../856-dependent.md) · [address proof](858-address.md) · [three policies and controls](859-admission.md) · [checked run](transcript.txt).

| Approach | What survived the comparison | Decisive limit |
| --- | --- | --- |
| First observation | A normal delete works | A different publisher can occupy the same slot first. A delete of A removes B. |
| Exclusive grant, signed prefix and creator credential | The slot has a common owner and a delete can distinguish the other credential | A restored copy can reuse the same credential and clock. A delete of B removes A. |
| Same checks plus the exact observed creation | No substitution. Delivered valid work progresses given a processing turn. Quiescent receivers agree. | An incorrect reference breaks safety. Without the grant a correct reference can still leave a valid edit permanently blocked. |

## What was proved

[Address.lean](Address.lean) checks an information requirement for every response function given identical observations. It assumes a ready receiver with a known local creation. It leaves the construction of the observations open.

[Agreement.lean](Agreement.lean) imports the actual [Veil model](Admission.lean). It does no trace generation. Lean checked three statements for the precise policy with the controls switched off.

- `consistentAt` uses induction on Veil's relational reachability, simplifying the generated relation for each of the eight actions. It establishes how a truthful sender's reference, the assigned slot, visible character, decision and effect count relate in every reachable state.
- `noSubstitution` permits no effect on a different creation, even before settlement and with no scheduling premise.
- `agree` compares two independently reachable states. Fix the same history scenario and the same set of delivered creations. Either neither receiver has the delete, or both have it with equal references. Ignore the duplicate and do not compare the oracle's target. Once neither has an immediately decidable delete waiting, the chosen creation, screen, affected creation, delete stage and effect count agree. This includes a pending delete when its predecessor has not arrived. The proof does not require the two paths to have equal lengths, orders or background activity.

Local repair copies are intentionally outside shared equality. The model separately checks that the restored branch stays saved or protected. No bytes are stored in the model. The progress results come from Veil temporal searches over the finite instance. The agreement proof by itself says nothing about whether receivers will get a turn. The first six Lean declarations and these three proofs used at most `propext`, `Classical.choice` and `Quot.sound`. The transcript lists each declaration.

## Reproduce

Use the [previous pinned setup](../../2026-12-12-veil-concurrency/README.md) with Lean 4.36.0 and Veil `d618dab314bf67d96f78e1ef226e9b2eb45f9080` built in a separate clean checkout. From this directory run the following command.

```sh
python3 check.py /absolute/path/to/veil
```

[The runner](check.py) checks the revision, complete verdict sequence, property names, material state fields of expected counterexamples, repeating loops and proof dependencies. A textual check also guards against accidentally consulting the target oracle in receiver actions. It is a regression check, with no general information-flow proof. Veil does the exploration. A temporary compiled model supplies the import for the proof. Only generated traces are used. Failing controls are expected and individually checked.

On this Apple Silicon Mac the fresh check after dependency build took 32.22 s. The address proof took 1.66 s, model and import compilation 26.63 s and the agreement proof 3.91 s. Largest reported child RSS was 2,252.1 MiB. This is a per-process high-water observation. The runner saw all 23 commands with six successful searches and 17 expected counterexamples, including both reachability witnesses. No release suite or new application experiment ran.

An initial harness run mistook a comment containing “target” for receiver code. Excluding line comments fixed the guard. On scratch copies of the output the runner rejected a substituted effect, a false success and a missing final verdict. The saved run uses the unchanged model with the corrected guard.

## What remains open

The model abstracts one slot, two possible creations, one authorized third-party delete, one optional duplicate of it, a local branch and arbitrary unrelated steps. It assumes one authenticated membership history and no fork at the same signed position. It tests a restored writer reclaiming a used clock in a later position. It does not model all Yjs references, inserts, arbitrary collections, membership transitions, invalid position recovery, network delivery, database crashes, pruning or ciphertext validation. There is no proof connecting the TypeScript implementation to these transitions. The independent phase 856 results are preserved separately and play no role in determining a verdict.

The label `exactA` or `exactB` stands for evidence of the original the writer observed. It does not prove that signing a label is enough. An intentionally or accidentally false label fails the check against ground truth. The device may also have legitimate authority to edit A deliberately. This model does not infer a person's intent.

**Next decision before any product experiment.** Can work that depends on a provisional local creation be sent before that creation has an agreed identity? Waiting would keep the work editable and locally recoverable but could delay sync of dependent edits indefinitely. Allowing it to travel requires a durable distinction between the competing originals and an explicit resolution path for losing branches. Either policy still needs to preserve existing writing. There is no retroactive evidence for ambiguous legacy edits in this investigation.
