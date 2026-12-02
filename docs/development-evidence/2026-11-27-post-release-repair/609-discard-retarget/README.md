# Phase 609 — A stale discard finds a different unsendable proposal

The owner answers the first conditional Discard with a fresh inspection. The replacement has the same public status and a different authenticated hash. The scheduler requested the original hash once, then the replacement once, stayed live, and issued no further discard over the next simulated hour. The sequence was Inspect, Discard, Discard.

All 67 tests in `test/automaticServiceHistory.test.ts` passed with the narrow Vitest configuration. With the phase 596 conversion of a raced Discard into an inspection removed in a scratch copy, the new case failed because the replacement target never arrived. Restoring the conversion restored the passing result.

This exercises the scheduler with the owner’s public result and its private observed hash. The signed-catalog and conditional-cancellation checks remain covered separately in [phase 596](../596-conditional-automatic-discard/README.md). No service or browser was needed for this case.
