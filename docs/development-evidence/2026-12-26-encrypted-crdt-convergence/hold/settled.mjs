// Does an admitted snapshot settle what an identifier means? Four devices share starting text.
// A is covered by the snapshot. C claims the same identifier in a stream the snapshot's cut does
// not cover. A healthy device had read only C, went offline, deleted C and uploads much later.
import assert from 'node:assert/strict';
import { weigh } from './weigh.mjs';
import { lib, idsOf } from './lib.mjs';
const { Y } = lib;
const open = (writer, ...frames) => {
  const doc = new Y.Doc({ gc: false });
  for (const f of frames) Y.applyUpdate(doc, f);
  doc.clientID = writer;
  return doc;
};
const edit = (doc, op) => {
  let out;
  doc.once('update', (b) => (out = b.slice()));
  op(doc.getText('master'));
  return out;
};
const base = edit(open(1), (t) => t.insert(0, 'abc'));
const world = (writer) => {
  const A = edit(open(73, base), (t) => t.insert(0, 'A'));
  const C = edit(open(writer, base), (t) => t.insert(0, 'C'));
  return { A, C, removesC: edit(open(90, base, C), (t) => t.delete(0, 1)) };
};
const { A, C, removesC } = world(73);
const snapshot = Y.encodeStateAsUpdate(open(1, base, A));
// The same healthy device, had it installed the snapshot first and deliberately deleted A.
const removesA = edit(open(90, snapshot), (t) => t.delete(0, 1));
assert.deepEqual(removesA, removesC);
console.log('deleting A after the snapshot and deleting C before it: identical bytes');
const incoming = (c, removal) => [
  { publisher: 'faulty', position: 1, updates: [c] },
  { publisher: 'healthy', position: 1, updates: [removal] },
];
const receive = (settled, c = C, removal = removesC) => {
  const v = weigh(lib, [base, snapshot], incoming(c, removal), { settled });
  const doc = open(99, base, snapshot);
  for (const e of incoming(c, removal))
    if (e.position <= v.ceilings[e.publisher]) Y.applyUpdate(doc, e.updates[0]);
  return { text: doc.getText('master').toString(), ...v };
};
const twin = world(74);
const expected = receive(new Set(), twin.C, twin.removesC);
assert.deepEqual(expected.disputed, []);
assert.equal(expected.text, 'Aabc');
console.log('intended result, with C at its own identifier:', expected.text);
const wrong = receive(idsOf(snapshot));
assert.equal(wrong.text, 'abc');
assert.equal(wrong.ceilings.healthy, 1);
console.log('snapshot treated as settled: healthy deletion admitted, A lost,', wrong.text);
const right = receive(idsOf(base));
assert.equal(right.text, 'Aabc');
assert.deepEqual(right.disputed, ['73:0']);
assert.equal(right.ceilings.healthy, 0);
console.log('only starting text settled: disputed', right.disputed.join(), 'held, ', right.text);
