import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (file) => JSON.parse(readFileSync(new URL(file + '.json', import.meta.url)));
const sum = (values) => values.reduce((a, b) => a + b, 0);
const near = (x, y, tolerance) => assert.ok(Math.abs(x - y) <= tolerance, x + ' vs ' + y);
const round = (x) => Math.round(x * 100) / 100;
const queue = (r) =>
  round(
    sum(
      Object.entries(r)
        .filter(([k]) => k === 'queueOther' || k.startsWith('behind-'))
        .map(([, v]) => v),
    ),
  );
const rows = [];
for (const trial of ['rsopt1', 'rsstd1', 'rsstd2', 'rsopt2']) {
  const run = read(trial),
    host = read(trial + '-host');
  assert.equal(run.durationSeconds, 120);
  assert.equal(run.cadenceMs, 400);
  assert.equal(run.propagation.oneWayMs, 40);
  assert.equal(run.arrival.length, 2);
  assert.ok(host.elapsedMs >= 120000);
  console.log(
    trial,
    'host',
    host.busyPct,
    'delays',
    ...[run.propagation.outgoing, run.propagation.incoming].map((d) => round(d.meanMs)),
  );
  for (const [i, r] of run.arrival.entries()) {
    const d = run.directions[i],
      a = r.all,
      p = r.preparation,
      s = r.status,
      f = s.first;
    assert.equal(r.role, 'AB'[i]);
    for (const n of [d.inputs, d.keydowns, d.localAfterDrain, sum(r.windows.map((w) => w.count))])
      assert.equal(n, a.count);
    assert.equal(d.afterWindow + sum(d.windows.map((w) => w.submitted)), d.keydowns);
    assert.equal(d.missingAfterDrain, 0);
    for (const w of d.windows) {
      assert.equal(w.observed, w.submitted);
      assert.equal(w.localObserved, w.submitted);
    }
    assert.equal(p.accepted, a.productiveTurns.send.count);
    for (const op of [p.envelope, p.submission]) {
      assert.equal(op.n, p.accepted);
      const envelope = op === p.envelope;
      assert.equal(op.counts.load.mean, envelope ? 7 : 3);
      assert.equal(op.counts.authority.mean, envelope ? 4 : 3);
    }
    assert.ok(f.n > 0);
    assert.equal(f.n, s.sweep.n);
    assert.equal(s.allCards.n, a.count);
    assert.equal(s.slowCards.n, a.slowestFivePercent);
    for (const row of [s.sweep, f, s.later, s.after, s.allCards, s.slowCards]) {
      if (!row.n) continue;
      assert.ok(row.max >= row.p95 && row.max >= row.mean);
      for (const [name, value] of [
        ['stageMean', row.mean],
        ['atMax', row.max],
      ]) {
        const durations = Object.values(row[name]);
        assert.ok(durations.every((t) => t >= 0));
        near(sum(durations), value, (durations.length + 1) * 0.0051);
      }
    }
    near(s.slowCards.mean, r.pickup.slowArrival.stageMean.sweep ?? 0, 0.056);
    near(s.allCards.mean, r.pickup.all.stageMean.sweep ?? 0, 0.056);
    near(r.pickup.slowArrival.elapsed.mean, a.slowMean.commitToPage, 1);
    const inner = (k) => round(p.envelope.nested[k].mean + p.submission.nested[k].mean);
    const first = f.stageMean,
      slow = a.slowMean,
      stages = r.pickup.slowArrival.stageMean;
    rows.push({
      trial,
      from: r.role,
      cards: a.count,
      uploads: p.accepted,
      n: f.n,
      full: s.full,
      mean: f.mean,
      p95: f.p95,
      max: f.max,
      queue: queue(first),
      auth: first.authority,
      shape: first.shape,
      audit: first.audit,
      check: first.validate,
      atMaxQueue: queue(f.atMax),
      atMaxCheck: f.atMax.validate,
      later: s.later.n,
      after: s.after.n,
      all: s.allCards.mean,
      slow: s.slowCards.mean,
      pickup: slow.commitToPage,
      busy: slow.peerSending,
      preparing: round((stages.opPrepareEnvelope ?? 0) + (stages.opPrepareSubmission ?? 0)),
      inFlight: r.pickup.slowArrival.otherMeans.sendInFlight,
      ties: r.pickup.slowArrival.otherMeans.bothDueMs,
      self: stages.self ?? 0,
      adopt: inner('installOwned'),
      prep: round(p.envelope.ms.total.mean + p.submission.ms.total.mean),
      median: a.p50.total,
      arrival: a.p95.total,
    });
  }
}
const total = (key, list = rows) => sum(list.map((r) => r[key]));
console.log(
  'Totals',
  Object.fromEntries(['cards', 'uploads', 'n', 'later', 'after', 'full'].map((k) => [k, total(k)])),
);
for (const group of [
  [
    'trial',
    'from',
    'cards',
    'uploads',
    'n',
    'mean',
    'p95',
    'max',
    'queue',
    'auth',
    'shape',
    'audit',
    'check',
    'atMaxQueue',
    'atMaxCheck',
  ],
  [
    'trial',
    'from',
    'all',
    'slow',
    'pickup',
    'busy',
    'inFlight',
    'ties',
    'preparing',
    'self',
    'adopt',
    'prep',
    'median',
    'arrival',
  ],
]) {
  console.table(rows.map((r) => Object.fromEntries(group.map((k) => [k, r[k]]))));
}
for (const from of ['A', 'B']) {
  const list = rows.filter((r) => r.from === from);
  const weighted = (k) => round(sum(list.map((r) => r.n * r[k])) / total('n', list));
  console.log(
    from,
    'initial calls',
    total('n', list),
    Object.fromEntries(
      ['mean', 'queue', 'auth', 'shape', 'audit', 'check'].map((k) => [k, weighted(k)]),
    ),
  );
  for (const prefix of ['rsstd', 'rsopt']) {
    const arm = list.filter((r) => r.trial.startsWith(prefix));
    assert.equal(arm.length, 2);
    console.log(
      from,
      prefix,
      Object.fromEntries(
        [
          'adopt',
          'prep',
          'median',
          'arrival',
          'slow',
          'pickup',
          'busy',
          'inFlight',
          'ties',
          'preparing',
          'self',
        ].map((k) => [k, round(total(k, arm) / 2)]),
      ),
    );
  }
}
