import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (name) => JSON.parse(readFileSync(new URL(name + '.json', import.meta.url)));
export function check(name, seconds) {
  const d = read(name);
  assert.equal(d.cadenceMs, 400);
  assert.equal(d.durationSeconds, seconds);
  assert.equal(d.propagation.oneWayMs, 40);
  assert.equal(d.audits.length, 2);
  console.log(name, read(name + '-host'));
  for (const [i, a] of d.audits.entries()) {
    const r = d.directions[i],
      arr = d.arrival[i];
    assert.equal(r.keydowns, r.inputs);
    assert.equal(r.inputs, r.localAfterDrain);
    assert.equal(r.missingAfterDrain, 0);
    assert.equal(arr.all.count, r.inputs);
    assert.ok(a.observed - a.drained >= 45000);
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
    }
    const typing = a.reference.filter((t) => t.phase === 'writing');
    const s = a.slices.writing;
    console.log(arr.role, {
      cards: r.inputs,
      p95: arr.all.p95.total,
      triples: reached.reduce((n, t) => n + (t.timers?.triples ?? 0), 0),
      slices: s.holds.n,
      sliceMs: s.holds.total,
      rows: s.advanced.total,
      references: typing.length,
      queueStops: typing.filter((t) => t.outcome === 'queue').length,
      maxOverlap: Math.max(s.overlap.max, ...typing.map((t) => t.overlap ?? 0)),
      lateStops: a.reference.filter((t) => t.phase !== 'writing' && t.outcome !== 'complete')
        .length,
      unfinished: a.unfinished.length,
      successes: completed.map((t) => [
        +(t.equal - a.end).toFixed(1),
        t.hold,
        t.timers.checkpoints,
        t.timers.elapsed,
        t.overlap,
      ]),
    });
  }
  return d;
}
if (import.meta.main) {
  check('aufix30', 30);
  check('aufix120', 120);
}
