// Audit the retained aggregates. Read counts come from completed client flights,
// never by assuming that a selection, an HTTP request and progress are equivalent.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const read = (file) => JSON.parse(readFileSync(new URL(file + '.json', import.meta.url)));
const sum = (xs) => xs.reduce((a, b) => a + b, 0);
const samples = {};
let arrivals = 0;
const names = ['a1', 'b1', 'b2r', 'a2r', 'b3', 'a3', 'a4', 'b4'];
for (const name of names) {
  const report = read('credit' + name);
  assert.equal(report.durationSeconds, 120);
  assert.equal(report.cadenceMs, 400);
  assert.ok(read('credit' + name + '-host').elapsedMs >= 120000);
  assert.equal(report.arrival.length, 2);
  for (const [sender, row] of report.arrival.entries()) {
    const d = report.directions[sender],
      receiver = 'BA'[sender];
    assert.equal(row.role, 'AB'[sender]);
    assert.equal(d.inputs, d.keydowns);
    assert.equal(d.keydowns, row.all.count);
    assert.equal(d.missingAfterDrain, 0);
    // The four wall-time bins stop at 120 s. Arrival's final bin and all
    // extend to drain. Keep the four missing local observations explicit.
    assert.equal(sum(row.windows.map((w) => w.count)), row.all.count);
    for (const w of d.windows) {
      assert.equal(w.localObserved, w.submitted);
      assert.equal(w.observed, w.submitted);
    }
    const outside = d.keydowns - sum(d.windows.map((w) => w.submitted));
    if (['a1', 'b1', 'b2r', 'a2r'].includes(name)) {
      assert.equal(outside, name.endsWith('2r') ? 1 : 0);
      if (outside)
        console.log(
          name,
          row.role,
          'local observation not retained outside the fixed window',
          outside,
        );
    } else {
      assert.equal(d.localAfterDrain, d.keydowns);
      assert.equal(outside, d.afterWindow);
    }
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
      s.self.turns +
        s.peer.turns +
        s.quiet.turns +
        s.tail.turns +
        s.reused.turns +
        unpaired.selected,
      w.self + sum(w.widths) + w.cached,
    );
    assert.equal(s.none.turns, 0);
    assert.equal(s.self.decisions, 0);
    assert.equal(s.self.empty, s.self.turns);
    assert.equal(s.peer.other + s.tail.other + s.quiet.other, 0);
    const reuse = s.reused;
    const guarded = row.activity.guarded;
    assert.equal(sum(Object.values(guarded)), s.self.turns);
    if (name.startsWith('a')) {
      assert.equal(reuse.turns, 0);
      assert.equal(guarded.unobserved, s.self.turns);
    } else {
      assert.equal(guarded.unobserved, 0);
      assert.ok(guarded.probe <= s.self.probes);
    }
    assert.equal(reuse.primary, reuse.turns);
    assert.equal(reuse.turns, reuse.other);
    for (const k of ['decisions', 'progress', 'empty', 'positions', 'probes', 'singles', 'batches'])
      assert.equal(reuse[k], 0);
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
    const v = {
      dispatch: s.self.singles + s.self.batches + s.peer.singles + s.peer.batches,
      prepared: sum(Object.values(s).map((b) => b.primary + b.probes)),
      skipped: reuse.turns,
      self: s.self.turns,
      peerProgress: s.peer.progress,
      peerEmpty: s.peer.empty,
      peerOther: s.peer.other,
      quiet: s.quiet.progress,
      tail: s.tail.progress,
      positions: s.peer.positions + s.quiet.positions + s.tail.positions,
      probes: s.self.probes,
      useful: probesUsed.progress,
      solo: solo.turns,
      paired: paired.turns,
      uploads: row.all.uploads,
      p50: row.all.p50.total,
      p95: row.all.p95.total,
    };
    samples[name.replace(/r$/, '') + receiver] = v;
    console.log(name, receiver, ...Object.values(v));
  }
}
console.log('arrivals', arrivals);
for (const id of ['A', 'B']) {
  for (const key of Object.keys(samples.a1A)) {
    const delta = Array.from({ length: names.length / 2 }, (_, i) => i + 1).map(
      (n) => samples['b' + n + id][key] - samples['a' + n + id][key],
    );
    console.log(id, key, ...delta, sum(delta) / delta.length);
  }
}
