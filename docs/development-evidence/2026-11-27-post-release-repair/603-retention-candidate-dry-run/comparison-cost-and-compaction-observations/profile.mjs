import { build } from 'vite';
import { resolve } from 'node:path';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { deserialize } from 'node:v8';
import { pathToFileURL } from 'node:url';

// Run from the repository root. Build once; run each capture in a fresh process.
const [mode, bundleOrDir, capture] = process.argv.slice(2);
const entry = resolve('test/coverage-identity/reference.ts');
if (mode === 'build') {
  const digest = createHash('sha256').update(readFileSync(entry)).digest('hex');
  console.error('reference sha256', digest);
  await build({
    configFile: false,
    logLevel: 'error',
    build: {
      ssr: entry,
      outDir: resolve(bundleOrDir),
      minify: false,
      emptyOutDir: false,
      rollupOptions: { output: { entryFileNames: 'metered.mjs' } },
    },
    plugins: [
      {
        name: 'test-reference-stages',
        enforce: 'pre',
        transform(input, id) {
          if (id !== entry) return;
          let code = input;
          function edit(before, after) {
            if (code.split(before).length !== 2)
              throw Error('Missing or ambiguous reference span: ' + before);
            code = code.replace(before, after);
          }
          edit(
            'function compareClaims(frames:',
            `export const timings = { framingMs:0, claimSetupMs:0, pairwiseMs:0, replayMs:0,
      replaySetupMs:0, forks:0, pairs:0, forkMs:0, applyMs:0, equalMs:0, destroyMs:0 };
    function compareClaims(frames:`,
          );
          edit(
            '  const deletions = deletionEvidence(frames);',
            '  const start = performance.now();\n  const deletions = deletionEvidence(frames);',
          );
          edit(
            '  for (const group of claimsByClient(frames).values()) {',
            `  const groups = claimsByClient(frames);
      const pairsAt = performance.now();
      timings.claimSetupMs += pairsAt - start;
      try {
      for (const group of groups.values()) {`,
          );
          edit(
            '        const observation = overlap(',
            '        timings.pairs++;\n        const observation = overlap(',
          );
          edit(
            '  return result;\n}\n\nfunction rangesByClient',
            '  return result;\n  } finally { timings.pairwiseMs += performance.now() - pairsAt; }\n}\n\nfunction rangesByClient',
          );
          edit(
            '  const structs = rangesByClient(',
            '  const start = performance.now();\n  const structs = rangesByClient(',
          );
          edit(
            '    let unresolved = false;',
            '    timings.replaySetupMs += performance.now() - start;\n    let unresolved = false;',
          );
          edit(
            '      const after = forkDoc(doc, false);',
            `      timings.forks++;
      let at = performance.now();
      const after = forkDoc(doc, false);
      timings.forkMs += performance.now() - at;`,
          );
          edit(
            '        Y.applyUpdate(after, frame.bytes);',
            `        at = performance.now();
        Y.applyUpdate(after, frame.bytes);
        timings.applyMs += performance.now() - at;
        at = performance.now();`,
          );
          edit(
            "        if (!sameDocState(doc, after)) return 'missing';",
            `        const same = sameDocState(doc, after);
        timings.equalMs += performance.now() - at;
        if (!same) return 'missing';`,
          );
          edit(
            '        after.destroy();',
            '        at = performance.now();\n        after.destroy();\n        timings.destroyMs += performance.now() - at;',
          );
          edit(
            '    const saved = savedRows.map(decode),',
            '    const start = performance.now();\n    const saved = savedRows.map(decode),',
          );
          edit(
            '    const agreement = compareClaims(',
            '    timings.framingMs += performance.now() - start;\n    const agreement = compareClaims(',
          );
          edit(
            "    return agreement === 'agree' ? replayCoverage(saved, originals) : agreement;",
            `    if (agreement !== 'agree') return agreement;
    const replayAt = performance.now();
    try { return replayCoverage(saved, originals); }
    finally { timings.replayMs += performance.now() - replayAt; }`,
          );
          return { code, map: null };
        },
      },
    ],
  });
} else if (mode === 'measure') {
  const { compareCoverage, timings } = await import(pathToFileURL(resolve(bundleOrDir)).href);
  const data = readFileSync(capture),
    sha256 = createHash('sha256').update(data).digest('hex');
  const [[saved, originals]] = deserialize(data); // one source comparison on a complete history
  global.gc();
  const at = performance.now(),
    cpu = process.cpuUsage();
  const verdict = compareCoverage(saved, originals);
  const totalMs = performance.now() - at,
    cpuUsed = process.cpuUsage(cpu);
  const otherMs = totalMs - timings.pairwiseMs - timings.replayMs;
  console.log(
    JSON.stringify({
      capture,
      sha256,
      node: process.version,
      saved: saved.length,
      originals: originals.length,
      verdict,
      totalMs,
      otherMs,
      cpuUsed,
      ...timings,
    }),
  );
  if (verdict !== 'covered' || timings.forks !== originals.length) process.exitCode = 1;
} else throw Error('Use build OUT_DIR or measure BUNDLE_FILE CAPTURE');
