import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { instrumentSendShape, observeSendShape } from './send-shape-probe.mjs';
import { summarizeShapes } from './send-shape-summary.mjs';

for (const name of [
  'accountSyncDriver',
  'accountCapture',
  'accountEnvelopePreparation',
  'accountDelivery',
  'accountReceive',
  'contentStore',
  'warmContent',
]) {
  const id = '/src/crdt/' + name + '.ts';
  let source = readFileSync(new URL('../..' + id, import.meta.url), 'utf8');
  let edits = 0;
  instrumentSendShape(id, (from, to) => {
    assert.equal(source.split(from).length, 2, name + ' ' + from);
    source = source.replace(from, to);
    edits++;
  });
  assert.ok(edits > 0);
}

const labels = [
  'sources',
  'publication',
  'allocation',
  'allocationReadback',
  'grant',
  'envelope',
  'envelopeReadback',
  'signing',
  'proposal',
  'submissionReadback',
];
function trial(between) {
  let at = 0,
    task = {},
    view = {},
    counter = {},
    n = 30;
  const other = {},
    trace = observeSendShape(() => ++at);
  trace.grant();
  trace.bind(task, labels[0]);
  assert.equal(trace.report(), undefined);
  for (const [i, label] of labels.entries()) {
    if (i === 7) {
      task = {};
      if (between) trace.grant();
      trace.grant();
      trace.bind(task, label);
    }
    trace.stage(task, label);
    if ([3, 5, 6, 9].includes(i) || (i === 7 && between)) {
      view = {};
      n++;
    }
    if ([2, 3, 4, 5, 6, 8, 9].includes(i) || (i === 7 && between)) counter = {};
    if (i === 1) trace.authority(task);
    trace.begin(task);
    trace.begin(other);
    trace.authority(other);
    trace.mark(other, 'metadata');
    trace.end(other);
    trace.mark(task, 'begin');
    trace.mark(task, 'metadata');
    for (const name of ['content', 'heads', 'outbound']) {
      trace.mark(task, name + 'Count', n);
      trace.mark(task, name + 'Bounds');
    }
    trace.mark(task, 'complete');
    trace.checked(task, view, counter);
    trace.advanced(task, 16);
    trace.end(task);
  }
  return [100, 'sendShapes', trace.report()];
}
const result = summarizeShapes([trial(false), trial(true)]);
assert.equal(result.pairs, 2);
assert.deepEqual(result.sites.publication.change, { same: 2 });
assert.deepEqual(result.sites.publication.authority, { 1: 2 });
assert.deepEqual(result.sites.allocation.change, { newCounter: 2 });
assert.deepEqual(result.sites.signing.change, { newView: 1, same: 1 });
assert.deepEqual(result.changesWithIntervening, { newView: 1 });
assert.deepEqual(result.changesWithoutIntervening, { same: 1 });
assert.deepEqual(result.intervening, { 0: 1, 1: 1 });
assert.equal(result.total.mean, 80);
assert.equal(result.calls.mean, 100);
assert.equal(result.sites.envelope.countIntervals.mean, 3);
for (const breakTrace of [
  (r) => r.pop(),
  (r) => r[2].marks.pop(),
  (r) => (r[7].turn = r[6].turn),
  (r) => (r[3].marks[2][1] = -10),
  (r) => r[0].counts[0]++,
  (r) => (r[9].rows = 17),
  (r) => (r[8].label = 'envelope'),
  (r) => delete r[4].view,
]) {
  const t = trial(false);
  breakTrace(t[2]);
  assert.throws(() => summarizeShapes([t]));
}
console.log(
  'Verified ten send sites, queue gaps, view and counter changes, nested timings, stray tasks and damaged traces',
);
