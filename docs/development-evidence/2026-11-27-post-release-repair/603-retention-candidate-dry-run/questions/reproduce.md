# Repeating the measurements

Apply [the test-only patch](question-probes.patch) in a disposable checkout of `04eedae9a` with its locked dependencies. Use a fresh, empty `samples/` directory. Several probes append one observation per line. All writing and credentials in these fixtures are generated. None of these commands needs a user's profile or a running service.

```sh
mkdir samples
config=test/coverage-identity/review.config.ts
runner=node_modules/.bin/vitest
casefile=test/localBaseline.test.ts
one='phase answers depth'
node test/coverage-identity/build-probe.mjs
PROBE=owner "$runner" run --config "$config" test/coverageIdentityOwner.test.ts
PROBE=advance "$runner" run --config "$config" test/coverageIdentityOwner.test.ts -t 'honest peer emoji'
"$runner" run --config "$config" test/coverageIdentityReference.test.ts -t 'a one-clock substitution|covers two writers replayed'
"$runner" run --config "$config" test/workspaceAdmission.test.ts -t 'generated account-text histories match fresh forks|phase answers product|phase answers directed two product editors'
PRODUCT_PEER=1 "$runner" run --config "$config" test/workspaceAdmission.test.ts -t 'generated account-text histories match fresh forks'
for series in corpus gen advance-gen admitted product-peers directed largest-editor; do
  PROBE="$series" "$runner" run --config "$config" "$casefile" -t "$one"
done
PROBE=rebases "$runner" run --config "$config" "$casefile" -t 'rebases successive partial cuts'
for series in depth4096 depthLedger; do
  PROBE="$series" "$runner" run --config "$config" "$casefile" -t "$one"
done
```

The source collector enumerates the immutable wire records expected from the native replay. The extra diagnostic for a candidate-only failure adds one authenticated historical deletion at a time to the detached candidate observations. It cannot authorize a reservation. For the editor series the run captures the operation's actual saved update and its individual source-frame bytes, including a separate seed state. It signs the inputs in the protocol fixture, with each local source accepted in its own position, and opens the candidate at the history endpoint. This binds the comparison to a particular packing and cut. The real application can choose others. The two-writer generator uses direct Yjs edits under two fixed client IDs. The ASCII series excludes its intentionally contradictory mutation. Repeated rebase cuts within a history share a prefix.

The following framing diagnostic uses the same byte round-trip required by the test reference. Run after the 80 editor histories have been collected.

```sh
node --input-type=module <<'JS'
import * as Y from 'yjs';
import {readFileSync} from 'node:fs';
import {isDeepStrictEqual} from 'node:util';
const rows = name => readFileSync('samples/'+name+'.jsonl','utf8').trim().split('\n').map(JSON.parse);
const outcomes = rows('product-peers').concat(rows('admitted').filter(r=>r.label==='product'));
const counts = {};
for (const [i, h] of rows('peer-input').concat(rows('editor-frames').filter(h=>h.label==='product')).entries()) {
  const bytes = [h.start, ...h.rows.map(r=>r.bytes), ...h.rows.flatMap(r=>r.local??[])];
  const mismatch = bytes.some(s=>{
    const u = Uint8Array.from(Buffer.from(s,'base64'));
    return !isDeepStrictEqual(Y.diffUpdate(u, new Uint8Array([0])),u);
  });
  const key = [h.label,outcomes[i].combined,mismatch].join('/');
  counts[key] = (counts[key]??0)+1;
}
console.log(counts);
JS
```

Each timing process loads serialized test frames, runs an explicit GC, then invokes the unchanged reference and reports elapsed milliseconds, verdict, frame counts and the OS resident high-water mark. Separate processes keep a previous comparison's peak out of the next one. `SINGLE_SOURCE=1` measures the one source comparison in the phase 602 notation for a complete history. Omitting that variable measures the observer's whole source stage, including its per-representation and combined calls. The 32-row non-deleting fixture requires three source comparisons.

```sh
for cut in owner-34 depth4096-36864 depthLedger-44900; do
  SINGLE_SOURCE=1 sh test/coverage-identity/measure.sh "$cut"
done
sh test/coverage-identity/measure.sh owner-32
```

The largest editor example in the recorded run had 273 rows. `PROBE=largest-editor` selects that exact size from `editor-frames.jsonl` for the small early-refusal timing. Generated protocol keys, Yjs client IDs and clocks are local to each run. The seeds fix action sequences, not random key material or wall times.
