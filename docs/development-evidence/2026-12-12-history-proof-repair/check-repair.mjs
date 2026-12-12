import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (file) => JSON.parse(readFileSync(new URL(file + '.json', import.meta.url)));
const sum = (values) => values.reduce((a, b) => a + b, 0);
const names = ['hfold1', 'hfnew1', 'hfnew2', 'hfold2'];
const totals = {};
for (const name of names) {
  const run = read(name),
    host = read(name + '-host');
  const repaired = name.startsWith('hfnew');
  const arm = repaired ? 'Repaired' : 'Original';
  const t = (totals[arm] ??= {
    cards: 0,
    reads: 0,
    max: 0,
    history: 0,
    retained: 0,
    missing: 0,
    lostMs: 0,
    other: 0,
    otherMs: 0,
    audits: 0,
    finishedAudits: 0,
    auditMs: 0,
    withReplay: 0,
    physical: 0,
    over100: 0,
  });
  assert.equal(run.durationSeconds, 120);
  assert.equal(run.cadenceMs, 400);
  assert.equal(run.propagation.oneWayMs, 40);
  assert.ok(host.elapsedMs >= 120000);
  assert.equal(run.arrival.length, 2);
  console.log(
    name,
    host.elapsedMs,
    host.busyPct,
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
    for (const stat of ['mean', 'p95'])
      assert.equal(s.reads[stat], p.submission.ms.submissionReadback[stat]);
    assert.equal(s.duringPickup.cards, a.slowestFivePercent);
    assert.equal(s.duringPickup.mean, p.duringPickup['submission.submissionReadback'] ?? 0);
    for (const [op, loads, checks] of [
      [p.envelope, 7, 4],
      [p.submission, 3, 3],
    ]) {
      assert.equal(op.n, p.accepted);
      assert.equal(op.counts.load.mean, loads);
      assert.equal(op.counts.authority.mean, checks);
    }
    const signatures = (items) => items.map(({ job, reason, ms }) => [job, reason, ms]);
    assert.deepEqual(signatures(s.peerReplay), signatures(run.arrival[1 - i].readback.replays));
    for (const v of s.replays) assert.ok(Math.abs(sum(Object.values(v.stages)) - v.ms) <= 0.052);
    const missing = s.replays.filter((v) => v.reason === 'no-proof' && v.cleared === 'history');
    const fresh = s.historyRefreshes;
    if (repaired) {
      assert.ok(fresh.total > 0);
      assert.equal(fresh.retained, fresh.withProof);
      assert.equal(s.resets.history, 0);
      assert.equal(missing.length, 0);
    } else {
      assert.ok(s.resets.historyWithProof > 0);
      assert.equal(fresh.total, 0);
    }
    t.cards += a.count;
    t.reads += s.reads.n;
    t.history += repaired ? fresh.total : s.resets.history;
    t.retained += fresh.retained;
    t.max = Math.max(t.max, s.reads.max);
    t.missing += missing.length;
    t.lostMs += sum(missing.map((v) => v.ms));
    const audit = s.replays.filter((v) => v.reason === 'audit');
    const other = s.replays.filter((v) => v.reason !== 'audit' && !missing.includes(v));
    t.audits += audit.length;
    t.finishedAudits += audit.filter((v) => v.complete).length;
    t.auditMs += sum(audit.map((v) => v.ms));
    t.other += other.length;
    t.otherMs += sum(other.map((v) => v.ms));
    for (const field of ['withReplay', 'physical', 'over100']) t[field] += s[field];
    console.log(
      r.role,
      a.count,
      a.p50.total,
      a.p95.total,
      s.reads.n,
      s.reads.p50,
      s.reads.p95,
      s.reads.max,
      s.over100,
      s.duringPickup.mean,
      s.resets.history,
      fresh.total,
      fresh.withProof,
      fresh.retained,
    );
    for (const v of [...missing, ...other]) console.log('  ', v.job, v.reason, v.cleared, v.ms);
    if (audit.length)
      console.log(
        '  audits',
        audit.length,
        audit.filter((v) => v.complete).length,
        sum(audit.map((v) => v.ms)).toFixed(1),
        Math.max(...audit.map((v) => v.ms)),
        new Set(audit.map((v) => Object.keys(v.stages).at(-1))),
      );
    const peer = run.arrival[1 - i].readback.peerReplay;
    for (const kind of new Set(peer.map((v) => v.reason))) {
      const matches = peer.filter((v) => v.reason === kind);
      console.log('  opposite pickup', kind, sum(matches.map((v) => v.slowMean)).toFixed(2));
    }
  }
}
console.log(totals);
