// Run from the disposable checkout root. Never overwrite an existing destination.
import {cpSync,writeFileSync,readFileSync,existsSync} from 'node:fs';
import {join} from 'node:path';
import assert from 'node:assert/strict';
const dest='test/overlap-scratch';
assert(!existsSync(dest));
cpSync('test/automatic-history-lab',dest,{recursive:true,force:false,errorOnExist:true});
for(const f of ['force.spec.mjs','force.config.mjs','overlap.config.mjs']) {
  cpSync(new URL(f,import.meta.url),join(dest,f));
}
const read=f=>readFileSync(join(dest,f),'utf8');
writeFileSync(join(dest,'interleave.config.mjs'),read('steady.config.mjs').replace('steady-writing','force'));
let code=read('steady-writing.spec.mjs');
function edit(anchor,replacement){
  assert.equal(code.split(anchor).length,2,anchor);
  code=code.replace(anchor,replacement);
}
const key='arrival = summarizeArrival({ start, end, events, accepted, views, pickup, schedules });';
edit(key,key+`
      const allowed=new Set(['operation','end','flight','receiveActivity','queueBusy','authority','discovery','history']);
      writeFileSync(output+'.intervals',JSON.stringify({start,end,
        data:events.map((e,i)=>({
          events:e.filter(row=>allowed.has(row[1])).map(row=>row[1]==='end'?row.slice(0,4):row),
          timeline:schedules[i].timeline.filter(row=>row[1]!=='hint'),
        }))
      }));
`);
writeFileSync(join(dest,'steady-writing.spec.mjs'),code);
