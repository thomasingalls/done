// Copy beside the regular arrival plugin in the disposable lab. Observe only.
// No new awaits, requests or eligibility calls. No payloads or account identifiers.
import base from './arrival.config.mjs';
import {defineConfig} from 'vite';
import assert from 'node:assert/strict';

function observe() {
  return {
    name:'generated-overlap',
    enforce:'pre',
    transform(code,id) {
      function insert(anchor, text, after=false) {
        assert.equal(code.split(anchor).length,2,anchor);
        code=code.replace(anchor,after ? anchor+'\n'+text : text+'\n'+anchor);
      }
      const file=name=>id.endsWith('/src/'+name+'.ts');
      if(file('account/requestPacing')) {
        insert('this.#activeCost += cost;',`
          globalThis.__labBudget={left:this.#tokens,active:this.#active+this.#lingering.length,
            held:this.#held,waiting:this.#waiting.length};
        `,true);
      }else if(file('account/scopedTransport')){
        insert('let response: Response;',`
          const labWire = cost ? {
            start:labWhen(), budget:globalThis.__labBudget, background,
            type:path==='/account/delivery/read-v2'?'read':
              path==='/account/delivery/submit'?'submit':'other',
            size:path==='/account/delivery/submit'?body.byteLength:0
          }:undefined;
        `);
        insert("ended?.(response.status === 429 ? 'refused' : 'answered');",
          "if(labWire) labObserve('flight',labWire,response.ok);");
        insert("ended?.(signal.aborted ? 'stopped' : 'failed');",
          "if(labWire) labObserve('flight',labWire,false);");
      }else if(file('crdt/accountReceive')){
        insert('const collected = await receivePages(',`
          if(globalThis.__labReceiveActivity) Object.assign(globalThis.__labReceiveActivity,{
            reserve: MAX_PENDING_BYTES - maxBytes + RECEIVE_SINGLE_PAGE_BYTES + 4,
            budget:MAX_PENDING_BYTES, tail:tail.entries
          });
        `);
      }else if(file('crdt/accountCapture')){
        insert('const enqueued = ledgerWorkStart();',"const labEntry = labWhen();");
        insert('settleForeground?.();',"labObserve('queueBusy',labEntry,labKind);",true);
      }else return;
      return {code:`
        const labWhen=()=>performance.timeOrigin+performance.now();
        function labObserve(...data){
          const c=globalThis.__labIntervals ??= new BroadcastChannel('generated-steady-writing');
          c.postMessage([labWhen(),...data]);
        }
      `+code,map:null};
    }
  };
}
export default defineConfig(async env=>{
  const config=await base(env), previous=config.worker.plugins;
  return {...config, worker:{...config.worker,plugins:()=>[observe(),...previous()]}};
});
