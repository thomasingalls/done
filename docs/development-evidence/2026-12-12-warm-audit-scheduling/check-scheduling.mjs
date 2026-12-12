import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (name) => JSON.parse(readFileSync(new URL(name + '.json', import.meta.url)));
const sum = (rs, key) => +rs.reduce((s, r) => s + (r[key] ?? 0), 0).toFixed(2);
const maximum = (rs, key) => rs.reduce((m, r) => Math.max(m, r[key] ?? 0), 0);

function inspect(name) {
  const d = read(name);
  assert.equal(d.cadenceMs, 400);
  assert.equal(d.durationSeconds, 120);
  assert.equal(d.propagation.oneWayMs, 40);
  assert.equal(d.audits.length, 2);
  console.log(name, read(name + '-host'));
  return d.audits.map((a, i) => {
    const direction = d.directions[i],
      arrival = d.arrival[i];
    assert.equal(direction.keydowns, direction.inputs);
    assert.equal(direction.inputs, direction.localAfterDrain);
    assert.equal(direction.missingAfterDrain, 0);
    assert.equal(arrival.all.count, direction.inputs);
    assert.ok(a.observed - a.drained >= 45000);
    assert.equal(a.unfinished.length, 0);
    const reached = a.reference.filter((t) => t.beforeVerify !== undefined);
    assert.equal(reached.length, a.replays.length);
    const completed = a.reference.filter((t) => t.equal !== undefined);
    assert.ok(completed.length > 0);
    for (const t of completed) {
      const replay = a.replays[reached.indexOf(t)];
      assert.ok(replay.complete && t.timers.finished);
      assert.ok(
        replay.at >= t.at + t.beforeVerify - 0.01 && replay.at + replay.ms <= t.equal + 0.01,
      );
      assert.equal(t.outcome, 'complete');
      assert.equal(t.reused, true);
      assert.ok(t.durations.authority !== undefined && t.durations.disk !== undefined);
    }
    const s = a.slices.writing,
      refs = a.reference.filter((t) => t.phase === 'writing');
    const passes = a.passes.filter((p) => p.at < a.end);
    const interior = refs.filter((t) => t.cursor + t.advanced < t.target);
    for (const r of interior) {
      assert.ok(!r.scan.due && !r.scan.reduced);
      assert.ok(r.durations.checked !== undefined && r.durations.mac !== undefined);
      assert.ok(passes.some((p) => p.at <= r.at));
    }
    const { envelope, submission } = arrival.preparation;
    assert.equal(envelope.n, submission.n);
    assert.equal(s.scan.due.jobs, 0);
    assert.equal(s.scan.semanticOnly.jobs, s.holds.n);
    assert.ok(refs.every((t) => t.forced && !t.scan.due && t.pressure[1] >= 1024));
    assert.equal(
      a.turns,
      a.reference.length + Object.values(a.slices).reduce((n, t) => n + t.holds.n, 0),
    );
    const allHolds =
      Object.values(a.slices).reduce((s, t) => s + t.holds.total, 0) + sum(a.reference, 'hold');
    const stats = {
      role: arrival.role,
      cards: direction.inputs,
      p95: arrival.all.p95.total,
      pairs: envelope.n,
      shapeReads: [envelope.counts.shape.mean, submission.counts.shape.mean],
      meanShapeMs: +(envelope.nested.shape.mean + submission.nested.shape.mean).toFixed(2),
      firstPhysicalOnly: s.scan.first,
      lastStage: s.last,
      backgroundOutcomes: s.outcomes,
      physicalOnly: s.holds.n,
      physicalOnlyMs: s.holds.total,
      physicalAdvance: s.advanced.total,
      references: refs.length,
      afterPartial: interior.length,
      queueStops: refs.filter((t) => t.outcome === 'queue').length,
      issuedReads: refs.filter((t) => t.durations.disk !== undefined).length,
      returnedReads: refs.filter((t) => t.readRows !== undefined).length,
      returnedRows: sum(refs, 'readRows'),
      referenceMs: sum(refs, 'hold'),
      totalMs: +(s.holds.total + sum(refs, 'hold')).toFixed(2),
      completePasses: passes.length,
      completePassBytes: sum(passes, 'bytes'),
      completedPassRows: sum(passes, 'rows'),
      bgRows: sum(refs, 'advanced') + s.advanced.total,
      maxOverlap: Math.max(s.overlap.max, maximum(refs, 'overlap')),
      localOverlap: Math.max(s.local.max, maximum(refs, 'inputOverlap')),
      fullWindowMs: +allHolds.toFixed(2),
      lateStops: a.reference.filter((t) => t.phase !== 'writing' && t.outcome !== 'complete')
        .length,
      equalityMs: completed.map((t) => +(t.equal - a.end).toFixed(2)),
      successfulHolds: completed.map((t) => t.hold),
      triples: reached.reduce((n, t) => n + (t.timers?.triples ?? 0), 0),
    };
    console.log(stats);
    return stats;
  });
}
const pair = ['sepbase120', 'sep120'].map(inspect);
for (let i = 0; i < 2; i++) {
  const [base, next] = pair.map((rs) => rs[i]);
  assert.equal(base.role, next.role);
  assert.equal(base.afterPartial, 0);
  assert.ok(next.afterPartial > 0);
  console.log(
    base.role,
    'background occupancy reduction during writing, %',
    +((1 - next.totalMs / base.totalMs) * 100).toFixed(2),
  );
}
