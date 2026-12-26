import assert from 'node:assert/strict';
import { cuts } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { kinds, setup } from './setup.mjs';

export async function check(env) {
  const { t, page, actors, Y, source, send, readPeer } = env;
  const seed = Y.encodeStateAsUpdate(source);
  const { initial, d, root } = await cuts(env);
  const r = await setup(env, d);
  const doc = (...updates) => {
    const v = new Y.Doc({ gc: false });
    t.after(() => v.destroy());
    for (const u of [seed, ...updates]) Y.applyUpdate(v, u);
    return v;
  };
  const sign = async (n, id, v, deletion, letter) => {
    const master = v.getText('master');
    assert(!v.store.clients.has(id));
    v.clientID = id;
    const vector = Y.encodeStateVector(v);
    await send(
      'new',
      n,
      () => {
        if (deletion) {
          assert.equal(master.toString()[0], 'A');
          master.delete(0, 1);
        }
        master.insert(master.length, letter);
      },
      v,
    );
    const delta = Y.encodeStateAsUpdate(v, vector);
    const decoded = Y.decodeUpdate(delta);
    assert.equal(decoded.structs.length, 1);
    assert.equal(decoded.ds.clients.has(73), deletion);
    return delta;
  };
  const s = await sign(1, 80, doc(), false, 'S');
  const mixed = await sign(2, 81, doc(root, s), true, 'T');
  const u = await sign(3, 82, doc(s), false, 'U');
  // Show independence of the third operation at the Yjs layer, without
  // issuing an out-of-order network request or inventing a stored position.
  const without = doc(s, u);
  assert.equal(without.getText('master').toString(), initial + 'SU');
  assert(!without.store.pendingDs && !without.store.pendingStructs);
  const full = doc(root, s, mixed, u).getText('master').toString();
  assert.equal(full, initial + 'STU');

  const read = async (n, expected) => {
    const reply = await readPeer(actors.new);
    assert.equal(reply.after, n - 1);
    assert.equal(reply.kind, expected ? 'received' : 'trial-dependent');
    assert.equal(reply.recorded, expected);
  };
  const oracle = () =>
    page.evaluate(() => {
      trial.oracle = { writer: 73, at: 0 };
    });
  for (const kind of kinds) {
    await r.save(kind, kind === 'reduced');
    for (const selective of [true, false]) {
      await d.restore(kind, 92);
      const kept = 'B!' + initial;
      const prior = await r.hold(kept);
      assert.equal((await r.step()).kind, 'trial-hold');
      assert.equal((await r.stats()).sweeps, 0);
      assert.deepEqual(await r.cut(), prior);
      // Force the direct single-entry path instead of the stopped sweep.
      if (selective) await oracle();
      await read(1, true);
      await r.check(kept + 'S');
      const one = await r.cut();
      position(one, 0, 1);
      if (selective) {
        const before = await r.disk();
        await read(2, false);
        await r.unchanged(before);
        await r.cold(kept + 'S', one);
        await r.arm();
        assert.equal((await r.step()).kind, 'trial-hold');
        assert.deepEqual((await r.stats()).checks, ['coverage-identity-conflict']);
        await oracle();
        await read(2, false);
        await r.check(kept + 'S');
        assert.deepEqual(await r.cut(), one);
        console.log(
          kind,
          'whole sweep blocked S at 0/0. Test oracle admitted S, held T and deletion, U behind it. Cold retry still 0/1.',
        );
      } else {
        await read(2, true);
        await r.check('!' + initial + 'ST');
        position(await r.cut(), 0, 2);
        await read(3, true);
        const end = await r.cut();
        position(end, 0, 3);
        await r.cold('!' + full, end);
        console.log(
          kind,
          'direct read without oracle: B gone, STU present, cold export exact at 0/3',
        );
      }
      await d.close();
    }
  }
}
