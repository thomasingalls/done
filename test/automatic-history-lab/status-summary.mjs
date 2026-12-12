import assert from 'node:assert/strict';

const sum = (values) => values.reduce((a, b) => a + b, 0);
const round = (value) => Math.round(value * 100) / 100;
const total = (parts) => sum(Object.values(parts));
const close = (x, y) => assert.ok(Math.abs(x - y) < 0.002, 'Unaccounted receive status time');
const clip = (a, b, from, to) => Math.max(0, Math.min(b, to) - Math.max(a, from));
const byTime = (a, b) => a[0] - b[0];

// Preserve the original sweep timer. Match the first successful call by its own
// clock, independent of delivery order across the Worker's broadcast channels.
function split([, , side, marks, blockers]) {
  const keys = marks.map(([label]) => label);
  assert.ok(side === 'before' || side === 'after');
  assert.deepEqual(keys.slice(0, 6), ['request', 'queue', 'grant', 'authority', 'select', 'load']);
  const full = keys.includes('full');
  if (!full)
    assert.deepEqual(keys.slice(6), [
      'shape',
      'counter',
      'audit',
      'validate',
      'project',
      'settle',
      'done',
    ]);
  else assert.deepEqual(keys.slice(-3), ['project', 'settle', 'done']);
  const spans = [];
  for (let i = 1; i < marks.length; i++) {
    const [label, a] = marks[i - 1],
      b = marks[i][1];
    assert.ok(Number.isFinite(a) && b >= a);
    if (label !== 'queue') {
      spans.push([label, a, b]);
      continue;
    }
    let at = a;
    for (const job of blockers) {
      assert.ok(['capture', 'foreground', 'flush', 'maintenance', 'warm-audit'].includes(job.kind));
      assert.ok(job.start <= job.end && job.end <= b && job.end >= at);
      const start = Math.max(job.start, at);
      spans.push(['queueOther', at, start], ['behind-' + job.kind, start, job.end]);
      at = job.end;
    }
    spans.push(['queueOther', at, b]);
  }
  return { side, full, spans, start: marks[0][1], end: marks.at(-1)[1] };
}

function parts(calls, from = -Infinity, to = Infinity) {
  const values = {};
  for (const { spans } of calls) {
    for (const [label, start, end] of spans) {
      const ms = clip(start, end, from, to);
      if (ms > 0) values[label] = (values[label] ?? 0) + ms;
    }
  }
  return values;
}
function stats(samples) {
  if (!samples.length) return { n: 0 };
  const sorted = [...samples].sort((a, b) => total(b) - total(a));
  const keys = [...new Set(samples.flatMap(Object.keys))].sort();
  const columns = (rows) =>
    Object.fromEntries(keys.map((k) => [k, round(sum(rows.map((r) => r[k] ?? 0)) / rows.length)]));
  const n = samples.length;
  return {
    n,
    mean: round(sum(samples.map(total)) / n),
    p95: round(total(sorted[Math.floor(n * 0.05)])),
    max: round(total(sorted[0])),
    stageMean: columns(samples),
    atMax: columns([sorted[0]]),
  };
}

export function summarizeStatus(events, rows) {
  const ordered = [...events].sort(byTime);
  const calls = ordered.filter((e) => e[1] === 'statusRead').map(split);
  const first = new Set(),
    sweeps = [];
  let start;
  for (const [at, kind] of ordered) {
    if (kind === 'sweep') {
      assert.equal(start, undefined);
      start = at;
    }
    if (start === undefined || !['prepare', 'end'].includes(kind)) continue;
    const matches = calls.filter((c) => c.side === 'before' && c.start >= start && c.end <= at);
    assert.equal(matches.length, 1, 'Each complete first sweep must have one initial status');
    const [call] = matches;
    assert.ok(!first.has(call));
    first.add(call);
    sweeps.push({
      start,
      end: at,
      spans: [['enter', start, call.start], ...call.spans, ['leave', call.end, at]],
    });
    start = undefined;
  }
  assert.ok(sweeps.length > 0);
  // One status call can overlap many cards. Only this secondary metric is card-weighted.
  const overlaps = rows.map(({ pickup, times }) => {
    const from = pickup.fetched - pickup.elapsed;
    const values = parts(sweeps, from, pickup.fetched);
    close(total(values), pickup.ms.sweep ?? 0);
    return { values, ms: times.total };
  });
  const slow = [...overlaps].sort((a, b) => b.ms - a.ms).slice(0, Math.ceil(rows.length * 0.05));
  const report = (group) => {
    const samples = group.map((c) => parts([c]));
    for (const [i, c] of group.entries()) close(total(samples[i]), c.end - c.start);
    return stats(samples);
  };
  return {
    full: calls.filter((c) => c.full).length,
    first: report([...first]),
    sweep: report(sweeps),
    later: report(calls.filter((c) => c.side === 'before' && !first.has(c))),
    after: report(calls.filter((c) => c.side === 'after')),
    allCards: stats(overlaps.map((r) => r.values)),
    slowCards: stats(slow.map((r) => r.values)),
  };
}
