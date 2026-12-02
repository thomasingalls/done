import { defineConfig, type Plugin } from 'vite';
import application from '../../vite.config';

const imp = "import { trace as createLab } from '../../test/history-create-lab/trace';\n";
function edit(code: string, before: string, after: string) {
  const parts = code.split(before);
  if (parts.length !== 2) throw Error('Create lab anchor changed: ' + before);
  return parts.join(after);
}
// Label each captured task at its synchronous caller, without a stack walk in the timed path.
function sites(code: string, file: string) {
  let owner = file;
  return code
    .split('\n')
    .map((line, index) => {
      const declaration = /^ {2,6}(?:const (\w+) = (?:async |<)|([a-zA-Z]\w*): (?:async |\())/.exec(
        line,
      );
      if (declaration) owner = declaration[1] ?? declaration[2]!;
      if (line.trimStart().startsWith('run(task:')) return line;
      const calls =
        file === 'accountCapture.ts'
          ? /(?<![.\w])(runCaptureTask|run)\(/g
          : /(?<![.\w])(runCaptureTask)\(/g;
      return line.replace(
        calls,
        (_whole, name: string) =>
          'createLab.caller(' +
          JSON.stringify(file + ':' + owner + ':' + (index + 1)) +
          ', ' +
          name +
          ')(',
      );
    })
    .join('\n');
}
function probe(worker: boolean): Plugin {
  return {
    name: 'history-create-lab',
    enforce: 'pre',
    transform(source, id) {
      const file = id.split('/').at(-1);
      if (!id.includes('/src/') || !file) return;
      if (process.env['LAB_JOIN_LATE_READ'] && worker && file === 'accountReceive.ts') {
        // Put a real receiveNext flight between proof and editor exposure. Its failure occurs
        // before any content is staged. First refuse one progress check to exercise in-place retry.
        let code = edit(source, 'let flight: Promise<unknown> | undefined;',
          'let flight: Promise<unknown> | undefined; let joinProbe = 0;');
        const fetch = 'const { request, page, requests, pages, oversized, quiet } = await fetchPage(operatorToken);';
        code = edit(code, fetch, `if (joinProbe === 2) {
          joinProbe = 3;
          await new Promise(resolve => setTimeout(resolve, 20));
          throw Error('Fixture later receive failed before publication');
        }
        ` + fetch);
        const proof = 'const wait = await nativeOwner.initialJoin!();';
        return edit(code, proof, proof + `
          if (!wait && joinProbe === 0) {
            joinProbe = 1;
            throw Error('Fixture progress check interrupted');
          }
          if (!wait && joinProbe === 1) {
            await flight?.catch(() => {});
            joinProbe = 2;
            void receiveNext(operatorToken!).catch(e => console.info(e.message));
            if (Number(joinProbe) !== 3) throw Error('Late receive was not started');
          }`);
      }
      if (
        process.env['LAB_JOIN_FENCE_BUILD'] &&
        (file === 'privateDeliveryHttp.ts' || file === 'historyHttp.ts')
      ) {
        const anchor =
          file === 'historyHttp.ts'
            ? "const response = await send('/account/history/v1/checkpoint'"
            : "const response = await accountServiceFetch(pin, token, '/account/delivery/' + path";
        const when = file === 'historyHttp.ts' ? 'true' : "path.startsWith('read-v2')";
        return edit(
          source,
          anchor,
          (file === 'privateDeliveryHttp.ts'
            ? "if (path==='submit' && globalThis.__joinBlockSubmit) return null;\n"
            : '') +
            'if ((' +
            when +
            ') && globalThis.__joinGate) await globalThis.__joinGate();\n' +
            anchor,
        );
      }
      if (process.env['LAB_JOIN_PARK'] && file === 'contentReader.ts') {
        // Assemble authentic single-entry receipts directly in a disposable vault. Save the old
        // tuple once at its real cap, without 128 UI presses or 4,095 intermediate rewrites.
        const begin = source.indexOf('page = await privateDeliveryPost(');
        const end = source.indexOf('if (!page)', begin);
        if (begin < 0 || end < 0) throw Error('Join fixture page call changed');
        source =
          source.slice(0, begin) +
          "page = new Uint8Array(await (await fetch('/__join_fixture_signed_page', {method:'POST',body:bytes,signal:input.signal})).arrayBuffer());\n" +
          source.slice(end);
        const assigned = source.indexOf(
          'state.prefix =',
          source.indexOf('state.events.push(wire)'),
        );
        const save = source.indexOf('await input.save()', assigned);
        if (assigned < 0 || save < 0) throw Error('Join fixture save boundary changed');
        source =
          source.slice(0, save) +
          source
            .slice(save)
            .replace(
              'await input.save()',
              "if (count === 4096) {await input.save(); throw Error('Fixture saved 4096 verified receipts');}",
            );
        return edit(source, 'if (!handoff && batch === 31)', 'if (false && batch === 31)');
      }
      if (process.env['LAB_JOIN_CUT'] && file === 'contentReader.ts') {
        return edit(source, "import.meta.env?.['VITE_ACCOUNT_JOIN_HANDOFF'] === '1'", 'true');
      }
      if (process.env['LAB_JOIN_CUT'] && file === 'deviceEnrollment.ts') {
        const afterInstall = /(await owner\.installWriting\([\s\S]*?\);\s*)(return view\()/;
        if (!afterInstall.test(source)) throw Error('Missing durable joining install boundary');
        return source.replace(
          afterInstall,
          "$1throw Error('Fixture cut after durable joined install'); $2",
        );
      }
      if (!worker && file === 'workspaceUi.tsx') {
        return edit(
          source,
          'const [snapshot, setSnapshot] = useState(() => workspace.read());',
          `const [snapshot, setSnapshot] = useState(() => workspace.read());
          useLayoutEffect(() => {
            (globalThis as any).__fixtureSlotId=slotId;
            (globalThis as any).__seedHistoryCards = async (start:number, size:number, count:number) => {
              if (!Number.isSafeInteger(start) || start<0 || !Number.isSafeInteger(count) || count<1 || count>32 || size<32 || size*count>12288) throw Error('Invalid seed part');
              const date = new Date(Date.UTC(2040,0,3+Math.floor(start/128))).toISOString().slice(0,10);
              const lines = Array.from({length:count},(_,i)=>('seed691'+(start+i).toString(36).padStart(3,'0')).padEnd(size,'x'));
              return (await workspace.command({kind:'copy',to:{date,section:'done'},lines}).accepted).value;
            };
            (globalThis as any).__composeOrder = () => {
              const snap = workspace.read();
              return snap.days.flatMap(d => (['done','scheduled'] as const).flatMap(section => d[section].map(id => ({
                date:d.date, section, text:snap.cards.find(c=>c.id===id)?.text
              })).filter(c=>c.text?.startsWith('FIFO'))));
            };
            (globalThis as any).__boundaryCensus = () => workspace.read().cards.map(c=>c.text).filter(s=>s==='boundary691sent'||/^([a-z]{0,20})boundaryprobe$/.test(s)).sort();
            (globalThis as any).__generatedCensus = () => {
              const cards = workspace.read().cards.filter(c=>c.text.startsWith('seed691'));
              return {count:cards.length, total:cards.reduce((sum,c)=>sum+c.text.length,0)};
            };
            return () => { delete (globalThis as any).__seedHistoryCards; delete (globalThis as any).__generatedCensus; delete (globalThis as any).__boundaryCensus };
          },[workspace]);`,
        );
      }
      if (process.env['LAB_DENSE_DETAIL'] && !worker) {
        if (file === 'admissionDocument.ts') {
          let code = edit(
            source,
            'const draft = cloneDocument(canonical)',
            "const draft = createLab.sync('intent-draft-fork',()=>cloneDocument(canonical))",
          );
          code = edit(
            code,
            'const sourced = cloneDocument(canonical)',
            "const sourced = createLab.sync('source-proof-fork',()=>cloneDocument(canonical))",
          );
          code = edit(
            code,
            'if (!sameDocState(sourced, draft))',
            "if (!createLab.sync('source-proof-compare',()=>sameDocState(sourced,draft)))",
          );
          return imp + code;
        }
        if (file === 'yjs.ts') {
          const label = 'export const sameDocState = (a: YDoc, b: YDoc): boolean => {';
          return (
            imp +
            edit(source, label, 'const denseComparedState = (a: YDoc,b: YDoc):boolean => {') +
            "\nexport const sameDocState=(a:YDoc,b:YDoc)=>createLab.sync('compare-documents',()=>denseComparedState(a,b));"
          );
        }
        if (file === 'admittedWorkspace.ts')
          source = edit(
            source,
            'applyUpdate(draft, result.update);',
            "createLab.sync('apply-command-to-draft',()=>applyUpdate(draft,result.update));",
          );
      }
      if (!worker && file !== 'admissionQueue.ts' && file !== 'admittedWorkspace.ts') return;
      let c = source;
      const mark = (at: string, tag: string, extra = '') => {
        c = edit(c, at, `createLab.mark('${tag}'${extra});\n${at}`);
      };
      if (file === 'accountCapture.ts' || file === 'accountReceive.ts') {
        c = sites(c, file);
        if (file === 'accountReceive.ts')
          mark(
            'promote([result!.update]);',
            'installed-after-readback',
            ', result!.installed.sequence, result!.update.length, bytes.length',
          );
        if (file === 'accountCapture.ts') {
          c = edit(
            c,
            'const enqueued = ledgerWorkStart();',
            "const probeId = createLab.enqueue(preparation ? 'preparation' : kind);\n    const enqueued = ledgerWorkStart();",
          );
          mark('const began = ledgerWorkStart();', 'queue-grant', ', probeId');
          mark("measureLedgerWork('storageOperation', began);", 'operation-end', ', probeId');
          c = edit(
            c,
            'settleForeground?.();',
            "settleForeground?.(); createLab.mark('queue-release', probeId);",
          );
        }
      } else if (file === 'historySource.ts') {
        c = edit(
          c,
          '({ request, pages } = await sendReplay(\n            async (expires) => {',
          `let signReady=performance.now();
          const sendStart=signReady;
          ({ request, pages } = await sendReplay(
            async (expires) => {
              createLab.elapsed('until-sign',signReady);`,
        );
        c = edit(
          c,
          'const request = encodeInboundRequest(body);',
          `const request = encodeInboundRequest(body);
              const transportStart=performance.now();`,
        );
        c = edit(
          c,
          'request.fill(0);\n                throw cause;\n              }',
          `request.fill(0);
                throw cause;
              } finally { createLab.elapsed('read-transport',transportStart);signReady=performance.now(); }`,
        );
        c = edit(
          c,
          'if (pages.length !== 1)',
          "createLab.elapsed('paced-read',sendStart); const verifyStart=performance.now(); if (pages.length !== 1)",
        );
        c = edit(
          c,
          'for (const bytes of result.updates) {',
          "createLab.elapsed('verify-page',verifyStart); const applyStart=performance.now(); for (const bytes of result.updates) {",
        );
        c = edit(
          c,
          'checkedEvents += result.count;',
          "createLab.elapsed('apply-page',applyStart); checkedEvents += result.count;",
        );
      } else if (file === 'historyCommand.ts') {
        mark("note?.({ kind: 'prepare' });", 'prepare');
        c = edit(
          c,
          'const accepted = await replay(await previous(prior), heads, sources);',
          "const base = await previous(prior); createLab.mark('replay-start'); const accepted = await replay(base, heads, sources); createLab.mark('replay-end');",
        );
        mark("note?.({ kind: 'prepared' });", 'prepared');
      } else if (file === 'historyCheckpoint.ts' && id.includes('/src/crdt/')) {
        mark('apply(doc, accepted);', 'canonical-copy');
        mark('bytes = new Uint8Array(Y.encodeStateAsUpdate(doc));', 'encode');
        mark(
          "if (bytes.length > GENESIS_LIMIT) throw Error('History checkpoint exceeds supported size');",
          'coverage',
          ', bytes.length',
        );
        mark(
          'const sealed = new Uint8Array(',
          'encrypt',
          ', c.manifest.sv.length/2, c.manifest.ds.length/2, c.heads.length, c.sources.length',
        );
        mark('c.ct = hex(sealed);', 'encrypted', ', sealed.length');
        mark('const reopened = await openHistoryCheckpoint(c, held, authority);', 'verify-sealed');
        mark('return c;', 'checkpoint-ready');
        c = edit(
          c,
          "createLab.mark('checkpoint-ready');",
          `createLab.mark('checkpoint-ready');
          { let count=0,total=0; for(const card of doc.getMap<any>('cards').values()){
              const body=card.get('text')?.toString(); if (body?.startsWith('seed691')) {count++;total+=body.length;}
            } createLab.mark('generated-cards',count,total); }`,
        );
      } else if (file === 'historyMaintenance.ts' && id.includes('/src/account/')) {
        mark(
          'return needed > HISTORY_INSTALL_LIMIT\n    ? { snapshot, needed, allowed: HISTORY_INSTALL_LIMIT }',
          'size-verdict',
          ', snapshot, needed, needed > HISTORY_INSTALL_LIMIT',
        );
      } else if (file === 'admittedWorkspace.ts') {
        c = edit(
          c,
          '} else state = fork();',
          "} else state = createLab.sync('command-fork',fork);",
        );
      } else if (file === 'admissionQueue.ts') {
        if (!worker)
          c = edit(
            c,
            'const processMeasured = (job: Job) => {',
            `const processMeasured = (job: Job) => {
            const fault = (globalThis as any).__composeFault;
            if (job.kind === 'local' && fault) {
              const action = fault.shift();
              if (action === 'hold') return new Promise<void>((ok, fail) => {
                (globalThis as any).__resumeCompose = () => { try { Promise.resolve(process(job)).then(ok, fail); } catch (e) { fail(e); } };
              });
              if (action === 'refuse') throw new Error('Disposable storage refusal');
            }`,
          );
        c = edit(
          c,
          'const recordQueue = (job: Job) => {',
          "const recordQueue = (job: Job) => { createLab.pageJob(job,'entry');",
        );
        c = edit(
          c,
          'const result = processMeasured(queue[0]!);',
          `const traceJob=queue[0]!;
          createLab.pageJob(traceJob,'grant');
          let result;
          try {result=processMeasured(traceJob);}catch(cause){createLab.pageJob(traceJob,'release');throw cause;}
          if(!result)createLab.pageJob(traceJob,'release');`,
        );
        c = edit(
          c,
          'inFlight = result.then(undefined, block).finally(() => {',
          "inFlight = result.then(undefined, block).finally(() => { createLab.pageJob(traceJob,'release');",
        );
        c = edit(
          c,
          'queue.push(job);\n                const began',
          "queue.push(job); createLab.pageJob(job,'entry'); createLab.pageJob(job,'grant');\n                const began",
        );
        c = edit(
          c,
          "measureLedgerWork('finalApplySynchronous', began);",
          "createLab.pageJob(job,'release'); measureLedgerWork('finalApplySynchronous', began);",
        );
        c = edit(
          c,
          'sameDocState(canonical, prepared.state.history.doc)',
          "createLab.sync('adopt-compare',()=>sameDocState(canonical, prepared.state.history.doc))",
        );
        c = edit(
          c,
          ': carrier.appendLocal(job.prepared.carrierBytes ?? job.prepared.update);',
          ": createLab.sync('append-journal',()=>carrier.appendLocal(job.prepared.carrierBytes ?? job.prepared.update));",
        );

        c = edit(
          c,
          "if (attempt.status === 'journalled') {",
          "if (attempt.status === 'journalled') { createLab.mark('journalled', job.input.length);",
        );
      } else return;
      return imp + c;
    },
  };
}
export default defineConfig(async (env) => {
  const base = await (typeof application === 'function' ? application(env) : application);
  const original = base.worker?.plugins;
  const input: Record<string, string> = { app: 'index.html', local: 'local.html' };
  if (process.env['LAB_JOIN_ENTRY']) input['provision'] = 'scripts/performance/deep-enrollment/provision.html';
  else if (process.env['LAB_DENSE_ENTRY']) input['dense'] = 'test/history-create-lab/dense.html';
  return {
    ...base,
    ...(input['dense'] || input['provision'] ? {
      build: { ...base.build, rollupOptions: { ...base.build?.rollupOptions, input } },
    } : {}),
    plugins: [...(base.plugins ?? []), probe(false)],
    worker: {
      ...base.worker,
      plugins: () => [...(typeof original === 'function' ? original() : []), probe(true)],
    },
  };
});
