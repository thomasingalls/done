import assert from 'node:assert/strict';
import { cpSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { chromium, test, expect } from '@playwright/test';
import { startAccountGateway } from '../../scripts/lib/account-gateway.mjs';
import { openFixture } from '../history-create-lab/open';
import { startLabService } from './service.mjs';

const origin = 'http://localhost:54611';
const field = '.day-panel[data-active="true"] .collection[data-section="done"] textarea.compose-field';
const card = '.day-panel[data-active="true"] .card:not(.pending-card) .card-surface';
test('force both Window orders and retire after each durable decision', async () => {
  test.setTimeout(155000);
  const {LAB_BUILD:packaged,LAB_OUT:output,LAB_SNAPSHOT:seed}=process.env;
  assert.ok(packaged && output && seed);
  const root = mkdtempSync(join(tmpdir(), 'done-force-'));
  const cleanup=[], accepted=[], result={};
  let B;
  try {
    cpSync(seed,root,{recursive:true});
    const service=await startLabService(join(root,'service'),origin,54624,e=>accepted.push(e[0]));
    cleanup.push(()=>service.close());
    const gateway=await startAccountGateway({origin,port:54611,servicePort:54624,packaged});
    cleanup.push(()=>gateway.close());
    async function open(role,offline=false){
      const ctx = await chromium.launchPersistentContext(join(root,role),{baseURL:origin,headless:true});
      cleanup.push(()=>ctx.close());
      const page = await openFixture(ctx,root,role,offline);
      await page.evaluate(()=>{
        const wire=new BroadcastChannel('generated-force');
        const fx=window.__fx={events:[], mark:v=>fx.events.push(v),
          send:v=>wire.postMessage(v),
          hold:v=>{fx.mark(v);return new Promise(ok=>fx.release=ok)}};
        wire.onmessage=e=>fx.mark(e.data);
      });
      return page;
    }
    const A=await open('A');
    B=await open('B');
    const seen=async(name)=>B.waitForFunction(k=>window.__fx.events.includes(k),name,{timeout:16500});
    const trace=()=>B.evaluate(()=>window.__fx.events);
    const send=(v)=>B.evaluate(v=>window.__fx.send(v),v);
    const release=()=>B.evaluate(()=>window.__fx.release());
    const begin=async(mode,target)=>B.evaluate(([mode,target])=>{
      const fx=window.__fx;
      fx.target=target;fx.events=[];fx.flush=mode==='flush';fx.page=mode==='page';
    },[mode,target]);
    // Look only at the disposable clone's three encrypted row stores. Digests never leave the run.
    const rows = async p=>p.evaluate(async()=>{
      const rows={};
      const stores=['content','heads','outbound'];
      for(const {name} of await indexedDB.databases()){
        const db=await new Promise((ok,no)=>{const r=indexedDB.open(name);r.onsuccess=()=>ok(r.result);r.onerror=no});
        try {
          if(!stores.every(s=>db.objectStoreNames.contains(s))) continue;
          const tx=db.transaction(stores);
          const sets=await Promise.all(stores.map(s=>new Promise((ok,no)=>{
            const r=tx.objectStore(s).getAll(); r.onsuccess=()=>ok(r.result);r.onerror=no;
          })));
          for(const [i,set] of sets.entries()) {
            const list=rows[stores[i]]??=[];
            for(const r of set){
              const data=new Uint8Array([...r.nonce,...r.ct]);
              const hash=await crypto.subtle.digest('SHA-256',data);
              list.push([r.v,r.gen,r.seq,r.kind,...new Uint8Array(hash)].join(','));
            }
          }
        }finally{db.close()}
      }
      return rows;
    });
    const checkRows=async earlier=>{
      const after=await rows(B);
      for(const key of ['content','heads','outbound']){
        const retained=new Set(after[key]);
        assert.ok(earlier[key].every(x=>retained.has(x)),key);
      }
    };
    const count=r=>accepted.filter(x=>x===r).length;
    const enter=async(p,id)=>{
      await p.locator(field).fill(id);
      await p.locator(field).press('Enter');
    };
    const displayed=async(p,id,n=1)=>expect(p.locator(card).filter({hasText:new RegExp('^'+id+'$')})).toHaveCount(n,{timeout:18500});
    const upload=async(id)=>{
      const before=count('A');
      await enter(A,id);
      await expect.poll(()=>count('A'),{timeout:15000}).toBeGreaterThan(before);
    };
    const A1='Timing A 901',B1='Timing B 902', A2='Timing A 903',A3='Timing A 904',
      B2='Timing B 905',B3='Timing B 906';
    await begin('flush',A1);
    await send('arm');
    await seen('armed');
    await upload(A1);
    await seen('ready');
    await enter(B,B1);
    await send('durable');
    await seen('flushing');
    await send('go');
    await seen('registered');
    await seen('head-flush');
    assert(!(await trace()).includes('apply'));
    await release();
    await seen('flushed');await seen('durable');await seen('apply');
    result.flushFirst=await trace();
    assert(result.flushFirst.indexOf('registered')<result.flushFirst.indexOf('head-flush'));
    assert(result.flushFirst.indexOf('head-flush')<result.flushFirst.indexOf('flushed'));
    assert(result.flushFirst.indexOf('flushed')<result.flushFirst.indexOf('apply'));
    await displayed(B,A1);await displayed(A,B1);
    await begin('page',A2);
    await upload(A2);
    await seen('registered');
    await send('durable');
    await seen('attached');
    assert(!(await trace()).includes('durable'));
    await release();
    await seen('apply');await seen('durable');
    result.pageFirst=await trace();
    assert(result.pageFirst.indexOf('apply')<result.pageFirst.indexOf('durable'));
    await displayed(B,A2);

    await begin('page',A3);
    await upload(A3);
    await seen('registered');
    await displayed(B,A3,0);
    result.closeBeforeApply=await trace();
    const committed=await rows(B);
    result.rowCounts=Object.fromEntries(Object.entries(committed).map(([k,v])=>[k,v.length]));
    await B.context().close();
    B=await open('B',true);
    await checkRows(committed);
    result.retained=true;
    for(const id of [A1,B1,A2,A3]) await displayed(B,id);
    result.onceOffline=4;

    await B.context().close();
    B=await open('B');
    const at=count('B');
    await send('lose');await seen('losing');
    await enter(B,B2);
    await seen('reply');
    await expect.poll(()=>count('B'),{timeout:8000}).toBe(at+1);
    result.closeBeforeRecord=await trace();
    const issued=await rows(B);
    await B.context().close();
    B=await open('B');
    await checkRows(issued);
    await displayed(B,B2);await displayed(A,B2);
    await enter(B,B3);
    await displayed(A,B3);
    for(const p of [A,B]) for(const id of [A1,B1,A2,A3,B2,B3]) await displayed(p,id);
    result.newAcceptances=count('B')-at;
    assert.equal(result.newAcceptances,2);
    result.oncePerDevice=6;
    writeFileSync(output,JSON.stringify(result,null,2)+'\n');
  }catch(error){
    console.log(result, await B?.evaluate(()=>window.__fx?.events).catch(()=>[]));
    throw error;
  }finally{
    for(const stop of cleanup.reverse()) await stop();
    rmSync(root,{recursive:true,force:true});
  }
});
