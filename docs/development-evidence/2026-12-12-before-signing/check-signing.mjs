// Audit the retained aggregates. Read counts come from completed client flights,
// never by assuming that a selection, an HTTP request and progress are equivalent.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const read = (file) => JSON.parse(readFileSync(new URL(file + '.json', import.meta.url)));
const sum = (xs) => xs.reduce((a, b) => a + b, 0);
const samples = {};
const totals = {};
const add = (arm, v) => {
  const t = (totals[arm] ??= {});
  for (const name of Object.keys(v)) t[name] = (t[name] ?? 0) + v[name];
};
let arrivals = 0;
const names = 'c1 l1 e1 e2 l2 c2 l3 e3 e4 l4'.split(' ');
let via = 0,
  same = 0,
  age = 0;
for (const name of names) {
  const report = read('sig' + name);
  assert.equal(report.durationSeconds, 120);
  assert.equal(report.cadenceMs, 400);
  assert.ok(read('sig' + name + '-host').elapsedMs >= 120000);
  assert.equal(report.arrival.length, 2);
  const link = report.propagation;
  assert.equal(link.oneWayMs, 40);
  for (const d of [link.incoming, link.outgoing]) {
    assert.ok(
      d.n > 0 && d.minMs > 0 && d.minMs <= d.meanMs && d.meanMs <= d.maxMs && d.meanMs >= 38,
    );
  }
  for (const [sender, row] of report.arrival.entries()) {
    const d = report.directions[sender],
      receiver = 'BA'[sender];
    assert.equal(row.role, 'AB'[sender]);
    assert.equal(d.inputs, d.keydowns);
    assert.equal(row.all.slowestFivePercent, Math.ceil(row.all.count * 0.05));
    assert.equal(row.pickup.slowArrival.count, row.all.slowestFivePercent);
    const p = row.all.slowMean;
    assert.ok(
      Math.abs(
        p.total -
          p.enterToSubmit -
          p.submitToCommit -
          p.commitToPage -
          p.pageToDurable -
          p.durableToDOM,
      ) <= 3,
    );
    assert.equal(d.keydowns, row.all.count);
    assert.equal(d.missingAfterDrain, 0);
    // The four wall-time bins stop at 120 s. Arrival's final bin and all
    // extend to drain. Reconcile all cards entered outside the fixed window.
    assert.equal(sum(row.windows.map((w) => w.count)), row.all.count);
    for (const w of d.windows) {
      assert.equal(w.localObserved, w.submitted);
      assert.equal(w.observed, w.submitted);
    }
    const outside = d.keydowns - sum(d.windows.map((w) => w.submitted));
    assert.equal(d.localAfterDrain, d.keydowns);
    assert.equal(outside, d.afterWindow);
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
    if (name.startsWith('c')) {
      assert.equal(reuse.turns, 0);
      assert.equal(guarded.unobserved, s.self.turns);
    } else {
      assert.equal(guarded.unobserved, 0);
      assert.ok(guarded.probe <= s.self.probes);
    }
    const { spans, maxAgeMs, unmarked } = row.activity.credit;
    assert.equal(spans.length, 9);
    assert.ok(spans.every((v) => Number.isSafeInteger(v) && v >= 0));
    assert.equal(unmarked, 0);
    assert.equal(sum(spans) + unmarked, reuse.turns);
    assert.ok(Number.isFinite(maxAgeMs) && maxAgeMs >= 0 && maxAgeMs < 5000);
    if (name[0] === 'e') {
      via += sum(spans.slice(1));
      same += spans[0];
      age = Math.max(age, maxAgeMs);
    }
    const sig = row.activity.signing;
    if (name[0] === 'e') {
      assert.equal(reuse.primary, 0);
      assert.equal(sig.skipped, reuse.turns);
      assert.equal(sig.checked, sum(Object.values(s).map((b) => b.turns)));
      assert.equal(sig.primary, sum(Object.values(s).map((b) => b.primary)));
      assert.equal(sig.probe, sum(Object.values(s).map((b) => b.probes)));
      assert.ok(sig.fallback <= s.self.turns);
    } else {
      assert.equal(reuse.primary, reuse.turns);
      assert.equal(sig.checked, 0);
    }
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
    samples[name + receiver] = v;
    add(name[0], {
      dispatch: v.dispatch,
      signed: v.prepared,
      skips: v.skipped,
      own: v.self,
      probes: v.probes,
      useful: v.useful,
      withProbes: guarded.probe,
      ageExpired: guarded.expired,
      advanced: guarded.advanced,
      peer: v.peerProgress,
      peerEmpty: v.peerEmpty,
      arrivals: row.all.count,
      boundary: unpaired.transport,
      fallback: sig.fallback,
      checked: sig.checked,
      skiptimes: reuse.ms,
    });
    console.log(name, receiver, ...Object.values(v));
  }
}
assert.equal(totals.e.skips, via + same);
assert.ok(via > 0 && totals.e.useful > 0);
console.log({ arrivals, via, same, age, totals });
for (const id of ['A', 'B']) {
  for (const key of Object.keys(samples.l1A)) {
    const delta = Array.from(
      { length: names.filter((n) => n[0] === 'e').length },
      (_, i) => i + 1,
    ).map((n) => samples['e' + n + id][key] - samples['l' + n + id][key]);
    console.log(id, key, ...delta, sum(delta) / delta.length);
  }
}
