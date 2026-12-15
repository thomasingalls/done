import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { instrumentWindowHints, instrumentTurns } from './card-turn-probe.mjs';
import { makeTimeline, attributeTurn, summarizeCardTurns } from './card-turn-summary.mjs';

for (const [file, windowSide] of [
  ['workspaceBridge', true],
  ['workspaceBridge', false],
  ['accountSyncDriver', false],
]) {
  const id = '/src/crdt/' + file + '.ts';
  let code = readFileSync(new URL('../..' + id, import.meta.url), 'utf8');
  function replace(from, to) {
    assert.equal(code.split(from).length, 2, from);
    code = code.replace(from, to);
  }
  if (windowSide) instrumentWindowHints(replace);
  else assert.ok(instrumentTurns(id, replace));
}
const state = (at, s, r, b = null, raw = s) => [at, 'state', at, s, r, b, raw];
const grant = (at, id, lane, tie = false) => [at, 'grant', id, lane, tie];
const release = (at, id) => [at, 'release', id];
const select = (at, id) => [at, 'allocate', id];
const trace = (timeline, hints = []) => ({ timeline, hints });
const local = trace(
  [
    state(0, null, 0),
    grant(1, 1, 'receive'),
    [3, 'hint', 11],
    state(3, 10, null, 10, 5),
    state(9, 12, null, 12, 5),
    release(16, 1),
    state(16, 12, 16, 12, 5),
    grant(17, 2, 'send', true),
    release(21, 2),
    state(21, 25, 21, 25, 22),
    state(26, 25, 21, 25, 22),
    grant(26, 3, 'receive', true),
    state(27, 25, null, 25, 22),
    release(33, 3),
    state(33, 25, null, 25, 22),
    grant(35, 4, 'send'),
    select(37, 4),
    [38, 'hint', 12],
    release(45, 4),
  ],
  [
    [
      11,
      2.5,
      [
        ['a', 2],
        ['b', 2.4],
      ],
    ],
    [12, 37.5, [['c', 37.2]]],
  ],
);
const events = [[20, 'end', 'send', 'batching']];
const sender = makeTimeline(local, events);
const sample = attributeTurn(sender, 'send', 3, 41);
assert.deepEqual(sample.x, {
  otherDeadline: 3,
  batchExtension: 10,
  unarmed: 0,
  priorLane: 4,
  readyIdle: 4,
  readyTie: 7,
  readyOther: 4,
  readyWait: 15,
  finalReadyWait: 10,
  untilCarryingTurn: 32,
  carrying: 6,
  priorInFlight: 0,
  inFlight: 4,
  laterTie: 7,
  laterSolo: 0,
  busyIdle: 0,
  busyProgress: 0,
  busyOther: 4,
  prelude: 2,
  afterBatchGate: 4,
});
assert.ok(sample.deferred);
assert.equal(attributeTurn(sender, 'send', 38, 41).x.readyWait, 0);
const peer = trace([
  state(0, 0, null),
  grant(1, 1, 'send'),
  state(43, null, 47),
  release(49, 1),
  state(49, null, 47),
  grant(50, 2, 'receive'),
  release(56, 2),
  state(56, null, 56),
  grant(58, 3, 'receive'),
  release(64, 3),
]);
const receiver = makeTimeline(peer, [
  [40, 'operation', 'opPrepareEnvelope'],
  [48, 'operation', 'sendNetwork'],
]);
const r = attributeTurn(receiver, 'receive', 42, 63);
assert.equal(r.x.unarmed, 1);
assert.equal(r.x.otherDeadline, 4);
assert.equal(r.x.priorLane, 6);
assert.equal(r.x.readyWait, 5);
assert.equal(r.x.finalReadyWait, 2);
assert.equal(r.x.carrying, 5);
assert.equal(r.x.inFlight, 2);
assert.equal(r.x.preparation, 1);
assert.equal(r.x.transport, 1);
const tied = makeTimeline(
  trace([
    state(1, 1, 1),
    grant(4, 1, 'send', true),
    release(8, 1),
    state(8, null, 8),
    grant(9, 2, 'receive'),
  ]),
  [[3, 'content']],
);
assert.equal(attributeTurn(tied, 'receive', 2, 10).x.afterSignalTie, 4);
assert.equal(attributeTurn(tied, 'receive', 5, 10).x.afterSignalTie, 0);
assert.equal(attributeTurn(tied, 'receive', 5, 10).x.inFlight, 3);
assert.equal(attributeTurn(receiver, 'receive', 53, 63).x.priorInFlight, 3);
assert.equal(attributeTurn(receiver, 'receive', 59, 63).x.carrying, 4);
const rows = ['a', 'b', 'c'].map((id, i) => ({
  t: [1, 2, 37][i],
  card: { id, submit: 41, commit: 42, fetched: 63 },
  position: 9,
  times: {
    total: 68 - [1, 2, 37][i],
    enterToSubmit: 41 - [1, 2, 37][i],
    pageToDurable: 2,
    durableToDOM: 3,
  },
}));
const summary = summarizeCardTurns(rows, local, peer, events, []);
assert.equal(summary.all.n, 3);
assert.equal(summary.leaders.n, 1);
assert.equal(summary.followers.n, 2);
assert.equal(summary.followers.send.laterThanBatchGate, 1);
assert.equal(summary.all.send.deferrals, 2);
assert.equal(summary.slow.send.ms.readyWait.mean, 15);
assert.ok(!JSON.stringify(summary).includes('"id"'));
assert.throws(
  () => makeTimeline(trace(local.timeline, [[98, 2, [['a', 1]]]]), []),
  /missing local hint/,
);
assert.throws(() => makeTimeline(trace([...local.timeline, [46, 'hint', 11]]), []));
assert.throws(() => makeTimeline(trace([state(1, null, 9), grant(2, 1, 'receive')]), []));
assert.throws(() => attributeTurn(sender, 'receive', 3, 41), /carrying/);
assert.throws(() => makeTimeline(trace([state(1, 1, 1), grant(5, 1, 'send'), release(3, 1)]), []));
console.log(
  'Verified anchors, coalescing, deadline changes, deferrals, ties, earlier and in-flight turns',
);
