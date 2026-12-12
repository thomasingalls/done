import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const read = (name) => JSON.parse(readFileSync(new URL(name + '.json', import.meta.url)));
const sum = (vs) => Math.round(vs.reduce((x, y) => x + y, 0) * 100) / 100;
const total = (a, k) => sum(a.map((r) => r[k] ?? 0));
const max = (a, k) => Math.max(0, ...a.map((r) => r[k] ?? 0));
const by = (a, kind) => a.filter((r) => r.phase === kind);
for (const name of ['audit1', 'audit2']) {
  const data = read(name),
    host = read(name + '-host');
  assert.equal(data.cadenceMs, 400);
  assert.equal(data.durationSeconds, 120);
  assert.equal(data.propagation.oneWayMs, 40);
  console.log(name, host.busyPct, host.elapsedMs);
  for (const [i, a] of data.audits.entries()) {
    const r = data.directions[i],
      arr = data.arrival[i];
    assert.equal(r.keydowns, r.inputs);
    assert.equal(r.inputs, r.localAfterDrain);
    assert.equal(r.missingAfterDrain, 0);
    assert.equal(arr.all.count, r.inputs);
    assert.ok(a.observed - a.drained >= 45000);
    assert.equal(a.turns, a.reference.length + sum(Object.values(a.slices).map((s) => s.holds.n)));
    const verified = a.reference.filter((v) => v.beforeVerify !== undefined);
    assert.equal(verified.length, a.replays.length);
    for (const [j, t] of verified.entries()) {
      const replay = a.replays[j];
      assert.ok(
        replay.at >= t.at + t.beforeVerify - 0.01 && replay.at + replay.ms <= t.released + 0.01,
      );
      if (t.equal !== undefined) assert.ok(replay.complete);
    }
    const ends = a.passes.filter((p) => p.background);
    for (const t of a.reference) {
      assert.ok(
        ends.some((p) => p.at >= t.at && p.at <= t.released && p.targetAtStart === t.target),
      );
    }
    console.log(
      arr.role,
      r.inputs,
      arr.all.p95.total,
      'end,drain,observed',
      a.end,
      a.drained,
      a.observed,
      'passes',
      a.passes.length,
      ends.length,
      'in flight',
      a.unfinished,
    );
    for (const phase of ['writing', 'draining', 'quiet']) {
      const rows = by(a.reference, phase);
      const s = a.slices[phase],
        f = rows.filter((v) => v.outcome === 'queue');
      console.log(
        phase,
        'turns',
        s.holds.n + rows.length,
        'forced',
        s.forced + rows.filter((r) => r.forced).length,
        'ordinary slices',
        s.holds.total,
        s.advanced.total,
        s.outcomes,
        'refs',
        rows.length,
        f.length,
        'ms',
        total(rows, 'hold'),
        'disk',
        rows.filter((r) => r.readRows).length,
        total(rows, 'readRows'),
        'verify',
        rows.filter((v) => v.beforeVerify !== undefined).length,
        sum(rows.map((r) => r.durations.verify ?? 0)),
        'max',
        max(rows, 'hold'),
        'overlap',
        sum([s.overlap.total, total(rows, 'overlap')]),
        Math.max(s.overlap.max, max(rows, 'overlap')),
        'input',
        s.local.n + rows.filter((v) => v.inputOverlap !== undefined).length,
      );
    }
    console.log(
      'verified equality',
      a.reference.filter((v) => v.equal !== undefined).map((v) => v.equal - a.end),
    );
  }
}
