// Standalone arithmetic check for the test-only aggregate. Two cards share one accepted
// position and one durable append, with an overlapping send on the peer.
import assert from 'node:assert/strict';
import { summarizeArrival } from '../../../test/automatic-history-lab/arrival-summary.mjs';

const sample = {
  start: 0,
  end: 30000,
  views: [
    { entered: { 'Timing A 0': 10, 'Timing A 1': 40 }, visible: { 'Timing B 0': 230 } },
    { entered: { 'Timing B 0': 90 }, visible: { 'Timing A 0': 200, 'Timing A 1': 205 } },
  ],
  events: [
    [
      [20, 'start', 'send'],
      [100, 'submit', 1001],
      [120, 'end', 'send', 'progress'],
      [135, 'start', 'receive'],
      [220, 'durable', 102, ['Timing B 0'], 160],
      [240, 'end', 'receive', 'progress'],
    ],
    [
      [105, 'start', 'send'],
      [125, 'submit', 102],
      [155, 'end', 'send', 'progress'],
      [155, 'start', 'receive'],
      [185, 'durable', 1001, ['Timing A 0', 'Timing A 1'], 170],
      [215, 'end', 'receive', 'progress'],
    ],
  ],
  accepted: [
    ['A', 1001, 110],
    ['B', 102, 130],
  ],
};
const [a, b] = summarizeArrival(sample);
assert.equal(a.all.count, 2);
assert.equal(a.all.uploads, 1);
assert.deepEqual(a.all.slowMean, {
  enterToSubmit: 90,
  submitToCommit: 10,
  commitToPage: 60,
  pageToDurable: 15,
  durableToDOM: 15,
  total: 190,
  sourceSending: 80,
  sourceReceiving: 0,
  peerSending: 45,
  peerReceiving: 15,
});
assert.equal(b.all.p95.total, 140);
for (const damage of [
  (input) => input.accepted.shift(),
  (input) => input.events[0].splice(1, 1),
  (input) => input.events[1][4][3].pop(),
  (input) => input.events[1][4][3].push('Timing A 0'),
  (input) => (input.events[1][4][0] = 220),
]) {
  const changed = structuredClone(sample);
  damage(changed);
  assert.throws(() => summarizeArrival(changed));
}
