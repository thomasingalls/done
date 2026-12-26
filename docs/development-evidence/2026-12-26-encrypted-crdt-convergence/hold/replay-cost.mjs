// What does comparing every accepted original add to a snapshot's cold replay? Counts document
// work and memory only. The real replay also reads, verifies and decrypts each page.
// Each case runs in its own process: an earlier version shared one, and documents still waiting to
// be collected made the numbers wrong. Run: node replay-cost.mjs
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const heap = () => {
  for (let i = 0; i < 4; i++) globalThis.gc();
  const m = process.memoryUsage();
  return m.heapUsed + m.arrayBuffers;
};
// Two devices take turns on one text, so each stream depends on the other throughout. `apart`
// never types twice in one place, so no two uploads continue each other: the most to remember.
function history(Y, count, apart) {
  let seed = 7;
  const pick = (n) => (seed = (seed * 48271) % 2147483647) % n;
  const doc = new Y.Doc({ gc: false }),
    streams = [[], []];
  let current,
    at = 0;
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
    const kind = pick(20);
    if (apart || i % 20 === 0) at = pick(Math.min(text.length, 4000));
    doc.transact(() => {
      if (kind === 0) {
        const card = new Y.Map();
        card.set('text', new Y.Text());
        cards.set('card' + i, card);
      } else if (kind < 4 && at < text.length) text.delete(at, Math.min(3, text.length - at));
      else {
        const word = 'word '.slice(0, 1 + pick(5));
        text.insert(at, word);
        at += word.length;
      }
    });
  }
  return { start, streams, handoff: Y.encodeStateAsUpdate(doc), text: text.toString() };
}
const checks = {
  none: () => undefined,
  prototype: ({ ordinaryIdentity }) => {
    const index = ordinaryIdentity();
    return (bytes) => index.append({ saved: [bytes], originals: [], forks: [] }, () => undefined);
  },
  'this change': ({ replayIdentity }, doc) => replayIdentity(doc),
};
async function measure(count, handoff, apart, name) {
  const { lib } = await import('./lib.mjs');
  const { Y } = lib;
  const h = history(Y, count, apart);
  const updates = [h.start, ...(handoff ? [h.handoff] : []), ...h.streams.flat()];
  const run = async () => {
    const doc = new Y.Doc({ gc: false }),
      check = checks[name](lib, doc),
      began = performance.now();
    for (const bytes of updates) {
      await check?.(bytes);
      Y.applyUpdate(doc, bytes);
    }
    const ms = performance.now() - began;
    assert.equal(doc.getText('master').toString(), h.text);
    return { doc, check, ms };
  };
  const before = heap(),
    all = await run(),
    both = heap();
  // Dropping only the comparison leaves the document, so the difference is what it holds.
  all.check = undefined;
  const document = heap();
  assert(all.doc.store.clients.size);
  return { ms: all.ms, held: both - document, document: document - before };
}
const [count, handoff, apart, name] = process.argv.slice(2);
if (count) {
  const r = await measure(Number(count), handoff === 'true', apart === 'true', name);
  console.log(JSON.stringify(r));
} else {
  // Streams in order leave Yjs holding most of one stream until the other arrives, and its own
  // cost grows with the square of that, so only the smaller depth is timed that way.
  for (const [n, given, spread] of [
    [4096, false, true],
    [4096, true, true],
    [35000, true, false],
    [35000, true, true],
  ])
    for (const which of Object.keys(checks)) {
      const args = ['--expose-gc', fileURLToPath(import.meta.url), n, given, spread, which];
      const env = { ...process.env, NODE_NO_WARNINGS: '1' };
      const r = JSON.parse(
        execFileSync(process.execPath, args.map(String), { encoding: 'utf8', env }),
      );
      const mib = (v) => (Math.max(0, v) / 1048576).toFixed(1).padStart(6) + ' MiB';
      console.log(
        String(n).padStart(5),
        given ? 'after a handoff ' : 'streams in order',
        spread ? 'typing scattered' : 'typing in runs  ',
        which.padEnd(12),
        r.ms.toFixed(0).padStart(5) + ' ms',
        mib(r.held) + ' for the comparison,',
        mib(r.document) + ' for the document',
      );
    }
}
