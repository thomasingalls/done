import assert from 'node:assert/strict';
import { DatabaseSync, backup } from 'node:sqlite';
import { AccountCore } from '../../../../account-service/core.ts';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { kinds, setup, publish } from './setup.mjs';

// Counterfactual authorized service view. Use a copy of the generated
// service taken before admission, never an edited catalog or mock signature.
export const check = (env) => absent(env);
export async function absent(env, rule) {
  const { t, page, x, source, send, Y, connectTransport } = env;
  const d = device(env),
    text = source.getText('master'),
    initial = text.toString();
  const peer = new Y.Doc({ gc: false });
  t.after(() => peer.destroy());
  Y.applyUpdate(peer, Y.encodeStateAsUpdate(source));
  await d.save('empty');
  await connectTransport();
  source.clientID = 73;
  for (const [role, op] of [
    ['existing', () => text.insert(0, 'A')],
    ['new', () => text.delete(0, 1)],
  ]) {
    const vector = Y.encodeStateVector(source);
    await send(role, 1, op);
    Y.applyUpdate(peer, Y.encodeStateAsUpdate(source, vector));
  }
  const path = x.f.path + '.before-admission';
  const db = new DatabaseSync(x.f.path, { readOnly: true });
  try {
    await backup(db, path);
  } finally {
    db.close();
  }
  const { pin, key } = x.authority;
  const cp = await publish(env, peer, null);
  assert.equal(cp.manifest.sequence, 1);
  const earlier = new AccountCore(
    path,
    { origin: pin.origin, rpId: pin.rpId },
    { sessions: { pin, operatorKey: key }, membershipContinuation: true },
  );
  try {
    let catalogs = 0,
      reads = 0;
    await page.exposeFunction('priorCatalog', async (req) => {
      assert.equal(req.action, 'read');
      assert.equal(req.payload, 'catalog');
      const reply = await x.authority.owner.exchangeHistoryCheckpoint(earlier, req);
      assert.equal(reply.ok, true);
      assert.equal(reply.page.catalog.sequence, 0);
      catalogs++;
      return reply;
    });
    await page.exposeFunction('priorPage', async (bytes) => {
      const answer = await x.authority.owner.readInbound(earlier, Uint8Array.from(bytes));
      assert.equal(answer.kind, 'decision');
      reads++;
      return [...answer.bytes];
    });
    await page.evaluate(() => {
      const normal = window.fetch;
      window.fetch = async (input, init) => {
        if (globalThis.priorView) {
          const path = new URL(input).pathname;
          if (path === '/account/history/v1/checkpoint')
            return new Response(JSON.stringify(await priorCatalog(JSON.parse(init.body))), {
              headers: { 'Content-Type': 'application/json' },
            });
          if (path === '/account/delivery/read-v2')
            return new Response(Uint8Array.from(await priorPage([...init.body])), {
              headers: { 'Content-Type': 'application/octet-stream' },
            });
        }
        return normal(input, init);
      };
    });
    const r = await setup(env, d);
    for (const kind of kinds) {
      await r.save(kind, kind === 'reduced');
      await d.restore(kind, 92);
      const kept = 'B!' + initial;
      const before = await r.hold(kept);
      const start = catalogs;
      await page.evaluate(() => {
        globalThis.priorView = true;
      });
      assert.equal((await r.step()).kind, 'trial-hold');
      assert.equal(catalogs, start);
      await online(page, false);
      await r.cold(kept, before);
      await r.arm(rule);
      if (rule) {
        assert.equal((await r.step()).kind, 'trial-hold');
        assert.equal(catalogs, start + 1);
        assert.deepEqual(await page.evaluate(() => trial.seen.disputed), ['73:0']);
        await r.cold(kept, before);
        await page.evaluate(() => {
          globalThis.priorView = false;
        });
        console.log(kind, 'earlier catalog 0, signed cut read in full: held, B!_ at 0/0');
        await d.close();
        continue;
      }
      assert.equal((await r.step()).kind, 'progress');
      assert.equal(catalogs, start + 1);
      assert.deepEqual(await r.stats(), { calls: ['catalog'], checks: [], sweeps: 1 });
      const after = await r.cut();
      position(after, 0, 1);
      await r.cold('!' + initial, after);
      await page.evaluate(() => {
        globalThis.priorView = false;
      });
      await r.arm();
      assert.equal((await r.step()).kind, 'trial-hold');
      assert.deepEqual((await r.stats()).checks, ['coverage-identity-conflict']);
      await r.check('!' + initial);
      assert.deepEqual(await r.cut(), after);
      console.log(
        kind,
        'held on snapshot 1, offline reopen exact. With earlier catalog 0, cold ! at 0/1. Restoring snapshot 1 held too late.',
      );
      await d.close();
    }
    assert.equal(catalogs, 2);
    assert.equal(reads, rule ? 4 : 2);
  } finally {
    earlier.close();
  }
}
