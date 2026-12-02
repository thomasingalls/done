# Backlog changes from phase 582

## "Recovered-device local reduction" (replace the entry's text)

- **Recovered-device local reduction.** In phase 573, immediately after successful direct and
  paired-account recoveries, the predecessor's local reducer returned `durable-attempt` with
  confirmed writing. *Phase 582:* the recovery ceremony keeps its progress in the device-approval
  slot for good, and the reducer's check knew only an additional device's own enrollment, so a
  recovered device never reduced, across reloads and later device approvals. The check now counts
  a retained recovery settled when its own verified outcome, key sealed, is exactly the authority
  the active installation was installed with; the record stays in place. Built, security review
  owed before release. Still open: enrolling a further device from a reduced recovered device,
  rotation and a second recovery after reduction were not run; nothing ran on a phone.

## TEST-PACKAGED-FLAGS (add a sentence)

Phase 582's `test/packaged-account/recovered-reduction.spec.ts` needs a send-cost build with the
released flags in `RECOVERY_REDUCTION_BUILD` and skips without it, like the upgrade-and-rollback
spec; `pnpm build` compiles no reducer.
