import assert from 'node:assert/strict';
import { cuts, online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { kinds, setup, publish } from './setup.mjs';

export async function check(env) {
  const { page, source, send, Y, c, request } = env;
  const { initial, d, latest, update } = await cuts(env);
  const r = await setup(env, d);
  const peer = new Y.Doc({ gc: false });
  env.t.after(() => peer.destroy());
  Y.applyUpdate(peer, update);
  const v = Y.encodeStateVector(source);
  await send('new', 1, () => source.getText('master').delete(0, 1));
  Y.applyUpdate(peer, Y.encodeStateAsUpdate(source, v));
  const kept = 'B!' + initial;
  for (const kind of kinds) {
    await r.save(kind, kind === 'reduced');
    await d.restore(kind, 92);
    const zero = await r.hold(kept);
    await online(page, false);
    await online(page);
    assert.equal((await r.step()).kind, 'trial-hold');
    assert.equal((await r.stats()).checks.length, 1);
    await d.save(kind + '-held');
    for (const [fault, recheck] of [
      ['same', false],
      ['delay', false],
      ['catalog', false],
      ['latest', false],
      ['latest', true],
      ['expired', false],
    ]) {
      await online(page, false);
      await d.restore(kind + '-held', 92);
      await r.check(kept);
      assert.deepEqual(await r.cut(), zero);
      const opts =
        fault === 'delay'
          ? { delay: 'latest' }
          : fault === 'same'
            ? {}
            : { fail: fault === 'expired' ? 'latest' : fault, recheck };
      await r.arm(opts);
      const flight = r.step();
      if (fault === 'delay') {
        await page.waitForFunction(() => !!trial.release, undefined, { timeout: 3500 });
        await r.check(kept);
        assert.equal((await r.stats()).sweeps, 0);
        await page.evaluate(() => trial.release());
      }
      const first = await flight;
      if (opts.fail) {
        assert.equal(first.kind, 'unknown');
        assert.deepEqual(await r.cut(), zero);
        await r.check(kept);
        if (fault === 'expired') await new Promise((resolve) => setTimeout(resolve, 5100));
      }
      const last = opts.fail ? await r.step() : first;
      const metrics = await r.stats();
      const final = await r.cut();
      const gap = fault === 'latest' && !recheck;
      console.log(
        kind,
        fault,
        recheck ? 'rearmed' : 'normal',
        first.kind,
        last.kind,
        metrics.calls.join('/'),
        'sweeps',
        metrics.sweeps,
        'positions',
        final.prefixes.map((p) => p.position).join('/'),
      );
      assert.equal(last.kind, gap ? 'progress' : 'trial-hold');
      assert.equal(metrics.sweeps, gap ? 1 : 0);
      assert.deepEqual(metrics.checks, gap ? [] : ['coverage-identity-conflict']);
      if (gap) position(final, 0, 1);
      else assert.deepEqual(final, zero);
      await r.cold((gap ? '!' : 'B!') + initial, final);
      await d.close();
    }
  }
  // Supersede the exact snapshot and prune again. All original insertions
  // remain represented in the gc:false document, including the deleted A.
  const text = source.getText('master');
  let cp = latest;
  for (const n of [3, 4]) {
    const vector = Y.encodeStateVector(source);
    await send('existing', n, () => text.insert(text.length, '?'));
    Y.applyUpdate(peer, Y.encodeStateAsUpdate(source, vector));
    cp = await publish(env, peer, cp);
    assert.equal(cp.manifest.sequence, n);
  }
  const inv = await request('existing', 'read', 'latest');
  assert.equal(inv.catalog.latest, await c.historyCheckpointHash(cp));
  assert.notEqual(inv.catalog.previous, await c.historyCheckpointHash(latest));
  await request('existing', 'prune', {
    latest: inv.catalog.latest,
    previous: inv.catalog.previous,
  });
  for (const kind of kinds) {
    await d.restore(kind + '-held', 92);
    const zero = await r.hold(kept);
    await r.cold(kept, zero);
    console.log(
      kind,
      'snapshot 4 after second prune: rediscovered, cold text/export exact, positions 0/0',
    );
    await d.close();
  }
}
