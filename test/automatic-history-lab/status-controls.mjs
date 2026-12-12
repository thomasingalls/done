import assert from 'node:assert/strict';
import { summarizeStatus } from './status-summary.mjs';

const call = (time, side = 'before') => [
  time + 20,
  'statusRead',
  side,
  [
    ['request', 0],
    ['queue', 1],
    ['grant', 9],
    ['authority', 9],
    ['select', 12],
    ['load', 12],
    ['shape', 12],
    ['counter', 13],
    ['audit', 14],
    ['validate', 15],
    ['project', 18],
    ['settle', 18],
    ['done', 19],
  ].map(([k, t]) => [k, t + time]),
  [
    { kind: 'flush', start: time - 2, end: time + 5 },
    { kind: 'capture', start: time + 6, end: time + 8 },
  ],
];
const events = [
  [21, 'prepare'],
  [0, 'sweep'],
  call(1),
  call(28, 'after'),
  call(54),
  [75, 'prepare'],
  [76, 'end'],
  [80, 'sweep'],
];
const row = (from, to, sweep, ms) => ({
  times: { total: ms },
  pickup: { fetched: to, elapsed: to - from, ms: { sweep } },
});
const rows = [row(0, 77, 21, 80), row(4, 77, 17, 100), row(21, 77, 0, 60)];
const summary = summarizeStatus(events, rows);
assert.equal(summary.first.n, 1);
assert.equal(summary.first.mean, 19);
assert.equal(summary.first.stageMean['behind-flush'], 4);
assert.equal(summary.first.stageMean['behind-capture'], 2);
assert.equal(summary.first.stageMean.queueOther, 2);
assert.equal(summary.first.stageMean.authority, 3);
assert.equal(summary.sweep.mean, 21);
assert.equal(summary.slowCards.stageMean['behind-flush'], 2);
assert.equal(summary.slowCards.stageMean.leave, 1);
assert.equal(summary.slowCards.mean, 17);
assert.equal(summary.allCards.mean, 12.67);
assert.equal(summary.later.n, 1);
assert.equal(summary.after.n, 1);
// A single long queue wait can delay many cards. It remains one read and
// only its intersection with each card's pickup counts toward that card.
const long = call(1);
for (const mark of long[3].slice(2)) mark[1] += 500;
long[0] += 500;
long[4][1].end += 500;
const delayed = summarizeStatus(
  [[0, 'sweep'], long, [521, 'prepare']],
  [row(0, 550, 521, 750), row(100, 550, 421, 640), row(500, 550, 21, 320)],
);
assert.equal(delayed.first.n, 1);
assert.equal(delayed.first.atMax['behind-capture'], 502);
assert.equal(delayed.allCards.mean, 321);
assert.equal(delayed.slowCards.mean, 521);
const full = call(1);
full[3].splice(6, 4, ['full', 13]);
const replay = summarizeStatus([[0, 'sweep'], full, [21, 'prepare']], rows);
assert.equal(replay.full, 1);
assert.equal(replay.first.stageMean.full, 6);
assert.equal(replay.first.stageMean.validate, undefined);
assert.throws(() => summarizeStatus(events, [row(9, 77, 21, 30)]));
assert.throws(() => summarizeStatus(events.slice(0, 2), rows));
assert.throws(() => summarizeStatus([...events, call(1)], rows));
const reversed = structuredClone(events);
reversed[2][3][4][1] = 3;
assert.throws(() => summarizeStatus(reversed, rows));
const overlap = structuredClone(events);
overlap[2][4][0].end = 80;
assert.throws(() => summarizeStatus(overlap, rows));
console.log('First, subsequent, clipped and queued status timings checked');
