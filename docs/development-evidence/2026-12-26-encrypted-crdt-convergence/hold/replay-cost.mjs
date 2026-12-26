// What does comparing every accepted original add to a snapshot's cold replay? Counts document
// work and memory only. The real replay also reads, verifies and decrypts each page.
// Run with --expose-gc.
import assert from 'node:assert/strict';
import { lib } from './lib.mjs';
const { Y, ordinaryIdentity, replayIdentity } = lib;
const heap = () => {
  globalThis.gc();
  globalThis.gc();
  const m = process.memoryUsage();
  return m.heapUsed + m.arrayBuffers;
};
// Two devices take turns on one text, so each stream depends on the other throughout.
function history(count) {
  let seed = 7;
  const pick = (n) => (seed = (seed * 48271) % 2147483647) % n;
  const doc = new Y.Doc({ gc: false }),
    streams = [[], []];
  let current;
  doc.clientID = 1;
  doc.getText('master').insert(0, 'Generated starting text.');
  const start = Y.encodeStateAsUpdate(doc);
  doc.on('update', (u) => current.push(u.slice()));
  const text = doc.getText('master'),
    cards = doc.getMap('cards');
  for (let i = 0; i < count; i++) {
    const device = Math.floor(i / 20) % 2;
    current = streams[device];
    // A new writer for each session of 400 edits.
    doc.clientID = 100 + device + 2 * Math.floor(i / 800);
    const kind = pick(20),
      at = pick(Math.min(text.length, 4000));
    doc.transact(() => {
      if (kind === 0) {
        const card = new Y.Map();
        card.set('text', new Y.Text());
        cards.set('card' + i, card);
      } else if (kind < 4) text.delete(at, Math.min(3, text.length - at));
      else text.insert(at, 'word '.slice(0, 1 + pick(5)));
    });
  }
  return { start, streams, handoff: Y.encodeStateAsUpdate(doc), text: text.toString() };
}
const checks = {
  none: () => undefined,
  'every original kept': () => {
    const index = ordinaryIdentity();
    const check = (bytes) =>
      index.append({ saved: [bytes], originals: [], forks: [] }, () => undefined);
    return Object.assign(check, { clear: () => index.clear() });
  },
  'ranges only': (doc) => replayIdentity(doc),
};
// Streams in order leave Yjs holding most of one stream until the other arrives, and its own cost
// grows with the square of that, so only the smaller depth is timed that way.
for (const [count, handoff] of [
  [4096, false],
  [4096, true],
  [35000, true],
]) {
  const h = history(count);
  const updates = [h.start, ...(handoff ? [h.handoff] : []), ...h.streams.flat()];
  for (const [name, make] of Object.entries(checks)) {
    const before = heap(),
      doc = new Y.Doc({ gc: false }),
      check = make(doc),
      began = performance.now();
    for (const bytes of updates) {
      await check?.(bytes);
      Y.applyUpdate(doc, bytes);
    }
    const ms = performance.now() - began,
      held = Math.max(0, heap() - before) / 1048576;
    assert.equal(doc.getText('master').toString(), h.text);
    console.log(
      String(count).padStart(5),
      handoff ? 'after a handoff  ' : 'streams in order ',
      name.padEnd(20),
      ms.toFixed(0).padStart(6) + ' ms',
      held.toFixed(1).padStart(6) + ' MiB held',
    );
    check?.clear?.();
    doc.destroy();
  }
}
