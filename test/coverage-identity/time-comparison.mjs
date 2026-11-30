import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync, readdirSync } from 'node:fs';
import { resolve, basename } from 'node:path';
import { pathToFileURL } from 'node:url';
import { deserialize } from 'node:v8';
import { build } from 'vite';

// Supply the V8 captures from phase 603. Each deep comparison runs in a new process.
const [action, outDir, input, which] = process.argv.slice(2);
const bundle = (name) => resolve(outDir, name + '.mjs');
if (action === 'build') {
  for (const name of ['reference', 'fast']) {
    await build({
      configFile: false,
      logLevel: 'error',
      build: {
        ssr: resolve('test/coverage-identity', name + '.ts'),
        outDir: resolve(outDir),
        emptyOutDir: false,
        minify: false,
        rollupOptions: { output: { entryFileNames: name + '.mjs' } },
      },
    });
  }
} else if (action === 'measure') {
  assert.ok(['reference', 'fast'].includes(which));
  const mod = await import(pathToFileURL(bundle(which)));
  const compare = which === 'fast' ? mod.compareCoverageFast : mod.compareCoverage;
  const data = readFileSync(input),
    bags = deserialize(data);
  const [saved, originals] = bags[0];
  // The complete physical source capture also contains the observer's identical combined call.
  if (bags.length > 1) {
    assert.equal(bags.length, 2);
    assert.deepEqual(bags[1], bags[0]);
  }
  global.gc();
  const start = performance.now(),
    verdict = compare(saved, originals),
    ms = performance.now() - start;
  console.log(
    JSON.stringify({
      captured: basename(input),
      sha256: createHash('sha256').update(data).digest('hex'),
      which,
      saved: saved.length,
      originals: originals.length,
      verdict,
      ms,
      node: process.version,
    }),
  );
  assert.equal(verdict, 'covered');
} else if (action === 'check-captures') {
  const { compareCoverage } = await import(pathToFileURL(bundle('reference')));
  const { compareCoverageFast } = await import(pathToFileURL(bundle('fast')));
  const counts = {};
  for (const name of readdirSync(input)
    .filter((n) => n.endsWith('.bin') && !n.startsWith('depth'))
    .sort()) {
    const bags = deserialize(readFileSync(resolve(input, name)));
    for (const [saved, originals] of bags) {
      const wanted = compareCoverage(saved, originals);
      assert.equal(compareCoverageFast(saved, originals), wanted, name);
      counts[wanted] = (counts[wanted] ?? 0) + 1;
    }
  }
  console.log(JSON.stringify({ suite: 'archived binary owner and editor captures', counts }));
} else throw Error('Expected build, measure, or check-captures');
