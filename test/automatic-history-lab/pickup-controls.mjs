import assert from 'node:assert/strict';
import { pickupTimeline, summarizePickup, summarizePeerWork } from './pickup-summary.mjs';

// A commit during a send. The next receive checks itself and yields,
// another send wins a tie, then the target page arrives from the peer.
const events = [
  [0, 'grant', 'send', false, true],
  [1, 'start', 'send'],
  [2, 'operation', 'opPrepareEnvelope'],
  [4, 'content'],
  [5, 'operation', 'sendNetwork'],
  [9, 'end', 'send', 'progress'],
  [10, 'alarm', 1],
  [13, 'grant', 'receive', true, true],
  [13, 'start', 'receive'],
  [14, 'authority'],
  [15, 'discovery'],
  [17, 'history'],
  [18, 'sweep'],
  [19, 'prepare'],
  [20, 'selection', 'self', false, 80, 0, 1],
  [21, 'transport'],
  [22, 'collected'],
  [23, 'page'],
  [25, 'end', 'receive', 'yielded'],
  [26, 'grant', 'send', true, true],
  [27, 'start', 'send'],
  [29, 'end', 'send', 'progress'],
  [30, 'grant', 'receive', true, false],
  [30, 'start', 'receive'],
  [30, 'prepare'],
  [33, 'selection', 'peer', false, 5, 0, 1],
  [34, 'transport'],
  [38, 'collected'],
  [40, 'page'],
  [45, 'durable', 6, [], 40],
  [49, 'end', 'receive', 'progress'],
  [50, 'grant', 'send', true, true],
  [50, 'start', 'send'],
  [60, 'end', 'send', 'progress'],
  [60, 'grant', 'receive', true, false],
  [60, 'start', 'receive'],
  [60, 'prepare'],
  [61, 'selection', 'peer', false, 6, 3, null],
  [62, 'page'],
];
const measure = pickupTimeline(events);
const first = measure(3, 40, 6);
assert.deepEqual(first.ms, {
  opPrepareEnvelope: 2,
  sendNetwork: 4,
  unarmed: 4,
  waitingDeadline: 1,
  dueGap: 2,
  receiveOther: 1,
  authority: 1,
  discovery: 2,
  history: 1,
  sweep: 1,
  self: 6,
  sendOther: 2,
  targetPrepare: 3,
  targetSign: 1,
  targetTransport: 4,
  targetReturn: 2,
});
assert.equal(first.sendInFlight, 6);
assert.equal(first.bothDueAfterSignalMs, 2);
assert.equal(first.signalDelay, 1);
assert.ok(first.counters.yielded && first.counters.readSelf && first.counters.signalDuringSend);
assert.equal(first.counters.selfPending, false);
const second = measure(32, 62, 7);
assert.equal(second.ms.priorFetch, 8);
assert.equal(second.ms.priorProcess, 5);
assert.equal(second.ms.priorAfterDurable, 4);
assert.equal(second.bothDueAfterProgressMs, 10);
assert.equal(second.bothDueAfterNarrowMs, 10);
assert.ok(second.counters.narrowWithinFour && second.counters.beyondTip);
assert.equal(second.signalDelay, undefined);
assert.equal(first.bothDueAfterNarrowMs, 0);
assert.ok(second.counters.pastWidth && second.counters.targetKnown && second.counters.targetCached);
const row = (pickup, total, peerSending, peerReceiving) => ({
  pickup,
  times: { total, peerSending, peerReceiving, commitToPage: pickup.elapsed },
});
const summary = summarizePickup([row(first, 60, 8, 22), row(second, 80, 10, 19)]);
assert.equal(summary.slowPickup.cards.readSelf, 1);
assert.equal(summary.slowArrival.cards.targetCached, 1);
assert.equal(summary.slowArrival.nextSignalMs, null);
assert.throws(() => summarizePickup([row(first, 60, 9, 22)]), assert.AssertionError);
assert.throws(() => measure(3, 40, 7), assert.AssertionError);
assert.throws(() => measure(3, 23, 6), assert.AssertionError);
assert.throws(() => measure(3, 41, 6), assert.AssertionError);
assert.equal(measure(40.5, 40, 6).counters.clockClamped, true);
assert.deepEqual(
  summarizePeerWork(
    [
      { times: { commitToPage: 10, pageToDurable: 20, durableToDOM: 2 } },
      { times: { commitToPage: 5, pageToDurable: 7, durableToDOM: 30 } },
    ],
    events,
  ),
  {
    self: 1,
    cached: 1,
    transports: 2,
    widths: [0, 1, 0, 0, 0, 0, 0, 0, 0],
    durableP50: 12,
    durableP95: 30,
    displayP50: 32,
    displayP95: 42,
  },
);
console.log('Pickup timing controls passed');
