import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (file) => JSON.parse(readFileSync(new URL(file + '.json', import.meta.url)));
const sum = (rows, key) => rows.reduce((total, row) => total + row[key], 0);
const rounded = (n) => Math.round(n * 100) / 100;
const count = read('walk-count');
assert.equal(count.length, 1);
const [{ walks, position }] = count;
assert.equal(position, 1003);
assert.equal(walks.length, 6);
for (const w of walks) {
  assert.ok(w.shared <= Math.min(w.kept, w.previous));
  assert.equal(w.views, 0);
  assert.equal(w.erased, 0);
  assert.equal(w.bytes, 0);
}
const previous = sum(walks, 'previous'),
  shared = sum(walks, 'shared');
console.log({ previous, shared, previousOnly: previous - shared, kept: sum(walks, 'kept') });

const after = read('walk-after');
assert.equal(after.length, 1);
assert.equal(after[0].position, position);
assert.deepEqual(
  after[0].walks,
  walks.map(({ operation, kept, previous, shared, protectedBuffers, erased, bytes }) => ({
    operation,
    kept,
    previousOnly: previous - shared,
    protectedBuffers,
    erased,
    bytes,
  })),
);
const fixed = read('walkfour');
assert.equal(fixed.map((r) => r.arm).join(''), 'abba');
for (const row of fixed) {
  assert.equal(row.position, position);
  const t = row.timings;
  assert.equal(t.prefixes, walks.length);
  assert.equal(t.loads, 17);
  assert.equal(t.warm, t.loads);
  assert.equal(t.authorityChecks, 11);
  console.log(row.arm, 'local', rounded(t.sendStep - t.sendNetwork), 'adopt', t.installOwned);
}

const rows = [];
for (const trial of ['owbase1', 'owshared1', 'owshared2', 'owbase2']) {
  const run = read(trial),
    host = read(trial + '-host');
  assert.equal(run.durationSeconds, 120);
  assert.equal(run.cadenceMs, 400);
  assert.equal(run.propagation.oneWayMs, 40);
  assert.equal(run.arrival.length, 2);
  assert.ok(host.elapsedMs >= 120000);
  const { outgoing, incoming } = run.propagation;
  for (const delay of [outgoing, incoming]) {
    assert.ok(delay.n > 0 && delay.meanMs >= 38 && delay.minMs > 0);
  }
  console.log(
    trial,
    'host',
    host.busyPct,
    'delays',
    rounded(outgoing.meanMs),
    rounded(incoming.meanMs),
  );
  for (const [i, writer] of run.arrival.entries()) {
    const d = run.directions[i],
      a = writer.all,
      p = writer.preparation;
    assert.equal(writer.role, 'AB'[i]);
    for (const n of [d.inputs, d.keydowns, d.localAfterDrain, sum(writer.windows, 'count')])
      assert.equal(n, a.count);
    assert.equal(d.afterWindow + sum(d.windows, 'submitted'), d.keydowns);
    assert.equal(d.missingAfterDrain, 0);
    for (const w of d.windows) {
      assert.equal(w.observed, w.submitted);
      assert.equal(w.localObserved, w.submitted);
    }
    assert.equal(p.accepted, a.productiveTurns.send.count);
    for (const op of [p.envelope, p.submission]) {
      assert.equal(op.n, p.accepted);
      const env = op === p.envelope;
      for (const field of ['load', 'shape', 'audit', 'validate', 'project', 'flagRead']) {
        assert.equal(op.counts[field].mean, env ? 7 : 3);
      }
      assert.equal(op.counts.authority.mean, env ? 4 : 3);
      for (const step of ['reserveWrite', 'localSeal', 'commitWrite', 'witness'])
        assert.equal(op.calls[step].mean, env ? 3 : 1);
      const { protect, retire, installOwned, verifyPrefix } = op.counts;
      for (const n of [protect, retire, installOwned]) assert.deepEqual(n, verifyPrefix);
      const ms = op.nested;
      assert.ok(ms.protect.mean + ms.retire.mean <= ms.installOwned.mean + 0.02);
    }
    assert.equal(p.envelope.calls.publication.mean, 3);
    assert.equal(p.submission.calls.proposal.mean, 1);
    const inner = (k) => rounded(p.envelope.nested[k].mean + p.submission.nested[k].mean);
    rows.push({
      trial,
      role: writer.role,
      cards: a.count,
      accepted: p.accepted,
      installs: rounded(
        p.envelope.counts.installOwned.mean + p.submission.counts.installOwned.mean,
      ),
      protect: inner('protect'),
      retire: inner('retire'),
      adopt: inner('installOwned'),
      prepare: rounded(p.envelope.ms.total.mean + p.submission.ms.total.mean),
      p50: a.p50.total,
      p95: a.p95.total,
    });
  }
}
console.table(rows);
console.log('Cards', sum(rows, 'cards'), 'accepted positions', sum(rows, 'accepted'));
for (const name of ['owbase', 'owshared']) {
  for (const role of ['A', 'B']) {
    const pair = rows.filter((r) => r.trial.startsWith(name) && r.role === role);
    assert.equal(pair.length, 2);
    console.log(
      name,
      role,
      Object.keys(pair[0])
        .slice(4)
        .map((k) => k + '=' + rounded(sum(pair, k) / 2))
        .join(' '),
    );
  }
}

for (const trial of ['owbase1', 'owshared1', 'owshared2', 'owbase2']) {
  const b = read(trial).arrival[1];
  const slow = b.all.slowMean,
    detail = b.pickup.slowArrival;
  assert.equal(detail.count, 15);
  assert.equal(detail.count, b.all.slowestFivePercent);
  assert.ok(Math.abs(detail.elapsed.mean - slow.commitToPage) < 1);
  console.log(
    trial,
    'slow B to A',
    slow.enterToSubmit,
    slow.submitToCommit,
    slow.commitToPage,
    slow.pageToDurable,
    slow.durableToDOM,
    slow.total,
    'overlap',
    slow.peerSending,
    detail.stageMean.sweep,
  );
}
