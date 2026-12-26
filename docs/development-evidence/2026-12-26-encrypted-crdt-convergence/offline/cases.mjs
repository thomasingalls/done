import assert from 'node:assert/strict';
import { fileURLToPath } from 'node:url';
import { build } from 'vite';
import { observer } from './basis.mjs';

const bundle = await build({
  configFile: false,
  logLevel: 'error',
  build: {
    write: false,
    minify: false,
    target: 'esnext',
    lib: { entry: fileURLToPath(new URL('./bindings.mjs', import.meta.url)), formats: ['es'] },
    rolldownOptions: { output: { codeSplitting: false } },
  },
});
const { output } = Array.isArray(bundle) ? bundle[0] : bundle;
assert.equal(output.length, 1);
assert.deepEqual(output[0].imports, []);
const {
  Y,
  decodeIdentityFrame,
  encodeSourceCapsule,
  decodeSourceCapsule,
  encodeEnvelopeBody,
  sameDocState,
  hasPendingUpdates,
} = await import('data:text/javascript;base64,' + Buffer.from(output[0].code).toString('base64'));

const { inspect, capture, check } = observer(Y, decodeIdentityFrame);
const fresh = () => new Y.Doc({ gc: false });
const base = new Map();
const route = {
  credential: '11'.repeat(16),
  principal: '22'.repeat(16),
  workspace: '33'.repeat(16),
  epoch: 1,
  generation: 1,
};
const update = (bytes) => ({ kind: 'human', actor: route.principal, bytes });
const body = (bytes) =>
  encodeEnvelopeBody({ actor_kind: 'human', actor_id: route.principal, updates: [bytes] });
function local(serial, bytes, scope = route, index = 0) {
  // Synthetic deterministic intent IDs. The product draws these randomly.
  const id = serial.toString(16).padStart(32, '0');
  const sources = Array.from({ length: index + 1 }, () => update(bytes));
  const decoded = decodeSourceCapsule(encodeSourceCapsule({ ...scope, id, v: 1, sources }), scope);
  const source = decoded.sources[index];
  return {
    workspace: scope.workspace,
    credential: scope.credential,
    id: decoded.id,
    index,
    ...source,
  };
}
function ready(index, record) {
  const x = capture(index, record);
  assert.equal(x.kind, 'ready');
  assert.equal(check(index, x.event), 'match');
  return x;
}
function make(writer, prior, edit) {
  const doc = fresh();
  try {
    for (const frame of prior) Y.applyUpdate(doc, frame);
    doc.clientID = writer;
    const frames = [];
    doc.on('update', (b) => frames.push(b.slice()));
    doc.transact(() => edit(doc.getText('master'), doc));
    assert(!hasPendingUpdates(doc));
    assert.equal(frames.length, 1);
    return frames[0];
  } finally {
    doc.destroy();
  }
}
const put = (s) => make(73, [], (t) => t.insert(0, s));
const a = put('A'),
  b = put('B');
const A = ready(base, local(1, a)),
  B = ready(base, local(2, b));
const dependent = (frame) => make(91, [frame], (t) => t.insert(1, '!'));
const deleteRoot = (frame) => make(92, [frame], (t) => t.delete(0, 1));
const eraseB = ready(B.next, local(3, deleteRoot(b)));
assert.deepEqual(body(deleteRoot(a)), body(deleteRoot(b)));
assert.equal(check(base, eraseB.event), 'pending');
assert.equal(check(A.next, eraseB.event), 'disputed');
assert.equal(check(B.next, eraseB.event), 'match');
assert.equal(capture(A.next, local(2, b)).kind, 'disputed');
assert.deepEqual(ready(A.next, local(1, a)).next, A.next);
const newA = ready(base, local(4, a));
const eraseA = ready(A.next, local(5, deleteRoot(a)));
assert.equal(check(newA.next, eraseA.event), 'disputed');
for (const altered of [
  local(1, b),
  local(1, a, route, 1),
  local(1, a, { ...route, credential: '44'.repeat(16) }),
  local(1, a, { ...route, workspace: '55'.repeat(16) }),
]) {
  assert.equal(check(ready(base, altered).next, eraseA.event), 'disputed');
}
// Handing an unresolved delete to Yjs is already a decision. A later
// unrelated occupant wakes it without invoking a fresh receipt check.
const wait = fresh();
try {
  Y.applyUpdate(wait, deleteRoot(b));
  assert(hasPendingUpdates(wait));
  Y.applyUpdate(wait, a);
  assert(!hasPendingUpdates(wait));
  assert.equal(wait.getText('master').toString(), '');
} finally {
  wait.destroy();
}
console.log(
  'Early delete: native Yjs pending wakes on the wrong occupant. The comparison must precede Yjs admission.',
);
// A graph reconstructed later from the wrong view can pass a structural check.
// There is no independent evidence of intent in a fabricated but consistent reference.
const rebound = ready(A.next, eraseB.event.local);
assert.notDeepEqual(rebound.event, eraseB.event);
assert.equal(check(A.next, rebound.event), 'match');
console.log(
  'Creation: missing waits; same origin matches; same slot, capture ID reuse with changed bytes, new intent, source index, credential and workspace substitutions differ.',
);
console.log(
  'Negative: rebinding the same deletion in the wrong view creates a locally consistent claim.',
);

// Hold the child locator and frame fixed in two synthetic worlds. Only the
// exact anchor history changes. A shallow reference to the child misses this.
const bang = dependent(a);
assert.deepEqual(bang, dependent(b));
const sameChild = local(6, bang);
const left = ready(A.next, sameChild),
  right = ready(B.next, sameChild);
const eraseBang = make(92, [b, bang], (t) => t.delete(1, 1));
const grandchild = ready(right.next, local(7, eraseBang));
assert.equal(check(left.next, grandchild.event), 'disputed');
assert.deepEqual(left.next.get('91:0').event.local, right.next.get('91:0').event.local);
assert.equal(check(A.next, right.event), 'disputed');
assert.equal(check(B.next, left.event), 'disputed');
console.log(
  'Transitive: even identical child bytes and locator can denote different anchored histories. The grandchild detects substitution only with the predecessor evidence.',
);
// The right anchor and implicit writer prefix are dependencies too.
const front = make(91, [a], (t) => t.insert(0, '!'));
const prior = make(73, [a], (_, d) => d.getText('other').insert(0, '!'));
const nested = make(73, [], (_, d) => d.getMap('cards').set('card', new Y.Text()));
const child = make(95, [nested], (_, d) => d.getMap('cards').get('card').insert(0, '!'));
for (const [role, bytes] of [
  ['left', bang],
  ['right', front],
  ['prior', prior],
  ['parent', child],
]) {
  assert.deepEqual(inspect(bytes).external, [{ role, slot: '73:0' }]);
  const start = role === 'parent' ? ready(base, local(8, nested)) : A;
  const x = ready(start.next, local(9, bytes));
  assert.equal(check(base, x.event), 'pending');
  assert.equal(check(B.next, x.event), 'disputed');
  assert.equal(check(start.next, { ...x.event, dependencies: [] }), 'disputed');
}
// An internal parent is created and consumed within a single source.
const inline = make(93, [], (_, d) => {
  const t = new Y.Text();
  d.getMap('cards').set('card', t);
  t.insert(0, 'hello');
});
assert(inspect(inline).internal.some((x) => x.role === 'parent'));
ready(base, local(10, inline));
console.log(
  'Footprint: left, right, parent and prior-clock omissions refuse. Same-frame parent resolves internally.',
);

// A contiguous delete range can cross several creation boundaries. Use a
// supplementary character to exercise both UTF-16 clocks in one creation.
const middle = make(73, [a], (t) => t.insert(1, '😀'));
const last = make(73, [a, middle], (t) => t.insert(3, 'Z'));
const all = make(97, [a, middle, last], (t) => t.delete(0, 4));
assert.equal(decodeIdentityFrame(all).ds.clients.get(73).length, 1);
const mid = ready(A.next, local(11, middle));
const end = ready(mid.next, local(12, last));
const gone = ready(end.next, local(13, all));
assert.deepEqual(
  gone.event.dependencies.map((x) => x.birth.offset),
  [0, 0, 1, 0],
);
assert.deepEqual(
  gone.event.dependencies.map((x) => x.slot),
  ['73:0', '73:1', '73:2', '73:3'],
);
for (const dep of gone.event.dependencies) {
  const reduced = new Map(end.next);
  reduced.delete(dep.slot);
  assert.equal(check(reduced, gone.event), 'pending');
  const partial = gone.event.dependencies.filter((x) => x !== dep);
  assert.equal(check(end.next, { ...gone.event, dependencies: partial }), 'disputed');
}
const combined = put('A😀Z');
const single = ready(base, local(14, combined));
const p = fresh(),
  q = fresh();
try {
  for (const frame of [a, middle, last]) Y.applyUpdate(p, frame);
  Y.applyUpdate(q, combined);
  assert(sameDocState(p, q));
  assert.deepEqual(Y.encodeStateAsUpdate(p), Y.encodeStateAsUpdate(q));
  assert.equal(check(single.next, gone.event), 'disputed');
} finally {
  p.destroy();
  q.destroy();
}
console.log(
  'Ranges: a single deletion spans four clocks in three transactions. Omitting any clock fails. One and three transactions can produce byte-identical document states.',
);

// Undo of a deletion reinserts under a new ID. Redo targets that new creation.
const d = fresh();
try {
  d.clientID = 73;
  const text = d.getText('master'),
    frames = [];
  d.on('update', (b) => frames.push(b.slice()));
  text.insert(0, 'A');
  const u = new Y.UndoManager(text);
  text.delete(0, 1);
  u.undo();
  u.redo();
  assert.equal(frames.length, 4);
  let idx = base;
  const events = frames.map((bytes, i) => {
    const x = ready(idx, local(20 + i, bytes));
    idx = x.next;
    return x.event;
  });
  assert.deepEqual(
    events[1].dependencies.map((x) => x.slot),
    ['73:0'],
  );
  assert.deepEqual(
    events[3].dependencies.map((x) => x.slot),
    ['73:1'],
  );
  assert.equal(events[3].dependencies[0].birth.event.local.id, events[2].local.id);
  assert.equal(text.toString(), '');
  u.destroy();
} finally {
  d.destroy();
}
console.log('Undo and redo: original deletion names 73:0; redo names the reinsertion at 73:1.');
