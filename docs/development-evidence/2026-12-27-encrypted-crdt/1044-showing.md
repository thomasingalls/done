# Phase 1044 · How we will know

Patch 0444 · [Scope](1039-scope.md) · [Coverage](1043-coverage.md)

**These are promises about our work, not about the library.** No application could see one of them fail, so they are not counted among the requirements. Several published systems were proved correct about the wrong statement. Most of these lines exist because of one of them. [The Lean folder](lean/README.md) keeps PROOF-1, PROOF-3 and PROOF-15 for what it covers, and part of PROOF-2, PROOF-5, PROOF-14 and PROOF-16. The rest is still to do.

| ID | We will | It has gone wrong when | Shown by |
|---|---|---|---|
| PROOF-1 | Give every statement one small example that meets it and one that breaks it. | A statement about deletions is also met by a library that ignores every deletion. | Lean |
| PROOF-2 | Show the statements holding together in one model, and write down every known conflict with its smallest case and the condition it needs. | Two promises cannot both be kept, and the documentation makes both. | Lean |
| PROOF-3 | Make sure that a system that refuses or delays everything fails the specification. | A replica that leaves everything waiting passes all tests. | Lean |
| PROOF-4 | Name every assumption beside each promise that needs it, and either enforce it on incoming data or assign it to someone outside: the application, the storage, a checking tool. | A proof assumes that no two edits share an identity. A restored phone reuses one and nothing checks. | review |
| PROOF-5 | For each assumption, show the smallest history that breaks it and say which promises survive. | A phone is restored, and nothing says whether agreement or secrecy still holds. | Lean |
| PROOF-6 | Check agreement together with being right, against an answer worked out without the library's own code. | Every replica deletes A when the author meant B, and the proof that they agree still passes. | Lean, test |
| PROOF-7 | Check the written meaning of each type and promise against worked examples agreed by someone who did not write it. | A proof shows that text typed after a link always joins it. | review |
| PROOF-8 | Compare the released code with the specification, on every platform, by a check seen to fail for each kind of answer, including waiting, refusal and what follows a restart. | The desktop build is checked. The browser build counts in smaller numbers and gives another answer. | test |
| PROOF-9 | Say for each published promise whether it was proved for a model, proved for the running code, or tested, within what bounds, and what it does not cover. | "Formally verified" refers to a three-edit model. | review |
| PROOF-10 | Argue security for the whole system, including backup, forgetting, joining and recovery, and say how many members, messages and uses each secrecy promise holds for. | The exchange is proved secret, and saved copies leak guessed text through their size. | argument |
| PROOF-11 | Have any newly invented cryptography reviewed independently against a written definition before it protects real writing. | A new way to hide deleted text ships with an agreement proof and no secrecy definition. | review |
| PROOF-12 | Try every short sequence of awkward edits as well as random long ones. | Random tests pass for weeks. Create, delete, create, delete, create is wrongly accepted. | test |
| PROOF-13 | Measure claims about speed and finishing at sizes at least as large as real use has reached. | Everything passes at 400 edits. At 35,000 saving one takes minutes. | measure |
| PROOF-14 | Remove each protection, and each kind of fact kept after forgetting, and watch some check fail. | The check on references is deleted and every proof still passes. | Lean, test |
| PROOF-15 | Keep the specification runnable, so that any finite case gives the expected decision and document. | A proof shows that some right answer exists, and nobody can compute it for five edits. | Lean |
| PROOF-16 | Make lost, late, repeated and reordered messages, crashes, restores and two running copies events in the model, never exclusions. | The model has no restart, so every proof passes while two edits share an identity. | Veil |
| PROOF-17 | Try each secrecy promise on the released library, by comparing everything an observer receives in two cases that differ only in the hidden part. | A yes or no poll is declared hidden. The two answers have different lengths and no test notices. | test |
| PROOF-18 | Show any change to the meaning of a published promise as such, and weaken one only on the project owner's recorded decision. | A mismatch is found and the statement is edited to match the bug. | review |
| PROOF-19 | Let an outsider repeat every check behind a published promise, and repeat them ourselves for every release. | The comparison needs a private recording and a tool version nobody can get. | review |
