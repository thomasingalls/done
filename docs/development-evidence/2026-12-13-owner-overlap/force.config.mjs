// Diagnostic bundle for disposable profiles only. The test can delay existing operations
// or ask the Worker for its normal durability barrier. It cannot grant an operation.
import application from '../../vite.config.ts';
import { defineConfig } from 'vite';
import assert from 'node:assert/strict';

function hook(worker) {
  return {
    name: 'generated-queue-interleavings',
    enforce: 'pre',
    transform(code, id) {
      const file = (name) => id.endsWith('/src/crdt/' + name + '.ts');
      function before(anchor, extra) {
        assert.equal(code.split(anchor).length, 2, anchor);
        code = code.replace(anchor, extra + '\n' + anchor);
      }
      if (worker && file('workerAccountComposition')) {
        before('queues = createWorkerWorkspaceQueues({',`
          const wire = new BroadcastChannel('generated-force');
          const mark = value => wire.postMessage(value);
          const fx = globalThis.__fx = {mark, hold(label) {
            mark(label);
            return new Promise(resolve => fx.release = resolve);
          }};
          wire.onmessage = async ({data}) => {
            if (data === 'arm') { fx.arm = true; mark('armed'); }
            if (data === 'lose') { fx.lose = true; mark('losing'); }
            if (data === 'go') fx.release();
            if (data === 'durable') {
              try {await port.workspace.whenDurable(); mark('durable');}
              catch {mark('durable-refused');}
            }
          };
          config.runtime.signal.addEventListener('abort', () => wire.close(), {once: true});
        `);
      } else if (worker && file('workerWorkspaceQueues')) {
        before('frames(f, updates);',`
          if (globalThis.__fx?.arm)
            f.testTarget = updates.some(b=>new TextDecoder().decode(b).includes('Timing A 901'));
        `);
        before("await config.channel.request('workspacePrepare',",`
          if (f.testTarget && globalThis.__fx?.arm) {
            globalThis.__fx.arm = false;
            await globalThis.__fx.hold('ready');
          }
        `);
      } else if (worker && file('accountDelivery')) {
        before("measureLedgerWork('sendNetwork', networkAt);",`
          if (globalThis.__fx?.lose) await globalThis.__fx.hold('reply');
        `);
      } else if (!worker && file('admissionQueue')) {
        const flush = 'const receipt = await carrier.flushJournal();';
        before(flush,`
          const testHold = !background && journalDirty && globalThis.__fx?.flush;
          if (testHold) await globalThis.__fx.hold('flushing');
        `);
        code = code.replace(flush, flush + " if (testHold) globalThis.__fx.mark('flushed');");
        before('if (preparedReceive) return preparedReceive.then(() => barrier());',
          "if (preparedReceive) globalThis.__fx?.mark('attached');");
        before('await receiveOwned(new Uint8Array([1]), async (_input, promote) => {',
          "if(globalThis.__fx?.match)globalThis.__fx.mark('head-' + (queue[0]?.kind ?? 'none'));");
      } else if (!worker && file('windowWorkspaceQueues')) {
        before('stage(updates, async (apply) => {',`
          if (globalThis.__fx?.target && updates.some(b=>new TextDecoder().decode(b).includes(globalThis.__fx.target))) {
            globalThis.__fx.match = f;
            if (globalThis.__fx.page) await globalThis.__fx.hold('registered');
            else globalThis.__fx.mark('registered');
          }
        `);
        before('f.apply();', "if(globalThis.__fx?.match===f){globalThis.__fx.mark('apply'); delete globalThis.__fx.match;}");
      } else return;
      return {code, map:null};
    }
  };
}
export default defineConfig(async env => {
  const base = await (typeof application === 'function' ? application(env) : application);
  const original = base.worker?.plugins;
  return {...base, plugins:[hook(false),...(base.plugins ?? [])], worker:{...base.worker,
    plugins: () => [...(typeof original === 'function' ? original() : []),hook(true)]}};
});
