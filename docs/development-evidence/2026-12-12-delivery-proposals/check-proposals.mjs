// Recorded experiment only. Timing distributions are observations, not pass thresholds.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (file) => JSON.parse(readFileSync(new URL(file + '.json', import.meta.url), 'utf8'));
const fixed = read('fixed');
assert.equal(fixed.map((r) => r.arm).join(''), 'abba');
const order = (r) => r.loads.map((l) => l.operation);
for (const r of fixed) {
  const t = r.timings;
  assert.equal(r.position, 1003);
  assert.deepEqual(order(r), order(fixed[0]));
  for (const name of ['loads', 'warm', 'authorityChecks', 'compares', 'prefixes', 'rowsAudited']) {
    assert.ok(t[name] > 0);
    assert.equal(t[name], fixed[0].timings[name]);
  }
  assert.equal(t.loads, r.loads.length);
  assert.equal(t.selected, r.loads.filter((l) => l.selection).length);
  assert.deepEqual(
    r.loads.filter((l) => !l.selection).map((l) => l.operation),
    r.arm === 'a' ? ['opPrepareSubmission', 'opSubmit'] : [],
  );
  console.log(
    'fixed',
    r.arm,
    (t.sendStep - t.sendNetwork).toFixed(1),
    t.proposalCheck,
    t.copiedBytes,
  );
}
let arrived = 0;
for (const name of ['propa1', 'propb1', 'propb2', 'propa2']) {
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
    arrived += a.count;
    console.log(
      name,
      r.role,
      a.count,
      a.uploads,
      v.proposalCheck,
      v.copiedBytes,
      v.sendStep - v.sendNetwork,
      a.p95.enterToSubmit,
      a.p95.commitToPage,
      a.p50.total,
      a.p95.total,
    );
  }
}
console.log('arrivals', arrived);
