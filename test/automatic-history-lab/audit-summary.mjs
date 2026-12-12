import assert from 'node:assert/strict';

const ms = (n) => Math.round(n * 100) / 100;
const total = (list) => ms(list.reduce((a, b) => a + b, 0));
const stats = (list) => ({
  n: list.length,
  total: total(list),
  max: ms(list.reduce((a, b) => Math.max(a, b), 0)),
});
const count = (rows, key) => {
  const values = {};
  for (const row of rows) {
    const k = key(row);
    values[k] = (values[k] ?? 0) + 1;
  }
  return values;
};

function timers(t) {
  if (!t) return {};
  const { checkpoints, triples, longest, finished, elapsed } = t;
  const layers = ['outer', 'inner', 'maintenance'].map((k) => [k, t[k][0], ms(t[k][1])]);
  const waiting = total(layers.map((l) => l[2]));
  assert.ok(waiting <= elapsed + 0.1);
  assert.ok(longest <= triples && triples <= checkpoints && layers.every((l) => l[1] >= triples));
  return {
    timers: {
      checkpoints,
      triples,
      longest,
      finished: !!finished,
      elapsed: ms(elapsed),
      waiting,
      layers,
    },
  };
}

function auditTurn(row, start, end, drained) {
  const { marks, result, cause, rows, positions, continuing, input, arrival } = row;
  const times = Object.fromEntries(marks.map(([name, t]) => [name, t]));
  const data = Object.fromEntries(marks.map(([name, , v]) => [name, v]));
  const { grant, release } = times;
  assert.ok(times.start <= grant && grant <= release);
  assert.equal(marks[0][0], 'start');
  assert.equal(marks.at(-1)[0], 'release');
  assert.equal(Object.keys(times).length, marks.length);
  const durations = {};
  for (let i = 1; i < marks.length; i++) {
    const [stage, at] = marks[i - 1];
    const elapsed = marks[i][1] - at;
    assert.ok(elapsed >= 0);
    durations[stage] = ms(elapsed);
  }
  const last = marks.at(-2)[0];
  const phase = grant < end ? 'writing' : grant < drained ? 'draining' : 'quiet';
  const outcome =
    result === 'interrupted'
      ? cause || 'unknown'
      : result === 'deferred'
        ? 'deferred'
        : result === false
          ? 'continue'
          : 'complete';
  if (cause) assert.equal(result, 'interrupted');
  if (times.equal !== undefined)
    assert.ok(times.compare <= times.equal && times.verify <= times.compare);
  if (arrival) assert.ok(arrival[0] >= grant && arrival[0] <= release);
  if (input) assert.ok(input >= grant && input <= release);
  if (data.saved !== undefined)
    assert.ok(data.slice[0] <= data.saved && data.saved <= data.slice[1]);
  return {
    ...timers(row.timers),
    at: ms(grant - start),
    released: ms(release - start),
    phase,
    rows,
    positions,
    continuing,
    forced: rows >= 1024 || positions >= 1024,
    outcome,
    last,
    pending: data.grant,
    hold: ms(release - grant),
    durations,
    ...(arrival ? { foreground: arrival[1], overlap: ms(release - arrival[0]) } : {}),
    ...(input ? { inputOverlap: ms(release - input) } : {}),
    ...(data.physical ? { pressure: data.physical } : {}),
    ...(data.shape
      ? { scan: { appended: data.shape[0], due: data.shape[1], reduced: data.shape[2] } }
      : {}),
    ...(data.slice ? { cursor: data.slice[0], target: data.slice[1] } : {}),
    ...(data.saved !== undefined ? { advanced: data.saved - data.slice[0] } : {}),
    ...(data.opened !== undefined ? { readRows: data.opened } : {}),
    ...(data.matched !== undefined ? { reused: data.matched } : {}),
    ...(times.verify !== undefined ? { beforeVerify: ms(times.verify - grant) } : {}),
    ...(times.equal !== undefined ? { equal: ms(times.equal - start) } : {}),
  };
}

// Time through each next successful callback, or through release on interruption.
// The combined ledger trigger and the physical row/time trigger have different resets.
const shapeStages = [
  'shape',
  'metaEnd',
  'contentCount',
  'contentEnd',
  'headsCount',
  'headsEnd',
  'outboundCount',
  'outboundEnd',
];
function scanCosts(rows) {
  const sums = (keys) => total(rows.flatMap((r) => keys.map((k) => r.durations[k] ?? 0)));
  const shape = sums(shapeStages);
  const mac = sums(['mac']);
  const batch = sums(['slice']);
  const hold = total(rows.map((r) => r.hold));
  const other = ms(hold - shape - mac - batch);
  assert.ok(other >= -0.01);
  return { jobs: rows.length, hold, shape, mac, batch, other };
}

function scans(rows) {
  const checked = rows.filter((r) => r.scan);
  if (!checked.length) return {};
  for (const r of checked) {
    const stages = Object.keys(r.durations).filter((k) => shapeStages.includes(k));
    // The metadata end marker covers the ordinary counter inventory only.
    if (!r.scan.reduced) assert.deepEqual(stages, shapeStages.slice(0, stages.length));
    if (r.durations.mac !== undefined) assert.ok(r.durations.outboundEnd !== undefined);
    assert.ok(r.scan.appended < 256 || r.scan.due);
  }
  const semanticOnly = checked.filter(
    (r) => !r.scan.due && r.pressure[0] < 1024 && (r.pressure[1] >= 1024 || r.pressure[2] >= 1024),
  );
  return {
    scan: {
      first: checked[0].at,
      last: checked.at(-1).at,
      all: scanCosts(checked),
      stages: Object.fromEntries(
        shapeStages.map((k) => [
          k,
          stats(checked.flatMap((r) => (r.durations[k] === undefined ? [] : [r.durations[k]]))),
        ]),
      ),
      advanced: scanCosts(checked.filter((r) => r.advanced !== undefined)),
      noAdvance: scanCosts(checked.filter((r) => r.advanced === undefined)),
      alreadyPending: scanCosts(checked.filter((r) => r.pending)),
      due: scanCosts(checked.filter((r) => r.scan.due)),
      semanticOnly: scanCosts(semanticOnly),
      reduced: checked.filter((r) => r.scan.reduced).length,
      pressureMax: [0, 1, 2].map((i) => checked.reduce((m, r) => Math.max(m, r.pressure[i]), 0)),
      appendedMax: checked.reduce((m, r) => Math.max(m, r.scan.appended), 0),
      parts: count(checked, (r) => r.last),
    },
  };
}

function group(rows) {
  const advanced = rows.filter((r) => r.advanced !== undefined);
  return {
    ...scans(rows),
    holds: stats(rows.map((r) => r.hold)),
    queue: stats(rows.map((r) => r.durations.start)),
    outcomes: count(rows, (r) => r.outcome),
    last: count(rows, (r) => r.last),
    forced: rows.filter((r) => r.forced).length,
    alreadyPending: rows.filter((r) => r.pending).length,
    fore: count(
      rows.filter((r) => r.foreground),
      (r) => r.foreground,
    ),
    overlap: stats(rows.flatMap((r) => (r.overlap === undefined ? [] : [r.overlap]))),
    local: stats(rows.flatMap((r) => (r.inputOverlap === undefined ? [] : [r.inputOverlap]))),
    advanced: stats(advanced.map((r) => r.advanced)),
    atCursor: rows.filter((r) => r.cursor !== undefined && r.advanced === undefined).length,
    fullReads: stats(rows.flatMap((r) => (r.readRows === undefined ? [] : [r.readRows]))),
  };
}

export function summarizeAudits(events, start, end, drained, observed) {
  assert.ok(start < end && end <= drained && drained <= observed);
  const turns = [],
    passes = [],
    replays = [];
  const running = new Map();
  for (const [at, kind, r] of events) {
    if (at < start) continue;
    if (kind === 'auditProgress' && r.marks[0][1] >= start) running.set(r.marks[0][1], r);
    if (kind === 'auditTurn' && r.marks[0][1] >= start) {
      running.delete(r.marks[0][1]);
      turns.push(auditTurn(r, start, end, drained));
    }
    if (kind === 'auditPass') {
      assert.equal(r.rows, r.targetAtStart);
      assert.ok(r.slices <= r.attempts && r.rows >= r.backgroundRows);
      passes.push({ ...r, at: ms(at - start) });
    }
    if (kind === 'semanticReplay' && r.reason === 'audit') {
      const from = r.marks[0][1],
        to = r.marks.at(-1)[1];
      replays.push({
        at: ms(from - start),
        ms: ms(to - from),
        complete: r.complete,
        last: r.marks.at(-2)[0],
      });
    }
  }
  const reference = turns.filter(
    (r) => r.durations.authority !== undefined || r.durations.disk !== undefined,
  );
  const slices = turns.filter((r) => !reference.includes(r));
  const split = (rows) =>
    Object.fromEntries(
      ['writing', 'draining', 'quiet'].map((p) => [p, group(rows.filter((r) => r.phase === p))]),
    );
  return {
    end: ms(end - start),
    drained: ms(drained - start),
    observed: ms(observed - start),
    turns: turns.length,
    slices: split(slices),
    reference,
    replays,
    passes,
    unfinished: [...running.values()].map(({ marks, timers: raw }) => ({
      ...timers(raw),
      at: ms(marks[1][1] - start),
      last: marks.at(-1)[0],
      lastAt: ms(marks.at(-1)[1] - start),
    })),
  };
}
