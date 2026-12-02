# Phase 737 · Sharing a cold publisher ledger check

An overlapping prune slice and latest-snapshot read can use the same successful verification of an identical publisher ledger. In this experiment each request still authenticated its own authority, request and witness, checked both snapshot cuts, and decided its own transaction. At 35,000 positions the service authenticated 35,000 rows across the two requests. The existing paths independently authenticated 70,000. The slower operation finished about 12 seconds sooner in either arrival order. Both requests still exceeded the client's 10-second wait.

## Scope of the shared result

Both paths use the ordered verifier in `account-service/delivery.ts`. Besides row signatures, this proves position and refusal ancestry, historical authority boundaries, the commitment and the terminal witness. The existing mutation path already has a representation for continuing that proof against exact stored bytes. The two requests hold distinct authority objects and mutable receipt indexes. Sharing a resolved census object would cross the authority identity check and make those indexes accessible to both callers.

The experiment joins an opposite operation already checking the same complete capture. Both requests must first pass their own authority and signed request checks. Each obtains its own rows. The match includes the service verification lifetime, account and publisher header, service pin, selected authority scope and generation, row count, physical digest of all ordered row metadata and both blobs, and exact stored witness for that publisher. It excludes partial captures backed by a verified tip. The prototype checks the publisher's owner stamp, SQLite data version and quarantine through the owner. It discards a pending result on owner reset. A failure to produce a reusable proof sends the waiter back through its normal verifier. Each shared entry settles and is removed even on error.

Only four immutable values cross the boundary: the number of verified rows, last accepted position, ledger commitment and previous link. The follower rebuilds its accepted and refused indexes, issued refusals and closed positions from its own matched bytes and binds them to its own authenticated publisher authority. It rechecks its terminal witness and any successor boundary at that position. The original full pass proved the earlier boundaries for the matched header and ledger.

The read independently checks the checkpoint and admission, verifies the rows it serves at the cuts and checks the captured store again under its transaction. The prune still proves the cut and any intervening append, checks quarantine, compares the post-write rows with the expected rows inside its transaction and publishes its replacement proof only after commit. Each operation independently checks the issuer seal, authorization and signed lifetime at the existing commit boundary. A valid row proof can survive the first request's later expiry. It confers no right to return a page or commit a deletion.

## Observations

Each depth observation used a new service process and SQLite copy of the same generated ledger with 35,000 accepted positions and two signed admissions. The service ran in the phase 735 Linux arm64 image, Node 24.22.1, with 1 GiB and swap disabled. Both arms mounted temporary instrumented copies of four service modules. The separate arm called the existing verifier unchanged after incrementing the observer counters. The fixture called the native account service and validated the signed output and durable row counts. The second request was scheduled after five milliseconds. Actual dispatch followed the first by 120–539 ms. Neither depth arm forced a rendezvous.

| First request | Verification | Rows authenticated | Prune | Latest read | Process peak RSS |
| --- | --- | ---: | ---: | ---: | ---: |
| Prune | Separate | 70,000 | 28.94 s | 25.60 s | 871 MiB |
| Prune | Shared | 35,000 | 16.72 s | 13.59 s | 870 MiB |
| Latest read | Separate | 70,000 | 27.70 s | 25.04 s | 875 MiB |
| Latest read | Shared | 35,000 | 16.06 s | 13.57 s | 880 MiB |

All four prune operations committed exactly 2,048 retirements with 32,951 remaining under the 30-second signed deadline. Both latest reads in each order returned verified sequence 2. In [phase 736](../736-prune-contention/README.md) two separate cold overlaps expired. The separate arms here finished with 1.06–2.30 seconds to spare in handler time. These single observations demonstrate the duplicated work and an achievable improvement on this fixture. They cannot establish a production deadline guarantee. The shared prune write transactions themselves took 0.97 and 0.99 seconds. The high-water measurements show no consistent memory saving.

The 96-position controls ran on macOS, Node 26.14.0, with a deterministic rendezvous. Each case used separate SQLite copies for the two verification modes. The signed responses, refusal classes and retirement counts agreed in all ten pairs.

| Condition | Prune | Latest read | Rows retired |
| --- | --- | --- | ---: |
| Either request first, intact ledger (two pairs) | Verified | Verified | 95 |
| Damaged old row already present | Ledger integrity | Ledger integrity | 0 |
| Same-length old row changed between captures | Ledger integrity | Ledger integrity | 0 |
| Stored witness removed between captures | Ledger integrity | Ledger integrity | 0 |
| Read expires at final check | Verified | Unavailable | 95 |
| Prune expires at final check | Unavailable | Verified | 0 |
| Request-local final grant denied for prune | Grant required | Verified | 0 |
| Request-local final grant denied for read | Verified | Grant required | 95 |
| Verification owner cleared once during work | Verified | Verified after fresh verification | 95 |

In both healthy control orders and both deep shared arms, the follower performed zero row authentications. Both requests reached their own terminal witness, two cut checks, issuer check, transaction authorization and final signed lifetime check. The read also verified the two served cuts. With a changed row or missing witness the requests never joined. With a damaged shared capture or an invalidated owner, the follower consumed no shared result. The authorization control uses the real service transaction entry point with a fixture grant closure that can refuse at the final check. It bypasses HTTP and remembered login. An initial owner-reset control cleared the separate owner again on each retry. The recorded controls inject exactly one reset in either arm. That correction affects only the reset fixture and leaves the four experimental service modules and the healthy timed path identical to the depth run.

## Before implementing this in the service

Use a private typed result scoped to one owner and publisher. Keep a single waiter per proof and bound the number of outstanding proofs. The experimental cap of eight entries bounds the registry. Every concurrent request can still own a large SQLite capture. Production integration needs a bound on retained work and a wait bounded by the request lifetime, with cleanup on failure, expiry or close. Check both arrival orders against the current verifier with a joined publisher, historical authority transitions, refusals and already-pruned rows, a legitimate append racing a slice, and a returning reader after commit. Include a third concurrent request and an unrelated account to check isolation. These scenarios, real client timeouts, gateway grants and cluster capacity were outside this fixture. The shared work improves the cold pair; the client still needs its existing timeout and retry behavior.

## Reproduction

[Raw controls](controls.jsonl) and [raw depth observations](depth-35000.jsonl) contain per-role aggregate counters, timings and process memory. [check.py](check.py) checks outcomes, counters and durable effects in those files. From this directory, run `python3 check.py` to validate the record. Run `python3 prepare.py` to make a disposable directory beside the phase records. It verifies the hashes of the service sources and phase 736 fixture, copies them and applies the two experimental overlays. Run `node <prepared-directory>/measure.mjs 96` for the host controls. For the deep comparison run `node <prepared-directory>/measure.mjs 35000 sha256:70dae8145662500087a53f0d6abea794b41910b318fa923b80689210fc7be2fa` with that phase 735 image available locally. Generated accounts only. The experiment adds no service request logging.
