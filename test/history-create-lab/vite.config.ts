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
      if (!worker && file === 'workspaceUi.tsx') {
        return edit(
          source,
          'const [snapshot, setSnapshot] = useState(() => workspace.read());',
          `const [snapshot, setSnapshot] = useState(() => workspace.read());
          useLayoutEffect(() => {
            (globalThis as any).__seedHistoryCard = async (label:string, size:number) => {
              if (!/^seed691[a-z0-9]+$/.test(label) || size < label.length || size > 12288) throw Error('Invalid seed part');
              return (await workspace.command({kind:'copy', to:{date:'2040-01-03',section:'done'},lines:[label.padEnd(size,'x')]}).accepted).value;
            };
            return () => { delete (globalThis as any).__seedHistoryCard };
          },[workspace]);`,
        );
      }
      if (!worker && file !== 'admissionQueue.ts') return;
      let c = source;
      const mark = (at: string, tag: string, extra = '') => {
        c = edit(c, at, `createLab.mark('${tag}'${extra});\n${at}`);
      };
      if (file === 'accountCapture.ts' || file === 'accountReceive.ts') {
        c = sites(c, file);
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
        mark('const sealed = new Uint8Array(', 'encrypt');
        mark('c.ct = hex(sealed);', 'encrypted');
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
      } else if (file === 'admissionQueue.ts') {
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
  return {
    ...base,
    plugins: [...(base.plugins ?? []), probe(false)],
    worker: {
      ...base.worker,
      plugins: () => [...(typeof original === 'function' ? original() : []), probe(true)],
    },
  };
});
