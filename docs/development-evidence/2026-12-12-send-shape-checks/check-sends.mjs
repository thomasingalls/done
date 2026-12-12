import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (name) => JSON.parse(readFileSync(new URL(name + '.json', import.meta.url)));
const sum = (list) => +list.reduce((a, b) => a + b, 0).toFixed(3);
function check(s, gap = false) {
  const pattern = [
    ['sources', 'first', 0],
    ['publication', 'same', 1],
    ['allocation', 'newCounter', 1],
    ['allocationReadback', 'newView', 0, '0,1,0'],
    ['grant', 'newCounter', 1],
    ['envelope', 'newView', 1, '0,1,0'],
    ['envelopeReadback', 'newView', 0, '0,0,1'],
    ['signing', gap ? 'newView' : 'same', 0, gap ? '2,0,1' : '0,0,0'],
    ['proposal', 'newCounter', 3],
    ['submissionReadback', 'newView', 0, '0,0,1'],
  ];
  assert.deepEqual(
    Object.keys(s.sites),
    pattern.map((p) => p[0]),
  );
  const rows = Object.values(s.sites);
  for (const [key, change, calls, delta = '0,0,0'] of pattern) {
    const t = s.sites[key];
    assert.equal(t.n, s.pairs);
    assert.deepEqual(t.change, { [change]: t.n });
    assert.deepEqual(t.authority, { [calls]: t.n });
    assert.deepEqual(t.rowDelta, { [delta]: t.n });
    assert.equal(sum(Object.values(t.rollingRows)), t.n);
    assert.ok(Object.keys(t.rollingRows).every((k) => +k > 0 && +k <= 16));
    assert.ok(t.countIntervals.mean <= t.shape.mean && t.shape.mean <= t.loaded.mean);
  }
  assert.ok(Math.abs(sum(rows.map((r) => r.shape.mean)) - s.total.mean) < 0.006);
  assert.ok(Math.abs(sum(rows.map((r) => r.loaded.mean)) - s.calls.mean) < 0.006);
  assert.equal(sum(Object.values(s.intervening)), s.pairs);
  console.log('pairs, totals, intervening', s.pairs, s.total, s.calls, s.intervening);
}
for (const t of read('shape-fixed-aa')) {
  assert.equal(t.position, 1003);
  assert.equal(t.timings.warm, 17);
  assert.equal(t.timings.authorityChecks, 11);
  assert.equal(t.timings.rowsAudited, 272);
  check(t.shapes);
  console.log('all shape time', t.timings.warmShapeCheck);
}
const [gap] = read('shape-gap');
assert.equal(gap.position, 1003);
check(gap.shapes, true);
assert.equal(gap.shapes.changesWithIntervening.newView, 1);
console.log('interleaved signing', gap.shapes.sites.signing);

const live = read('shape120');
assert.equal(live.durationSeconds, 120);
assert.equal(live.cadenceMs, 400);
assert.equal(live.propagation.oneWayMs, 40);
assert.equal(live.shapes.length, 2);
console.log('host', read('shape120-host'));
for (const [i, s] of live.shapes.entries()) {
  const { role, all, preparation: p } = live.arrival[i],
    dir = live.directions[i],
    a = live.audits[i];
  assert.equal(dir.keydowns, dir.inputs);
  assert.equal(dir.keydowns, dir.localAfterDrain);
  assert.equal(dir.missingAfterDrain, 0);
  assert.equal(all.count, dir.keydowns);
  assert.ok(a.observed - a.drained >= 45000 && a.unfinished.length === 0);
  const completed = a.reference.find((t) => t.equal !== undefined && t.outcome === 'complete');
  assert.ok(completed);
  console.log(
    role,
    all.count,
    'arrival',
    all.p50.total,
    all.p95.total,
    'independent equality',
    +(completed.equal - a.end).toFixed(1),
  );
  assert.equal(p.accepted, s.pairs);
  for (const x of [p.envelope, p.submission]) assert.equal(x.n, s.pairs);
  const both = (k) => sum([p.envelope.nested[k].mean, p.submission.nested[k].mean]);
  assert.ok(Math.abs(both('shape') - s.total.mean) < 0.1);
  assert.ok(Math.abs(both('load') - s.calls.mean) < 0.1);
  check(s);
  for (const [label, t] of Object.entries(s.sites)) console.log(label, t.shape, t.loaded.mean);
  const prep = sum([p.envelope.ms.total.mean, p.submission.ms.total.mean]);
  console.log({
    prep,
    counts: sum(Object.values(s.sites).map((v) => v.countIntervals.mean)),
    share: +((100 * s.total.mean) / prep).toFixed(1),
    validation: both('validate'),
    adoption: both('installOwned'),
    compare: both('verifyCompare'),
    prefix: both('verifyPrefix'),
    first: s.first,
    last: s.last,
  });
}
