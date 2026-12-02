# Repeating the framing and compaction probes

Start from signed commit `3bffec7b5` in a disposable checkout with the locked dependencies. Apply [the earlier question probe](../questions/question-probes.patch), then [this test-only addition](test-probes.patch). The second patch adds test harness code and a script that creates a disposable copy of the reference with exactly one predicate replaced. The original file remains the comparator for all the primary results.

From the checkout root, run the blocks in order with a fresh empty `samples/`. They append their observations. The editor and Yjs action seeds are fixed. Protocol keys and some client IDs are generated per run. The byte example in [Part 1](framing.md) is from the retained input of the reported run.

```sh
mkdir samples
node test/coverage-identity/make-header-variant.mjs
runner=node_modules/.bin/vitest
config=test/coverage-identity/review.config.ts
"$runner" run --config "$config" test/workspaceAdmission.test.ts -t 'phase answers product commands'
PRODUCT_PEER=1 "$runner" run --config "$config" test/workspaceAdmission.test.ts -t 'generated account-text histories match fresh forks'
"$runner" run --config "$config" test/coverage-identity/header-check.test.ts
for series in admitted product-peers; do
  FOLLOWUP=framing PROBE="$series" "$runner" run --config "$config" test/localBaseline.test.ts -t 'phase answers depth' || exit 1
done
```

Part 1 files are `samples/header-verdicts.jsonl` and `samples/header-controls.json`. Select the `product` and `product-peers` cohorts if reusing complete prior fixture outputs.

```sh
"$runner" run --config "$config" test/coverageIdentityReference.test.ts -t 'a one-clock substitution|covers two writers replayed' || exit 1
FOLLOWUP=compact "$runner" run --bail=1 --config "$config" test/coverageIdentityOwner.test.ts -t 'honest peer emoji, own deletions, compactFirst=true retainDelete=false|distinguishes the conflicting signed originals' || exit 1
for series in corpus admitted product-peers; do
  test ! -e samples/visible-stop.jsonl || exit 1
  FOLLOWUP=compact PROBE="$series" "$runner" run --bail=1 --config "$config" test/localBaseline.test.ts -t 'phase answers depth' || exit 1
done
```

Part 2 writes `samples/ordinary-compaction.jsonl`. A visible change writes the case and stage to `samples/visible-stop.jsonl` and throws. The published CSVs have one-based generator indices and expand both comparators' columns. The fixture counter in each cohort starts at one. The in-process source comparison authenticates observations through the same census-based collector as phase 603.
