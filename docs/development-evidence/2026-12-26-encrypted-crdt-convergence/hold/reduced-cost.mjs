// What does the check for a reduced device cost? Document work on one Mac. The rows are already
// decrypted here. A real device also reads them from its opened view for an overlapping upload.
// Each depth runs in its own process. Run: node reduced-cost.mjs
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const heap = () => {
  for (let i = 0; i < 4; i++) globalThis.gc();
  const m = process.memoryUsage();
  return m.heapUsed + m.arrayBuffers;
};
async function measure(count) {
  const { lib } = await import('./lib.mjs');
  const { Y, contradictsSaved, isText, reducedIdentity } = lib;
  let seed = 7;
  const pick = (n) => (seed = (seed * 48271) % 2147483647) % n;
  const doc = new Y.Doc({ gc: false }),
    text = doc.getText('master'),
    made = [];
  let state;
  text.insert(0, 'Generated starting text.');
  doc.on('update', (u) => made.push(u.slice()));
  // Three devices, a new writer for each 400 edits. A thousand rows follow the snapshot.
  for (let i = 0; i < count + 1064; i++) {
    if (i === count) {
      state = Y.encodeStateAsUpdate(doc);
      made.length = 0;
    }
    doc.clientID = 100 + (i % 3) + 3 * Math.floor(i / 1200);
    const at = pick(Math.min(text.length, 4000));
    if (pick(20) < 3) text.delete(at, Math.min(3, text.length - at));
    else text.insert(at, 'word '.slice(0, 1 + pick(5)));
  }
  const next = made.splice(-64);
  const rows = [
    { seq: 0, kind: 'state', bytes: state },
    ...made.map((bytes, i) => ({ seq: i + 1, kind: 'update', bytes })),
  ];
  const time = async (run) => {
    const began = performance.now();
    const value = await run();
    return [performance.now() - began, value];
  };
  const anchor = { revision: 1, hash: 'ab'.repeat(32) };
  const before = heap();
  const saved = reducedIdentity(anchor);
  const [opening] = await time(() => saved.append(rows));
  const held = heap() - before;
  const [ordinary, touched] = await time(() => next.filter((u) => saved.touches([u])).length);
  const again = [rows[500].bytes];
  const copy = () => rows.filter(isText).map((r) => r.bytes.slice());
  const [overlap, conflict] = await time(() => contradictsSaved(copy(), again, () => undefined));
  return {
    mib: state.length / 1048576,
    opening,
    held: held / 1048576,
    each: ordinary / next.length,
    touched,
    overlap,
    conflict,
  };
}
if (process.argv[2]) console.log(JSON.stringify(await measure(Number(process.argv[2]))));
else
  for (const n of [4096, 35000, 100000]) {
    const r = JSON.parse(
      execFileSync(process.execPath, ['--expose-gc', fileURLToPath(import.meta.url), String(n)], {
        encoding: 'utf8',
        env: { ...process.env, NODE_NO_WARNINGS: '1' },
      }),
    );
    console.log(
      String(n).padStart(6) + ' edits, snapshot ' + r.mib.toFixed(1) + ' MiB, 1,000 rows after it:',
      'opening ' + r.opening.toFixed(0) + ' ms,',
      r.held.toFixed(1) + ' MiB held,',
      'an ordinary upload ' + r.each.toFixed(3) + ' ms (' + r.touched + ' of 64 compared),',
      'one that overlaps ' + r.overlap.toFixed(0) + ' ms',
    );
  }
