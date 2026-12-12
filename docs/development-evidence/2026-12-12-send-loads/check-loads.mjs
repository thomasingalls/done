import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (name) => JSON.parse(readFileSync(new URL(name + '.json', import.meta.url)));
const sum = (list) => list.reduce((a, b) => a + b, 0);
const avg = (list) => sum(list) / list.length;
const near = (x, y, tolerance) => assert.ok(Math.abs(x - y) <= tolerance, `${x} vs ${y}`);
const ms = (o, k) => o[k]?.mean ?? 0;
const table = [];
for (const name of ['flfour', 'flonefour']) {
  const sequence = read(name);
  assert.equal(sequence.map((r) => r.arm).join(''), 'abba');
  for (const { position, arm, timings: t, loads } of sequence) {
    assert.equal(position, 1003);
    const combined = name === 'flonefour' && arm === 'b';
    assert.equal(t.loads, combined ? 16 : 17);
    assert.equal(t.warm, t.loads);
    assert.equal(t.authorityChecks, 11);
    assert.equal(loads.length, t.loads);
    assert.equal(loads.filter((x) => x.operation === 'opPrepareEnvelope').length, combined ? 6 : 7);
    assert.equal(loads.filter((x) => x.operation === 'opPrepareSubmission').length, 3);
  }
  const time = sequence.map(({ timings: t }) => t.sendStep - t.sendNetwork);
  console.log(
    name,
    'local ms',
    time.map((n) => +n.toFixed(1)),
    'paired change',
    [time[1] - time[0], time[2] - time[3]].map((n) => +n.toFixed(1)),
  );
}
const names = ['flref1', 'flbit1', 'flone1', 'flone2', 'flbit2', 'flref2'];
for (const name of names) {
  const first = name.startsWith('flref'),
    combined = name.startsWith('flone');
  const run = read(name),
    host = read(name + '-host');
  assert.equal(run.durationSeconds, 120);
  assert.equal(run.cadenceMs, 400);
  assert.ok(host.elapsedMs >= 120000);
  assert.equal(run.propagation.oneWayMs, 40);
  for (const d of [run.propagation.incoming, run.propagation.outgoing])
    assert.ok(d.n > 0 && d.minMs > 0 && d.meanMs >= 38 && d.maxMs >= d.meanMs);
  assert.equal(run.arrival.length, 2);
  for (const [i, r] of run.arrival.entries()) {
    const d = run.directions[i],
      a = r.all,
      p = r.preparation,
      e = p.envelope,
      s = p.submission;
    assert.equal(r.role, 'AB'[i]);
    for (const n of [d.inputs, d.keydowns, d.localAfterDrain, sum(r.windows.map((w) => w.count))])
      assert.equal(n, a.count);
    assert.equal(d.missingAfterDrain, 0);
    assert.equal(d.afterWindow + sum(d.windows.map((w) => w.submitted)), d.keydowns);
    for (const w of d.windows) {
      assert.equal(w.localObserved, w.submitted);
      assert.equal(w.observed, w.submitted);
    }
    assert.equal(p.slowCount, Math.ceil(a.count * 0.05));
    assert.equal(r.pickup.slowArrival.count, p.slowCount);
    assert.ok(p.accepted >= a.uploads);
    assert.equal(p.accepted, a.productiveTurns.send.count);
    assert.equal(p.accepted, e.n);
    assert.equal(p.accepted, s.n);
    for (const op of [e, s]) {
      const envelope = op === e,
        loads = envelope ? (combined ? 6 : 7) : 3;
      for (const field of [
        'load',
        'shape',
        'audit',
        'validate',
        'project',
        first ? 'hint' : 'flagRead',
      ]) {
        assert.equal(op.counts[field].mean, loads);
        assert.equal(op.counts[field].p95, loads);
      }
      assert.equal(op.counts[first ? 'flagRead' : 'hint'], undefined);
      assert.equal(op.counts.authority.mean, envelope ? 4 : 3);
      assert.equal(op.counts.counter.mean, envelope ? 9 : 4);
      near(op.counts.verifyCompare.mean + op.counts.verifyPrefix.mean, loads, 0.02);
      near(op.counts.installOwned.mean, op.counts.verifyPrefix.mean, 0.02);
      for (const k of ['reserveWrite', 'localSeal', 'commitWrite', 'witness'])
        assert.equal(op.calls[k].mean, envelope ? 3 : 1);
      const intervals = sum(
        Object.entries(op.ms)
          .filter(([k]) => k !== 'total')
          .map(([, v]) => v.mean),
      );
      near(intervals, op.ms.total.mean, 0.16);
    }
    assert.equal(ms(e.calls, 'initialCheck'), combined ? 0 : 1);
    assert.equal(e.calls.publication.mean, 3);
    assert.equal(s.calls.proposal.mean, 1);
    for (const [key, val] of [
      ['envelope', 'opPrepareEnvelope'],
      ['submission', 'opPrepareSubmission'],
    ]) {
      near(p.duringPickup[key] ?? 0, r.pickup.slowArrival.stageMean[val] ?? 0, 2);
    }
    const inner = (k) => ms(e.nested, k) + ms(s.nested, k);
    table.push({
      name,
      role: r.role,
      cards: a.count,
      accepted: p.accepted,
      other: p.other.n,
      loads: innerCount('load'),
      prep: e.ms.total.mean + s.ms.total.mean,
      env: e.ms.total.mean,
      sub: s.ms.total.mean,
      read: inner('load'),
      hint: inner('hint') + inner('flagRead'),
      install: inner('installOwned'),
      compare: inner('verifyCompare') + inner('verifyPrefix'),
      shape: inner('shape'),
      select: e.ms.selection.mean,
      open: ms(e.ms, 'initialView') + ms(e.ms, 'initialCheck'),
      p50: a.p50.total,
      p95: a.p95.total,
      slowWriter: (p.beforeSubmit.envelope ?? 0) + (p.beforeSubmit.submission ?? 0),
      slowPeer: (p.duringPickup.envelope ?? 0) + (p.duringPickup.submission ?? 0),
    });
    function innerCount(k) {
      return ms(e.counts, k) + ms(s.counts, k);
    }
  }
}
console.log(
  'Cards',
  sum(table.map((t) => t.cards)),
  'accepted positions',
  sum(table.map((t) => t.accepted)),
);
console.table(
  table.map((t) => [
    t.name,
    t.role,
    t.cards,
    t.accepted,
    t.loads,
    +t.prep.toFixed(1),
    t.p50,
    t.p95,
  ]),
);
for (const name of ['flref', 'flbit', 'flone'])
  for (const role of ['A', 'B']) {
    const pair = table.filter((t) => t.name.startsWith(name) && t.role === role);
    assert.equal(pair.length, 2);
    console.log(
      name,
      role,
      Object.keys(table[0])
        .slice(5)
        .map((k) => k + '=' + avg(pair.map((t) => t[k])).toFixed(2))
        .join(' '),
    );
  }
