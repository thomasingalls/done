import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (name) => JSON.parse(readFileSync(new URL(name + '.json', import.meta.url)));
const sum = (x) => x.reduce((s, n) => s + n, 0);
// The pre-existing driver checks the same ordered source references in memory.
const operations = (row) => row.loads.map((load) => load.operation);
let seed;
for (const file of ['783-fixed', '784-predecessor', '784-combined']) {
  const results = read(file);
  assert.equal(results.map((r) => r.arm).join(''), 'abba');
  for (const r of results) {
    seed ??= r;
    const t = r.timings;
    assert.equal(r.position, 1003);
    assert.deepEqual(operations(r), operations(seed));
    assert.equal(t.loads, r.loads.length);
    for (const k of ['loads', 'warm', 'selected']) assert.equal(t[k], 17);
    assert.equal(t.authorityChecks, 11);
    assert.equal(t.rowsAudited, 272);
    assert.equal(t.prefixLinks, r.arm === 'b' && file !== '783-fixed' ? 3 : 1005);
    for (const k of ['proposalCheck', 'sendNetwork', 'opPrepareSubmission', 'opSubmit'])
      assert.ok(t[k] > 0);
    console.log(
      file,
      r.arm,
      (t.sendStep - t.sendNetwork).toFixed(1),
      t.selectProjection,
      t.expectedChain,
      t.proposalCheck,
      t.prefixLinks,
    );
  }
}

const order = ['a1', 'b1', 'b2', 'a2', 'b3', 'a3', 'a4', 'b4'];
const byDirection = new Map();
let arrivals = 0;
for (const name of order) {
  const run = read('send' + name),
    host = read('send' + name + '-host');
  assert.equal(run.durationSeconds, 120);
  assert.equal(run.cadenceMs, 400);
  assert.equal(run.arrival.length, 2);
  assert.ok(host.busyPct > 0 && host.busyPct <= 100);
  for (const [index, row] of run.arrival.entries()) {
    const { role, all: a, pickup: p, peerWork: w } = row;
    const d = run.directions[index];
    assert.equal(role, index ? 'B' : 'A');
    assert.equal(d.keydowns, d.inputs);
    assert.equal(d.missingAfterDrain, 0);
    assert.equal(a.count, d.keydowns);
    for (const field of ['observed', 'localObserved'])
      assert.equal(sum(d.windows.map((v) => v[field])), a.count);
    arrivals += a.count;
    assert.equal(p.all.count, a.count);
    assert.equal(p.all.positions, a.uploads);
    assert.equal(p.slowArrival.count, a.slowestFivePercent);
    assert.equal(p.slowPickup.count, a.slowestFivePercent);
    assert.equal(w.widths.length, 9);
    assert.equal(w.widths[0], 0);
    assert.ok(w.widths.every((n) => Number.isSafeInteger(n) && n >= 0));
    // A cached primary bypasses transport. Do not equate group starts to requests.
    assert.ok(w.transports <= sum(w.widths) + w.self);
    assert.ok(w.transports > 0);
    for (const q of ['50', '95']) {
      assert.ok(Math.abs(a['p' + q].commitToPage - p.all.elapsed['p' + q]) < 0.6);
      assert.ok(w['durableP' + q] >= a['p' + q].commitToPage);
      assert.ok(w['displayP' + q] >= w['durableP' + q] - 2);
      assert.ok(a['p' + q].total >= w['displayP' + q] - 2);
    }
    for (const g of Object.values(p)) {
      const { pages, positions, count, elapsed, stageMean: m, otherMeans: t, cards: c } = g;
      assert.ok(pages > 0 && pages <= positions && positions <= count);
      assert.ok(Object.values(c).every((n) => Number.isInteger(n) && n >= 0 && n <= count));
      assert.ok(
        Math.abs(sum(Object.values(m)) - elapsed.mean) <= 0.051 * (1 + Object.keys(m).length),
      );
      assert.ok(t.send + t.receive <= elapsed.mean + 0.16);
      assert.ok(t.sendInFlight + t.bothDueMs <= t.send + 0.16);
      assert.ok(t.bothDueAfterNarrowMs <= t.bothDueAfterProgressMs);
      assert.ok(c.bothDueAfterNarrow <= c.pastWidth && c.bothDueAfterNarrow <= c.bothDue);
      assert.ok(c.beyondTip <= c.pastWidth && c.narrowWithinFour <= c.pastWidth);
    }
    const f = p.all.inFlight,
      sender = a.productiveTurns.send;
    assert.equal(p.all.cards.inSend, f.cards);
    assert.ok(
      Math.abs(sum(Object.values(f.stageMean)) - f.wait) <=
        0.051 * (1 + Object.keys(f.stageMean).length),
    );
    assert.equal(f.wait, p.all.otherMeans.sendInFlight);
    assert.ok(sender.count > 0 && sender.mean.authorityChecks > 0 && sender.mean.proposalCheck > 0);
    assert.ok(sender.mean.prefixLinks > 0);
    console.log(
      'send',
      name,
      role,
      sender.mean.prefixLinks,
      sender.mean.sendStep,
      sender.mean.opPrepareSubmission,
      sender.mean.opSubmit,
    );
    const value = [
      p.all.cards.bothDueAfterNarrow,
      a.p95.commitToPage,
      w.durableP95,
      w.displayP95,
      a.p95.enterToSubmit,
      a.p50.total,
      a.p95.total,
      w.transports,
    ];
    assert.ok(value.every(Number.isFinite));
    byDirection.set(name + role, value);
    console.log(name, role, a.count, a.uploads, p.all.pages, host.busyPct, ...value);
  }
}
console.log('arrivals', arrivals);
for (const role of ['A', 'B']) {
  const differences = [1, 2, 3, 4].map((i) => {
    const ctrl = byDirection.get('a' + i + role);
    return byDirection.get('b' + i + role).map((v, j) => v - ctrl[j]);
  });
  console.log(
    role,
    'combined minus control (cards with tie after short, pickup p95, durable p95, commit to display p95, submit p95, arrival p50 and p95, transports)',
  );
  for (const d of differences) console.log(...d);
  console.log('mean', ...differences[0].map((_, j) => sum(differences.map((d) => d[j])) / 4));
}
