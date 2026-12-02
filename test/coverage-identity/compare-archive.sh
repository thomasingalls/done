#!/bin/sh
# Replay the signed historical fixtures with both test comparators. Use a NEW disposable directory.
set -eu
root=$(git rev-parse --show-toplevel)
work=${1:?supply an unused scratch directory}
captures=${2:?supply the phase 603 generated samples directory}
mkdir "$work"
work=$(cd "$work" && pwd)
captures=$(cd "$captures" && pwd)
evidence="$root/docs/development-evidence/2026-11-27-post-release-repair/603-retention-candidate-dry-run"
kit=test/coverage-identity
git -C "$root" archive 3bffec7b5 test | tar -x -C "$work"
cd "$work"
mkdir samples
mkdir docs
ln -s "$root/docs/account-crypto" docs/account-crypto
for dir in src account-protocol account-service private wasm; do cp -R "$root/$dir" .; done
cp "$root/package.json" .
ln -s "$root/node_modules" node_modules
patch -t -F 0 -p1 < "$evidence/questions/question-probes.patch" > prepare.log
patch -t -F 0 -p1 < "$evidence/framing-and-compaction/test-probes.patch" >> prepare.log
node "$kit/make-header-variant.mjs"
# Only the historical fixture driver is reused. Both actual comparators come from this phase.
for f in reference.ts fast.ts differential-setup.mjs differential.config.mjs; do cp "$root/$kit/$f" "$kit/"; done
for f in inputs editor-frames peer-input; do cp "$captures/$f.jsonl" samples/; done
# The historical directed.jsonl can contain both raw input and a result. Recreate the named
# editor scenario into a dedicated input file before starting the comparison driver.
node_modules/.bin/vitest run --config "$kit/review.config.ts" test/workspaceAdmission.test.ts -t 'phase answers directed two product editors' > generated-directed.log
export COMPARE_LOG="$work/agreement.jsonl"
suite(){
  node_modules/.bin/vitest run --bail=1 --config "$kit/differential.config.mjs" "$@" >> runs.log 2>&1
}
for PROBE in corpus gen advance-gen admitted product-peers directed largest-editor; do
  export PROBE
  suite test/localBaseline.test.ts -t 'phase answers depth'
done
PROBE=rebases suite test/localBaseline.test.ts -t 'rebases successive partial cuts'
PROBE=owner suite test/coverageIdentityOwner.test.ts
PROBE=advance suite test/coverageIdentityOwner.test.ts -t 'honest peer emoji'
export FOLLOWUP=compact
PROBE=directed-compaction suite test/coverageIdentityOwner.test.ts -t 'honest peer emoji, own deletions, compactFirst=true retainDelete=false|distinguishes the conflicting signed originals'
for PROBE in corpus admitted product-peers;do
  export PROBE
  COHORT="compaction-$PROBE" suite test/localBaseline.test.ts -t 'phase answers depth'
done
test ! -e samples/visible-stop.jsonl
test "$(wc -l < samples/ordinary-compaction.jsonl)" -eq 262
# Restore just this test file from the signed tree to recreate the original five saved-only controls.
git -C "$root" show 6cbed0bf0:test/coverageIdentityOwner.test.ts > test/coverageIdentityOwner.test.ts
sed -n '/^--- a\/test\/local-baseline\/fixtures.mjs/,$!p' "$evidence/comparison-cost-and-compaction-observations/owner-controls.patch" | patch -t -F 0 -p1 >> prepare.log
cp "$root/test/local-baseline/fixtures.mjs" test/local-baseline/fixtures.mjs
unset FOLLOWUP
PROBE=saved-only COHORT=saved-only suite test/coverageIdentityOwner.test.ts -t 'surviving compaction'

# Run the pre-reference observations through both comparators while retaining the product assertions.
cp "$root/docs/development-evidence/2026-11-27-post-release-repair/595-codex-review-2026-11-29/evidence/coverage-orders.test.ts.txt" test/phase595.test.ts
cp "$root/docs/development-evidence/2026-11-27-post-release-repair/599-coverage-same-identity-design/coverage-identity.test.ts.txt" test/phase599.test.ts
node --input-type=module - <<'JS'
import {readFileSync,writeFileSync} from 'node:fs';
for (const path of ['test/phase595.test.ts','test/phase599.test.ts']){
  const old=readFileSync(path,'utf8');
  const needle="import { verifyInboundCoverage } from '../src/crdt/inboundLedger';";
  if(old.split(needle).length!==2)throw Error('historical probe changed');
  writeFileSync(path,old.replace(needle,`import {verifyInboundCoverage as original} from '../src/crdt/inboundLedger';
import {compareCoverage} from './coverage-identity/reference';
const verifyInboundCoverage=(rows,originals)=>{
 compareCoverage(rows.map(r=>r.bytes),originals);
 return original(rows,originals);
};`));
}
JS
PROBE=pre-reference COHORT=pre-reference suite test/phase595.test.ts test/phase599.test.ts
