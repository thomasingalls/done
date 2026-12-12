import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { instrumentAudit } from './audit-probe.mjs';
import { summarizeAudits } from './audit-summary.mjs';

// Check the exact diagnostic injection sites without building an application.
for (const name of [
  'cpuBudget',
  'accountCapture',
  'contentStore',
  'accountReceive',
  'contentMaintenance',
  'warmAuditScheduler',
  'warmContent',
]) {
  const id = '/src/crdt/' + name + '.ts';
  let source = readFileSync(new URL('../..' + id, import.meta.url), 'utf8');
  let edits = 0;
  instrumentAudit(id, (from, to) => {
    assert.equal(source.split(from).length, 2, name + ' ' + from);
    source = source.replace(from, to);
    edits++;
  });
  assert.ok(edits > 0);
}
const turn = (marks, details = {}) => [
  marks.at(-1)[1],
  'auditTurn',
  {
    marks,
    cause: '',
    result: false,
    rows: 256,
    positions: 5,
    continuing: false,
    ...details,
  },
];
const first = turn(
  [
    ['start', 101],
    ['grant', 104, true],
    ['physical', 105, [2, 1050, 5]],
    ['release', 106],
  ],
  { result: 'interrupted', cause: 'queue', rows: 1050 },
);
const second = turn(
  [
    ['start', 110],
    ['grant', 114, false],
    ['physical', 114, [2, 1100, 5]],
    ['slice', 115, [48, 64]],
    ['saved', 116, 64],
    ['physicalEnd', 117, true],
    ['authority', 118],
    ['reference', 119],
    ['disk', 119],
    ['opened', 121, 70],
    ['matched', 124, true],
    ['validate', 125],
    ['copy', 127, 70],
    ['verify', 130],
    ['release', 138],
  ],
  {
    result: 'interrupted',
    cause: 'activity+queue',
    arrival: [133, 'capture'],
    input: 136,
    rows: 1100,
  },
);
const third = turn(
  [
    ['start', 171],
    ['grant', 175, false],
    ['physical', 176, [2, 256, 5]],
    ['physicalEnd', 177, true],
    ['authority', 178],
    ['reference', 179],
    ['disk', 179],
    ['opened', 181, 70],
    ['matched', 183, true],
    ['validate', 184],
    ['copy', 185, 70],
    ['verify', 186],
    ['compare', 203],
    ['equal', 204],
    ['release', 205],
  ],
  { result: true },
);
const pass = [
  116,
  'auditPass',
  { rows: 64, targetAtStart: 64, attempts: 5, slices: 4, backgroundRows: 16 },
];
const replay = [
  137,
  'semanticReplay',
  {
    reason: 'audit',
    marks: [
      ['inspect', 131],
      ['end', 137],
    ],
    complete: false,
  },
];
const progress = [131, 'auditProgress', { marks: second[2].marks.slice(0, -1) }];
const check = (events) => summarizeAudits(events, 100, 150, 170, 210);
const summary = check([first, pass, progress, replay, second, third]);
assert.equal(summary.turns, 3);
assert.equal(summary.slices.writing.alreadyPending, 1);
assert.deepEqual(summary.slices.writing.outcomes, { queue: 1 });
assert.deepEqual(summary.slices.writing.holds, { n: 1, total: 2, max: 2 });
assert.equal(summary.slices.writing.forced, 1);
assert.equal(summary.passes[0].at, 16);
assert.deepEqual(summary.replays, [{ at: 31, ms: 6, complete: false, last: 'inspect' }]);
assert.equal(summary.unfinished.length, 0);
assert.deepEqual(check([progress]).unfinished, [{ at: 14, last: 'verify', lastAt: 30 }]);
const [a, b] = summary.reference;
assert.equal(a.outcome, 'activity+queue');
assert.equal(a.beforeVerify, 16);
assert.equal(a.durations.start, 4);
assert.equal(a.overlap, 5);
assert.equal(a.inputOverlap, 2);
assert.equal(a.hold, 24);
assert.equal(a.advanced, 16);
assert.equal(a.readRows, 70);
assert.equal(b.phase, 'quiet');
assert.equal(b.equal, 104);
assert.equal(b.outcome, 'complete');
const timed = structuredClone(second);
timed[2].timers = {
  checkpoints: 2,
  triples: 1,
  longest: 1,
  outer: [2, 2],
  inner: [1, 1],
  maintenance: [1, 1],
  elapsed: 5,
};
const measurement = check([timed]).reference[0].timers;
assert.equal(measurement.waiting, 4);
assert.equal(measurement.finished, false);
assert.deepEqual(check([[133, 'auditProgress', timed[2]]]).unfinished[0].timers, measurement);
for (const change of [{ elapsed: 3 }, { longest: 2 }, { checkpoints: 0 }, { outer: [0, 0] }]) {
  const invalid = structuredClone(timed);
  Object.assign(invalid[2].timers, change);
  assert.throws(() => check([invalid]));
}
for (const change of [
  (r) => (r.marks[1][1] = 160),
  (r) => (r.marks[4][2] = 65),
  (r) => r.marks.splice(-2, 0, ['disk', 131]),
  (r) => (r.arrival[0] = 110),
  (r) => (r.result = true),
]) {
  const broken = structuredClone(second);
  change(broken[2]);
  assert.throws(() => check([broken]));
}
assert.throws(() => check([[116, 'auditPass', { ...pass[2], rows: 63 }]]));
const scan = turn([
  ['start', 100],
  ['grant', 101, false],
  ['physical', 101, [50, 1025, 60]],
  ['shape', 102, [50, false, false]],
  ['metaEnd', 103],
  ['contentCount', 105],
  ['contentEnd', 106],
  ['headsCount', 107],
  ['headsEnd', 108],
  ['outboundCount', 110],
  ['outboundEnd', 111],
  ['mac', 112],
  ['checked', 113],
  ['slice', 114, [16, 60]],
  ['saved', 116, 32],
  ['physicalEnd', 117, false],
  ['release', 118],
]);
const stop = turn(
  [
    ['start', 121],
    ['grant', 122, true],
    ['physical', 122, [257, 1027, 61]],
    ['shape', 123, [257, true, false]],
    ['metaEnd', 125],
    ['release', 129],
  ],
  { cause: 'queue', result: 'interrupted' },
);
const measured = check([scan, stop]).slices.writing.scan;
assert.deepEqual(measured.all, { jobs: 2, hold: 24, shape: 16, mac: 1, batch: 2, other: 5 });
assert.equal(measured.advanced.jobs, 1);
assert.deepEqual(measured.noAdvance, measured.alreadyPending);
assert.equal(measured.due.hold, 7);
assert.equal(measured.semanticOnly.hold, 17);
assert.equal(measured.stages.metaEnd.total, 6);
assert.deepEqual(measured.pressureMax, [257, 1027, 61]);
for (const [i, name] of [
  [4, 'headsEnd'],
  [5, 'mac'],
]) {
  const bad = structuredClone(scan);
  bad[2].marks[i][0] = name;
  assert.throws(() => check([bad]));
}
const missed = structuredClone(stop);
missed[2].marks[3][2][1] = false;
assert.throws(() => check([missed]));
console.log(
  'Verified audit anchors, pressure, cursor progress, interruption, queue overlap, completion and censored attempts',
);
