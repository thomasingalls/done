import assert from 'node:assert/strict';
import { readFileSync as read } from 'node:fs';
import { makeTimeline } from '../../../test/automatic-history-lab/card-turn-summary.mjs';

const round = (n) => +n.toFixed(2);
function stats(values) {
  if (!values.length) return { n: 0, sum: 0 };
  const v = [...values].sort((a, b) => a - b);
  assert(v.every((t) => Number.isFinite(t) && t >= 0));
  return {
    n: v.length,
    sum: round(v.reduce((a, b) => a + b, 0)),
    p50: round(v[Math.ceil(0.5 * v.length) - 1]),
    p95: round(v[Math.ceil(0.95 * v.length) - 1]),
    max: round(v.at(-1)),
  };
}
function union(spans) {
  const out = [];
  for (const p of spans.filter(([a, b]) => b > a).sort(([a], [b]) => a - b)) {
    const last = out.at(-1);
    if (last && last[1] >= p[0]) last[1] = Math.max(last[1], p[1]);
    else out.push([...p]);
  }
  return out;
}
function ready(periods, g, start, end) {
  return union(
    periods
      .filter((p) => p.active === g && p.state.send !== null && p.from < end && p.to > start)
      .map((p) => [Math.max(start, p.from, p.state.send), Math.min(p.to, end)]),
  );
}
function spanFree(a, b, busy) {
  let t = a;
  for (const [x, y] of busy) {
    if (x > t) break;
    t = Math.max(t, y);
  }
  return Math.min(t, b);
}
function reduce({ timeline, events }, start, end) {
  const { periods, grants } = makeTimeline({ timeline, hints: [] }, events);
  const of = (k) => events.filter((e) => e[1] === k);
  const sweep = of('receiveActivity').filter(([at, , d]) => d?.start >= start && at <= end);
  const wires = of('flight').map(([at, , v, ok]) => ({ ...v, end: at, ok }));
  const tasks = of('queueBusy').map(([end, , start, kind]) => ({ start, end, kind }));
  const busy = union(tasks.map((t) => [t.start, t.end]));
  const control = events.filter((e) => ['discovery', 'authority', 'history'].includes(e[1]));
  const keys = [
    'peer',
    'simple',
    'anyDue',
    'stable',
    'budget',
    'clear',
    'free',
    'nextSend',
    'productive',
    'fits',
  ];
  const n = Object.fromEntries(keys.map((k) => [k, 0]));
  const times = {},
    reasons = {},
    peak = {},
    results = {};
  const obs = (k, v) => (times[k] ??= []).push(v);
  const max = (k, v) => (peak[k] = Math.max(peak[k] ?? 0, v));
  const note = (k) => (reasons[k] = (reasons[k] ?? 0) + 1);
  for (const w of wires.filter((x) => x.start >= start && x.end <= end)) {
    assert(w.budget && w.budget.active >= 1);
    max('active', w.budget.active);
    if (w.type === 'submit') max('submitBytes', w.size);
    if (!w.ok) note('nonSuccess');
  }
  for (const g of grants.filter((g) => g.at >= start && g.end <= end)) {
    if (g.lane === 'receive') {
      obs(
        'behindReceive',
        ready(periods, g, g.at, g.end).reduce((a, [x, y]) => a + y - x, 0),
      );
      if (g.tie) obs('receiveTie', g.end - g.at);
    } else if (g.tie) obs('sendTie', g.end - g.at);
  }
  for (const [at, , d] of sweep) {
    results[d.source] = (results[d.source] ?? 0) + 1;
    if (d.source !== 'peer') continue;
    n.peer++;
    if (
      d.pending ||
      d.planned ||
      d.prepared !== 1 ||
      d.singles !== 1 ||
      d.batches ||
      d.tail ||
      d.decisions ||
      d.results.length !== 1 ||
      !['empty', 'received'].includes(d.results[0][0])
    )
      continue;
    const flights = wires.filter((x) => x.start >= d.start && x.end <= at && x.type === 'read');
    assert.equal(flights.length, 1);
    const r = flights[0];
    if (!r.ok || r.background) continue;
    const g = grants.find((g) => g.at <= r.start && r.end <= g.end);
    assert(g?.lane === 'receive');
    n.simple++;
    const spans = ready(periods, g, r.start, r.end);
    if (!spans.length) continue;
    n.anyDue++;
    obs(
      'allDue',
      spans.reduce((a, [x, y]) => a + y - x, 0),
    );
    // Require one contiguous opportunity from first eligibility through header arrival.
    if (spans.length !== 1 || spans[0][1] !== r.end) {
      note('deadlineChanged');
      continue;
    }
    const a = spans[0][0];
    n.stable++;
    const b = r.budget;
    if (b.active + 1 > 4 || b.left < 1 || b.held || b.waiting) {
      note('allowance');
      continue;
    }
    n.budget++;
    if (
      wires.some((w) => w !== r && w.start < r.end && w.end > r.start) ||
      control.some(([t]) => t >= r.start && t < r.end) ||
      tasks.some(
        (t) => t.start < r.end && t.end > r.start && ['maintenance', 'warm-audit'].includes(t.kind),
      )
    ) {
      note('otherActivity');
      continue;
    }
    n.clear++;
    assert(d.reserve > 0 && d.reserve <= d.budget && d.budget === 4194304);
    max('inboundReservation', d.reserve);
    const free = spanFree(a, r.end, busy);
    if (free > a) note('queuedAtEligibility');
    if (busy.some(([x, y]) => x < r.end && y > a)) note('busyDuring');
    obs('queueDelay', free - a);
    if (free >= r.end) continue;
    n.free++;
    obs('remaining', r.end - free);
    if (g.tie) note('receiveWonTie');
    if (d.results[0][0] === 'received') note('usefulPage');
    if (a === r.start) note('dueByDispatch');
    // Look only one grant ahead, and only through the original cascade.
    const next = grants[g.id];
    if (next?.lane !== 'send' || next.end > end) continue;
    n.nextSend++;
    const actual = wires.filter(
      (w) => w.type === 'submit' && w.start >= next.at && w.end <= next.end,
    );
    if (actual.length !== 1 || !actual[0].ok || next.outcome !== 'progress') continue;
    const w = actual[0];
    assert(w.size > 0);
    if (wires.some((o) => o !== w && o.start >= next.at && o.start < w.start)) {
      note('extraPreludeRequest');
      continue;
    }
    if (w.size + d.reserve + 4096 > d.budget) {
      note('combinedTooLarge');
      continue;
    }
    max('pairedSerialized', w.size + d.reserve + 4096);
    n.productive++;
    const prelude = w.start - next.at,
      available = r.end - free;
    obs('prelude', prelude);
    obs('productiveWindow', available);
    obs('preparationOverlap', Math.min(prelude, available));
    const envelope = next.operations?.find((o) => o.step === 'opPrepareEnvelope');
    const submission = next.operations?.find((o) => o.step === 'opPrepareSubmission');
    if (prelude < r.end - a) note('fitsWithoutQueueDelay');
    if (prelude < r.end - r.start) note('fitsWithEntireRead');
    if (!envelope) note('noEnvelope');
    if (envelope && submission) {
      const offset = envelope.at - next.at;
      const after = submission.at - next.at;
      assert(offset >= 0 && after >= offset && after <= prelude);
      obs('beforeEnvelope', offset);
      obs('envelope', after - offset);
      obs('afterEnvelope', prelude - after);
      obs('beforeOnlyCredit', Math.min(offset, available));
      if (offset < available) note('reachesEnvelope');
      if (after < available) note('finishesEnvelope');
      // If the identical queued work began earlier, what would own the queue at return?
      const ret = next.at + available;
      const live = tasks.filter((t) => t.start >= next.at && t.start < ret && t.end > ret);
      if (live.length > 0) {
        note('straddles');
        if (live.some((t) => t.kind === 'capture')) note('straddlesCapture');
        obs('residualOwner', Math.max(...live.map((t) => t.end)) - ret);
      }
    }
    if (available > prelude) {
      n.fits++;
      obs('margin', available - prelude);
      obs('bothTransports', Math.min(available - prelude, w.end - w.start));
      if (available - prelude <= 2) note('nearBoundary');
    }
  }
  assert(peak.submitBytes > 0);
  return {
    sources: results,
    counts: n,
    observations: reasons,
    peak,
    ms: Object.fromEntries(Object.entries(times).map(([k, v]) => [k, stats(v)])),
  };
}
function selfCheck() {
  const g = {};
  const periods = [
    { from: 0, to: 10, active: g, state: { send: null } },
    { from: 10, to: 30, active: g, state: { send: 17 } },
    { from: 30, to: 40, active: g, state: { send: 0 } },
    { from: 40, to: 55, active: g, state: { send: 45 } },
  ];
  assert.deepEqual(ready(periods, g, 5, 50), [
    [17, 40],
    [45, 50],
  ]);
  assert.deepEqual(ready(periods, {}, 5, 50), []);
  assert.deepEqual(ready(periods, g, 0, 17), []);
  const q = union([
    [10, 18],
    [0, 2],
    [13, 22],
    [22, 30],
  ]);
  assert.equal(spanFree(19, 32, q), 30);
  assert.equal(spanFree(18, 23, q), 23);
  assert.equal(spanFree(6, 23, q), 6);
  // A deliberately short prelude must reach transport. Eliminate it one condition at a time.
  const budget = { active: 1, left: 4, waiting: 0, held: 0 };
  const page = {
    start: 5,
    source: 'peer',
    singles: 1,
    prepared: 1,
    results: [['received', 1]],
    reserve: 1090000,
    budget: 4194304,
  };
  function witness(extra = {}, ms = 25, readBudget = budget, other = []) {
    const timeline = [
      [0, 'state', 0, 20, 0, null, null],
      [3, 'grant', 1, 'receive', false],
      [115, 'release', 1],
      [116, 'grant', 2, 'send', false],
      [210, 'release', 2],
    ];
    return reduce(
      {
        timeline,
        events: [
          [100, 'flight', { start: 10, budget: readBudget, type: 'read' }, true],
          [105, 'receiveActivity', { ...page, ...extra }],
          [110, 'end', 'receive', 'progress'],
          [200, 'flight', { start: 116 + ms, budget, type: 'submit', size: 500 }, true],
          [209, 'end', 'send', 'progress'],
          ...other,
        ],
      },
      0,
      215,
    );
  }
  const short = witness();
  assert.equal(short.counts.fits, 1);
  assert.equal(short.ms.margin.sum, 55);
  assert.equal(witness({}, 80).counts.fits, 0);
  assert.equal(witness({ pending: true }).counts.productive, 0);
  assert.equal(witness({ planned: 1 }).counts.productive, 0);
  assert.equal(witness({ reserve: 4194300 }).counts.productive, 0);
  assert.equal(witness({}, 25, { ...budget, active: 4 }).counts.productive, 0);
  assert.equal(witness({}, 25, budget, [[111, 'queueBusy', 16, 'flush']]).counts.productive, 0);
  assert.equal(witness({}, 25, budget, [[37, 'discovery']]).counts.productive, 0);
}
selfCheck();
const file = process.argv[2];
if (file) {
  const summary = JSON.parse(read(file));
  const { data, start, end } = JSON.parse(read(file + '.intervals'));
  const sides = data.map((v, i) => {
    const a = summary.arrival[i],
      d = summary.directions[i];
    assert.equal(a.role, 'AB'[i]);
    assert.equal(a.all.count, d.inputs);
    assert.equal(d.missingAfterDrain, 0);
    return {
      role: a.role,
      cards: d.inputs,
      accepted: a.preparation.accepted,
      p50: a.all.p50.total,
      p95: a.all.p95.total,
      sendReady: a.cardTurns.all.send.ms.readyWait,
      receiveReady: a.cardTurns.all.receive.ms.readyWait,
      cardsBehindTieAfterHint: a.cardTurns.all.receive.tieAfterHint,
      afterSignalTie: a.cardTurns.all.receive.ms.afterSignalTie,
      receiveTieWait: a.cardTurns.all.receive.ms.readyTie,
      replay: summary.audits[i].reference.filter((x) => x.equal !== undefined).length,
      ...reduce(v, start, end),
    };
  });
  assert(sides.length === 2 && sides.every((s) => s.counts.peer && s.counts.simple));
  console.log(
    JSON.stringify(
      { ms: end - start, drain: summary.drainMs, host: JSON.parse(read(file + '.host')), sides },
      null,
      2,
    ),
  );
}
