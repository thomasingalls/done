import assert from 'node:assert/strict';
import { preparations, summarizePreparations } from './preparation-summary.mjs';

// Each event carries ranges only. The reducer must count repeated stages, trim
// both crossing edges and leave inner timers out of the elapsed-time sum.
function operation(at, envelope) {
  const write = ['witness', 'reserveWrite', 'localSeal', 'commitWrite'];
  const labels = envelope
    ? ['durable', 'queue', 'allocation', ...write, ...write, ...write, 'returnWire', 'end']
    : ['queue', 'proposal', ...write, 'returnSubmission', 'end'];
  return [
    at + labels.length - 1,
    'prep',
    {
      name: envelope ? 'opPrepareEnvelope' : 'opPrepareSubmission',
      steps: labels.map((label, i) => [label, at + i]),
      inner: [['load', 0.75, envelope ? 'allocation' : 'proposal']],
    },
  ];
}
const env = operation(1, true),
  sub = operation(18, false);
const summary = summarizePreparations({
  events: [env, sub],
  peerEvents: [operation(30, false), operation(40, true)],
  rows: [
    { t: 5, times: { total: 50, enterToSubmit: 15, commitToPage: 11 }, position: 3 },
    { t: 10, times: { total: 10 }, position: 4 },
  ],
  commits: new Map([
    [3, 32],
    [4, 41],
  ]),
  start: 0,
});
assert.equal(summary.slowCount, 1);
assert.deepEqual(summary.envelope.ms.total, { mean: 16, p95: 16 });
assert.equal(summary.envelope.ms.witness.mean, 3);
assert.equal(summary.submission.nested.load.mean, 0.75);
assert.equal(summary.submission.detail.proposal_load.mean, 0.75);
assert.equal(summary.beforeSubmit.envelope, 12);
assert.equal(summary.beforeSubmit.submission, 2);
assert.equal(summary.duringPickup.submission, 5);
assert.equal(summary.duringPickup.envelope, 3);
assert.equal(summary.duringPickup['envelope.allocation'], 1);
assert.equal(summary.duringPickup['envelope.witness'], undefined);
assert.throws(() => preparations([sub, operation(19, true)]));
for (const missing of ['reserveWrite', 'witness', 'localSeal', 'commitWrite', 'proposal', 'end']) {
  const dropped = structuredClone(sub);
  dropped[2].steps = dropped[2].steps.filter(([tag]) => tag !== missing);
  assert.throws(() => preparations([dropped]));
}
const quiet = [
  3,
  'prep',
  {
    name: 'opPrepareEnvelope',
    steps: [
      ['durable', 1],
      ['selection', 2],
      ['end', 3],
    ],
    inner: [],
  },
];
assert.equal(preparations([quiet])[0].complete, false);
const backwards = structuredClone(env);
backwards[2].steps[1][1] = 0;
assert.throws(() => preparations([backwards]));
console.log('Verified step accounting, clipped overlap, nonproductive work and incomplete traces');
