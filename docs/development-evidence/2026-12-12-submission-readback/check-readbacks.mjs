import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (file) => JSON.parse(readFileSync(new URL(file + '.json', import.meta.url)));
const sum = (values) => values.reduce((a, b) => a + b, 0);
const names = ['rbstd1', 'rbopt1', 'rbopt2', 'rbstd2'];
const total = {
  cards: 0,
  reads: 0,
  over100: 0,
  over100WithoutReplay: 0,
  physical: 0,
  withReplay: 0,
};
for (const name of names) {
  const run = read(name),
    host = read(name + '-host');
  assert.equal(run.durationSeconds, 120);
  assert.equal(run.cadenceMs, 400);
  assert.equal(run.propagation.oneWayMs, 40);
  assert.ok(host.elapsedMs >= 120000);
  assert.equal(run.arrival.length, 2);
  console.log(
    name,
    host.busyPct,
    'delays',
    ...[run.propagation.outgoing, run.propagation.incoming].map((d) => d.meanMs.toFixed(2)),
  );
  for (const [i, r] of run.arrival.entries()) {
    const s = r.readback,
      p = r.preparation,
      d = run.directions[i],
      a = r.all;
    assert.equal(r.role, 'AB'[i]);
    for (const n of [
      d.inputs,
      d.keydowns,
      d.localAfterDrain,
      sum(r.windows.map((w) => w.count)),
      s.allCards.cards,
    ])
      assert.equal(n, a.count);
    assert.equal(d.missingAfterDrain, 0);
    for (const w of d.windows) {
      assert.equal(w.observed, w.submitted);
      assert.equal(w.localObserved, w.submitted);
    }
    assert.equal(p.accepted, a.productiveTurns.send.count);
    assert.equal(s.reads.n, p.accepted);
    assert.equal(s.reads.n, s.withoutReplay.n + s.withReplay);
    assert.equal(s.atMax.ms, s.reads.max);
    assert.equal(s.reads.mean, p.submission.ms.submissionReadback.mean);
    assert.equal(s.reads.p95, p.submission.ms.submissionReadback.p95);
    assert.ok(s.reads.p50 <= s.reads.p95 && s.reads.p95 <= s.reads.max);
    assert.ok(
      s.over100WithoutReplay <= s.over100 && s.over100 <= s.over100WithoutReplay + s.withReplay,
    );
    assert.equal(s.duringPickup.cards, a.slowestFivePercent);
    assert.equal(s.duringPickup.mean, p.duringPickup['submission.submissionReadback'] ?? 0);
    for (const o of [s.duringPickup, s.allCards]) {
      assert.ok(o.affected <= o.cards && o.replayCards <= o.affected);
      assert.ok(o.replayMean <= o.mean && o.replayReads <= o.distinct && o.shared <= o.distinct);
      assert.ok(o.maxReads <= o.distinct && o.maxCards <= o.affected);
    }
    assert.deepEqual(
      s.peerReplay.map(({ job, reason, ms }) => [job, reason, ms]),
      run.arrival[1 - i].readback.replays.map(({ job, reason, ms }) => [job, reason, ms]),
    );
    for (const op of [p.envelope, p.submission]) {
      assert.equal(op.n, p.accepted);
      assert.equal(op.counts.load.mean, op === p.envelope ? 7 : 3);
      assert.equal(op.counts.authority.mean, op === p.envelope ? 4 : 3);
    }
    for (const [k, v] of Object.entries({
      cards: a.count,
      reads: s.reads.n,
      over100: s.over100,
      over100WithoutReplay: s.over100WithoutReplay,
      physical: s.physical,
      withReplay: s.withReplay,
    }))
      total[k] += v;
    console.log(
      r.role,
      a.count,
      'p50/p95',
      a.p50.total,
      a.p95.total,
      'reads',
      s.reads.n,
      s.reads.mean,
      s.reads.p50,
      s.reads.p95,
      s.reads.max,
      'without',
      s.withoutReplay.max,
      'resets',
      s.resets.total,
      s.resets.history,
      s.resets.historyWithProof,
      'physical',
      s.physical,
    );
    const o = s.duringPickup;
    console.log(
      '  pickup',
      o.mean,
      o.replayMean,
      'distinct/shared',
      o.distinct,
      o.shared,
      'cards',
      o.affected,
      o.maxCards,
      o.replayCards,
      'all',
      s.allCards.affected,
      s.allCards.distinct,
      s.allCards.shared,
      s.allCards.maxCards,
    );
    for (const [j, v] of s.replays.entries()) {
      assert.ok(Math.abs(sum(Object.values(v.stages)) - v.ms) <= 0.052);
      const peer = run.arrival[1 - i].readback.peerReplay[j];
      console.log(
        '  replay',
        v.job,
        v.reason,
        v.cleared,
        v.prefixMatch,
        v.hits,
        v.complete,
        v.ms,
        'cards',
        peer.allCards,
        peer.slowCards,
        peer.slowMean,
        Object.values(v.stages).join('/'),
      );
    }
  }
}
console.log('Totals', total);
