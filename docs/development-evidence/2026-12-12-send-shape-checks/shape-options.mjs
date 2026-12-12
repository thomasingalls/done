// Standalone generated records. Only the test page exists, in a fresh ephemeral context.
import { chromium } from '@playwright/test';
const browser = await chromium.launch();
try {
  const page = await browser.newPage();
  await page.route('**/*', (r) => r.fulfill({ contentType: 'text/html', body: '<!doctype html>' }));
  await page.goto('http://localhost:54611/send-count/');
  const report = await page.evaluate(async () => {
    const names = ['content', 'heads', 'outbound'];
    const db = await new Promise((ok, fail) => {
      const req = indexedDB.open('generated-shape-cost', 1);
      req.onupgradeneeded = () => {
        for (const name of names) req.result.createObjectStore(name);
        req.result.createObjectStore('meta').add(1, 'counter');
      };
      req.onsuccess = () => ok(req.result);
      req.onerror = () => fail(req.error);
    });
    const run = (mode, job) =>
      new Promise((resolve, reject) => {
        const start = performance.now();
        const tx = db.transaction(['meta', ...names], mode);
        tx.oncomplete = () => resolve(performance.now() - start);
        tx.onabort = () => reject(tx.error);
        job(tx);
      });
    const modes = ['count', 'advance', 'keys', 'bounds'];
    const probe = async (mode, expected) => {
      let same = true;
      const elapsed = await run('readonly', (tx) => {
        tx.objectStore('meta').get('counter');
        tx.objectStore('meta').count();
        for (const [i, name] of names.entries()) {
          const s = tx.objectStore(name);
          const { count, first, last } = expected[i];
          if (mode === 'keys') {
            // Bounded in this experiment. Transferring one more than expected detects excess.
            const keys = s.getAllKeys(undefined, count + 1);
            keys.onsuccess = () => {
              const got = keys.result;
              if (got.length !== count || got[0] !== first || got.at(-1) !== last) same = false;
            };
            continue;
          }
          if (mode === 'count') {
            const n = s.count();
            n.onsuccess = () => {
              if (n.result !== count) same = false;
            };
          }
          const left = s.openKeyCursor();
          const right = s.openKeyCursor(undefined, 'prev');
          let advanced = false;
          left.onsuccess = () => {
            const cur = left.result;
            if (cur?.key !== (advanced ? last : first)) same = false;
            if (mode === 'advance' && cur && !advanced && count > 1) {
              advanced = true;
              cur.advance(count - 1);
            }
          };
          right.onsuccess = () => {
            if (right.result?.key !== last) same = false;
          };
        }
      });
      return { elapsed, same };
    };
    const shape = (keys) => ({ count: keys.length, first: keys[0], last: keys.at(-1) });
    const controls = [];
    for (const [label, keys, stored] of [
      ['empty', [], []],
      ['one', [2], [2]],
      ['two', [2, 6], [2, 6]],
      ['missingOnly', [2], []],
      ['extraWhenEmpty', [], [2]],
      ['extraSingleton', [2], [2, 4]],
      ['missingFirst', [2, 4, 6], [4, 6]],
      ['missingLast', [2, 4, 6], [2, 4]],
      ['missingInterior', [2, 4, 6], [2, 6]],
      ['extraInterior', [2, 4, 6], [2, 4, 5, 6]],
      ['pastEnd', [2, 4, 6], [2, 4, 6, 7]],
      ['mixedKey', [2, 4, 6], [2, 4, '6']],
      ['shift', [2, 4, 6], [3, 4, 6]],
      ['swapInside', [2, 4, 6], [2, 5, 6]],
    ]) {
      for (const name of names) {
        await run('readwrite', (tx) => {
          for (const store of names) {
            const s = tx.objectStore(store);
            s.clear();
            for (const k of store === name ? stored : keys) s.add(1, k);
          }
        });
        const answers = {};
        for (const mode of modes)
          answers[mode] = (
            await probe(
              mode,
              names.map(() => shape(keys)),
            )
          ).same;
        if (answers.keys !== answers.count || answers.advance !== answers.count)
          throw Error('Shape disagreement at ' + label + ' ' + name);
        controls.push({ label, name, ...answers });
      }
    }
    const cells = [];
    for (const counts of [
      [158, 441, 425],
      [1108, 1303, 307],
      [1109, 3108, 3008],
      [5030, 14098, 13640],
    ]) {
      const expected = counts.map((n) => ({ count: n, first: 2, last: 2 * n }));
      await run('readwrite', (tx) => {
        const payload = new Uint8Array(512);
        for (const [i, name] of names.entries()) {
          const s = tx.objectStore(name);
          s.clear();
          for (let k = 1; k <= counts[i]; k++) s.add(payload, 2 * k);
        }
      });
      const samples = [];
      for (let j = 0; j < 68; j++) {
        for (const mode of modes) {
          const { elapsed, same } = await probe(mode, expected);
          if (!same) throw Error('Rejected clean fixture');
          if (j >= 8) samples.push([mode, elapsed]);
        }
        modes.push(modes.shift());
      }
      cells.push({ counts, samples });
    }
    db.close();
    return { controls, cells };
  });
  console.log(JSON.stringify({ version: browser.version(), ...report }));
} finally {
  await browser.close();
}
