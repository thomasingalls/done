import assert from 'node:assert/strict';
import { inFlightSend, summarizeFlight } from './send-overlap.mjs';

// Each page ends at the *same* Worker observation carried by the durable event.
// Workers can use different BroadcastChannel objects, so order by their clocks.
export function pickupTimeline(events) {
  const ordered = [...events].sort((a, b) => a[0] - b[0]);
  const spans = [],
    pages = new Map(),
    hints = [],
    passes = [];
  let lane, read, grant;
  let state = { at: -Infinity, stage: 'unseen' };
  function change(at, stage, extra = {}) {
    assert.ok(at >= state.at);
    if (at > state.at) spans.push({ ...state, end: at });
    state = { at, stage, read, ...extra };
  }
  for (const [at, kind, x, y, z, b, w] of ordered) {
    if (kind === 'content') hints.push(at);
    if (kind === 'grant') grant = { at, chosen: x, receiveDue: y };
    if (kind === 'start') {
      assert.equal(lane, undefined);
      assert.equal(grant?.chosen, x);
      lane = { ...grant, name: x, start: at, index: passes.length, operations: [], details: [] };
      passes.push(lane);
      change(at, x === 'send' ? 'sendOther' : 'receiveOther');
      grant = undefined;
    }
    if (kind === 'end') {
      if (lane) {
        assert.equal(lane.name, x);
        lane.result = y;
        lane.end = at;
      }
      lane = read = undefined;
      change(at, 'unarmed');
    }
    if (kind === 'alarm' && !lane)
      change(at, typeof x === 'number' ? 'armed' : x, { due: at + Number(x) });
    if (!lane) continue; // An open turn at listener attachment is unknown.
    if (lane.name === 'send') {
      if (kind === 'deliveryWork') lane.details.push([at, x]);
      if (kind === 'operation') {
        lane.operations.push([at, x]);
        change(at, x);
      }
      continue;
    }
    if (kind === 'discovery' && state.stage === 'authority') change(at, 'discovery');
    if (['authority', 'history', 'sweep'].includes(kind)) change(at, kind);
    if (kind === 'durable' && read && z === read.at) change(at, 'afterDurable');
    if (kind === 'prepare') {
      read = { start: at };
      change(at, 'prepare');
    }
    if (kind === 'selection') {
      assert.ok(read && !read.publisher);
      Object.assign(read, { publisher: x, pending: y, cursor: z, backlog: b, width: w });
      change(at, 'sign');
    }
    if (kind === 'transport') {
      assert.ok(read?.publisher);
      read.dispatch = at;
      change(at, 'transport');
    }
    if (kind === 'collected') change(at, 'return');
    if (kind === 'page') {
      assert.ok(read?.publisher && !pages.has(at));
      read.at = at;
      pages.set(at, read);
      lane.lastPage = read;
      change(at, 'process');
    }
  }
  // Attribute elapsed time, not CPU. Stages are exclusive. Signal, deadline
  // and width observations below are secondary cuts across these same spans.
  const reads = [...pages.values()];
  return (commit, fetched, position) => {
    const target = pages.get(fetched);
    assert.equal(target?.publisher, 'peer', 'Missing target peer page boundary');
    assert.ok(target.cursor < position);
    if (target.width !== null) assert.ok(target.cursor + target.width >= position);
    const from = Math.min(commit, fetched);
    const ms = {};
    const add = (name, n) => {
      ms[name] = (ms[name] ?? 0) + n;
    };
    for (const s of spans) {
      const start = Math.max(from, s.at),
        stop = Math.min(fetched, s.end);
      if (stop <= start) continue;
      const duration = stop - start;
      if (s.stage === 'armed') {
        const sleeping = Math.max(0, Math.min(stop, s.due) - start);
        add('waitingDeadline', sleeping);
        add('dueGap', duration - sleeping);
      } else if (!s.read) {
        add(s.stage, duration);
      } else if (s.read === target) {
        add('target' + s.stage[0].toUpperCase() + s.stage.slice(1), duration);
      } else if (s.read.publisher === 'self') {
        add('self', duration);
      } else {
        assert.equal(s.read.publisher, 'peer');
        add(
          s.stage === 'process'
            ? 'priorProcess'
            : s.stage === 'afterDurable'
              ? 'priorAfterDurable'
              : 'priorFetch',
          duration,
        );
      }
    }
    const elapsed = fetched - from;
    assert.ok(Math.abs(Object.values(ms).reduce((a, b) => a + b, 0) - elapsed) < 0.001);
    const active = passes.filter(
      (p) => from < fetched && p.start < fetched && (p.end ?? Infinity) > from,
    );
    const sends = active.filter((p) => p.name === 'send');
    // Once chosen the lane cannot be displaced, even in the microtask
    // before its measured start. Classify that case as already committed.
    const after = sends.filter((p) => p.at >= from);
    const started = sends.filter((p) => p.at < from);
    const interval = (p) => Math.min(fetched, p.end ?? Infinity) - Math.max(from, p.start);
    const simultaneous = after.filter((p) => p.receiveDue);
    const send = sends.reduce((n, p) => n + interval(p), 0);
    const receive = active.filter((p) => p.name === 'receive').reduce((n, p) => n + interval(p), 0);
    // The workspace-wide signal can belong to another commit.
    const firstSignal = hints.find((t) => t >= from && t <= fetched);
    const self = reads.filter((r) => r.publisher === 'self' && r.start < fetched && r.at >= from);
    const prior = reads.filter(
      (r) => r.publisher === 'peer' && r !== target && r.at >= from && r.at < fetched,
    );
    const tooShort = prior.filter(
      (r) => r.dispatch >= from && r.width !== null && position > r.cursor + r.width,
    );
    const completed = active.filter((p) => p.name === 'receive' && p.end <= fetched);
    const onSignal = firstSignal !== undefined;
    const hinted = onSignal ? simultaneous.filter((p) => p.at >= firstSignal) : [];
    const postProgress = simultaneous.filter((p) =>
      completed.some((r) => r.result === 'progress' && r.end <= p.at),
    );
    // Match the exact last page in the immediately preceding turn, not
    // any earlier progress somewhere inside this card's pickup interval.
    const shortSet = new Set(tooShort);
    const afterShort = simultaneous.filter((p) => {
      const prev = active[active.indexOf(p) - 1];
      return prev?.result === 'progress' && shortSet.has(prev.lastPage);
    });
    assert.ok(started.length <= 1);
    const flight =
      started[0] &&
      inFlightSend(started[0], passes[started[0].index + 1], from, fetched, firstSignal);
    // Attribute each subsequent tie to at most one immediately preceding receive.
    // Include a preceding receive even if its grant predates the card's acceptance.
    const ties = { yielded: 0, progress: 0, other: 0 };
    for (const p of simultaneous) {
      const prev = passes[p.index - 1];
      const cause =
        prev?.name === 'receive' && ['progress', 'yielded'].includes(prev.result)
          ? prev.result
          : 'other';
      ties[cause] += interval(p);
    }
    const counters = {
      signal: onSignal,
      signalDuringSend:
        onSignal && sends.some((p) => p.start <= firstSignal && p.end >= firstSignal),
      signalDuringReceive:
        onSignal &&
        active.some(
          (p) =>
            p.name === 'receive' && p.start <= firstSignal && (p.end ?? Infinity) >= firstSignal,
        ),
      inSend: started.length > 0,
      inReceive: active.some((p) => p.name === 'receive' && p.at < from),
      sentAfter: after.length > 0,
      bothDue: simultaneous.length > 0,
      bothDueAfterSignal: hinted.length > 0,
      bothDueAfterProgress: postProgress.length > 0,
      sendWithoutDue: after.length > simultaneous.length,
      multipleSends: sends.length >= 2,
      multipleTies: simultaneous.length >= 2,
      yielded: completed.some((p) => p.result === 'yielded'),
      earlierProgress: completed.some((p) => p.result === 'progress'),
      readSelf: !!ms.self,
      selfPending: self.some((r) => r.pending),
      earlierPeer: prior.length > 0,
      pastWidth: tooShort.length > 0,
      narrowAfterSignal: onSignal && tooShort.some((r) => r.start >= firstSignal),
      beyondTip: tooShort.some((r) => position > r.cursor + r.backlog),
      narrowWithinFour: tooShort.some((r) => position <= r.cursor + 4),
      bothDueAfterNarrow: afterShort.length > 0,
      targetKnown: target.backlog >= position - target.cursor,
      targetCached: target.width === null,
      targetOne: target.width === 1,
      retry: completed.some((p) => ['unknown', 'expired', 'paused'].includes(p.result)),
      clockClamped: commit > fetched,
    };
    return {
      position,
      fetched,
      ms,
      elapsed,
      send,
      receive,
      counters,
      flight,
      ties,
      signalDelay: onSignal ? firstSignal - from : undefined,
      bothDueAfterSignalMs: hinted.reduce((n, p) => n + interval(p), 0),
      bothDueAfterProgressMs: postProgress.reduce((n, p) => n + interval(p), 0),
      bothDueAfterNarrowMs: afterShort.reduce((n, p) => n + interval(p), 0),
      bothDueMs: simultaneous.reduce((n, p) => n + interval(p), 0),
      beforeTarget: Math.max(0, target.start - from),
      sendInFlight: started.reduce((n, p) => n + interval(p), 0),
    };
  };
}

function stats(rows) {
  const n = rows.length;
  assert.ok(n);
  const round = (v) => Math.round(10 * v) / 10;
  const mean = (values) => round(values.reduce((sum, v) => sum + v, 0) / values.length);
  const p = (values, f) =>
    round([...values].sort((a, b) => a - b)[Math.ceil(f * values.length) - 1]);
  const summary = (values) => ({ mean: mean(values), p50: p(values, 0.5), p95: p(values, 0.95) });
  const meanByKey = (keys, read) =>
    Object.fromEntries(keys.map((k) => [k, mean(rows.map((r) => read(r, k)))]));
  const signals = rows.flatMap((r) => (r.signalDelay === undefined ? [] : [r.signalDelay]));
  const stages = [...new Set(rows.flatMap((r) => Object.keys(r.ms)))].sort();
  return {
    count: n,
    positions: new Set(rows.map((r) => r.position)).size,
    pages: new Set(rows.map((r) => r.fetched)).size,
    elapsed: summary(rows.map((r) => r.elapsed)),
    inFlight: summarizeFlight(rows),
    tieMeans: meanByKey(['yielded', 'progress', 'other'], (r, k) => r.ties[k]),
    nextSignalMs: signals.length ? summary(signals) : null,
    stageMean: meanByKey(stages, (r, k) => r.ms[k] ?? 0),
    otherMeans: meanByKey(
      [
        'send',
        'receive',
        'beforeTarget',
        'sendInFlight',
        'bothDueMs',
        'bothDueAfterSignalMs',
        'bothDueAfterProgressMs',
        'bothDueAfterNarrowMs',
      ],
      (r, k) => r[k],
    ),
    cards: Object.fromEntries(
      Object.keys(rows[0].counters).map((k) => [k, rows.filter((r) => r.counters[k]).length]),
    ),
  };
}

export function summarizePickup(rows) {
  const by = (reader) =>
    [...rows].sort((a, b) => reader(b) - reader(a)).slice(0, Math.ceil(rows.length * 0.05));
  const get = (r) => r.pickup;
  // Independent cross-check against the two existing lane timers.
  for (const row of rows) {
    assert.ok(Math.abs(row.times.peerSending - row.pickup.send) < 0.001);
    assert.ok(Math.abs(row.times.peerReceiving - row.pickup.receive) < 0.001);
  }
  return {
    all: stats(rows.map(get)),
    slowPickup: stats(by((r) => r.times.commitToPage).map(get)),
    slowArrival: stats(by((r) => r.times.total).map(get)),
  };
}

// Post-drain only. A primary range may be batched with other requests or
// retried by transport. These counts do not measure service calls or CPU.
export function summarizePeerWork(rows, events) {
  const quantile = (q, field) => {
    const values = rows
      .map(
        ({ times: t }) =>
          t.commitToPage + t.pageToDurable + (field === 'display' ? t.durableToDOM : 0),
      )
      .sort((a, b) => a - b);
    return Math.round(values[Math.ceil(q * values.length) - 1]);
  };
  const widths = Array(9).fill(0);
  let self = 0,
    cached = 0,
    transports = 0;
  for (const [, kind, role, , , , width] of events) {
    if (kind === 'transport') transports++;
    if (kind !== 'selection') continue;
    if (role === 'self') self++;
    else if (width === null) cached++;
    else {
      assert.ok(role === 'peer' && Number.isInteger(width) && width > 0 && width < widths.length);
      widths[width]++;
    }
  }
  return {
    self,
    cached,
    transports,
    widths,
    durableP50: quantile(0.5, 'durable'),
    durableP95: quantile(0.95, 'durable'),
    displayP50: quantile(0.5, 'display'),
    displayP95: quantile(0.95, 'display'),
  };
}
