import assert from 'node:assert/strict';
import { preparations } from './preparation-summary.mjs';

const round = (n) => Math.round(n * 100) / 100;
const total = (a) => a.reduce((sum, n) => sum + n, 0);
const duration = ({ a, b }) => b - a;
const span = (a, b) => Math.max(0, Math.min(a.b, b.b) - Math.max(a.a, b.a));
function distribution(values) {
  if (!values.length) return { n: 0 };
  const ordered = [...values].sort((a, b) => a - b);
  const at = (f) => round(ordered[Math.ceil(f * ordered.length) - 1]);
  return {
    n: values.length,
    mean: round(total(values) / values.length),
    p50: at(0.5),
    p95: at(0.95),
    max: at(1),
  };
}
function replays(events) {
  const result = [];
  for (const [, kind, v] of events) {
    if (kind !== 'semanticReplay') continue;
    const { marks, ...info } = v;
    const stages = {};
    const a = marks[0][1],
      b = marks.at(-1)[1];
    const expected = [
      'inspect',
      'witness',
      'spool',
      'delivery',
      'inbound',
      'self',
      'observations',
      'index',
      'cleanup',
    ];
    assert.equal(marks.at(-1)[0], 'end');
    assert.ok(marks.length >= 2);
    for (let i = 0; i < marks.length - 1; i++) {
      const [tag, t] = marks[i];
      assert.equal(tag, expected[i]);
      const ms = marks[i + 1][1] - t;
      assert.ok(ms >= 0);
      stages[tag] = round(ms);
    }
    if (v.complete) assert.equal(marks.length, expected.length + 1);
    result.push({ a, b, info: { ...info, ms: round(b - a), stages } });
  }
  return result;
}
const tag = 'submissionReadback';
function calls(preps, full) {
  return preps
    .filter((op) => op.name === 'submission' && op.complete)
    .map((op) => {
      const parts = op.parts.filter((p) => p.tag === tag);
      assert.equal(parts.length, 1);
      const part = parts[0];
      const detail = Object.fromEntries(
        Object.entries(op.detail)
          .filter(([k]) => k.startsWith(tag + '_'))
          .map(([k, n]) => [k.slice(tag.length + 1), round(n)]),
      );
      const replay = full.filter((f) => f.info.job === tag && part.a <= f.a && f.b <= part.b);
      return { ...part, start: op.start, detail, replay };
    });
}
function overlap(calls, cards) {
  // A read can overlap many pickup windows. Count it once, then clip to each
  // window separately to reconstruct phase 811's per-card statistic.
  const waits = new Map();
  const byCard = cards.map((card) => {
    let ms = 0,
      full = 0,
      n = 0;
    for (const read of calls) {
      const t = span(read, card);
      if (!t) continue;
      ms += t;
      n++;
      waits.set(read, (waits.get(read) ?? 0) + 1);
      full += total(read.replay.map((r) => span(r, card)));
    }
    assert.ok(full <= ms + 0.001);
    return { ms, full, n };
  });
  const distinct = [...waits.keys()];
  const mean = (k) => round(total(byCard.map((v) => v[k])) / cards.length);
  return {
    cards: cards.length,
    affected: byCard.filter((r) => r.n).length,
    distinct: waits.size,
    shared: [...waits.values()].filter((n) => n > 1).length,
    maxCards: Math.max(0, ...waits.values()),
    maxReads: Math.max(0, ...byCard.map((r) => r.n)),
    replayCards: byCard.filter((r) => r.full > 0).length,
    replayReads: distinct.filter((r) => r.replay.some((f) => cards.some((c) => span(f, c) > 0)))
      .length,
    mean: mean('ms'),
    replayMean: mean('full'),
  };
}
export function summarizeReadbacks({ events, peerEvents, rows, commits, start, preparation }) {
  const peerReplay = replays(peerEvents);
  const peer = calls(preparations(peerEvents), peerReplay);
  const all = replays(events);
  const own = calls(preparations(events), all).filter((r) => r.start >= start);
  assert.equal(own.length, preparation.submission.n);
  const slow = [...rows]
    .sort((a, b) => b.times.total - a.times.total)
    .slice(0, preparation.slowCount);
  const interval = (r) => ({
    a: commits.get(r.position),
    b: commits.get(r.position) + r.times.commitToPage,
  });
  const duringPickup = overlap(peer, slow.map(interval));
  assert.equal(duringPickup.mean, preparation.duringPickup['submission.' + tag] ?? 0);
  const distributionMs = distribution(own.map(duration));
  if (own.length) {
    assert.equal(distributionMs.mean, preparation.submission.ms[tag].mean);
    assert.equal(distributionMs.p95, preparation.submission.ms[tag].p95);
  }
  const inWindow = all.filter((r) => r.a >= start);
  const refreshes = events.filter(([t, kind]) => t >= start && kind === 'historyRefresh');
  const resets = events.filter(([t, kind]) => t >= start && kind === 'proofCleared');
  const worst = [...own].sort((a, b) => duration(b) - duration(a))[0];
  const routine = own.filter((r) => !r.replay.length);
  return {
    reads: distributionMs,
    withoutReplay: distribution(routine.map(duration)),
    physical: own.filter((r) => 'physical' in r.detail).length,
    over100: own.filter((r) => duration(r) > 100).length,
    over100WithoutReplay: routine.filter((r) => duration(r) > 100).length,
    withReplay: own.length - routine.length,
    ...(worst
      ? {
          atMax: {
            ms: round(duration(worst)),
            detail: worst.detail,
            replay: worst.replay.map((f) => f.info.reason),
          },
        }
      : {}),
    historyRefreshes: {
      total: refreshes.length,
      withProof: refreshes.filter(([, , had]) => had).length,
      retained: refreshes.filter(([, , , kept]) => kept).length,
    },
    resets: {
      total: resets.length,
      history: resets.filter(([, , cause]) => cause === 'history').length,
      historyWithProof: resets.filter(([, , cause, had]) => cause === 'history' && had).length,
    },
    replays: inWindow.map((r) => r.info),
    peerReplay: peerReplay
      .filter((f) => f.a >= start)
      .map((f) => {
        const clipped = slow.map((r) => span(f, interval(r)));
        return {
          job: f.info.job,
          reason: f.info.reason,
          ms: f.info.ms,
          slowCards: clipped.filter((n) => n > 0).length,
          slowMean: round(total(clipped) / slow.length),
          allCards: rows.filter((r) => span(f, interval(r)) > 0).length,
        };
      }),
    duringPickup,
    allCards: overlap(peer, rows.map(interval)),
  };
}
