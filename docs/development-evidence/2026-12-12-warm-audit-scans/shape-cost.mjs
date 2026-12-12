// Standalone calibration. No product modules, existing databases or network requests.
import { chromium } from '@playwright/test';
const browser = await chromium.launch();
try {
  const page = await browser.newPage();
  await page.route('**/*', (route) =>
    route.fulfill({ contentType: 'text/html', body: '<!doctype html>' }),
  );
  await page.goto('http://localhost:54611/shape/');
  const results = await page.evaluate(async () => {
    const names = ['content', 'heads', 'outbound'];
    const db = await new Promise((ok, fail) => {
      const req = indexedDB.open('generated-count-probe', 1);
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
    const samples = [];
    let before = 0;
    for (const n of [1024, 4096, 8192, 32768]) {
      await run('readwrite', (tx) => {
        const payload = new Uint8Array(512);
        for (let i = before; i < n; i++) tx.objectStore(names[i % 3]).add(payload, i);
      });
      before = n;
      const modes = ['all', 'bounds', 'counts'];
      // Rotate the order, discard the first six triples. Always read the metadata.
      for (let i = 0; i < 66; i++) {
        for (const mode of modes) {
          const reads = [];
          const elapsed = await run('readonly', (tx) => {
            tx.objectStore('meta').get('counter');
            tx.objectStore('meta').count();
            for (const name of names) {
              const s = tx.objectStore(name);
              if (mode !== 'bounds') reads.push(s.count());
              if (mode !== 'counts') {
                s.openKeyCursor();
                s.openKeyCursor(undefined, 'prev');
              }
            }
          });
          if (mode !== 'bounds' && reads.reduce((a, r) => a + r.result, 0) !== n)
            throw Error('wrong count');
          if (i >= 6) samples.push([n, mode, +elapsed.toFixed(2)]);
        }
        modes.push(modes.shift());
      }
    }
    db.close();
    return samples;
  });
  console.log(JSON.stringify({ version: browser.version(), samples: results }));
} finally {
  await browser.close();
}
