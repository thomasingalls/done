import { summarizeCardTurns } from './card-turn-summary.mjs';
import { summarizeReadbacks } from './readback-summary.mjs';
import { summarizeStatus } from './status-summary.mjs';
import { summarizePreparations } from './preparation-summary.mjs';
import { summarizeActivity } from './receive-activity.mjs';
import assert from 'node:assert/strict';
import { pickupTimeline, summarizePickup, summarizePeerWork } from './pickup-summary.mjs';

function turns(events) {
  let active;
  const spans = [];
  for (const [at, kind, lane, result, after] of events) {
    if (kind === 'start') {
      assert.equal(active, undefined);
      active = { start: at, lane, before: result };
    }
    if (kind === 'end' && active) {
      assert.equal(active.lane, lane);
      spans.push({ ...active, end: at, result, after });
      active = undefined;
    }
  }
  // Also count observed time in a still-active pass. A pass in flight before the
  // listener attached has no measured start, so leave that part unassigned.
  if (active) spans.push({ ...active, end: Infinity });
  return spans;
}
const overlap = (spans, lane, from, to) =>
  spans.reduce(
    (total, span) =>
      span.lane !== lane
        ? total
        : total + Math.max(0, Math.min(to, span.end) - Math.max(from, span.start)),
    0,
  );

const percentile = (values, f) =>
  Math.round(values.sort((a, b) => a - b)[Math.ceil(values.length * f) - 1]);
const summarize = (rows) => {
  const values = (field) => rows.map((row) => row[field]);
  const all = Object.keys(rows[0]);
  const distribution = (f) =>
    Object.fromEntries(all.map((field) => [field, percentile(values(field), f)]));
  const slow = [...rows].sort((a, b) => b.total - a.total).slice(0, Math.ceil(rows.length * 0.05));
  return {
    count: rows.length,
    p50: distribution(0.5),
    p95: distribution(0.95),
    slowestFivePercent: slow.length,
    slowMean: Object.fromEntries(
      all.map((field) => [
        field,
        Math.round(slow.reduce((sum, row) => sum + row[field], 0) / slow.length),
      ]),
    ),
  };
};

// Count each trusted Enter once, even when several cards share an envelope or delivery page.
// All event times use the same host's epoch. Never persist markers or the event streams.
export function summarizeArrival({
  start,
  end,
  events,
  accepted,
  views,
  pickup = false,
  schedules,
}) {
  const spans = events.map(turns);
  return views.map((view, device) => {
    const role = device ? 'B' : 'A';
    const peer = 1 - device;
    const measurePickup = pickup ? pickupTimeline(events[peer]) : undefined;
    const submits = new Map(),
      commits = new Map(),
      receipts = new Map();
    for (const [at, kind, position] of events[device]) {
      if (kind === 'submit' && !submits.has(position)) submits.set(position, at);
    }
    for (const [publisher, position, at] of accepted) {
      if (publisher !== role) continue;
      assert.ok(!commits.has(position));
      commits.set(position, at);
    }
    for (const [at, kind, position, ids, fetched] of events[peer]) {
      if (kind !== 'durable') continue;
      for (const id of ids) {
        assert.ok(
          id in view.entered && !receipts.has(id),
          'Unexpected or repeated synthetic marker',
        );
        receipts.set(id, { at, position, fetched });
      }
    }
    const rows = Object.entries(view.entered).map(([id, t]) => {
      const receipt = receipts.get(id);
      assert.ok(receipt, 'Card without an observed durable receipt');
      const { at, position, fetched } = receipt;
      const submit = submits.get(position),
        commit = commits.get(position);
      const visible = views[peer].visible[id];
      assert.ok(
        t <= submit &&
          submit <= commit + 2 &&
          commit <= fetched + 2 &&
          fetched <= at &&
          at <= visible + 2,
        'Missing or out-of-order arrival observation. Relative ms for ' +
          role +
          ' [submit, commit, fetched, durable, visible] ' +
          JSON.stringify([submit, commit, fetched, at, visible].map((value) => value - t)),
      );
      return {
        ...(schedules ? { card: { id, submit, commit, fetched } } : {}),
        t,
        position,
        ...(measurePickup ? { pickup: measurePickup(commit, fetched, position) } : {}),
        times: {
          enterToSubmit: submit - t,
          submitToCommit: commit - submit,
          commitToPage: fetched - commit,
          pageToDurable: at - fetched,
          durableToDOM: visible - at,
          total: visible - t,
          sourceSending: overlap(spans[device], 'send', t, submit),
          sourceReceiving: overlap(spans[device], 'receive', t, submit),
          peerSending: overlap(spans[peer], 'send', commit, fetched),
          peerReceiving: overlap(spans[peer], 'receive', commit, fetched),
        },
      };
    });
    if (!rows.length) return { role, silent: true };
    const window = (from, to) => {
      const group = rows.filter((r) => from <= r.t && r.t < to);
      assert.ok(group.length);
      const completed = spans[device].filter(
        (s) => s.start >= from && s.start < to && s.result === 'progress',
      );
      return {
        uploads: new Set(group.map((row) => row.position)).size,
        ...summarize(group.map((row) => row.times)),
        productiveTurns: Object.fromEntries(
          ['send', 'receive'].map((lane) => {
            const matching = completed.filter((s) => s.lane === lane);
            const values = matching.map((s) => s.end - s.start);
            // Optional nested Worker costs include waits on the same queue and any overlapping work.
            // Their means are not additive. Do not retain call sites, commands or raw events.
            const mean =
              matching[0]?.before &&
              Object.fromEntries(
                Object.keys(matching.at(-1).after)
                  .map((k) => [
                    k,
                    Math.round(
                      matching.reduce((sum, s) => sum + (s.after[k] ?? 0) - (s.before[k] ?? 0), 0) /
                        matching.length,
                    ),
                  ])
                  .filter(([, n]) => n),
              );
            return [
              lane,
              values.length
                ? {
                    count: values.length,
                    median: percentile(values, 0.5),
                    p95: percentile(values, 0.95),
                    mean,
                  }
                : { count: 0 },
            ];
          }),
        ),
      };
    };
    const timing = { events: events[device], peerEvents: events[peer], rows, commits, start };
    const preparation =
      process.env.LAB_PREPARATION === '1' ? summarizePreparations(timing) : undefined;
    return {
      role,
      all: window(start, Infinity),
      ...(schedules
        ? {
            cardTurns: summarizeCardTurns(
              rows,
              schedules[device],
              schedules[peer],
              events[device],
              events[peer],
            ),
          }
        : {}),
      ...(preparation ? { preparation } : {}),
      ...(process.env.LAB_READBACK_PROBE === '1'
        ? { readback: summarizeReadbacks({ ...timing, preparation }) }
        : {}),
      ...(process.env.LAB_RECEIVE_ACTIVITY === '1'
        ? { activity: summarizeActivity(events[peer]) }
        : {}),
      ...(process.env.LAB_STATUS_PROBE === '1'
        ? { status: summarizeStatus(events[peer], rows) }
        : {}),
      ...(measurePickup
        ? { pickup: summarizePickup(rows), peerWork: summarizePeerWork(rows, events[peer]) }
        : {}),
      windows: Array.from({ length: Math.round((end - start) / 30000) }, (_, i) => ({
        second: i * 30,
        ...window(
          start + i * 30000,
          i + 1 === Math.round((end - start) / 30000) ? Infinity : start + (i + 1) * 30000,
        ),
      })),
    };
  });
}
