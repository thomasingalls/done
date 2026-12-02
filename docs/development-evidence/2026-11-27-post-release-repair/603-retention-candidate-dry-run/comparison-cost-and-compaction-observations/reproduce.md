# Repeating the two checks

Use disposable checkouts and the repository's locked dependencies. All writing in these runs was generated.

## Timed reference comparisons

Use the four detached inputs described in the [earlier measurement](../questions/reproduce.md). The SHA-256 of each exact input used here is in [results.json](results.json). To regenerate equivalent inputs, apply the earlier [test-only patch](../questions/question-probes.patch) in a checkout of `04eedae9a`, then run the two depth cases from the repository root.

```sh
mkdir samples
for series in depth4096 depthLedger; do
  PROBE="$series" node_modules/.bin/vitest run --config test/coverage-identity/review.config.ts test/localBaseline.test.ts -t 'phase answers depth'
done
```

In a separate checkout of `6cbed0bf0`, place [profile.mjs](profile.mjs) at the repository root and point `captures` at the preceding checkout's `samples` directory. Generated signatures and client IDs can differ across runs. The signed reference file had SHA-256 `e7796c81f1984311500ce17bf9b0221dc3eda9341e0d177113ecea99ea355c83`. Build a private copy with timers inserted at the boundaries of the original calls. The driver fails on an ambiguous instrumentation point, an unexpected verdict or an incomplete pass over the originals.

```sh
node profile.mjs build test-results/comparison-profile
for depth in depth4096-36864 depthLedger-44900; do
  for stage in source transfer; do
    node --expose-gc profile.mjs measure test-results/comparison-profile/metered.mjs "captures/$depth-$stage.bin"
  done
done
```

Each command starts a new Node process and measures a single source or transfer call. The driver reads and hashes the capture, deserializes the input, and forces a GC before starting its wall clock. Garbage collection during comparison counts toward the measured categories. The claim timer counts overlapping pairs and times the nested overlap traversal after grouping claims. The replay timer includes saved-frame indexing and replay, pending checks, and all per-original forks, applications, comparisons and destruction. “Other” is the elapsed remainder. CPU user/system fields are microseconds. All duration fields ending in `Ms` are milliseconds. The four deep comparisons ran in sequence. The brief compaction controls and ordinary host activity could overlap this run.

## Which original observations remain

In a fresh disposable checkout of `6cbed0bf0`, apply [owner-controls.patch](owner-controls.patch). It adds five cases to the existing owner fixture and allows a test peer to sign a supplied update. Use a fresh working directory for the appended JSONL observations.

```sh
git apply /path/to/owner-controls.patch
cp /path/to/earlier-checkout/test/coverage-identity/review.config.ts ./review.config.ts
node_modules/.bin/vitest run --config review.config.ts test/coverageIdentityOwner.test.ts -t 'surviving compaction'
```

The command writes `conflict-observations.jsonl` and `split-observations.jsonl`. Each observation reopens and fully verifies the owner before and after ordinary compaction. Each test checks the reduction planner's observed source verdict before reservation, the surviving signed payloads, and the raw encrypted protocol stores. The split controls check the same visible text on both sides. The conflict controls additionally check the deleted UTF-16 payload. All five passed. Applying the archived patch again in a fresh disposable copy reproduced the same five JSON observations. No product or verifier change is needed to repeat either experiment.
