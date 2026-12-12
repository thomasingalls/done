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
  assert.equal(t.loads, 17);
  assert.equal(r.loads.filter((l) => l.operation === 'opPrepareEnvelope').length, 7);
  assert.equal(t.rowsAudited, 272);
  assert.equal(t.authorityChecks, 11);
  assert.equal(t.copiedBytes, 16506);
  assert.equal(t.selected, r.loads.filter((l) => l.selection).length);
  assert.deepEqual(
    r.loads.filter((l) => !l.selection).map((l) => l.operation),
    [],
  );
  console.log(
    'fixed',
    r.arm,
    (t.sendStep - t.sendNetwork).toFixed(1),
    t.opPrepareEnvelope,
    t.envelopeSelection,
    t.selectProjection,
    t.loadElapsed,
  );
}
let arrived = 0;
const totals = { a: { cards: 0, uploads: 0 }, b: { cards: 0, uploads: 0 } };
const pairs = new Map();
for (const name of ['enva1', 'envb1', 'envb2', 'enva2', 'envb3', 'enva3', 'enva4', 'envb4']) {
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
    assert.equal(
      direction.windows.reduce((sum, w) => sum + w.localObserved, 0),
      a.count,
    );
    assert.ok(a.count > 0 && a.uploads > 0);
    arrived += a.count;
    assert.equal(a.slowestFivePercent, 15);
    totals[name[3]].cards += a.count;
    totals[name[3]].uploads += a.uploads;
    pairs.set(name + r.role, [
      v.opPrepareEnvelope,
      v.sendStep - v.sendNetwork,
      a.p50.total,
      a.p95.total,
    ]);
    console.log(
      name,
      r.role,
      a.count,
      a.uploads,
      v.opPrepareEnvelope,
      v.envelopeSelection ?? 0,
      v.selectProjection,
      v.loadElapsed,
      v.sendStep - v.sendNetwork,
      a.p95.enterToSubmit,
      a.p95.commitToPage,
      a.p50.total,
      a.p95.total,
    );
  }
}
assert.deepEqual(totals, { a: { cards: 2398, uploads: 1360 }, b: { cards: 2400, uploads: 1379 } });
console.log('arrivals', arrived, totals);

for (const role of ['A', 'B']) {
  for (const n of [1, 2, 3, 4]) {
    const prior = pairs.get('enva' + n + role);
    const next = pairs.get('envb' + n + role);
    console.log(
      'delta',
      role,
      n,
      next.map((x, i) => x - prior[i]),
    );
  }
}
