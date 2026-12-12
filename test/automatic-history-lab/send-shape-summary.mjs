import assert from 'node:assert/strict';
const roles = [
  'sources',
  'publication',
  'allocation',
  'allocationReadback',
  'grant',
  'envelope',
  'envelopeReadback',
  'signing',
  'proposal',
  'submissionReadback',
];
const stages = [
  'begin',
  'metadata',
  'contentCount',
  'contentBounds',
  'headsCount',
  'headsBounds',
  'outboundCount',
  'outboundBounds',
  'complete',
];
function stats(values) {
  const sorted = [...values].sort((a, b) => a - b);
  assert.ok(sorted.length && sorted.every((n) => n >= 0 && Number.isFinite(n)));
  const mean = values.reduce((a, b) => a + b, 0) / values.length;
  return { mean: +mean.toFixed(3), p95: +sorted[Math.ceil(0.95 * sorted.length) - 1].toFixed(3) };
}
function reduce(rows) {
  assert.deepEqual(
    rows.map((r) => r.label),
    roles,
  );
  return rows.map(
    ({ marks, counts, view, counter, turn, start, end, checks, rows: advanced }, i) => {
      const prior = rows[i - 1];
      assert.deepEqual(
        marks.map(([name]) => name),
        stages,
      );
      const times = marks.map(([, at]) => at);
      assert.ok(start <= times[0] && times.at(-1) <= end);
      assert.ok(times.every((n, i) => i === 0 || n >= times[i - 1]));
      assert.equal(counts.length, 3);
      assert.ok(
        [view, counter, turn, checks, advanced, ...counts].every(
          (n) => Number.isSafeInteger(n) && n >= 0,
        ),
      );
      assert.ok(advanced > 0 && advanced <= 16);
      const gap = prior ? start - prior.end : 0;
      assert.ok(gap >= 0);
      if (prior) {
        assert.equal(turn > prior.turn, i === 7);
        assert.ok(turn >= prior.turn);
      }
      const change = !prior
        ? 'first'
        : view !== prior.view
          ? 'newView'
          : counter !== prior.counter
            ? 'newCounter'
            : 'same';
      const diff = counts.map((c, j) => c - (prior?.counts[j] ?? c));
      if (change !== 'newView') assert.deepEqual(diff, [0, 0, 0]);
      const native = times.at(-1) - times[0];
      const count = times[2] - times[1] + (times[4] - times[3]) + (times[6] - times[5]);
      return {
        change,
        diff,
        counts,
        native,
        count,
        advanced,
        load: end - start,
        gap,
        checks: checks - (prior?.checks ?? 0),
        intervening: i === 7 ? turn - prior.turn - 1 : 0,
      };
    },
  );
}
const tally = (rows, key) => {
  const result = {};
  for (const row of rows) {
    const k = String(row[key]);
    result[k] = (result[k] ?? 0) + 1;
  }
  return result;
};
export function summarizeShapes(events, start = 0) {
  const groups = events
    .filter(([at, kind]) => kind === 'sendShapes' && at >= start)
    .map(([, , r]) => reduce(r));
  assert.ok(groups.length > 0, 'No fresh sends observed');
  const describe = (rows) => ({
    n: rows.length,
    shape: stats(rows.map((r) => r.native)),
    countIntervals: stats(rows.map((r) => r.count)),
    loaded: stats(rows.map((r) => r.load)),
    gap: stats(rows.map((r) => r.gap)),
    change: tally(rows, 'change'),
    rowDelta: tally(rows, 'diff'),
    authority: tally(rows, 'checks'),
    rollingRows: tally(rows, 'advanced'),
  });
  const between = groups.map((g) => g[7]);
  return {
    pairs: groups.length,
    sites: Object.fromEntries(roles.map((name, i) => [name, describe(groups.map((g) => g[i]))])),
    total: stats(groups.map((g) => g.reduce((n, r) => n + r.native, 0))),
    calls: stats(groups.map((g) => g.reduce((n, r) => n + r.load, 0))),
    first: groups[0][0].counts,
    last: groups.at(-1)[0].counts,
    intervening: tally(between, 'intervening'),
    changesWithIntervening: tally(
      between.filter((r) => r.intervening > 0),
      'change',
    ),
    changesWithoutIntervening: tally(
      between.filter((r) => r.intervening === 0),
      'change',
    ),
  };
}
