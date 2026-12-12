// Import only with the generated publisher fixtures named in 815-boundary.md. The generated owner uses its
// fixture's real membership, signatures and fake IndexedDB. Nothing persists.
import assert from 'node:assert/strict';
import { registerHooks } from 'node:module';

function insertOnce(source, anchor, before) {
  assert.equal(source.split(anchor).length, 2, anchor);
  return source.replace(anchor, before + '\n' + anchor);
}
const mode = process.env.LAB_HISTORY_BOUNDARY;
assert.ok(['submission', 'receive', 'unchanged'].includes(mode));

registerHooks({
  load(url, context, next) {
    const target = url.endsWith('/test/account-membership/identity-quarantine.mjs');
    const bundle = url.endsWith('/test/account-membership/retired-device-build.mjs');
    const answer = next(url, context);
    if (!target && !bundle) return answer;
    let source = answer.source.toString();
    if (bundle) {
      // Reuse the batched control's existing read-only durable cursor selector.
      if (mode !== 'submission') {
        const site = "if (conflictFixture === 'batched') {";
        assert.equal(source.split(site).length, 2);
        source = source.replace(site, 'if (conflictFixture) {');
      }
      // Only observe. Do not retain bytes or influence branch conditions.
      source = insertOnce(
        source,
        '// Recreate a pre-quarantine admission,',
        `
        for (const [needle,after] of [
          ['let checkedRows = 0;', ' globalThis.labHasProof=()=>!!identityProof; globalThis.labTrace=[];'],
          ["countLedger('full');", " globalThis.labTrace.push(audit ? 'audit' : 'full');"],
          ['expectedRecord = record;\\n      invalidateAuthority(true);', " globalThis.labTrace.push('refresh');"],
        ]) {
          if(source.split(needle).length!==2) throw Error('Owner marker changed');
          source=source.replace(needle,needle+after);
        }
      `,
      );
      if (mode === 'submission')
        source = insertOnce(
          source,
          "if (!id.endsWith('/src/crdt/accountReceive.ts')) return;",
          `
        if(id.endsWith('/src/crdt/accountDelivery.ts')){
          const needle="await persist(task, owner, route, { type: 'submission', position, wire });";
          if(source.split(needle).length!==2) throw Error('Readback marker changed');
          return source.replace(needle,needle+" globalThis.labTrace.push('readback');");
        }
      `,
        );
    } else {
      source = insertOnce(source, 'const order = scenario;', 'await connectTransport();');
      if (mode === 'submission') {
        // A matched pair on two independent accounts. Keep the existing
        // publisher assertions afterwards. AB is the unchanged control.
        source = insertOnce(
          source,
          'const order = scenario;',
          `
          const withHistory = scenario==='BA';
          const observation = await page.evaluate(async (withHistory) => {
            const d=retiredDevice,w=d.workspace;
            await w.text({kind:'master'}).input({name:'insert',text:'generated local'},{
              ranges:[{anchor:0,head:0}],main:0
            }).accepted;
            await w.whenDurable();
            const p=await d.outbound.prepareNextEnvelope();
            p.bytes.fill(0);
            globalThis.labTrace.length=0;
            const before=globalThis.labHasProof();
            if(withHistory) await d.devices.history({command:'inspect',discardTarget:undefined,observedOwn(){}});
            const after=globalThis.labHasProof();
            const sub=await d.outbound.prepareSubmission(p.position);
            sub.bytes?.fill(0);
            return {before,after,ready:sub.kind,restored:globalThis.labHasProof(),trace:globalThis.labTrace.slice()};
          },withHistory);
          console.log('Submission boundary',withHistory,JSON.stringify(observation));
          assert.ok(observation.before&&observation.restored);
          assert.equal(observation.ready,'ready');
          assert.ok(observation.trace.includes('readback'));
          assert.equal(observation.trace.includes('refresh'),withHistory);
        `,
        );
      } else {
        source = insertOnce(
          source,
          'let position = 0;',
          `
          const checkHistory=async()=>page.evaluate(async()=>{
            if(globalThis.legacyAdmissionFixture) throw Error('Legacy setup');
            globalThis.labTrace.length=0;
            const before=globalThis.labHasProof();
            await retiredDevice.devices.history({command:'inspect',discardTarget:undefined,observedOwn(){}});
            return {before,after:globalThis.labHasProof()};
          });
          const observeBoundary=async(info,id,reply)=>{
            const inspectBoundary=async()=>page.evaluate(async publisher=>{
              const notice=retiredDevice.sync.status.identityConflict;
              const text=retiredDevice.workspace.read().master;
              return {position:await savedPublisherPosition(publisher),
                notice:notice===true?'saved':notice?.refusedPublisher===publisher?'refused':'other',
                partial:text.includes('AX'),offline:!navigator.onLine};
            },id);
            const end=await page.evaluate(()=>({restored:globalThis.labHasProof(),trace:globalThis.labTrace.slice()}));
            const live=await inspectBoundary();
            let cold;
            if(reply.recorded){
              await page.evaluate(()=>MembershipActivation.closeEditor());
              await open();
              cold=await inspectBoundary();
              assert.equal(cold.offline,true);
            }
            console.log('Receive boundary',scenario,JSON.stringify({...info,...end,result:reply.kind,recorded:reply.recorded,live,cold}));
            assert.equal(info.before,true);
            assert.equal(end.trace.includes('refresh'),${mode === 'receive'});
            assert.equal(reply.recorded,false);
          };
          const prime=${mode === 'unchanged'};
        `,
        );
        source = insertOnce(
          source,
          'for (const [i, letter] of [...order].entries()) {',
          'if (prime) await checkHistory();',
        );
        source = insertOnce(
          source,
          'const outcome = await page.evaluate(async (id) => {',
          'const observation=i===1 ? await checkHistory():undefined;',
        );
        source = insertOnce(
          source,
          "assert.equal(outcome.kind, i === 0 ? 'received' : 'publisher-stopped');",
          'if(i===1)await observeBoundary(observation,actors[role(letter)],outcome);',
        );
        source = insertOnce(
          source,
          'const first = await readPeer(actors.existing);',
          'if(prime)await checkHistory();',
        );
        source = insertOnce(
          source,
          'const retry = await next();',
          'const beforeRetry=await checkHistory();',
        );
        source = insertOnce(
          source,
          "assert.equal(retry.kind, 'retry-single', JSON.stringify(retry));",
          'await observeBoundary(beforeRetry,actors.existing,retry);',
        );
        source = insertOnce(
          source,
          "for (const value of ['A', 'BX']) {",
          'if(prime)await checkHistory();',
        );
        source = insertOnce(
          source,
          'const result = await readPeer(actors.existing);',
          "const check=value==='BX'?await checkHistory():undefined;",
        );
        source = insertOnce(
          source,
          "assert.equal(result.recorded, value === 'A' || legacy);",
          'if(check)await observeBoundary(check,actors.existing,result);',
        );
      }
    }
    return { ...answer, source };
  },
});
