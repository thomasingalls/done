# Phase 803 — Observe the fold flag at verified adoption

The private [verifier](../../../src/crdt/verifiedRecords.ts) now allows the caller to request one boolean from its result. A new request starts without a result. The exact-match path still validates the bytes and revision. The other path publishes an observation only after completing either independent replay or an append extension, checking lifetime and adopting the new value. The read function is valid for this revision only. It exposes no buffer, lease or permission. Clearing or replacing a view invalidates the observation even when an old token returns.

[The Account owner](../../../src/crdt/accountReceive.ts) makes a fresh request within each validation when automatic maintenance is enabled. Both ordinary and reduced reads use the adopted inbound flag. It never uses the token alone. The hint is withheld across an authority change, and an interrupted audit still abandons publication. The full audit's independent copy and comparison remain. No change to source coverage, readiness, pruning, fold installation, delivery or decision checks.

[Verifier controls](../../../test/verifiedRecords.test.ts) exercise both ownership modes, fresh replay, equal reuse, extension, clear, replacement, token reuse with changed bytes, revoked lifetime and late verification. The [fold oracle](../../../test/historyFoldOracle.test.ts) compares the new observation against the old separate read on a real reduced owner. All 101 cases in ten focused files passed. TypeScript and focused lint passed. The lab records the new flag lookup separately as flagRead. It excludes the cost of extracting the flag within verification, which remains in total validation time.

## Fixed history

[Four identical sends](flfour.json) restored the phase 764 offline seed for every sample. All four selected the saved exact ordered sources at position 1,003. Local time is the elapsed send less its own transport interval, in ms. Load counts cover the full send, beyond the ten being studied. No simulated link delay in this fixture.

| Arm | Send | Transport | Local | Loads | Authority checks |
| --- | ---: | ---: | ---: | ---: | ---: |
| 0202 | 890.9 | 549.1 | 341.8 | 17 | 11 |
| Flag | 886.9 | 566.2 | 320.7 | 17 | 11 |
| Flag | 871.2 | 562.1 | 309.1 | 17 | 11 |
| 0202 | 904.6 | 558.2 | 346.4 | 17 | 11 |

The saving was 21.1 and 37.3 ms of local time. No loads were removed here. The next comparison isolates the initial publication selection.
