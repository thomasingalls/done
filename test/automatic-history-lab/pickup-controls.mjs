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
assert.equal(first.flight.atCommit, 'envelope');
assert.equal(first.flight.atSignal, 'envelope');
assert.equal(first.flight.afterSignal, 5);
assert.equal(first.flight.ms.network, 4);
assert.equal(first.flight.nextReceives, true);
assert.equal(first.flight.carried, false);
assert.equal(first.flight.either, 0); // No evidence of either durable boundary.
assert.equal(first.ties.yielded, 2);
assert.equal(second.ties.progress, 10);
assert.equal(second.flight, undefined);
assert.equal(summary.all.inFlight.wait, 3); // Per card, including a zero.
assert.equal(summary.all.inFlight.waitWhenHit, 6);

const withSend = (hint, tied = false) =>
  pickupTimeline([
    [0, 'grant', 'send', tied],
    [1, 'start', 'send'],
    [2, 'operation', 'opDeliveryStatus'],
    [4, 'operation', 'opSpoolStatus'],
    [5, 'operation', 'opPrepareEnvelope'],
    [15, 'operation', 'opPrepareSubmission'],
    [20, 'operation', 'opSubmit'],
    [21, 'operation', 'sendNetwork'],
    [22, 'operation', 'recordReply'],
    [26, 'operation', 'opDeliveryStatus'],
    [28, 'end', 'send', 'progress'],
    [29, 'grant', 'receive', true],
    [29, 'start', 'receive'],
    [30, 'prepare'],
    [31, 'selection', 'peer', false, 2, 0, 4],
    [32, 'transport'],
    [35, 'collected'],
    [35, 'page'],
    [42, 'end', 'receive', 'progress'],
    [hint, 'content'],
  ]);
const shared = withSend(9);
const one = shared(8, 35, 3);
assert.equal(one.flight.remaining, 20);
assert.equal(one.flight.ms.envelope, 7);
assert.equal(one.flight.post.envelope, 6);
assert.equal(one.flight.ms.finalStatus, 2);
assert.equal(one.flight.envelope, 13);
assert.equal(one.flight.submission, 8);
assert.equal(one.flight.either, 13);
assert.equal(one.flight.carried, true);
assert.equal(withSend(15)(8, 35, 3).flight.either, 8);
assert.equal(withSend(20)(8, 35, 3).flight.either, 0);
assert.equal(withSend(28)(8, 35, 3).flight.signalled, false);
const tied = withSend(9, true)(8, 35, 3);
assert.equal(tied.flight.either, 0);
assert.equal(tied.flight.allEither, 13);
assert.equal(tied.flight.allSubmission, 8);
assert.equal(tied.flight.allEnvelope, 13);
assert.equal(tied.ties.other, 0);
assert.equal(withSend(9)(21, 35, 3).flight.allEither, 0);
assert.equal(shared(10, 35, 3).flight.either, 0); // The only hint predates this commit.
assert.equal(shared(0, 35, 3).flight, undefined); // Equal grant belongs to the later class.
const group = summarizePickup([row(one, 50, 20, 6), row(shared(8, 35, 4), 55, 20, 6)]).all.inFlight;
assert.equal(group.positions, 2);
assert.equal(group.sends, 1);
assert.deepEqual(group.opportunities.either, {
  cards: 2,
  sends: 1,
  carried: 2,
  perCard: 13,
  p95WhenHit: 13,
  followCount: 1,
  followP95: 13,
});
assert.throws(
  () => summarizePickup([row({ ...one, sendInFlight: 19 }, 50, 20, 6)]),
  assert.AssertionError,
);
// The same send begins before the incoming position is accepted. Moving
// acceptance into its response chain must exclude everything done earlier.
const deliverySteps = (from, names) => names.map((name, i) => [from + i, 'deliveryWork', name]);
const load = ['ownedLoad', 'project', 'checkCurrent', 'checkPosition'];
const save = ['witness', 'append', 'beforeCommit', 'proposal', 'commit', 'readback'];
const detail = [
  [1, 'grant', 'send', false],
  [1, 'start', 'send'],
  [2, 'operation', 'opPrepareEnvelope'],
  [3, 'operation', 'opPrepareSubmission'],
  ...deliverySteps(4, [...load, ...save]),
  [14, 'operation', 'opSubmit'],
  [15, 'operation', 'sendNetwork'],
  [16, 'operation', 'recordReply'],
  ...deliverySteps(17, [...load, 'expected', 'decision', ...save]),
  [29, 'operation', 'opDeliveryStatus'],
  [30, 'end', 'send', 'progress'],
  [31, 'grant', 'receive', true],
  [31, 'start', 'receive'],
  [32, 'prepare'],
  [33, 'selection', 'peer', false, 2, 0, 4],
  [34, 'transport'],
  [35, 'page'],
];
const clip = pickupTimeline(detail);
const observed = clip(7.5, 35, 3);
assert.equal(observed.flight.delivery.submission.checkPosition, 0.5);
assert.equal(observed.flight.delivery.submission.ownedLoad, 0);
assert.equal(observed.flight.delivery.record.ownedLoad, 1);
assert.equal(observed.flight.delivery.record.readback, 1);
const late = clip(21.75, 35, 4);
assert.equal(late.flight.delivery.record.expected, 0.25);
assert.equal(late.flight.delivery.record.project, 0);
assert.equal(late.flight.delivery.submission.commit, 0);
assert.equal(
  summarizePickup([row(observed, 50, 22.5, 4), row(late, 42, 8.25, 4)]).all.inFlight.delivery.record
    .expected,
  0.6,
);
assert.throws(
  () => pickupTimeline(detail.filter((e) => e[2] !== 'expected'))(8, 35, 3),
  assert.AssertionError,
);
assert.throws(
  () => pickupTimeline([...detail, [8.5, 'deliveryWork', 'checkPosition']])(8, 35, 3),
  assert.AssertionError,
);

console.log('Pickup timing controls passed');
