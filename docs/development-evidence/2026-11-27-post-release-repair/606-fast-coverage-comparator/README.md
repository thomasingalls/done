# Phase 606 — A faster test-only coverage comparator

The candidate makes one independent reference fork of an integrated saved document and compares its state once. On that immutable fork it asks the existing pinned-Yjs positive proof whether applying an original would be a no-op. The original raw frames still go through the same V1 framing, overlapping-claim, surrogate-boundary, interval and deletion checks. Those checks can find conflicting observations even when Yjs itself would ignore the second writer.

A successful positive proof establishes that every incoming struct already exists, dependencies resolve without a risky UTF-16 split, and every deleted interval is already deleted. Neither the saved document nor its private fork is modified. When the saved state is pending, the fork differs, or the positive proof declines (including native inherited-key encodings outside its narrower framing), the candidate takes the reference’s existing pending or fresh fork/apply/equality branch. Both files are executable independently. [Candidate](../../../../test/coverage-identity/fast.ts) · [Unchanged reference](../../../../test/coverage-identity/reference.ts) · [Positive proof](../../../../src/crdt/yjs.ts)

## Differential results

**5,675 comparisons, zero disagreements.** Both comparators returned `covered` 5,198 times, `pending` 26 times, `missing` 5 times, `unresolved` 60 times, `coverage-identity-conflict` 386 times.

A comparison is one ordered pair of physical saved frames and original frames. Counts include repeated observations of a fixture at different stages and deliberate repeat calls by the historical probes. They are counts of verdicts, not statistically independent histories. The wrapper asserts exact equality of the verdict and lets each existing suite run its original assertions. A disagreement fails the run. The signed reference stayed byte-identical (SHA-256 `e7796c81f1984311500ce17bf9b0221dc3eda9341e0d177113ecea99ea355c83`). The [per-cohort results](agreement.json) record the coverage of each fixture family.

- The focused suites cover anchored and malformed framing, partial and missing clocks, GC, conflicts in either order, retained split deletions, pending dependency arrival, raw saved-only evidence, binary receipts, installed checkpoints, incomplete inventory and full/baseline-backed owner reads. The existing direct-proof tests also ran. Four shortcut controls separately checked the one-fork path, the native inherited-key fallback, a failed initial fork equality check, and early refusal or pending handling.
- The six original observations from phases 595 and 599 also ran, with both comparators applied at the old coverage entry point. The archived phase 603 drivers exercised generated ASCII and two-writer operations, product editing commands (including the 80 honest product/peer histories), directed editor operations, repeated baseline replacements, planning after additional evidence and before/after ordinary compaction. All 262 historical compaction cases ran. The five later saved-only owner controls also ran with both comparators. The fixture drivers ran in disposable trees, using the signed reference and the new candidate from this phase.
- Previously captured binary inputs from small owners and the largest editor fixture were also compared directly. At both deep sizes the measured source bag was the complete physical source. Its combined-source repeat was confirmed byte-identical. Both comparators ran on the source, transfer and independent candidate-only read. Separately, all four stages from each of three regenerated deep maintenance windows were compared on the captured frame arrays after independent protocol collection. These last twelve comparisons were outside the trim-accounting clock. Regeneration used the same history recipe with newly generated fixture keys and client IDs.

## Matched deep timings

| Saved records | Stage | Original frames | Reference (s) | Candidate (s) | Speedup |
| ---: | --- | ---: | ---: | ---: | ---: |
| 36,864 | Source | 12,288 | 165.935 | 3.038 | 54.6× |
| 36,864 | Transfer | 20,482 | 237.856 | 0.235 | 1011.9× |
| 36,864 | Candidate-only | 2 | 0.081 | 0.061 | 1.3× |
| 44,900 | Source | 18,800 | 343.315 | 6.904 | 49.7× |
| 44,900 | Transfer | 32,602 | 472.221 | 0.322 | 1468.0× |
| 44,900 | Candidate-only | 2 | 0.071 | 0.056 | 1.3× |

One comparison per entry, fresh Node 26.13.1 process for each implementation, same serialized input, explicit GC after decoding the capture and before starting the clock. Times include parsing, raw-claim checks and replay. They exclude fixture generation, file I/O, decryption, cold ledger verification and the trim itself. Source and transfer reuse the exact saved phase 603 inputs. SHA-256, frame counts, verdicts and raw elapsed milliseconds are in [depth.json](depth.json). Deep timing processes ran in series. Other fixture jobs overlapped with parts of the series. There was no controlled idle-machine run, repeated timing, phone test or product performance claim. Agreement on this corpus gives no exhaustive proof for all Yjs inputs.

## Reproduction

Use the locked dependencies and an ordinary checkout containing the two test patches. The archived input directory comes from the [phase 603 question fixtures](../603-retention-candidate-dry-run/questions/reproduce.md) and [follow-up generation](../603-retention-candidate-dry-run/framing-and-compaction/reproduce.md). All inputs use synthetic writing.

```sh
kit=test/coverage-identity
out=test-results/fast
mkdir -p "$out"
node_modules/.bin/vitest run --config "$kit/differential.config.mjs" test/coverageIdentityReference.test.ts test/coverageIdentityOwner.test.ts test/compaction-guard/controls.test.mjs test/preparedCoverage.test.ts "$kit/fast-path.test.mjs"
sh "$kit/compare-archive.sh" /tmp/new-disposable-coverage-replay "$captures"
node "$kit/time-comparison.mjs" build "$out/bundles"
node "$kit/time-comparison.mjs" check-captures "$out/bundles" "$captures"
for cut in depth4096-36864 depthLedger-44900; do
  for stage in source transfer reopen; do
    for which in fast reference; do
      node --expose-gc "$kit/time-comparison.mjs" measure "$out/bundles" "$captures/$cut-$stage.bin" "$which" || exit 1
    done
  done
done
```

Run the [phase 605 fixture preparation](../605-ordinary-compaction-dry-run/README.md) before repeating the small and promoted comparison windows. `GUARD_DIR` selects a disposable output directory. An empty `GUARD_CAPTURES` directory captures the exact stage inputs, using exclusive file creation.

```sh
for size in small mixed; do
  GUARD_SIZE="$size" node_modules/.bin/vitest run --config "$kit/differential.config.mjs" test/compaction-guard/campaign.test.mjs || exit 1
done
mkdir -p "$out/deep" "$out/windows"
GUARD_SIZE=deep GUARD_DIR="$out/deep" GUARD_CAPTURES="$out/windows" node_modules/.bin/vitest run --config test/compaction-guard/vitest.config.ts test/compaction-guard/campaign.test.mjs
for input in "$out"/windows/window-*.bin; do
  node "$kit/check-window.mjs" "$out/bundles" "$input" || exit 1
done
```
