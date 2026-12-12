// Run from the evidence directory or the mirrored packet.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const read = (file) => JSON.parse(readFileSync(new URL(file + '.json', import.meta.url)));
const sum = (arr) => arr.reduce((a, b) => a + b, 0);
const near = (a, b, tolerance) => assert.ok(Math.abs(a - b) <= tolerance, `${a} vs ${b}`);
const ms = (p, k) => p[k]?.mean ?? 0;
const shown = [
  'shape',
  'audit',
  'project',
  'verifyPrefix',
  'verifyCompare',
  'installOwned',
  'extended',
  'protect',
  'retire',
];
export function check(name, seconds = 120) {
  const x = read(name),
    host = read(name + '-host');
  assert.equal(x.cadenceMs, 400);
  assert.equal(x.durationSeconds, seconds);
  assert.ok(host.elapsedMs >= seconds * 1000);
  assert.equal(x.propagation.oneWayMs, 40);
  for (const link of [x.propagation.incoming, x.propagation.outgoing])
    assert.ok(
      link.n > 0 &&
        link.minMs > 0 &&
        link.minMs <= link.meanMs &&
        link.meanMs <= link.maxMs &&
        link.meanMs >= 38,
    );
  assert.equal(x.arrival.length, 2);
  return x.arrival.map((row, i) => {
    const d = x.directions[i],
      a = row.all,
      p = row.preparation;
    assert.equal(row.role, 'AB'[i]);
    for (const n of [d.inputs, d.keydowns, d.localAfterDrain, sum(row.windows.map((w) => w.count))])
      assert.equal(n, a.count);
    assert.equal(d.missingAfterDrain, 0);
    assert.equal(sum(d.windows.map((w) => w.submitted)) + d.afterWindow, a.count);
    for (const w of d.windows) {
      assert.equal(w.localObserved, w.submitted);
      assert.equal(w.observed, w.submitted);
    }
    assert.equal(p.slowCount, Math.ceil(a.count * 0.05));
    assert.equal(p.slowCount, row.pickup.slowArrival.count);
    assert.ok(p.accepted >= a.uploads);
    const n = p.accepted;
    assert.equal(n, a.productiveTurns.send.count);
    assert.equal(n, p.envelope.n);
    assert.equal(n, p.submission.n);
    const e = p.envelope,
      s = p.submission;
    for (const op of [e, s]) {
      const envelope = op === e;
      const loads = envelope ? 7 : 3;
      const writes = envelope ? 3 : 1;
      for (const field of ['shape', 'audit', 'project', 'load', 'validate'])
        assert.equal(op.counts[field].mean, loads);
      assert.equal(op.counts.counter.mean, envelope ? 9 : 4);
      assert.equal(op.counts.authority.mean, envelope ? 4 : 3);
      near(op.counts.verifyCompare.mean + op.counts.verifyPrefix.mean, loads, 0.02);
      near(op.counts.verifyPrefix.mean, op.counts.installOwned.mean, 0.02);
      for (const field of ['localSeal', 'reserveWrite', 'commitWrite', 'witness'])
        assert.equal(op.calls[field].mean, writes);
      near(
        sum(
          Object.entries(op.ms)
            .filter(([k]) => k !== 'total')
            .map(([, v]) => v.mean),
        ),
        op.ms.total.mean,
        0.16,
      );
      for (const [key, { mean }] of Object.entries(op.nested)) {
        near(
          sum(
            Object.entries(op.detail)
              .filter(([k]) => k.endsWith('_' + key))
              .map(([, v]) => v.mean),
          ),
          mean,
          0.08,
        );
      }
      if (seconds === 60) {
        assert.equal(op.counts.hint.mean, loads);
        for (const tag of ['protect', 'retire'])
          assert.equal(op.counts[tag].mean, op.counts.installOwned.mean);
        near(ms(op.nested, 'protect') + ms(op.nested, 'retire'), op.nested.installOwned.mean, 0.2);
      } else assert.equal(op.counts.hint, undefined);
    }
    assert.equal(s.calls.proposal.mean, 1);
    const before = p.beforeSubmit,
      during = p.duringPickup;
    for (const op of ['envelope', 'submission']) {
      for (const group of [before, during]) {
        const steps = Object.entries(group).filter(([k]) => k.startsWith(op + '.'));
        near(sum(steps.map(([, v]) => v)), group[op] ?? 0, 0.15);
      }
      const elapsed =
        row.pickup.slowArrival.stageMean[
          op === 'envelope' ? 'opPrepareEnvelope' : 'opPrepareSubmission'
        ];
      near(during[op] ?? 0, elapsed ?? 0, 2);
    }
    const total = (k) => ms(e.nested, k) + ms(s.nested, k);
    return {
      trial: name,
      role: row.role,
      inputs: a.count,
      marked: a.uploads,
      accepted: n,
      productive: a.productiveTurns.send.count,
      envelopes: e.n,
      submissions: s.n,
      other: p.other.n,
      envelope: e.ms.total.mean,
      submission: s.ms.total.mean,
      selection: e.ms.selection.mean,
      load: total('load'),
      validate: total('validate'),
      ...Object.fromEntries(
        shown
          .filter((k) => seconds === 60 || !['protect', 'retire'].includes(k))
          .map((k) => [k, total(k)]),
      ),
      ...(seconds === 60 ? { hint: total('hint') } : {}),
      slowEnter: a.slowMean.enterToSubmit,
      slowPrep: (before.envelope ?? 0) + (before.submission ?? 0),
      slowPickup: a.slowMean.commitToPage,
      peerPrep: (during.envelope ?? 0) + (during.submission ?? 0),
      p95: a.p95.total,
    };
  });
}
const trials = ['preps1', 'prepe1', 'prepe2', 'preps2'];
const rows = trials.flatMap((name) => check(name));
const count = (k) => sum(rows.map((r) => r[k]));
console.log(
  'Cards',
  count('inputs'),
  'positions containing those cards',
  count('marked'),
  'service acceptances',
  count('accepted'),
);
console.log('Each row reports one writer. Overlaps in peerPrep use the opposite writer.');
for (const row of rows)
  console.log(JSON.stringify(row, (_, v) => (typeof v === 'number' ? +v.toFixed(2) : v)));

console.log('Supplemental 60-second run, excluded from the four comparisons');
for (const row of check('preph1', 60))
  console.log(JSON.stringify(row, (_, v) => (typeof v === 'number' ? +v.toFixed(2) : v)));
