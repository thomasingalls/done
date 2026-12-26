import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
import './race-load.mjs';
function afterDiscovery(source, id) {
  if (!id.endsWith('/src/crdt/accountReceive.ts')) return source;
  function change(from, to) {
    if (source.split(from).length !== 2) throw Error('Missing sweep site ' + from);
    source = source.replace(from, () => to);
  }
  const binding = '    const receiveHistory = async () => {';
  change(binding, '    let trialHeld=false;\n' + binding);
  const start = '        try {\n          if (await receiveHistory()) {';
  // Expose the scheduler body just after discovery, preserving the normal
  // install, authenticated page path and sweep. 'stop' is a control only.
  change(
    start,
    `        return afterDiscovery(sendDue);
      }
      globalThis.trialSweep=()=>afterDiscovery(()=>true);
      async function afterDiscovery(sendDue) {
        if(trialHeld)return {kind:'trial-hold'};
` + start,
  );
  const before = "          if (result.kind === 'prepare-again') {";
  change(
    before,
    `          if(result.kind==='trial-withheld'&&globalThis.trial.stop)trialHeld=true;
` + before,
  );
  const run = '        return receiveSweep.run(';
  change(
    run,
    `        if(trialHeld)return {kind:'trial-hold'};
        if(globalThis.trial.stop&&globalThis.trial.final==='trial-stale'){
          delete globalThis.trial.final;
          retryHistoryRead();
          return {kind:'trial-recheck'};
        }
        globalThis.trial.sweeps++;
` + run,
  );
  return source;
}
const bundle = new URL(
  '../../../../test/account-membership/retired-device-build.mjs',
  import.meta.url,
).href;
registerHooks({
  load(url, c, next) {
    const out = next(url, c);
    if (url === bundle) {
      const site = 'if(id.endsWith("/src/crdt/contentStore.ts")) return source;';
      assert.equal(String(out.source).split(site).length, 2);
      out.source = String(out.source).replace(
        site,
        () => site + '\nsource=(' + afterDiscovery.toString() + ')(source,id);',
      );
    }
    return out;
  },
});
