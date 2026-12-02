import assert from 'node:assert/strict';
import { spawn, execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { once } from 'node:events';
import { chmodSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { createInterface } from 'node:readline';
import { DatabaseSync } from 'node:sqlite';
import { setTimeout as delay } from 'node:timers/promises';
import { fileURLToPath } from 'node:url';

export async function runTurns({ f, seed, records, pair, count, bytes, policy, image, client }) {
  assert.equal(image, 'sha256:33ff9242359c7718770924aaf314cdf9e59b52684de7e52b899aa388581008a2');
  assert.equal(count, 35000);
  const dir = join(f.authority.dir, 'one-process');
  mkdirSync(dir, { mode: 0o700 });
  const path = join(dir, 'account.sqlite'), authorityPath = join(dir, 'authority.sqlite');
  seed.prepare('VACUUM INTO ?').run(path);
  const issuer = new DatabaseSync(f.authority.path);
  try { issuer.prepare('VACUUM INTO ?').run(authorityPath); } finally { issuer.close(); }
  chmodSync(authorityPath, 0o600);

  const name = 'done-sequential-prune-' + randomUUID();
  const arm = fileURLToPath(new URL('./service-arm.mjs', import.meta.url));
  const child = spawn('docker', [
    'run','--name',name,'--pull=never','-i','--network','none','--memory','1g','--memory-swap','1g',
    '--user',process.getuid()+':'+process.getgid(),
    '--mount','type=bind,src='+dir+',dst=/case',
    '--mount','type=bind,src='+arm+',dst=/probe.mjs,readonly',
    '--entrypoint','node',image,'/probe.mjs',
  ], { stdio: ['pipe', 'pipe', 'inherit'] });
  const exit = once(child, 'close');
  const lines = createInterface({ input: child.stdout });
  const replies = lines[Symbol.asyncIterator]();
  const read = async () => {
    const next = await replies.next();
    assert.ok(!next.done, 'service exited before completing its reply');
    return JSON.parse(next.value);
  };
  const write = (value) => child.stdin.write(JSON.stringify(value)+'\n');
  const trace = [];
  let turn = 'inspect', target;
  let progress = {
    v: 1, kind: 'history-maintenance-progress', credentialId: f.credential,
    workspaceId: f.p.workspaceId, lineageId: f.p.lineageId,
    catalog: JSON.parse(seed.prepare('SELECT value FROM history_checkpoint_catalog WHERE workspace_id=?').get(f.p.workspaceId).value),
    discard: null, attempt: { checkpoint: records[1].cp, admission: records[1].admission },
  };
  const owner = {
    authority: f.membership, credentialId: f.credential, sign: f.signer,
    async authorityAt(epoch, head) {
      assert.equal(epoch, f.p.epoch);
      assert.equal(head, f.p.head);
      return f.membership;
    },
    prepare: assert.fail, admit: assert.fail,
  };
  const io = {
    signal: new AbortController().signal,
    load: async () => structuredClone(progress),
    replace: async (before, next) => {
      assert.deepEqual(before, progress);
      progress = structuredClone(next);
    },
    exchange: async (request) => {
      const action = request.action === 'read' ? 'read '+request.payload : request.action;
      if (request.action === 'prune-step') assert.deepEqual(request.payload, pair);
      write(request);
      const { result, ms, peakKiB } = await read();
      const entry = {
        index: trace.length+1, turn, action, ms: Math.round(ms*10)/10, peakKiB,
        ...(result.ok ? { sequence: result.page.catalog.sequence, remaining: result.page.remaining } : { refusal: result.refusal }),
      };
      trace.push(entry);
      console.error(JSON.stringify(entry));
      assert.ok(result.ok, 'service refused '+action+': '+result.refusal);
      return result.page;
    },
  };
  try {
    write({pin: f.authority.pin, key: [...f.authority.key], policy});
    assert.ok((await read()).ready);
    const start = performance.now();
    const inspected = await client.runHistoryMaintenance(owner, {
      command: 'inspect', observedAdmission: hash => { target = hash; }, observedOwn: () => {},
    }, io);
    assert.equal(inspected.sequence, 2);
    assert.equal(target, pair.latest);
    for (let slice = 1; slice <= 3; slice++) {
      if (slice > 1) await delay(1000);
      turn = 'slice '+slice;
      const status = await client.runHistoryMaintenance(owner, {
        command: 'prune', pruneTarget: target, observedAdmission: () => {}, observedOwn: () => {},
      }, io);
      assert.equal(status.prunePending, target);
      assert.equal(trace.at(-1).remaining, count-1-slice*2048);
    }
    const turnWallMs = Math.round(performance.now()-start);
    const pruneActions = ['read latest', 'read pending', 'read latest', 'read previous', 'prune-step'];
    assert.deepEqual(trace.map(v => v.action), ['read latest','read pending', ...pruneActions, ...pruneActions, ...pruneActions]);
    child.stdin.end();
    const { peakKiB } = await read();
    assert.equal((await exit)[0], 0);
    const oomKilled = execFileSync('docker',['inspect','--format','{{.State.OOMKilled}}',name],{encoding:'utf8'}).trim();
    assert.equal(oomKilled, 'false');
    const stored = new DatabaseSync(path, {readOnly: true});
    let census;
    try {
      census = stored.prepare("SELECT count(*) AS rows, count(*) FILTER(WHERE substr(submission,1,1)=X'7B') AS retired, count(*) FILTER(WHERE position>6144 AND substr(submission,1,1)=X'7B') AS pastPrefix FROM delivery_decisions").get();
    } finally { stored.close(); }
    assert.equal(census.rows, count);
    assert.equal(census.retired, 6144);
    assert.equal(census.pastPrefix, 0);
    console.log(JSON.stringify({image, positions: count, ledgerBlobsBytes: bytes, limitMiB:1024, swap:false, trace, peakKiB, turnWallMs, census, oomKilled:false}, null, 2));
  } finally {
    child.stdin.end();
    lines.close();
    execFileSync('docker',['rm','-f',name],{stdio:'ignore'});
  }
}
