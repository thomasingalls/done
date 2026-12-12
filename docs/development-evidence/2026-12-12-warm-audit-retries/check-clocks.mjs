import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (name) => JSON.parse(readFileSync(new URL(name + '.json', import.meta.url)));
const sum = (rows, key) => Math.round(rows.reduce((n, r) => n + r[key], 0) * 100) / 100;
for (const name of ['autimers', 'auclock', 'auclocklong', 'auagain']) {
  const d = read(name);
  assert.equal(d.cadenceMs, 400);
  assert.equal(d.durationSeconds, name === 'auclocklong' ? 120 : 30);
  assert.equal(d.propagation.oneWayMs, 40);
  assert.equal(d.audits.length, 2);
  const timers = [];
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
    for (const [j, t] of reached.entries()) {
      const replay = a.replays[j];
      assert.ok(
        replay.at >= t.at + t.beforeVerify - 0.01 && replay.at + replay.ms <= t.released + 0.01,
      );
      if (t.equal !== undefined) {
        assert.ok(replay.complete && t.timers.finished);
        assert.equal(t.outcome, 'complete');
      }
    }
    const typing = a.reference.filter((t) => t.phase === 'writing');
    const quiet = a.reference.filter((t) => t.phase === 'quiet');
    const settled = quiet.flatMap((t) => (t.timers ? [t.timers] : []));
    for (const t of settled) {
      assert.ok(t.longest <= t.triples && t.triples <= t.checkpoints);
      assert.ok(t.waiting <= t.elapsed + 0.1);
      assert.equal(sum(t.layers, 2), t.waiting);
    }
    timers.push(...settled);
    const s = a.slices.writing;
    console.log(
      arr.role,
      r.inputs,
      arr.all.p95.total,
      'typing slices,ms',
      s.holds.n,
      s.holds.total,
      'refs, interrupted',
      typing.length,
      typing.filter((t) => t.outcome === 'queue').length,
      'max overlap',
      Math.max(s.overlap.max, ...typing.map((t) => t.overlap ?? 0)),
      'quiet refs',
      quiet.map((t) => [
        t.outcome,
        t.hold,
        t.foreground,
        t.timers?.checkpoints,
        t.timers?.triples,
        t.timers?.longest,
        t.timers?.elapsed,
        t.timers?.waiting,
      ]),
      'ms to equality',
      a.reference.filter((t) => t.equal !== undefined).map((t) => +(t.equal - a.end).toFixed(1)),
      'unfinished',
      a.unfinished.map((t) => t.last),
    );
  }
  console.log(
    'quiet inspection sum',
    Object.fromEntries(
      ['checkpoints', 'triples', 'elapsed', 'waiting'].map((k) => [k, sum(timers, k)]),
    ),
  );
}
