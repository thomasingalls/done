# Phase 940 · Correct replay of an inadequate command

Investigation 10f · [counterexamples](intention.ts) · patch 0341

**Do not choose this command representation for editing.** The reference, incremental reader and model can agree perfectly on admission while the renderer fails an ordinary sequential edit. Test this separately from phase 939's append timings.

Insert X at each cursor position in abc for 32 generated root names. Compare the rendered result with the intended string and an actual native local Y.Text insertion. Native local editing matched all 128. Both experimental readers agreed with one another. Their shared projection missed 15 before a, 20 between a and b, 14 between b and c, and none at the end. That is 49 of 96 non-append cases. In a separate pair of sequential moves, 16 of 32 retained the earlier parent. These fixed counts describe the fixture. They are not occurrence rates in done. No user data or product implementation was used.

## Why a different tie-break cannot fix it

Start with p. X and Y each put their letter immediately after p and move the same note into their respective folder. In one execution X finishes before Y sees the document and does its own edit. The intended result is pYX in Y's folder. In the other execution Y finishes first. The intended result is pXY in X's folder. Both executions have identical per-author positions and identical command sets. The reader sees the same evidence and displays one answer. A per-sender chain does not supply cross-author observations.

A left anchor says where a character starts. It does not say which right neighbor the user was inserting before. A move naming both endpoints does not say which earlier placement it replaced. Exact identity solves substitution. It does not exhaust causal intent. This example does not require competing writes, equivocation or an untrusted service. Encryption cannot restore an observation the command never recorded.

Carry this negative control into the next comparison. Try a typed gap with exact left and right endpoints and a move naming the placement it observed. Compare with preserving native origin information plus typed semantic references. Require exact ordinary local behavior first, then genuinely concurrent operations, missing endpoints, undo, restoration and retirement. Neither proposal has been selected or implemented. The passing tests here require reproduction of the failures in the unchanged trial.
