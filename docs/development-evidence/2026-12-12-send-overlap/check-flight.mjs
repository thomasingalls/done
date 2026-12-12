import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const read = (name) => JSON.parse(readFileSync(new URL(name + '.json', import.meta.url)));
const sum = (obj) => Object.values(obj).reduce((a, b) => a + b, 0);
function equals(a, b, n = 1) {
  assert.ok(Math.abs(a - b) <= (n + 1) * 0.051, 'Inconsistent rounded totals');
}
function check(group, pilot) {
  const { count: n, inFlight: f, otherMeans: m, cards: c } = group;
  assert.equal(c.inSend, f.cards);
  assert.ok(
    f.cards <= n && f.positions <= Math.min(group.positions, f.cards) && f.sends <= f.positions,
  );
  assert.ok(
    f.signalled <= f.cards &&
      f.tied <= f.cards &&
      f.carried <= f.nextReceives &&
      f.nextReceives <= f.cards,
  );
  assert.equal(sum(f.atCommit), f.cards);
  assert.equal(sum(f.atSignal), f.signalled);
  equals(sum(f.stageMean), f.wait, Object.keys(f.stageMean).length);
  equals(sum(f.afterSignalMean), f.afterSignal, Object.keys(f.stageMean).length);
  equals(sum(group.tieMeans), m.bothDueMs, 3);
  assert.equal(f.wait, m.sendInFlight);
  if (f.cards) equals((f.waitWhenHit * f.cards) / n, f.wait);
  else assert.equal(f.waitWhenHit, null);
  for (const [stage, ms] of Object.entries(f.afterSignalMean))
    assert.ok(ms >= 0 && ms <= f.stageMean[stage]);
  assert.ok(f.afterSignal <= f.wait && f.tiedWait <= f.wait);
  assert.ok(
    f.wait + m.bothDueMs <= m.send + 0.16 && m.send + m.receive <= group.elapsed.mean + 0.16,
  );
  const o = f.opportunities;
  for (const c of Object.values(o)) {
    assert.ok(
      c.carried <= c.cards && c.cards <= f.signalled && c.sends <= Math.min(f.sends, c.cards),
    );
    assert.ok(c.followCount <= c.sends && c.perCard <= f.afterSignal);
    assert.equal(c.followP95 === null, c.followCount === 0);
    assert.equal(c.p95WhenHit === null, c.cards === 0);
  }
  for (const k of ['cards', 'sends', 'perCard']) {
    assert.ok(Math.max(o.envelope[k], o.submission[k]) <= o.either[k]);
    if (!pilot) {
      assert.ok(Math.max(o.allEnvelope[k], o.allSubmission[k], o.either[k]) <= o.allEither[k]);
      assert.ok(o.envelope[k] <= o.allEnvelope[k] && o.submission[k] <= o.allSubmission[k]);
    }
  }
  assert.ok(o.either.cards <= f.cards - f.tied && o.either.perCard + f.tiedWait <= f.wait + 0.16);
  if (!pilot) {
    assert.ok(f.tiedSends <= f.sends && o.either.sends <= f.sends - f.tiedSends);
    assert.ok(f.afterSignal + f.noSignalWait <= f.wait + 0.16);
  }
}
let total = 0;
const detail = process.argv.includes('--detail');
const runs = detail ? ['pilotdetail', 'detail1', 'detail2'] : ['pilotflight', 'flight1', 'flight2'];
for (const name of runs) {
  const run = read(name),
    host = read(name + '-host');
  const pilot = name.startsWith('pilot');
  assert.equal(run.cadenceMs, 400);
  assert.equal(run.durationSeconds, pilot ? 30 : 120);
  assert.ok(host.busyPct > 0 && host.busyPct <= 100);
  assert.equal(run.arrival.length, 2);
  for (const [index, row] of run.arrival.entries()) {
    const d = run.directions[index];
    assert.equal(row.role, index ? 'B' : 'A');
    assert.equal(d.keydowns, d.inputs);
    assert.equal(d.missingAfterDrain, 0);
    assert.equal(d.keydowns, row.all.count);
    assert.equal(row.all.count, row.pickup.all.count);
    assert.equal(row.all.uploads, row.pickup.all.positions);
    for (const key of ['slowPickup', 'slowArrival'])
      assert.equal(row.pickup[key].count, row.all.slowestFivePercent);
    for (const group of Object.values(row.pickup)) {
      check(group, name === 'pilotflight');
      if (detail) {
        const f = group.inFlight;
        if (!f.cards) continue;
        for (const [stage, length] of [
          ['record', 13],
          ['submission', 11],
        ]) {
          const values = f.delivery[stage];
          assert.equal(Object.keys(values).length, length);
          assert.ok(Object.values(values).every((v) => Number.isFinite(v) && v >= 0));
          equals(sum(values), f.stageMean[stage], length);
        }
      }
    }
    if (!pilot) total += d.inputs;
    const f = row.pickup.all.inFlight;
    console.log(
      name,
      row.role,
      d.inputs,
      'cards, overlap / after signal / tied ms',
      f.wait,
      f.afterSignal,
      f.tiedWait,
    );
  }
}
console.log('Full-run cards', total);
