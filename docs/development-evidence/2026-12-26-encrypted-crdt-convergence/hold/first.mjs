import assert from 'node:assert/strict';
import { device, frame } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { setup, kinds, publish } from './setup.mjs';

export const check = (env) => first(env, false);
export async function first(env, uploaded) {
  const { t, page, Y, actors, source, send, connectTransport, readPeer } = env;
  const d = device(env),
    text = source.getText('master'),
    initial = text.toString();
  const seed = Y.encodeStateAsUpdate(source);
  const clone = () => {
    const doc = new Y.Doc({ gc: false });
    Y.applyUpdate(doc, seed);
    t.after(() => doc.destroy());
    return doc;
  };
  const peer = clone(),
    local = clone();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  await d.restore('empty', 73);
  await online(page, false);
  if (uploaded) await d.submit(1);
  const b = await d.edit('B!', 0);
  assert(![actors.existing, actors.new].includes(b.credential));
  Y.applyUpdate(local, frame(b));
  assert.equal(local.getText('master').toString(), 'B!' + initial);
  if (uploaded) await d.submit(2);
  await d.save('collision');

  const origin = (doc) => {
    const v = Y.encodeStateVector(doc);
    return () => Y.encodeStateAsUpdate(doc, v);
  };
  source.clientID = 73;
  const added = origin(source);
  await send('existing', 1, () => text.insert(0, 'A'));
  Y.applyUpdate(peer, added());
  const removal = origin(source);
  await send('new', 1, () => text.delete(0, 1));
  const delta = removal();
  Y.applyUpdate(peer, delta);
  // Same actor, same signed author and position can describe the deletion of
  // either letter. Construct the B-side plaintext independently from its capture.
  const alternate = origin(local);
  local.getText('master').delete(0, 1);
  assert.deepEqual(alternate(), delta);
  const decoded = Y.decodeUpdate(delta);
  assert.equal(decoded.structs.length, 0);
  assert.deepEqual(
    [...decoded.ds.clients].map(([id, r]) => [id, r.map((x) => [x.clock, x.len])]),
    [[73, [[0, 1]]]],
  );
  console.log(
    'Delete A and delete B match byte for byte. Zero structs, deletion 73 [0,1). Local B! upload accepted:',
    uploaded,
  );

  if (!uploaded) {
    await d.restore('empty', 91);
    await online(page);
    assert.equal((await readPeer(actors.existing)).recorded, true);
    await online(page, false);
    await d.edit('!', 1);
    await d.save('observed');
    await r.save('distinct', false, 74);
  }
  const names = uploaded ? ['collision'] : ['collision', 'observed', 'distinct'];
  for (const kind of kinds)
    for (const name of names) {
      await d.restore(name, 92);
      await online(page, false);
      if (kind === 'reduced') {
        await d.reduce();
        await d.reopen();
      }
      const observed = name === 'observed',
        distinct = name === 'distinct';
      const before = await r.cut();
      position(before, Number(observed));
      await r.check((observed ? 'A!' : 'B!') + initial);
      if (uploaded)
        assert.equal(
          await page.evaluate(
            async () => (await retiredDevice.outbound.deliveryStatus()).acceptedThrough,
          ),
          2,
        );
      await r.arm();
      const step = await r.step();
      assert.equal(step.kind, 'progress');
      assert.deepEqual(await r.stats(), { calls: ['catalog'], checks: [], sweeps: 1 });
      const after = await r.cut();
      position(after, Number(observed), 1);
      assert.equal(await page.evaluate(() => !!retiredDevice.sync.status.identityConflict), false);
      const expected = (distinct ? 'B!' : '!') + initial;
      const assertPrior = async () => {
        assert.deepEqual(await d.view(), { text: expected, pending: distinct });
        assert.equal(
          await page.evaluate(
            () =>
              retiredDevice.workspace.exportEntries().find((e) => e.path === 'master.md').content,
          ),
          expected,
        );
      };
      await assertPrior();
      await online(page, false);
      await d.save(kind + name);
      await d.restore(kind + name, 92);
      await assertPrior();
      assert.deepEqual(await r.cut(), after);
      console.log(
        kind,
        name,
        'empty catalog, after page and cold reopen',
        expected.replace(initial, '_'),
        'pending',
        distinct,
        'positions',
        after.prefixes.map((p) => p.position).join('/'),
      );
      await d.close();
    }
  // Do not create a checkpoint over a service ledger that itself contains
  // both conflicting uploads. The uploaded arm ends at receipt and cold replay.
  if (uploaded) return;
  const cp = await publish(env, peer, null);
  assert.equal(cp.manifest.sequence, 1);
  for (const kind of kinds)
    for (const name of names) {
      await d.restore(kind + name, 92);
      const before = await r.cut();
      await r.arm();
      const step = await r.step();
      const { checks } = await r.stats();
      const end = await r.cut();
      console.log(
        kind,
        name,
        'later snapshot',
        step.kind,
        checks.join(','),
        'positions',
        end.prefixes.map((p) => p.position).join('/'),
      );
      if (name === 'collision') {
        assert.equal(step.kind, 'trial-hold');
        assert.deepEqual(checks, ['coverage-identity-conflict']);
        assert.deepEqual(end, before);
        await r.cold('!' + initial, end);
      } else if (name === 'observed') {
        assert.equal(step.kind, 'progress');
        position(end, 1, 1, 1);
        await r.cold('!' + initial, end);
      } else {
        assert.equal(step.kind, 'trial-hold');
        assert.deepEqual(end, before);
        assert.deepEqual(await d.view(), { text: 'B!' + initial, pending: true });
        const prior = await page.evaluate(() => trial.results[0].prior);
        console.log('distinct prior', prior, 'combined', checks);
        assert.equal(prior, 'pending');
        assert.deepEqual(checks, ['covered']);
        await d.reopen();
        await r.arm({ resolve: true });
        const retry = await r.step(),
          repaired = await r.cut();
        console.log('distinct retry', retry.kind, 'pending', (await d.view()).pending);
        assert.equal(retry.kind, 'progress');
        position(repaired, 1, 1, 1);
        await r.cold('B!' + initial, repaired);
      }
      await d.close();
    }
}
