// A post-decryption experiment on individual original frames. No real data or service.
import assert from 'node:assert/strict';
import { fileURLToPath } from 'node:url';
import { build } from 'vite';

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
  hasPendingUpdates,
  sameDocState,
  ordinaryIdentity,
  compareIdentityCoverage,
  encodeEnvelopeBody,
} = await import('data:text/javascript;base64,' + Buffer.from(output[0].code).toString('base64'));

const step = () => undefined;
function make(writer, prior, change) {
  const d = new Y.Doc({ gc: false });
  try {
    d.clientID = writer;
    for (const frame of prior) Y.applyUpdate(d, frame);
    const updates = [];
    d.on('update', (b) => updates.push(b.slice()));
    change(d.getText('master'));
    assert.equal(updates.length, 1);
    return updates[0];
  } finally {
    d.destroy();
  }
}
const insert = (writer, text) => make(writer, [], (t) => t.insert(0, text));
const after = (base) => make(91, [base], (t) => t.insert(1, '!'));
const erase = (base) => make(92, [base], (t) => t.delete(0, 1));
const body = (update) =>
  encodeEnvelopeBody({ actor_id: 'generated', actor_kind: 'human', updates: [update] });
const A = insert(73, 'A'),
  B = insert(73, 'B'),
  separateB = insert(74, 'B');
const C = after(B),
  D = erase(B);
assert.notDeepEqual(A, B);
assert.deepEqual(C, after(A));
assert.deepEqual(D, erase(A));
assert.deepEqual(body(C), body(after(A)));
assert.deepEqual(body(D), body(erase(A)));
assert.notDeepEqual(C, after(separateB));
assert.notDeepEqual(D, erase(separateB));
const item = Y.decodeUpdate(C).structs[0],
  drop = Y.decodeUpdate(D);
assert.deepEqual(
  [item.id.client, item.id.clock, item.origin.client, item.origin.clock],
  [91, 0, 73, 0],
);
assert.equal(drop.structs.length, 0);
assert.deepEqual(
  drop.ds.clients.get(73).map((x) => [x.clock, x.len]),
  [[0, 1]],
);
console.log(
  'Different originals, same anchored insert and same delete (both frame and plaintext body).',
);
console.log(
  'Insert introduces 91:0 after 73:0. Delete introduces zero structs and targets 73:[0,1).',
);
assert.equal(await compareIdentityCoverage([A], [A, B], step), 'coverage-identity-conflict');

// Exercise the actual ordinary identity index with each frame as both saved and admitted.
// Each letter is a separate synthetic source. No claim to implement authority or stop a network.
async function replay(order, frames, observe) {
  const proof = ordinaryIdentity(),
    doc = new Y.Doc({ gc: false });
  const refused = [],
    admitted = [];
  let pending = false;
  try {
    for (const letter of order) {
      const update = frames[letter];
      if (await proof.contradicts([update], step)) {
        refused.push(letter);
        continue;
      }
      const result = await proof.append({ saved: [update], originals: [update], forks: [] }, step);
      assert.ok(['covered', 'unresolved', 'pending'].includes(result));
      Y.applyUpdate(doc, update);
      pending ||= hasPendingUpdates(doc);
      admitted.push(update);
    }
    const text = doc.getText('master').toString();
    const status = await compareIdentityCoverage(admitted, admitted, step);
    const final = hasPendingUpdates(doc);
    if (!final) assert.equal(status, 'covered');
    observe?.(doc, admitted);
    return { text, refused: refused.join(''), pending, final };
  } finally {
    doc.destroy();
    proof.clear();
  }
}
function* orders(labels) {
  if (!labels.length) yield '';
  for (const label of labels)
    for (const rest of orders(labels.replace(label, ''))) yield label + rest;
}
const frames = { A, B, C, D };
for (const [op, txt] of [
  ['C', '!'],
  ['D', ''],
]) {
  let count = 0,
    deferred = 0;
  for (const order of orders('AB' + op)) {
    const row = await replay(order, frames);
    const first = order.indexOf('A') < order.indexOf('B') ? 'A' : 'B';
    assert.equal(row.refused, first === 'A' ? 'B' : 'A');
    assert.equal(row.text, op === 'C' ? first + txt : '');
    assert(!row.final);
    if (row.pending) deferred++;
    count++;
    console.log(
      order,
      JSON.stringify(row.text),
      'refused',
      row.refused,
      'ever pending',
      row.pending,
    );
  }
  assert.equal(count, 6);
  assert.equal(deferred, 2);
}
// An isolated frame naming a nonexistent slot is different from one pointing to the wrong text.
const waiting = await replay('C', { C });
assert(waiting.final);

// Honest controls. Compare full document state and pending status, including duplicate delivery.
const good = { A, B: separateB, C: after(separateB), D: erase(separateB) };
const canonical = new Y.Doc({ gc: false });
try {
  for (const label of 'ABCD') Y.applyUpdate(canonical, good[label]);
  let count = 0,
    everPending = 0;
  for (const order of orders('ABCD')) {
    const r = await replay(order + order, good, (doc) => assert(sameDocState(doc, canonical)));
    assert.equal(r.refused, '');
    assert(!r.final);
    if (r.pending) everPending++;
    count++;
  }
  assert.equal(count, 24);
  assert(everPending > 0);
  console.log(
    'Distinct writer slots:',
    count,
    'orders, each repeated. Same full final state.',
    everPending,
    'orders temporarily pending.',
  );
} finally {
  canonical.destroy();
}
