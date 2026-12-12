// Audit the retained aggregates. Read counts come from completed client flights,
// never by assuming that a selection, an HTTP request and progress are equivalent.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const read = (file) => JSON.parse(readFileSync(new URL(file + '.json', import.meta.url)));
const sum = (xs) => xs.reduce((a, b) => a + b, 0);
const samples = {};
let arrivals = 0;
for (const name of ['a1', 'b1', 'b2', 'a2']) {
  const report = read('rx' + name);
  assert.equal(report.durationSeconds, 120);
  assert.equal(report.cadenceMs, 400);
  assert.ok(read('rx' + name + '-host').elapsedMs >= 120000);
  assert.equal(report.arrival.length, 2);
  for (const [sender, row] of report.arrival.entries()) {
    const d = report.directions[sender],
      receiver = 'BA'[sender];
    assert.equal(row.role, 'AB'[sender]);
    assert.equal(d.inputs, d.keydowns);
    assert.equal(d.keydowns, row.all.count);
    assert.equal(d.missingAfterDrain, 0);
    for (const field of ['observed', 'localObserved'])
      assert.equal(sum(d.windows.map((w) => w[field])), row.all.count);
    arrivals += row.all.count;
    const {
      sources: s,
      reasons,
      unpaired,
      solo,
      paired,
      following,
      probesUsed,
      freshAfterEmpty,
    } = row.activity;
    const { peerWork: w } = row;
    assert.equal(s.self.turns + s.peer.turns + unpaired.transport, w.transports);
    assert.equal(
      s.self.turns + s.peer.turns + s.quiet.turns + s.tail.turns + unpaired.selected,
      w.self + sum(w.widths) + w.cached,
    );
    assert.equal(s.none.turns, 0);
    for (const b of [...Object.values(s), ...Object.values(reasons), solo, paired]) {
      for (const n of Object.values(b)) assert.ok(Number.isSafeInteger(n) && n >= 0);
      assert.equal(b.progress + b.empty + b.other, b.turns);
      assert.ok(b.progress <= b.positions && b.stored <= b.returned && b.returned <= b.probes);
    }
    for (const field of Object.keys(s.self)) {
      if (field === 'ms') continue;
      assert.equal(sum(Object.values(reasons).map((b) => b[field])), s.self[field]);
    }
    const repeat = reasons.recent.turns + reasons.fresh.turns;
    assert.equal(solo.turns + paired.turns + following.other, repeat);
    assert.equal(following.peer + following.quiet + following.tail, solo.turns + paired.turns);
    assert.equal(freshAfterEmpty.noHint + freshAfterEmpty.hint, solo.turns + paired.turns);
    assert.ok(probesUsed.progress + probesUsed.empty <= probesUsed.immediate);
    assert.ok(probesUsed.immediate <= s.self.stored && probesUsed.immediate <= s.quiet.turns);
    for (const key of ['singles', 'batches', 'primary', 'probes'])
      assert.equal(s.quiet[key] + s.tail[key], 0);
    // These are observations specific to the retained healthy two-device runs.
    // They need not hold in tests of lost replies, fallback or other workloads.
    for (const b of [s.peer, s.self]) {
      assert.equal(b.turns, b.singles + b.batches);
      assert.equal(b.turns, b.primary);
      assert.equal(b.other, 0);
    }
    assert.equal(s.peer.batches, 0);
    assert.equal(s.self.singles + s.self.probes, s.self.turns);
    assert.equal(s.self.empty, s.self.turns);
    assert.equal(s.self.decisions + reasons.pending.turns, 0);
    assert.equal(following.other, 0);
    assert.equal(probesUsed.progress, s.quiet.turns);
    const v = {
      dispatch: s.self.singles + s.self.batches + s.peer.singles + s.peer.batches,
      self: s.self.turns,
      peerProgress: s.peer.progress,
      peerEmpty: s.peer.empty,
      peerOther: s.peer.other,
      quiet: s.quiet.progress,
      tail: s.tail.progress,
      positions: s.peer.positions + s.quiet.positions + s.tail.positions,
      probes: s.self.probes,
      reused: probesUsed.progress,
      solo: solo.turns,
      paired: paired.turns,
      soloMs: solo.ms,
    };
    samples[name + receiver] = v;
    console.log(name, receiver, ...Object.values(v));
  }
}
console.log('arrivals', arrivals);
for (const id of ['A', 'B']) {
  for (const key of Object.keys(samples.a1A)) {
    const delta = [1, 2].map((n) => samples['b' + n + id][key] - samples['a' + n + id][key]);
    console.log(id, key, ...delta, sum(delta) / 2);
  }
}

for (const [arm, expected] of [
  ['a', [1379, 617, 377, 385]],
  ['b', [1616, 653, 480, 483]],
]) {
  const total = (key) => sum(['1A', '1B', '2A', '2B'].map((k) => samples[arm + k][key]));
  assert.deepEqual(['dispatch', 'peerProgress', 'peerEmpty', 'self'].map(total), expected);
  if (arm === 'b')
    assert.deepEqual(
      ['solo', 'paired', 'soloMs', 'probes', 'reused'].map(total),
      [333, 140, 13585, 146, 114],
    );
}
assert.equal(arrivals, 2392);
