import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const read = (name) => JSON.parse(readFileSync(new URL(name + '.json', import.meta.url)));
const sum = (vs) => vs.reduce((s, n) => s + n, 0);
const rows = [];
for (const trial of ['pilotpickup', 'pickup1', 'pickup2']) {
  const d = read(trial),
    host = read(trial + '-host');
  console.log(trial, host.busyPct);
  assert.equal(d.arrival.length, 2);
  for (const [i, { role, all, pickup }] of d.arrival.entries()) {
    const view = d.directions[i];
    assert.equal(view.missingAfterDrain, 0);
    assert.equal(view.inputs, view.keydowns);
    assert.equal(view.keydowns, pickup.all.count);
    for (const k of ['observed', 'localObserved'])
      assert.equal(sum(view.windows.map((w) => w[k])), all.count);
    assert.equal(all.count, pickup.all.count);
    assert.equal(all.uploads, pickup.all.positions);
    assert.equal(all.slowestFivePercent, pickup.slowArrival.count);
    assert.equal(all.slowestFivePercent, pickup.slowPickup.count);
    for (const q of ['p50', 'p95'])
      assert.ok(Math.abs(all[q].commitToPage - pickup.all.elapsed[q]) <= 0.6);
    for (const [k, g] of Object.entries(pickup)) {
      const { count, pages, positions, elapsed, stageMean: m, otherMeans: t, cards: c } = g;
      assert.ok(pages > 0 && pages <= positions && positions <= count);
      assert.ok(Object.values(c).every((n) => Number.isInteger(n) && n >= 0 && n <= count));
      assert.ok(Object.values(m).every((n) => n >= 0));
      assert.equal(!!g.nextSignalMs, c.signal > 0);
      assert.ok(
        Math.abs(sum(Object.values(m)) - elapsed.mean) <= 0.051 * (1 + Object.keys(m).length),
      );
      assert.ok(t.send + t.receive <= elapsed.mean + 0.16);
      assert.ok(t.sendInFlight + t.bothDueMs <= t.send + 0.16);
      assert.ok(t.bothDueAfterSignalMs <= t.bothDueMs && t.bothDueAfterProgressMs <= t.bothDueMs);
      if (trial !== 'pilotpickup') {
        assert.ok(t.bothDueAfterNarrowMs <= t.bothDueAfterProgressMs);
        assert.ok(c.bothDueAfterNarrow <= c.pastWidth && c.bothDueAfterNarrow <= c.bothDue);
        assert.ok(c.narrowWithinFour <= c.pastWidth && c.beyondTip <= c.pastWidth);
      }
      if (k === 'slowArrival')
        for (const [field, n] of [
          ['peerSending', t.send],
          ['peerReceiving', t.receive],
          ['commitToPage', elapsed.mean],
        ])
          assert.ok(Math.abs(all.slowMean[field] - n) < 0.6);
      const total = (...keys) => sum(keys.map((key) => m[key] ?? 0));
      const r = Math.round;
      const target = total('targetPrepare', 'targetSign', 'targetTransport', 'targetReturn');
      rows.push(
        [
          trial,
          role,
          k,
          count,
          positions,
          pages,
          r(elapsed.mean),
          r(t.send),
          r(t.sendInFlight),
          r(t.bothDueMs),
          r(t.bothDueAfterSignalMs),
          r(t.bothDueAfterProgressMs),
          r(total('authority', 'discovery', 'history')),
          r(m.self ?? 0),
          r(total('priorFetch', 'priorProcess', 'priorAfterDurable')),
          r(target),
          r(m.targetTransport ?? 0),
          r(elapsed.mean - t.send - t.receive),
          c.signal,
          c.multipleSends,
          c.bothDue,
          c.yielded,
          c.pastWidth,
        ].join(' '),
      );
    }
    console.log(role, all.count, all.p50.total, all.p95.total, pickup.all.elapsed);
  }
}
console.log(
  'trial source group cards positions pages mean send early both hinted afterProgress refresh+history self prior target transport outside signal multiple bothDue yielded tooNarrow',
);
console.log(rows.join('\n'));
