import { registerHooks } from 'node:module';
import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';

const suite = new URL(
  '../../../../test/account-ceremony/content-transfer.test.mjs',
  import.meta.url,
).href;
const fixture = new URL('../../../../test/account-membership/retired-device.mjs', import.meta.url)
  .href;
const bundle = new URL('./retired-device-build.mjs', fixture).href;
const name = process.env.CUT_CASE;
assert.match(name, /^[a-z-]+$/);
const probe = new URL('./' + name + '.mjs', import.meta.url).href;
for (const k of Object.keys(process.env))
  assert(!/^(RETIRED_DEVICE_|FOLD_|ORDINARY_PEER_ROWS|IDENTITY_QUARANTINE_CONTROL)/.test(k), k);
function once(s, key, replacement) {
  assert.equal(s.split(key).length, 2, key);
  return s.replace(key, () => replacement);
}
registerHooks({
  load(url, context, next) {
    if (![suite, fixture, bundle].includes(url)) return next(url, context);
    let s = readFileSync(new URL(url), 'utf8');
    if (url === suite)
      s += `
   test('creation across cuts', async t=>{
     const {reducedDeviceInstall}=await import('../account-membership/retired-device.mjs');
     const {check}=await import('${probe}');
     await reducedDeviceInstall(t,membershipReadingFixture,check);
   });`;
    if (url === fixture) {
      s = once(
        s,
        'retiredDeviceBundle(checkOrdinaryConflict, hintBeforeRead)',
        'retiredDeviceBundle(false, hintBeforeRead)',
      );
      const site = 'if (checkOrdinaryConflict) {';
      s = once(
        s,
        site,
        `if (typeof checkOrdinaryConflict==='function')
    return checkOrdinaryConflict({t,f,page,x,Y,source,c,open,actors,readPeer,send,connectTransport,request,prv,authorityForHistory});
   ${site}`,
      );
    }
    if (url === bundle) {
      // Enable only the existing manual scheduler gate, never the fold fault hooks.
      const condition = 'if (process.env.FOLD_MEASURE)\n            edits.push([';
      s = once(s, condition, 'edits.push([');
      const marker = 'transform(source, id) {';
      s = once(
        s,
        marker,
        marker +
          `
     function add(site,prelude){
       if(source.split(site).length!==2)throw Error('Missing observation site '+site);
       return source.replace(site,()=>prelude+site);
     }
     if(id.endsWith('/src/crdt/admissionDocument.ts'))
       return add('doc.clientID;', 'globalThis.fixtureWriter ?? ');
     if(id.endsWith('/src/crdt/admittedWorkspace.ts'))
       return add('  const read = (): WorkspaceSnapshot => {',
         'globalThis.cutPending=()=>!!(accepted.history.doc.store.pendingStructs||accepted.history.doc.store.pendingDs);');
     if(id.endsWith('/src/crdt/localBaselineReplay.ts')){
       source=add('covered(body.updates);','globalThis.checkedFrames?.set(publisher,{position,frames:body.updates.map(u=>[...u])});');
       return add('    syntaxTurn.complete(result);\\n    return result;', ${JSON.stringify(observe)});
     }
   `,
      );
      const entry = "import 'fake-indexeddb/auto';";
      s = once(
        s,
        entry,
        `export {compareIdentityCoverage as compare} from '../../src/crdt/identityCoverage.ts'; export { snapshot as copyDB, restore as loadDB } from '../ordinary-replay/storage.mjs'; ${entry}`,
      );
    }
    return { format: 'module', source: s, shortCircuit: true };
  },
});
// Observe after authentication, with no change to the result or the owner's records.
// Project only generated content, positions, receipt equality and capture metadata.
const observe = `
if(globalThis.cutObserve){
 const receipt=r=>r?{envelope:[...r.envelope],proof:[...r.proof]}:null;
 globalThis.cutObserve({
   revision:b.revision,
   snapshot:[...b.snapshot],
   own:b.own.position, tip:globalThis.checkedFrames?.get(c.route.credential),
   ownReceipt:receipt(b.own.receipt),
   sources:b.sources.map(s=>{
     const v=decodeSourceCapsule(s.record.bytes,c.route);
     try {return {id:v.id,credential:v.credential,workspace:v.workspace,consumed:s.consumed.slice(),sources:v.sources.map(x=>({kind:x.kind,actor:x.actor,bytes:[...x.bytes]}))}}
     finally {eraseCapsule(v)}
   }),
   history:!!b.history,
   streams:b.streams.map(s=>({publisher:s.publisher,position:s.position,tip:globalThis.checkedFrames?.get(s.publisher),receipt:receipt(s.receipt),startingPoint:s.startingPoint?.position??null}))
 });
}
`;
