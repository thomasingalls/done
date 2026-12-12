import assert from 'node:assert/strict';

const sum = (values) => values.reduce((n, x) => n + x, 0);
const round = (n) => Math.round(n * 100) / 100;
function stats(rows) {
  const keys = new Set(rows.flatMap((r) => Object.keys(r)));
  return Object.fromEntries(
    [...keys].map((key) => {
      const values = rows.map((r) => r[key] ?? 0).sort((a, b) => a - b);
      return [
        key,
        {
          mean: round(sum(values) / values.length),
          p95: round(values[Math.ceil(values.length * 0.95) - 1]),
        },
      ];
    }),
  );
}

export function preparations(events) {
  const result = [];
  for (const [, kind, trace] of events) {
    if (kind !== 'prep') continue;
    const { name, steps, inner } = trace;
    const envelope = name === 'opPrepareEnvelope';
    assert.ok(envelope || name === 'opPrepareSubmission');
    assert.equal(steps[0][0], envelope ? 'durable' : 'queue');
    assert.equal(steps.at(-1)[0], 'end');
    const start = steps[0][1],
      end = steps.at(-1)[1];
    const complete = steps.at(-2)[0] === (envelope ? 'returnWire' : 'returnSubmission');
    const ms = { total: end - start },
      calls = {},
      nested = {},
      counts = {},
      detail = {},
      parts = [];
    const inc = (o, k, n = 1) => (o[k] = (o[k] ?? 0) + n);
    for (let i = 0; i < steps.length - 1; i++) {
      const [tag, a] = steps[i],
        b = steps[i + 1][1];
      assert.ok(b >= a && tag !== 'end');
      inc(ms, tag, b - a);
      inc(calls, tag);
      parts.push({ tag, a, b });
    }
    for (const [key, n, tag] of inner) {
      assert.ok(Object.hasOwn(calls, tag) && n >= 0);
      inc(nested, key, n);
      inc(counts, key);
      inc(detail, tag + '_' + key, n);
    }
    if (complete) {
      const writes = envelope ? (calls.allocation ? 3 : 2) : 1;
      for (const key of ['witness', 'localSeal', 'reserveWrite', 'commitWrite'])
        assert.equal(calls[key], writes, key);
      if (!envelope) assert.equal(calls.proposal, 1);
    }
    result.push({
      name: envelope ? 'envelope' : 'submission',
      complete,
      start,
      end,
      ms,
      calls,
      nested,
      counts,
      detail,
      parts,
    });
  }
  result.sort((a, b) => a.start - b.start);
  for (let i = 1; i < result.length; i++) assert.ok(result[i].start >= result[i - 1].end);
  return result;
}

export function summarizePreparations({ events, peerEvents, rows, commits, start }) {
  const own = preparations(events),
    peer = preparations(peerEvents);
  const completed = own.filter((x) => x.complete && x.start >= start);
  const describe = (group) => ({
    n: group.length,
    ...Object.fromEntries(
      ['ms', 'calls', 'nested', 'counts', 'detail'].map((k) => [k, stats(group.map((x) => x[k]))]),
    ),
  });
  const slow = [...rows]
    .sort((a, b) => b.times.total - a.times.total)
    .slice(0, Math.ceil(rows.length * 0.05));
  // A single send can overlap several cards. Count each card's own intersection,
  // clipping even the steps that straddle the endpoints.
  const meanOverlap = (group, interval) => {
    const totals = {};
    for (const row of slow) {
      const [from, to] = interval(row);
      assert.ok(to + 2 >= from);
      for (const op of group) {
        if (op.end <= from || op.start >= to) continue;
        for (const { a, b, tag } of op.parts) {
          const n = Math.max(0, Math.min(to, b) - Math.max(from, a));
          if (!n) continue;
          const key = op.name + '.' + tag;
          totals[key] = (totals[key] ?? 0) + n;
          totals[op.name] = (totals[op.name] ?? 0) + n;
        }
      }
    }
    return Object.fromEntries(Object.entries(totals).map(([k, v]) => [k, round(v / slow.length)]));
  };
  return {
    accepted: [...commits.values()].filter((at) => at >= start).length,
    envelope: describe(completed.filter((x) => x.name === 'envelope')),
    submission: describe(completed.filter((x) => x.name === 'submission')),
    other: describe(own.filter((x) => !x.complete && x.start >= start)),
    slowCount: slow.length,
    beforeSubmit: meanOverlap(own, (r) => [r.t, r.t + r.times.enterToSubmit]),
    duringPickup: meanOverlap(peer, (r) => [
      commits.get(r.position),
      commits.get(r.position) + r.times.commitToPage,
    ]),
  };
}
