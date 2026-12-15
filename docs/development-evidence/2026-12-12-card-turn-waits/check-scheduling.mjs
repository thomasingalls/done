import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (name) => JSON.parse(readFileSync(new URL(name + '.json', import.meta.url)));
const near = (a, b, tolerance = 0.06) => assert.ok(Math.abs(a - b) <= tolerance, a + ' vs ' + b);
const add = (...xs) => xs.reduce((a, b) => a + b, 0);
const means = (ms) => Object.fromEntries(Object.entries(ms).map(([k, v]) => [k, v.mean]));
const results = [];
const totals = [];
for (const trial of ['first', 'repeat']) {
  const d = read(trial),
    host = read(trial + '-host');
  assert.equal(d.durationSeconds, 120);
  assert.equal(d.cadenceMs, 400);
  assert.equal(d.propagation.oneWayMs, 40);
  assert.ok(host.elapsedMs >= 165000);
  for (const direction of [d.propagation.outgoing, d.propagation.incoming])
    assert.ok(direction.meanMs >= 38 && direction.n > 0);
  assert.equal(d.arrival.length, 2);
  for (const [i, w] of d.arrival.entries()) {
    const who = d.directions[i],
      a = d.audits[i],
      p = w.preparation,
      { all, slow, leaders, followers } = w.cardTurns;
    const label = trial + ' ' + w.role;
    assert.equal(w.role, 'AB'[i]);
    for (const n of [
      who.inputs,
      who.keydowns,
      who.localAfterDrain,
      w.all.count,
      leaders.n + followers.n,
    ])
      assert.equal(all.n, n);
    assert.equal(who.missingAfterDrain, 0);
    for (const window of who.windows) {
      assert.equal(window.observed, window.submitted);
      assert.equal(window.localObserved, window.submitted);
    }
    assert.equal(all.uploads, leaders.n);
    // A service upload can carry other work. Match the marker denominator separately.
    assert.equal(all.uploads, w.all.uploads);
    assert.ok(all.uploads <= p.accepted);
    assert.equal(w.all.productiveTurns.send.count, p.accepted);
    assert.equal(slow.n, w.all.slowestFivePercent);
    assert.equal(p.envelope.calls.publication.mean, 3);
    assert.equal(p.submission.calls.proposal.mean, 1);
    for (const [op, loads, checks] of [
      [p.envelope, 7, 4],
      [p.submission, 3, 3],
    ]) {
      assert.equal(op.n, p.accepted);
      assert.equal(op.counts.authority.mean, checks);
      for (const field of ['load', 'shape', 'audit', 'validate'])
        assert.equal(op.counts[field].mean, loads);
    }
    assert.ok(a.observed - a.drained >= 45000 && a.unfinished.length === 0);
    const verified = a.reference.filter((t) => t.equal !== undefined && t.equal >= a.end);
    assert.ok(
      verified.length > 0 &&
        verified.every(
          (t) =>
            t.outcome === 'complete' &&
            t.timers.finished &&
            t.durations.authority !== undefined &&
            t.durations.disk !== undefined,
        ),
    );
    near(all.ms.total.p95, w.all.p95.total, 0.51);
    near(slow.ms.total.mean, w.all.slowMean.total, 0.51);
    near(slow.ms.enterToSubmit.mean, w.all.slowMean.enterToSubmit, 0.51);
    near(slow.ms.commitToPage.mean, w.all.slowMean.commitToPage, 0.51);
    totals.push({
      label,
      host: host.busyPct,
      cards: all.n,
      marked: all.uploads,
      uploads: p.accepted,
      msToEqual: Math.round(verified.at(-1).equal - a.end),
      p50: w.all.p50.total,
      p95: w.all.p95.total,
    });
    for (const [name, group] of Object.entries(w.cardTurns)) {
      if (!group.n) continue;
      const s = means(group.send.ms),
        r = means(group.receive.ms),
        m = means(group.ms);
      for (const x of [s, r]) {
        near(x.readyIdle + x.readyOther + x.readyTie, x.readyWait);
        near(x.inFlight + x.laterTie + x.laterSolo + x.readyIdle, x.readyWait);
        near(x.priorLane, x.busyProgress + x.busyIdle + x.busyOther);
        near(
          x.untilCarryingTurn,
          add(x.priorLane, x.readyWait, x.unarmed, x.otherDeadline, x.batchExtension),
        );
        assert.ok(x.finalReadyWait <= x.readyWait);
      }
      near(m.totalEligibleWait, s.readyWait + r.readyWait);
      near(m.enterToWake, m.toOutgoing + m.forward + m.bridge);
      near(m.enterToSubmit, m.enterToWake + s.untilCarryingTurn + s.carrying);
      near(m.commitToPage, r.untilCarryingTurn + r.carrying);
      near(r.readyWait, r.preparation + r.transport + r.record + r.other + r.readyIdle);
      near(
        m.total,
        m.enterToSubmit + m.submitToCommit + m.commitToPage + m.toDurable + m.toDisplay,
      );
      results.push({ label, name, n: group.n, s, r, m, group });
    }
  }
}
console.table(totals);
console.log(
  'Total cards',
  add(...totals.map((t) => t.cards)),
  'marked',
  add(...totals.map((t) => t.marked)),
  'uploads',
  add(...totals.map((t) => t.uploads)),
);
for (const group of ['all', 'slow', 'leaders', 'followers']) {
  const rs = results.filter((t) => t.name === group);
  console.log(group);
  console.table(
    rs.map(({ label, n, s, r, m, group: raw }) => ({
      label,
      n,
      wake: m.enterToWake,
      sendBefore: s.untilCarryingTurn,
      send: s.carrying,
      service: m.submitToCommit,
      peerBefore: r.untilCarryingTurn,
      read: r.carrying,
      durable: m.toDurable,
      display: m.toDisplay,
      total: m.total,
      eligible: m.totalEligibleWait,
      eligibleP95: raw.ms.totalEligibleWait.p95,
    })),
  );
  for (const k of ['send', 'receive']) {
    const xs = rs.map((t) => ({ label: t.label, g: t.group[k], x: means(t.group[k].ms) }));
    console.log(k);
    console.table(
      xs.map(({ label, g, x }) => ({
        label,
        unarmed: x.unarmed,
        batch: x.batchExtension,
        timer: x.otherDeadline,
        earlier: x.priorLane,
        priorProgress: x.busyProgress,
        idle: x.readyIdle,
        inFlight: x.inFlight,
        tie: x.laterTie,
        solo: x.laterSolo,
        wait: x.readyWait,
        final: x.finalReadyWait,
        p95: g.ms.readyWait.p95,
      })),
    );
    console.table(
      xs.map(({ label, g, x }) => ({
        label,
        already: g.alreadyCarrying,
        prior: g.earlierTurns,
        deferred: g.deferrals,
        cut: g.laterThanBatchGate,
        hint: g.sawWorkspaceHint,
        tieAfterHint: g.tieAfterHint,
        afterHint: x.afterSignalTie,
        prep: x.preparation,
        network: x.transport,
        record: x.record,
        other: x.other,
      })),
    );
  }
}
