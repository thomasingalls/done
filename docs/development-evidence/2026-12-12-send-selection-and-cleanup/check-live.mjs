import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (file) => JSON.parse(readFileSync(new URL(file + '.json', import.meta.url)));
const sum = (rs, key) => rs.reduce((total, x) => total + x[key], 0);
const rounded = (x) => +x.toFixed(2);
const close = (a, b, tolerance = 0.02) => assert.ok(Math.abs(a - b) <= tolerance, a + ' vs ' + b);
const arms = ['base', 'open', 'walk', 'both'];
const blocks = [arms, [...arms].reverse()];
const trials = blocks.flatMap((group, i) => group.map((arm) => arm + (i + 1)));

function verifyAudit(a) {
  assert.ok(a.observed - a.drained >= 45000);
  assert.equal(a.unfinished.length, 0);
  assert.equal(
    a.turns,
    a.reference.length + Object.values(a.slices).reduce((n, s) => n + s.holds.n, 0),
  );
  const reached = a.reference.filter((t) => t.beforeVerify !== undefined);
  assert.equal(a.replays.length, reached.length);
  const completed = a.reference.filter((t) => t.equal !== undefined);
  assert.ok(completed.length > 0);
  for (const t of completed) {
    const replay = a.replays[reached.indexOf(t)];
    assert.equal(t.outcome, 'complete');
    assert.ok(t.durations.authority !== undefined && t.durations.disk !== undefined);
    assert.ok(replay.complete && t.timers.finished);
    assert.ok(replay.at >= t.at + t.beforeVerify - 0.01 && replay.at + replay.ms <= t.equal + 0.01);
  }
  const during = a.reference.filter((t) => t.phase === 'writing');
  return {
    equality: rounded(completed.at(-1).equal - a.end),
    bgMs: rounded(a.slices.writing.holds.total + sum(during, 'hold')),
    passes: a.passes.filter((p) => p.at < a.end).length,
  };
}

function checkOps(p, combined) {
  const e = p.envelope,
    s = p.submission;
  for (const op of [e, s]) {
    assert.equal(op.n, p.accepted);
    const env = op === e;
    const loads = env ? (combined ? 6 : 7) : 3;
    for (const k of ['load', 'shape', 'audit', 'project', 'validate', 'flagRead']) {
      assert.equal(op.counts[k].mean, loads);
      assert.equal(op.counts[k].p95, loads);
    }
    assert.equal(op.counts.authority.mean, env ? 4 : 3);
    assert.equal(op.counts.counter.mean, env ? 9 : 4);
    for (const k of ['witness', 'localSeal', 'reserveWrite', 'commitWrite'])
      assert.equal(op.calls[k].mean, env ? 3 : 1);
    const { verifyCompare, verifyPrefix, protect, retire, installOwned } = op.counts;
    close(verifyCompare.mean + verifyPrefix.mean, loads);
    for (const stage of [protect, retire, installOwned]) assert.deepEqual(stage, verifyPrefix);
    const m = op.nested;
    assert.ok(m.protect.mean + m.retire.mean <= m.installOwned.mean + 0.02);
  }
  assert.equal(e.calls.initialCheck?.mean ?? 0, combined ? 0 : 1);
  assert.equal(e.calls.publication.mean, 3);
  assert.equal(s.calls.proposal.mean, 1);
  const inner = (k) => rounded(e.nested[k].mean + s.nested[k].mean);
  const adopt = inner('installOwned'),
    installs = rounded(e.counts.installOwned.mean + s.counts.installOwned.mean);
  return {
    loads: e.counts.load.mean + s.counts.load.mean,
    shape: inner('shape'),
    opening: rounded(e.ms.initialView.mean + (e.ms.initialCheck?.mean ?? 0)),
    load: inner('load'),
    adopt,
    installs,
    perInstall: rounded(adopt / installs),
    protect: inner('protect'),
    retire: inner('retire'),
    preparation: rounded(e.ms.total.mean + s.ms.total.mean),
  };
}
function inspect(name) {
  const d = read('matrix-' + name);
  const h = read('matrix-' + name + '-host');
  assert.equal(d.durationSeconds, 120);
  assert.equal(d.cadenceMs, 400);
  assert.ok(h.elapsedMs >= 165000 && h.busyPct >= 0 && h.busyPct <= 100);
  assert.equal(d.propagation.oneWayMs, 40);
  for (const path of ['incoming', 'outgoing']) {
    const v = d.propagation[path];
    assert.ok(v.n > 0 && v.meanMs >= 38 && v.minMs > 0);
  }
  for (const rs of [d.arrival, d.directions, d.audits]) assert.equal(rs.length, 2);
  return d.arrival.map((r, i) => {
    const a = r.all,
      who = d.directions[i],
      p = r.preparation;
    assert.equal(r.role, 'AB'[i]);
    for (const n of [who.inputs, who.keydowns, who.localAfterDrain, sum(r.windows, 'count')])
      assert.equal(n, a.count);
    assert.equal(who.missingAfterDrain, 0);
    assert.equal(who.afterWindow + sum(who.windows, 'submitted'), who.keydowns);
    for (const w of who.windows) {
      assert.equal(w.observed, w.submitted);
      assert.equal(w.localObserved, w.submitted);
    }
    assert.equal(p.accepted, a.productiveTurns.send.count);
    assert.equal(p.slowCount, Math.ceil(a.count * 0.05));
    return {
      name,
      role: r.role,
      busy: h.busyPct,
      cards: a.count,
      uploads: p.accepted,
      ...checkOps(p, /^(open|both)/.test(name)),
      ...verifyAudit(d.audits[i]),
      p50: a.p50.total,
      p95: a.p95.total,
      slowN: p.slowCount,
      slowTotal: a.slowMean.total,
      slowSubmit: a.slowMean.enterToSubmit,
      slowPickup: a.slowMean.commitToPage,
      slowDisplay: a.slowMean.durableToDOM,
      localReceiving: a.slowMean.sourceReceiving,
      remoteSending: a.slowMean.peerSending,
      remoteReceiving: a.slowMean.peerReceiving,
      localPreparing: rounded(p.beforeSubmit.envelope + p.beforeSubmit.submission),
    };
  });
}
const given = process.argv.slice(2);
for (const name of given) assert.ok(trials.includes(name));
const data = (given.length ? given : trials).flatMap(inspect);
const table = (fields) =>
  console.table(
    data.map(({ name, role, ...r }) => ({
      name,
      role,
      ...Object.fromEntries(fields.map((k) => [k, r[k]])),
    })),
  );
table([
  'busy',
  'cards',
  'uploads',
  'loads',
  'preparation',
  'opening',
  'adopt',
  'shape',
  'p50',
  'p95',
]);
table(['load', 'installs', 'perInstall', 'protect', 'retire', 'passes', 'bgMs', 'equality']);
table(['slowN', 'slowSubmit', 'slowPickup', 'slowDisplay', 'slowTotal']);
table(['localPreparing', 'localReceiving', 'remoteSending', 'remoteReceiving']);
console.log('Total cards', sum(data, 'cards'), 'uploads', sum(data, 'uploads'));
if (!given.length) {
  const comparison = [];
  for (const [prior, next] of [
    ['base', 'open'],
    ['base', 'walk'],
    ['base', 'both'],
    ['open', 'both'],
    ['walk', 'both'],
  ]) {
    for (const role of 'AB') {
      for (const block of [1, 2]) {
        const arm = (s) => data.find((r) => r.role === role && r.name === s + block);
        const delta = (k) => rounded(arm(next)[k] - arm(prior)[k]);
        const metrics = ['busy', 'opening', 'adopt', 'preparation', 'p50', 'p95'];
        comparison.push({
          pair: next + '-' + prior,
          role,
          block,
          ...Object.fromEntries(metrics.map((k) => [k, delta(k)])),
        });
      }
    }
  }
  console.table(comparison);
}
