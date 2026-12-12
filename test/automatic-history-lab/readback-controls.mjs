import assert from 'node:assert/strict';
import { summarizePreparations } from './preparation-summary.mjs';
import { summarizeReadbacks } from './readback-summary.mjs';

function read(a, b, physical = false) {
  const steps = ['queue', 'proposal', 'witness', 'localSeal', 'reserveWrite', 'commitWrite'].map(
    (k, i) => [k, a - 6 + i],
  );
  steps.push(['submissionReadback', a], ['returnSubmission', b], ['end', b + 1]);
  return [
    b + 1,
    'prep',
    {
      name: 'opPrepareSubmission',
      steps,
      inner: physical ? [['physical', 1, 'submissionReadback']] : [],
    },
  ];
}
function replay(job, reason, a, complete) {
  const tags = complete
    ? [
        'inspect',
        'witness',
        'spool',
        'delivery',
        'inbound',
        'self',
        'observations',
        'index',
        'cleanup',
        'end',
      ]
    : ['inspect', 'end'];
  const marks = tags.map((tag, i) => [tag, a + i * 15]);
  return [marks.at(-1)[1], 'semanticReplay', { job, reason, marks, complete }];
}
const events = [
  [1, 'proofCleared', 'history', true],
  [2, 'historyRefresh', true, true],
  [3, 'historyRefresh', true, false],
  [4, 'historyRefresh', false, false],
  replay('submissionReadback', 'no-proof', 20, true),
  read(10, 180),
  replay('warm-audit', 'audit', 190, false),
  read(220, 230, true),
];
const rows = Array.from({ length: 21 }, (_, position) => ({
  position,
  t: 0,
  times: { total: 500 - position, enterToSubmit: 1, commitToPage: position === 0 ? 220 : 70 },
}));
const commits = new Map(rows.map(({ position: p }) => [p, p === 0 ? 5 : p === 1 ? 100 : 300]));
const input = { events, peerEvents: events, rows, commits, start: 0 };
const preparation = summarizePreparations(input);
const check = (patch = {}) => summarizeReadbacks({ ...input, preparation, ...patch });
const result = check();
assert.deepEqual(result.reads, { n: 2, mean: 90, p50: 10, p95: 170, max: 170 });
assert.deepEqual(result.duringPickup, {
  cards: 2,
  affected: 2,
  distinct: 2,
  shared: 1,
  maxCards: 2,
  maxReads: 2,
  replayCards: 2,
  replayReads: 1,
  mean: 122.5,
  replayMean: 95,
});
assert.equal(result.allCards.affected, 2);
assert.equal(result.withReplay, 1);
assert.equal(result.over100, 1);
assert.equal(result.withoutReplay.max, 10);
assert.equal(result.physical, 1);
assert.deepEqual(result.atMax.replay, ['no-proof']);
assert.equal(result.resets.historyWithProof, 1);
assert.deepEqual(result.historyRefreshes, { total: 3, withProof: 2, retained: 1 });
assert.equal(result.replays[0].stages.inbound, 15);
assert.equal(result.peerReplay[0].slowMean, 95);
assert.equal(result.peerReplay[1].slowMean, 7.5);
assert.equal(result.replays[1].complete, false);
assert.ok(!JSON.stringify(result).includes('"marks"'));
assert.equal(check({ events: [read(10, 180), read(220, 230)] }).over100WithoutReplay, 1);
assert.equal(
  check({ events: [replay('capture', 'unsupported', 20, true), read(10, 180), read(220, 230)] })
    .withReplay,
  0,
);
assert.throws(() => check({ peerEvents: [read(10, 179), read(220, 230)] }));
assert.throws(() => check({ events: [read(10, 179), read(220, 230)] }));
for (const alter of [
  (m) => m.splice(3, 1),
  (m) => {
    m[2][1] = 0;
  },
  (m) => {
    m.at(-1)[0] = 'absent';
  },
  (m) => m.splice(-2, 1),
]) {
  const broken = structuredClone(events);
  alter(broken.find(([, kind]) => kind === 'semanticReplay')[2].marks);
  assert.throws(() => check({ events: broken }));
}
console.log(
  'Verified distinct reads, shared and clipped waits, task attribution, audit separation and damaged timings',
);
