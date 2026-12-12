// Recompute the paired observations from the retained aggregates. Timings are descriptive.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (name) => JSON.parse(readFileSync(new URL(name + '.json', import.meta.url), 'utf8'));
const fixed = read('scan-fixed');
assert.equal(fixed.map((r) => r.arm).join(''), 'abba');
const shape = (r) => {
  const { loads, warm, selected, rowsAudited, compares, prefixes, authorityChecks, copiedBytes } =
    r.timings;
  return {
    position: r.position,
    loads,
    warm,
    selected,
    rowsAudited,
    compares,
    prefixes,
    authorityChecks,
    copiedBytes,
    order: r.loads.map(({ operation, selection }) => [operation, selection]),
  };
};
for (const r of [...read('initial'), ...fixed]) {
  assert.deepEqual(shape(r), shape(fixed[0]));
  assert.equal(r.timings.loads, r.loads.length);
}
for (const r of fixed) {
  const t = r.timings;
  console.log(
    'fixed',
    r.arm,
    'local',
    (t.sendStep - t.sendNetwork).toFixed(1),
    'compare',
    (t.verifyCompare + t.verifyPrefix).toFixed(1),
  );
}

let cards = 0;
for (const name of ['scana1', 'scanb1', 'scanb2', 'scana2']) {
  const d = read(name);
  assert.equal(d.durationSeconds, 120);
  assert.equal(d.cadenceMs, 400);
  assert.deepEqual(
    d.arrival.map((r) => r.role),
    ['A', 'B'],
  );
  for (const [i, r] of d.arrival.entries()) {
    const a = r.all,
      v = a.productiveTurns.send.mean;
    const direction = d.directions[i];
    assert.equal(direction.missingAfterDrain, 0);
    assert.equal(direction.inputs, direction.keydowns);
    assert.equal(direction.keydowns, a.count);
    assert.equal(
      direction.windows.reduce((sum, w) => sum + w.observed, 0),
      a.count,
    );
    cards += a.count;
    console.log(
      name,
      r.role,
      a.count,
      a.uploads,
      v.verifyCompare + v.verifyPrefix,
      v.loadElapsed,
      v.sendStep - v.sendNetwork,
      a.p95.enterToSubmit,
      a.p95.commitToPage,
      a.p50.total,
      a.p95.total,
    );
  }
}
console.log('arrivals', cards);
