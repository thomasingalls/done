import assert from 'node:assert/strict';

// Post-drain accounting only. Never assume that the workspace hint was for
// this card or that receiving could have acted on an unverified position.
const operations = {
  start: 'other',
  opDeliveryStatus: 'delivery',
  opSpoolStatus: 'spool',
  opPrepareEnvelope: 'envelope',
  opPrepareSubmission: 'submission',
  opSubmit: 'dispatch',
  sendNetwork: 'network',
  recordReply: 'record',
};
const stages = [...Object.values(operations), 'finalStatus'];
const empty = () => Object.fromEntries(stages.map((k) => [k, 0]));
const sum = (numbers) => numbers.reduce((a, b) => a + b, 0);
const agrees = (a, b) => assert.ok(Math.abs(a - b) < 0.001, 'Unaccounted send overlap');

export function inFlightSend(send, next, commit, fetched, signal) {
  if (!send) return;
  const from = Math.max(commit, send.start);
  assert.ok(send.at < commit && send.start >= send.at && send.end > from && send.end <= fetched);
  const remaining = send.end - from;
  const signalled = signal !== undefined && signal < send.end;
  const after = signalled ? Math.max(signal, from) : send.end;
  const ms = empty(),
    post = empty();
  const events = [[send.start, 'start'], ...send.operations];
  let atCommit,
    atSignal,
    submitted = false;
  let envelopeDone, submissionDone;
  for (const [i, [at, name]] of events.entries()) {
    const until = events[i + 1]?.[0] ?? send.end;
    assert.ok(at <= until);
    const stage = name === 'opDeliveryStatus' && submitted ? 'finalStatus' : operations[name];
    assert.ok(stage && Object.hasOwn(ms, stage), 'Unrecognized send stage');
    ms[stage] += Math.max(0, until - Math.max(from, at));
    post[stage] += Math.max(0, until - Math.max(after, at));
    if (at <= from) atCommit = stage;
    if (signalled && at <= after) atSignal = stage;
    if (name === 'opPrepareSubmission' && events[i - 1][1] === 'opPrepareEnvelope')
      envelopeDone = at;
    if (name === 'opSubmit') {
      submitted = true;
      if (events[i - 1][1] === 'opPrepareSubmission') submissionDone = at;
    }
  }
  agrees(sum(Object.values(ms)), remaining);
  agrees(sum(Object.values(post)), send.end - after);
  // A marker for the next operation follows successful completion and
  // readback of its predecessor. Do not count equality at clock resolution,
  // previous ties, a retry without fresh preparation or a non-progress send.
  const nextReceives = next?.name === 'receive';
  const carried = nextReceives && next.start <= fetched && (next.end ?? Infinity) >= fetched;
  const eligible = signalled && send.result === 'progress';
  const suffix = (boundary) => (eligible && boundary > after ? send.end - boundary : 0);
  const envelope = suffix(envelopeDone);
  const submission = suffix(submissionDone);
  return {
    delivery: deliveryBreakdown(send, from, ms),
    grant: send.at,
    ms,
    post,
    remaining,
    atCommit,
    atSignal,
    tied: send.receiveDue,
    signalled,
    afterSignal: send.end - after,
    nextReceives,
    carried,
    envelope: send.receiveDue ? 0 : envelope,
    submission: send.receiveDue ? 0 : submission,
    either: send.receiveDue ? 0 : Math.max(envelope, submission),
    // Show how much of the suffix is in turns that were *already* the
    // sender's fair share. These columns overlap the untied subset above.
    allEnvelope: envelope,
    allSubmission: submission,
    allEither: Math.max(envelope, submission),
    // A following receive may include other publishers or a history refresh.
    // Use observed duration only, never infer what an earlier turn would see.
    followingTurn: nextReceives && next.end !== undefined ? next.end - next.start : undefined,
  };
}

const round = (value) => Math.round(value * 10) / 10;
const mean = (xs) => round(sum(xs) / xs.length);
const p95 = (xs) =>
  xs.length ? round([...xs].sort((a, b) => a - b)[Math.ceil(0.95 * xs.length) - 1]) : null;
export function summarizeFlight(rows) {
  const flights = rows.flatMap((r) => (r.flight ? [r.flight] : []));
  const n = rows.length;
  assert.ok(n);
  for (const row of rows) agrees(row.sendInFlight, row.flight?.remaining ?? 0);
  const meanAll = (f) => round(sum(flights.map(f)) / n);
  const count = (f) => flights.filter(f).length;
  const distinct = (xs) => new Set(xs.map((f) => f.grant)).size;
  const perStage = (fn) => Object.fromEntries(stages.map((k) => [k, fn(k)]));
  const opportunities = Object.fromEntries(
    ['envelope', 'submission', 'either', 'allEnvelope', 'allSubmission', 'allEither'].map((key) => {
      const candidates = flights.filter((f) => f[key] > 0);
      const turns = new Map(candidates.map((f) => [f.grant, f.followingTurn]));
      const following = [...turns.values()].filter((x) => x !== undefined);
      return [
        key,
        {
          cards: candidates.length,
          sends: turns.size,
          carried: candidates.filter((f) => f.carried).length,
          perCard: meanAll((f) => f[key]),
          p95WhenHit: p95(candidates.map((f) => f[key])),
          followCount: following.length,
          followP95: p95(following),
        },
      ];
    }),
  );
  return {
    ...meanParts(flights, meanAll),
    cards: flights.length,
    sends: distinct(flights),
    positions: new Set(rows.filter((r) => r.flight).map((r) => r.position)).size,
    tied: count((f) => f.tied),
    signalled: count((f) => f.signalled),
    nextReceives: count((f) => f.nextReceives),
    carried: count((f) => f.carried),
    wait: meanAll((f) => f.remaining),
    waitWhenHit: flights.length ? mean(flights.map((f) => f.remaining)) : null,
    p95WhenHit: p95(flights.map((f) => f.remaining)),
    afterSignal: meanAll((f) => f.afterSignal),
    tiedSends: distinct(flights.filter((f) => f.tied)),
    noSignalWait: meanAll((f) => (f.signalled ? 0 : f.remaining)),
    tiedWait: meanAll((f) => (f.tied ? f.remaining : 0)),
    atCommit: perStage((k) => count((f) => f.atCommit === k)),
    atSignal: perStage((k) => count((f) => f.atSignal === k)),
    stageMean: perStage((k) => meanAll((f) => f.ms[k])),
    afterSignalMean: perStage((k) => meanAll((f) => f.post[k])),
    opportunities,
  };
}

// The generated fresh-send probe must cover the normal success sequence.
// Refuse to assign a missing or unexpected marker to a convenient neighbour.
const load = ['ownedLoad', 'project', 'checkCurrent', 'checkPosition'];
const save = ['witness', 'append', 'beforeCommit', 'proposal', 'commit', 'readback'];
const labels = {
  submission: [...load, ...save],
  record: [...load, 'expected', 'decision', ...save],
};
function deliveryBreakdown(send, from, ms) {
  if (!send.details.length) return;
  const detail = {};
  let i = 0;
  for (const [stage, start, end] of [
    ['submission', 'opPrepareSubmission', 'opSubmit'],
    ['record', 'recordReply', 'opDeliveryStatus'],
  ]) {
    const index = send.operations.findIndex(([, name]) => name === start);
    assert.ok(
      index >= 0 && send.operations[index + 1]?.[1] === end,
      'Missing completed delivery operation',
    );
    const events = [[send.operations[index][0], 'enter']];
    for (const label of labels[stage]) {
      const marker = send.details[i++];
      assert.equal(marker?.[1], label, 'Inconsistent delivery observation at ' + label);
      events.push(marker);
    }
    const parts = {};
    for (const [j, [at, name]] of events.entries()) {
      const stop = events[j + 1]?.[0] ?? send.operations[index + 1][0];
      assert.ok(at <= stop, 'Reversed delivery markers');
      parts[name] = Math.max(0, stop - Math.max(from, at));
    }
    agrees(sum(Object.values(parts)), ms[stage]);
    detail[stage] = parts;
  }
  assert.equal(i, send.details.length);
  return detail;
}

function meanParts(flights, meanAll) {
  if (!flights.some((f) => f.delivery)) return {};
  const delivery = {};
  for (const [name, keys] of Object.entries(labels)) {
    delivery[name] = Object.fromEntries(
      ['enter', ...keys].map((key) => [
        key,
        meanAll((f) => {
          assert.ok(f.delivery || !f.ms[name], 'Missing delivery work');
          return f.delivery?.[name][key] ?? 0;
        }),
      ]),
    );
  }
  return { delivery };
}
