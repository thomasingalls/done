// What does comparing every accepted original add to a snapshot's cold replay? Counts only the
// document work. The real replay also reads, verifies and decrypts each page, which this omits.
import assert from 'node:assert/strict';
import { lib } from './lib.mjs';
const { Y, ordinaryIdentity } = lib;
function history(count) {
  let seed = 7;
  const pick = (n) => (seed = (seed * 48271) % 2147483647) % n;
  const doc = new Y.Doc({ gc: false }),
    out = [];
  doc.clientID = 1;
  doc.getText('master').insert(0, 'Generated starting text.');
  const start = Y.encodeStateAsUpdate(doc);
  doc.on('update', (u) => out.push(u.slice()));
  const text = doc.getText('master'),
    cards = doc.getMap('cards');
  for (let i = 0; out.length < count; i++) {
    // Three devices, each with a new writer per session of 200 edits.
    doc.clientID = 100 + (i % 3) + 3 * Math.floor(i / 600);
    const kind = pick(20),
      at = pick(text.length);
    doc.transact(() => {
      if (kind === 0) {
        const card = new Y.Map();
        card.set('text', new Y.Text());
        cards.set('card' + i, card);
      } else if (kind < 4) text.delete(at, Math.min(3, text.length - at));
      else text.insert(at, 'word '.slice(0, 1 + pick(5)));
    });
  }
  return { start, updates: out, text: text.toString() };
}
async function replay({ start, updates, text }, check) {
  const doc = new Y.Doc({ gc: false }),
    identity = check ? ordinaryIdentity() : undefined;
  const began = performance.now();
  for (const bytes of [start, ...updates]) {
    if (identity)
      await identity.append({ saved: [bytes], originals: [], forks: [] }, () => undefined);
    Y.applyUpdate(doc, bytes);
  }
  const ms = performance.now() - began;
  assert.equal(doc.getText('master').toString(), text);
  identity?.clear();
  doc.destroy();
  return ms;
}
const median = (a) => a.sort((x, y) => x - y)[Math.floor(a.length / 2)];
const ms = (v) => v.toFixed(0).padStart(6) + ' ms';
await replay(history(512), true); // Warm the compiler before timing.
for (const count of [1024, 2048, 4096]) {
  const h = history(count);
  assert.equal(h.updates.length, count);
  const plain = [],
    checked = [];
  for (let i = 0; i < 5; i++) {
    plain.push(await replay(h, false));
    checked.push(await replay(h, true));
  }
  console.log(
    String(count).padStart(5),
    'updates. Replay',
    ms(median(plain)),
    'with comparison',
    ms(median(checked)),
  );
}
