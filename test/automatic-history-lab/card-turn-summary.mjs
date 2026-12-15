import assert from 'node:assert/strict';

const clip = (at, from, to) => Math.max(from, Math.min(to, at));
const ms = (items) => {
  const values = items.slice().sort((a, b) => a - b);
  assert.ok(values.length && values.every((v) => Number.isFinite(v) && v >= 0));
  const round = (x) => +x.toFixed(2);
  return {
    mean: round(values.reduce((a, b) => a + b, 0) / values.length),
    p50: round(values[Math.ceil(values.length * 0.5) - 1]),
    p95: round(values[Math.ceil(values.length * 0.95) - 1]),
    max: round(values.at(-1)),
  };
};

// Times are from one generated Worker. The ready deadline includes the failure
// clock and the batch clock. A null value never earns ready time.
export function makeTimeline({ timeline, hints }, events) {
  const grants = [],
    periods = [],
    wakes = new Map(),
    outgoing = new Map();
  let active,
    last = -Infinity,
    state = { send: null, receive: null };
  for (const [at, kind, x, y, z, batch, raw] of timeline) {
    assert.ok(Number.isFinite(at) && at >= last, 'turn event order');
    if (at > last && last !== -Infinity) periods.push({ from: last, to: at, active, state });
    last = at;
    switch (kind) {
      case 'hint':
        assert.ok(!wakes.has(x));
        wakes.set(x, at);
        break;
      case 'state': {
        // Date.now() supplies the product deadlines. Rebase the remaining
        // interval at observation, retaining sub-ms timestamps for overlaps.
        const due = (n) => (n === null ? null : at + Math.max(0, n - x));
        state = { send: due(y), receive: due(z), batch: due(batch), raw: due(raw) };
        break;
      }
      case 'grant':
        assert.ok(!active && ['send', 'receive'].includes(y) && typeof z === 'boolean');
        assert.equal(x, grants.length + 1);
        assert.ok(state[y] !== null && state[y] <= at + 2, 'grant without eligible deadline');
        active = { id: x, lane: y, at, tie: z, end: Infinity };
        grants.push(active);
        break;
      case 'allocate':
        assert.ok(active?.id === x && active.lane === 'send' && active.cut === undefined);
        active.cut = at;
        break;
      case 'release':
        assert.equal(active?.id, x);
        active.end = at;
        active = undefined;
        break;
      default:
        throw Error('Unknown turn event');
    }
  }
  if (Number.isFinite(last)) periods.push({ from: last, to: Infinity, state, active });
  for (const [seq, forward, updates] of hints) {
    if (!updates.length) continue;
    const wake = wakes.get(seq);
    assert.ok(wake !== undefined && wake + 2 >= forward, 'missing local hint');
    for (const [id, admitted] of updates) {
      assert.ok(!outgoing.has(id) && admitted <= forward, 'duplicate or out-of-order local marker');
      outgoing.set(id, { admitted, forward, wake });
    }
  }
  // Existing measured turn outcomes start only after the editor has opened.
  // Never infer success for a turn already in progress when that listener attached.
  let index = 0;
  for (const [at, , lane, result] of events.filter((e) => e[1] === 'end')) {
    while (grants[index]?.end < at) index++;
    const g = grants[index];
    assert.ok(
      g && g.lane === lane && g.at <= at && g.outcome === undefined,
      'unmatched turn result',
    );
    g.outcome = result;
    index++;
  }
  const signals = [];
  let atGrant = 0;
  for (const [at, kind, step] of [...events].sort((a, b) => a[0] - b[0])) {
    if (kind === 'content') signals.push(at);
    if (kind !== 'operation') continue;
    while (grants[atGrant]?.end <= at) atGrant++;
    const current = grants[atGrant];
    if (current?.lane === 'send' && current.at <= at)
      (current.operations ??= []).push({ at, step });
  }
  return { periods, grants, outgoing, signals };
}

// Clip existing send timers to time the opposite lane actually had a due
// receive. Do not count the send prelude before the receive was due.
function behindSend(stages, grant, from, to) {
  let at = from,
    last = 'other';
  for (const op of grant.operations ?? []) {
    if (op.at >= to) break;
    const edge = Math.max(at, op.at);
    stages[last] += edge - at;
    at = edge;
    last = ['opPrepareEnvelope', 'opPrepareSubmission'].includes(op.step)
      ? 'preparation'
      : op.step === 'sendNetwork'
        ? 'transport'
        : op.step === 'recordReply'
          ? 'record'
          : 'other';
  }
  stages[last] += to - at;
}

// Exclusive elapsed intervals. The first grant that can do the work can
// precede the observation. In that case clip it, without inventing a wait.
export function attributeTurn(history, lane, start, stop) {
  const target = history.grants.find((g) => g.at <= stop && stop < g.end);
  assert.ok(target?.lane === lane, 'missing carrying turn');
  const begin = Math.min(start, stop),
    end = clip(target.at, begin, stop);
  const x = {
    otherDeadline: 0,
    batchExtension: 0,
    unarmed: 0,
    priorLane: 0,
    readyIdle: 0,
    readyTie: 0,
    readyOther: 0,
  };
  let lastReady = begin;
  const detail = {
    inFlight: 0,
    laterTie: 0,
    laterSolo: 0,
    busyIdle: 0,
    busyProgress: 0,
    busyOther: 0,
  };
  const stages = { preparation: 0, transport: 0, record: 0, other: 0 };
  const signal =
    lane === 'receive' ? history.signals.find((t) => t >= begin && t <= stop) : undefined;
  let afterSignalTie = 0;

  const previous = new Set();
  for (const { from, to, active, state } of history.periods) {
    if (from >= end) break;
    const a = Math.max(from, begin),
      b = Math.min(to, end);
    if (b <= a) continue;
    if (active?.lane === lane) {
      previous.add(active);
      lastReady = b;
      x.priorLane += b - a;
      detail[
        active.outcome === 'idle'
          ? 'busyIdle'
          : active.outcome === 'progress'
            ? 'busyProgress'
            : 'busyOther'
      ] += b - a;
      continue;
    }
    const due = state[lane];
    if (due === null) {
      x.unarmed += b - a;
      lastReady = b;
      continue;
    }
    const boundary = clip(due, a, b);
    // Only the interval beyond the lane's own deadline is uniquely batch delay.
    const extra =
      lane === 'send' && state.batch === due && state.raw !== null
        ? boundary - clip(state.raw, a, boundary)
        : 0;
    x.batchExtension += extra;
    x.otherDeadline += boundary - a - extra;
    if (boundary > a) lastReady = boundary;
    if (boundary < b) {
      x[!active ? 'readyIdle' : active.tie ? 'readyTie' : 'readyOther'] += b - boundary;
      if (active) {
        detail[active.at < begin ? 'inFlight' : active.tie ? 'laterTie' : 'laterSolo'] +=
          b - boundary;
        if (signal !== undefined && active.tie && active.at >= signal)
          afterSignalTie += b - boundary;
        if (lane === 'receive') behindSend(stages, active, boundary, b);
      }
    }
  }
  const waited = x.readyIdle + x.readyTie + x.readyOther;
  const before = end - begin;
  assert.ok(
    Math.abs(Object.values(x).reduce((a, b) => a + b, 0) - before) < 0.01,
    'incomplete schedule',
  );
  const opposite = x.readyTie + x.readyOther;
  assert.ok(Math.abs(detail.inFlight + detail.laterTie + detail.laterSolo - opposite) < 0.01);
  if (lane === 'receive')
    assert.ok(Math.abs(Object.values(stages).reduce((a, b) => a + b, 0) - opposite) < 0.01);
  const cut = target.cut;
  assert.ok(end - lastReady <= waited + 0.01);
  const atCut = cut === undefined ? end : clip(cut, end, stop);
  const activeEarlier = [...previous].filter((g) => g.at < begin);
  return {
    x: {
      ...x,
      ...detail,
      readyWait: waited,
      finalReadyWait: end - lastReady,
      untilCarryingTurn: before,
      carrying: stop - end,
      priorInFlight: activeEarlier.reduce((v, g) => v + Math.min(end, g.end) - begin, 0),
      // The carrying turn starts at the actual grant. Clip its prelude for followers.
      ...(lane === 'send'
        ? { prelude: atCut - end, afterBatchGate: stop - atCut }
        : { ...stages, afterSignalTie }),
    },
    signal: signal !== undefined,
    started: target.at <= begin,
    preCut: cut !== undefined && cut <= begin,
    prior: previous.size,
    deferred: [...previous].some((t) => t.outcome === 'batching'),
    hadReady: waited > 0,
    initialSame: activeEarlier.length > 0,
    turn: target,
  };
}

function describe(group) {
  const n = group.length;
  if (!n) return { n: 0 };
  const select = (fn) => group.filter(fn).length;
  const stats = (fn) =>
    Object.fromEntries(Object.keys(fn(group[0])).map((k) => [k, ms(group.map((r) => fn(r)[k]))]));
  const lane = (k) => ({
    alreadyCarrying: select((r) => r[k].started),
    alreadyEarlier: select((r) => r[k].initialSame),
    earlierTurns: select((r) => r[k].prior > 0),
    readyBeforeGrant: select((r) => r[k].hadReady),
    tieWait: select((r) => r[k].x.readyTie > 0),
    otherWait: select((r) => r[k].x.readyOther > 0),
    ms: stats((r) => r[k].x),
  });
  return {
    n,
    uploads: new Set(group.map((r) => r.position)).size,
    send: {
      ...lane('send'),
      laterThanBatchGate: select((r) => r.send.preCut),
      deferrals: select((r) => r.send.deferred),
    },
    receive: {
      ...lane('receive'),
      sawWorkspaceHint: select((r) => r.receive.signal),
      tieAfterHint: select((r) => r.receive.x.afterSignalTie > 0),
    },
    ms: stats((r) => r.times),
  };
}

export function summarizeCardTurns(rows, local, peer, events, peerEvents) {
  const sender = makeTimeline(local, events),
    receiver = makeTimeline(peer, peerEvents);
  const seen = new Set(),
    membership = new Map();
  const cards = [...rows]
    .sort((a, b) => a.t - b.t)
    .map(({ t, card, position, times }) => {
      const { id, submit, commit, fetched } = card;
      const h = sender.outgoing.get(id);
      assert.ok(h && t <= h.admitted + 2, 'missing outgoing card');
      assert.ok(h.wake <= submit + 2, 'local signal followed submission');
      const wake = clip(h.wake, t, submit);
      const admitted = clip(h.admitted, t, wake),
        forwarded = clip(h.forward, admitted, wake);
      const send = attributeTurn(sender, 'send', wake, submit);
      const receive = attributeTurn(receiver, 'receive', commit, fetched);
      assert.ok(send.turn.cut !== undefined && send.turn.cut <= submit, 'no fresh batch gate');
      const pair = [send.turn.id, receive.turn.id];
      if (membership.has(position)) assert.deepEqual(membership.get(position), pair);
      membership.set(position, pair);
      const leader = !seen.has(position);
      seen.add(position);
      const direct = {
        totalEligibleWait: send.x.readyWait + receive.x.readyWait,
        toOutgoing: admitted - t,
        forward: forwarded - admitted,
        bridge: wake - forwarded,
        enterToWake: wake - t,
        enterToSubmit: times.enterToSubmit,
        submitToCommit: Math.max(0, commit - submit),
        commitToPage: Math.max(0, fetched - commit),
        toDurable: times.pageToDurable,
        toDisplay: Math.max(0, times.durableToDOM),
        total: times.total,
      };
      assert.ok(
        Math.abs(
          direct.enterToWake + send.x.untilCarryingTurn + send.x.carrying - times.enterToSubmit,
        ) < 0.01,
      );
      assert.ok(
        Math.abs(receive.x.untilCarryingTurn + receive.x.carrying - direct.commitToPage) < 0.01,
      );
      assert.ok(
        Math.abs(
          direct.enterToSubmit +
            direct.submitToCommit +
            direct.commitToPage +
            direct.toDurable +
            direct.toDisplay -
            direct.total,
        ) <= 2.01,
      );
      return { leader, position, send, receive, times: direct };
    });
  const slow = cards
    .slice()
    .sort((a, b) => b.times.total - a.times.total)
    .slice(0, Math.ceil(cards.length * 0.05));
  return {
    all: describe(cards),
    slow: describe(slow),
    leaders: describe(cards.filter((r) => r.leader)),
    followers: describe(cards.filter((r) => !r.leader)),
  };
}
