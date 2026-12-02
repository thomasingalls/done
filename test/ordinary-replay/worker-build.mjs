import { build } from 'vite';
import { resolve } from 'node:path';
import assert from 'node:assert/strict';
function once(s, a, b) {
  assert.equal(s.split(a).length, 2, a);
  return s.replace(a, b);
}
export async function workerBuild() {
  const built = await build({
    configFile: false,
    logLevel: 'error',
    define: {
      'import.meta.env.VITE_ACCOUNT_LEDGER': JSON.stringify('incremental'),
      'import.meta.env.VITE_ACCOUNT_HISTORY_AUTO': JSON.stringify('0'),
    },
    plugins: [
      {
        name: 'attach-generated-image',
        enforce: 'pre',
        transform(code, id) {
          if (id.endsWith('/accountWorkerClient.ts')) {
            return once(
              code,
              "kind: 'accountBootstrap',",
              "kind: 'accountBootstrap', ordinaryImage: globalThis.ordinaryImage, ordinaryMode: globalThis.ordinaryMode,",
            );
          }
        },
      },
    ],
    worker: {
      format: 'es',
      plugins: () => [
        {
          name: 'measure-authenticated-append',
          enforce: 'pre',
          transform(code, id) {
            if (id.endsWith('/accountOwner.worker.ts'))
              return (
                'import {restore} from ' +
                JSON.stringify(resolve('test/ordinary-replay/storage.mjs')) +
                ';\n' +
                once(
                  code.replace("('message', (event", "('message', async (event"),
                  '  startAccountWorkerOwner(m);',
                  '  await restore(m.ordinaryImage); globalThis.mode=m.ordinaryMode; globalThis.markMemory=name=>{if(globalThis.mode!=="heap"||globalThis.seen.has(name))return;globalThis.seen.add(name);return new Promise(resume=>globalThis.memoryBoundary={name,resume});};globalThis.seen=new Set();globalThis.measures=[]; startAccountWorkerOwner(m);',
                )
              );
            if (id.endsWith('/accountReceive.ts')) {
              code = once(
                code,
                '        const o = replayObservations();',
                `if(globalThis.mode==='before') return {admitted(){},fork(){},clear(){},finish:async()=>'covered'};
        if(globalThis.mode==='warm-control' && old && !audit) return {
          admitted(){},fork(){},clear(){},finish:async()=>{
            globalThis.measures.push({start:performance.now(),disabled:true,old,rows:records.length-old});
            checkedRows=records.length;return 'covered';
          }};
        const o = replayObservations();`,
              );
              code = once(
                code,
                '            const e = o.evidence(records.slice(old));',
                "await globalThis.markMemory('collected'); const e = o.evidence(records.slice(old));",
              );
              code = once(
                code,
                '        const observations = observe(records, equalPrefix, audit);',
                "await globalThis.markMemory('entry'); const observations = observe(records, equalPrefix, audit);",
              );
              code = once(
                code,
                '            task.step(() => {});\n            checkedRows',
                "await globalThis.markMemory('indexed'); task.step(() => {});\n            checkedRows",
              );
              code = once(
                code,
                '      ledgerHints.begin();',
                '      const validationStart=performance.now(); ledgerHints.begin();',
              );
              code = once(
                code,
                '        retentionHint(localRetentionRevision ?? 0),',
                '        (globalThis.validationTimes??=[]).push(performance.now()-validationStart) && (()=>{const last=globalThis.measures.at(-1);if(last && last.start>=validationStart)last.ownerMs=performance.now()-validationStart;return retentionHint(localRetentionRevision ?? 0);})(),',
              );
              code = once(
                code,
                '            const sources = census.delivery.spool.sourceRecords;',
                "            await globalThis.markMemory('extraction'); const measuredAt=performance.now(); const sources = census.delivery.spool.sourceRecords;",
              );
              return once(
                code,
                '            checkedRows = records.length;',
                'globalThis.measures?.push({start:measuredAt,ms:performance.now()-measuredAt, old, rows:records.length-old, saved:e.saved.length,originals:e.originals.length}); checkedRows = records.length;',
              );
            }
            if (id.endsWith('/src/crdt/ordinaryIdentity.ts'))
              return once(
                once(
                  code,
                  '        base?.destroy();',
                  "        await globalThis.markMemory('clone'); base?.destroy();",
                ),
                '        for (const f of admitted) {',
                "await globalThis.markMemory('claims'); for (const f of admitted) {",
              );
            if (id.endsWith('/accountWorkerOwner.ts'))
              return once(
                once(
                  code,
                  '          owner = await openAccountWorkerStore(',
                  '          const probeOpenStart=performance.now(); owner = await openAccountWorkerStore(',
                ),
                '          const material = await owner.copyMirrorOpening();',
                '          globalThis.ownerOpenMs=performance.now()-probeOpenStart;globalThis.outbound=owner.createOutbound(async()=>{}); const material = await owner.copyMirrorOpening();',
              );
          },
        },
      ],
    },
    build: {
      write: false,
      minify: false,
      lib: { entry: resolve('test/account-sync/worker-receive-browser.ts'), formats: ['es'] },
    },
  });
  const out = (Array.isArray(built) ? built[0] : built).output;
  return {
    entry: '/' + out.find((f) => f.type === 'chunk' && f.isEntry).fileName,
    assets: new Map(
      out.map((f) => ['/' + f.fileName, Buffer.from(f.type === 'chunk' ? f.code : f.source)]),
    ),
  };
}
