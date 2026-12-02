# Phase 701. First join beyond 4,096 and offline reopening after a partial install

A certified joining device reached the existing request for another Open. A test-only partial installer then exposed the restart boundary in phase 689. After the install committed and before the editor opened, the browser closed. Using the branch's earlier, unmodified joining reader, the device unlocked offline, showed an editable workspace missing a card already accepted by the service, and saved a new card. The cut was deliberate. The ordinary branch installer stops before creating this state. These observations concern first join only.

| Operation | Observation |
| --- | --- |
| Direct provisioning after the first admitted snapshot | Cut 4, service head 4,102. Building and retaining the 4,098 genuine uploads took 89.4 seconds. |
| Enrollment and producer publication | Both devices certified. The original owner published its checkpoint. The paired fixture including setup took about two minutes. |
| One ordinary Open on a copy | Returned “More writing remains to load. Check again to continue.” The editor remained closed. Five seconds for the test. |
| Partial install and cold reader on a separate copy | The producer added a card after publication. The head advanced to 4,103. The cut installer saved its first bounded prefix, then stopped immediately after the native install returned. The earlier reader opened offline with that card absent. A new offline card appeared as saved. 26 seconds for the test. |

The producer and joining device have real local factor-protected slots and virtual browser passkeys. The generator submits signed v2 envelopes to the service decision owner and retains the matching source, content, spool and decision rows through the producer's encrypted carrier. A service-only control was insufficient because the producer lacked its own matching history. Both comparisons used fresh copies of the same parked profiles and service. The static package and service ran on loopback with no injected network latency. The cut is a test-only exit between two product calls followed by a clean browser close. Process death during a transaction, catch-up to the final target, multiple publishers, and an advancing prune floor were not exercised.

The v1 joined record already carries the verified prefix and its observed head. A new reader could use that evidence to hold first open and drive ordinary receive. It must compare the original publisher's verified position with the signed target and still check pending dependencies. The earlier reader verifies the saved prefix and opens the editor. It has no such startup gate. A progress label on the still-running enrollment page cannot change what an installed offline reader does after reopening. The rollout choice is whether to ship the gate in both the current and compatible rollback readers before enabling partial installers. No new marker, stored format or product installer was introduced.

## Reproduction

Use the test history-create-lab Vite configuration with incremental Account ledger, coordinated-2000 batching, range receive, automatic retention and retention resume enabled, and automatic history disabled. Build the provisioning package with LAB_JOIN_ENTRY=1. Use the deep-enrollment Playwright config for each run. Each LAB_OUT must be a fresh directory. Fixture profiles, device factors, service databases and signed payloads are disposable and must stay outside the repository.

1. Set LAB_JOIN_PROVISION=1, LAB_BUILD to the absolute provisioning build path, and LAB_OUT to the paired fixture directory. The test stops after confirming publication. Keep the two profiles and service together.
2. Set LAB_JOIN_SEED to that paired fixture and LAB_JOIN_CHECK=released. With LAB_BUILD still pointing to the provisioning package, press Open through the test on a fresh output copy. The harness name “released” means the pre-handoff algorithm in this branch.
3. Build a second test package with LAB_JOIN_CUT=1. Set LAB_BUILD to that package, LAB_OLDER_BUILD to the first, LAB_JOIN_CHECK=cut, and use another fresh LAB_OUT. Only the cut package permits handoff after the first bounded prefix and interrupts after durable installation. The harness then primes the earlier shell and opens it in a fresh offline browser context. Results contain counts and observations only.

[Measured results](observations.json)
