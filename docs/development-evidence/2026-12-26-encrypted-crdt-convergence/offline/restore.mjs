import assert from 'node:assert/strict';
import { observer } from './basis.mjs';

// Only the generated Account page created by reducedDeviceInstall runs this.
// DB images and all owner material stay within the disposable page.
export async function check({ page, Y, open, source, x }) {
  const close = () => page.evaluate(() => MembershipActivation.closeEditor());
  const inspector = () =>
    page.evaluate(async () => {
      if (navigator.onLine || !MembershipActivation.fakeStorage())
        throw Error('Expected offline fake storage');
      const caps = await retiredDevice.listCaptures();
      try {
        return {
          text: retiredDevice.workspace.read().master,
          capsules: caps.map((c) => ({
            id: c.id,
            credential: c.credential,
            workspace: c.workspace,
            epoch: c.epoch,
            generation: c.generation,
            sources: c.sources.map((s) => ({ actor: s.actor, kind: s.kind, bytes: [...s.bytes] })),
          })),
        };
      } finally {
        for (const c of caps) for (const s of c.sources) s.bytes.fill(0);
      }
    });
  const snapshot = async (name) => {
    await page.evaluate(() => retiredDevice.workspace.whenDurable());
    await close();
    await page.evaluate(async (key) => {
      if (!MembershipActivation.fakeStorage()) throw Error('Expected fake storage');
      globalThis.images ??= new Map();
      images.set(key, {
        db: await MembershipActivation.copyDB(),
        local: Object.entries(localStorage),
        session: Object.entries(sessionStorage),
      });
    }, name);
  };
  const restore = async (name, writer) => {
    await page.evaluate(
      async ({ name, writer }) => {
        if (!MembershipActivation.fakeStorage()) throw Error('Expected fake storage');
        const image = structuredClone(images.get(name));
        await MembershipActivation.loadDB(image.db);
        for (const [area, rows] of [
          [localStorage, image.local],
          [sessionStorage, image.session],
        ]) {
          area.clear();
          for (const [k, v] of rows) area.setItem(k, v);
        }
        globalThis.fixtureWriter = writer;
      },
      { name, writer },
    );
    await open();
  };
  const edit = async (text, from, to = from) => {
    const prior = await inspector();
    await page.evaluate(
      async ({ text, from, to }) => {
        const action = text ? { name: 'insert', text } : { name: 'backspace' };
        await retiredDevice.workspace
          .text({ kind: 'master' })
          .input(action, { ranges: [{ anchor: from, head: to }], main: 0 }).accepted;
      },
      { text, from, to },
    );
    const beforeDrain = await inspector();
    await page.evaluate(() => retiredDevice.workspace.whenDurable());
    const now = await inspector();
    assert.deepEqual(now, beforeDrain);
    assert.equal(now.text, prior.text.slice(0, from) + text + prior.text.slice(to));
    assert.equal(now.capsules.length, prior.capsules.length + 1);
    const c = now.capsules.at(-1);
    assert.equal(c.sources.length, 1);
    assert.equal(c.sources[0].kind, 'human');
    return c;
  };
  const frame = (c) => Uint8Array.from(c.sources[0].bytes);
  const decode = (c) => Y.decodeUpdate(frame(c));
  const firstId = (c) => {
    const { structs } = decode(c);
    assert.equal(structs.length, 1);
    const [{ id }] = structs;
    return [id.client, id.clock];
  };
  const initial = await inspector();
  // Offline shadow only. Treat the fixture's common approved starting document
  // as a fixed trust root, never derive an anchor from a disputed local image.
  assert.equal(initial.text, source.getText('master').toString());
  const seed = new Map();
  for (const struct of Y.decodeUpdate(Y.encodeStateAsUpdate(source)).structs) {
    for (let i = 0; i < struct.length; i++) {
      const slot = struct.id.client + ':' + (struct.id.clock + i);
      seed.set(slot, { base: 'common generated handoff', slot });
    }
  }
  const basis = observer(Y, Y.decodeUpdate);
  function bind(index, c) {
    const { workspace, credential, id } = c;
    const proof = basis.capture(index, {
      workspace,
      credential,
      id,
      index: 0,
      ...c.sources[0],
      bytes: frame(c),
    });
    assert.equal(proof.kind, 'ready');
    return proof;
  }
  await snapshot('base');
  const branch = async (label, letter, writer) => {
    await restore('base', writer);
    assert.deepEqual(await inspector(), initial);
    const root = await edit(letter, 0);
    if (writer !== undefined) assert.deepEqual(firstId(root), [writer, 0]);
    const birth = bind(seed, root);
    const before = await inspector();
    await snapshot(label);
    // All branches start the same continuation issuer, even when the parent changed.
    await restore(label, 91);
    assert.deepEqual(await inspector(), before);
    const child = await edit('!', 1);
    assert.deepEqual(firstId(child), [91, 0]);
    const linked = bind(birth.next, child);
    const erase = await edit('', 0, 1);
    const deletion = bind(linked.next, erase);
    assert.equal(decode(erase).structs.length, 0);
    const accepted = await inspector();
    assert.equal(accepted.text, '!' + initial.text);
    await close();
    await page.evaluate(() => {
      delete globalThis.fixtureWriter;
    });
    await open();
    assert.deepEqual(await inspector(), accepted);
    const reread = await inspector();
    const [r1, r2, r3] = reread.capsules.slice(-3);
    const reconstructed = bind(bind(bind(seed, r1).next, r2).next, r3);
    assert.deepEqual(reconstructed, deletion);
    await close();
    return { root, child, erase, birth, linked, deletion };
  };
  // Normal writer allocation on either side of restoring the very same disk image.
  const ordinary = async () => {
    await restore('base', undefined);
    const c = await edit('A', 0);
    await close();
    return firstId(c)[0];
  };
  const w1 = await ordinary(),
    w2 = await ordinary();
  console.log('Unforced pair: distinct writer numbers =', w1 !== w2);
  const a = await branch('one', 'A', 73),
    b = await branch('two', 'B', 73),
    copy = await branch('three', 'A', 73),
    distinct = await branch('four', 'B', 74);
  for (const x of [a, b, copy, distinct]) {
    for (const c of [x.root, x.child, x.erase]) {
      assert.equal(c.credential, a.root.credential);
      assert.equal(c.workspace, a.root.workspace);
      assert.equal(c.epoch, a.root.epoch);
      assert.equal(c.generation, a.root.generation);
    }
  }
  assert.notDeepEqual(frame(a.root), frame(b.root));
  assert.deepEqual(frame(a.root), frame(copy.root));
  assert.notEqual(a.root.id, copy.root.id);
  for (const key of ['child', 'erase']) {
    assert.deepEqual(frame(a[key]), frame(b[key]));
    assert.deepEqual(frame(a[key]), frame(copy[key]));
    assert.notDeepEqual(frame(a[key]), frame(distinct[key]));
  }
  console.log(
    '4/4 branches: capture catalog stable across drain, restored parent, and offline reopen',
  );
  console.log(
    'Repeated writer: A vs B differ; insert-after and deletion frames match; distinct writer distinguishes both',
  );
  console.log('Recreate A at same slot: equal original bytes, distinct local capture IDs');
  for (const x of [a, b, copy, distinct]) {
    for (const y of [a, b, copy, distinct]) {
      const expected =
        x === y ? 'match' : x === distinct || y === distinct ? 'pending' : 'disputed';
      assert.equal(basis.check(x.birth.next, y.linked.event), expected);
      assert.equal(basis.check(x.birth.next, y.deletion.event), expected);
    }
  }
  console.log(
    'Offline shadow: 32 ordered checks on real captures: 8 exact matches, 12 conflicting bases, 12 absent targets.',
  );
  await restore('one', 92);
  const afterRestore = await inspector();
  assert.deepEqual(afterRestore.capsules.at(-1), a.root);
  const secondDelete = await edit('', 0, 1);
  assert.deepEqual(frame(secondDelete), frame(a.erase));
  assert.notEqual(secondDelete.id, a.erase.id);
  assert.deepEqual(
    bind(bind(seed, afterRestore.capsules.at(-1)).next, secondDelete).event.dependencies,
    a.deletion.event.dependencies,
  );
  assert.equal((await inspector()).text, initial.text);
  await close();
  console.log(
    'Restore after A: same retained capture ID; deleting A again creates a fresh command',
  );

  // A second cutoff. The local creation exists in "one" but has not yet been
  // allocated there. Keep the service alive across every client restore.
  const allocate = () =>
    page.evaluate(async () => {
      const p = await retiredDevice.outbound.prepareNextEnvelope();
      if (p?.position !== 1) throw Error('Expected first envelope');
      p.bytes.fill(0);
    });
  const sign = () =>
    page.evaluate(async () => {
      const o = retiredDevice.outbound;
      const sub = await o.prepareSubmission(1);
      if (sub.kind !== 'ready') throw Error('Expected ready');
      try {
        return [...sub.bytes];
      } finally {
        sub.bytes.fill(0);
      }
    });
  const record = async (decision) =>
    page.evaluate(
      async (answer) => {
        const r = await retiredDevice.outbound.recordResponse(1, new Uint8Array(answer));
        return [r.kind, r.recorded];
      },
      [...decision.bytes],
    );
  const send = async (bytes) => {
    const answer = await x.authority.owner.decideSubmission(x.f.core, {
      workspaceId: x.workspace,
      bytes: Uint8Array.from(bytes),
    });
    assert.equal(answer.kind, 'decision');
    return answer;
  };
  await restore('one', 93);
  await allocate();
  await snapshot('sealed');
  await restore('sealed', 93);
  const signed = await sign();
  await snapshot('signed');
  const accepted = await send(signed); // Deliberately never delivered to the first owner.
  await restore('signed', 94);
  const exact = await sign();
  assert.deepEqual(exact, signed);
  const resent = await send(exact);
  assert.deepEqual(resent.bytes, accepted.bytes);
  assert.deepEqual(await record(resent), ['accepted', true]);
  assert.deepEqual(await record(accepted), ['accepted', false]);
  assert.deepEqual((await inspector()).capsules.at(-1), a.root);
  await close();
  console.log(
    'Restore after signing: exact retry recovered the acceptance, duplicate recorded zero additional times.',
  );
  await restore('sealed', 94);
  const sealed = await sign();
  assert.deepEqual(sealed, signed);
  const replay = await send(sealed);
  assert.deepEqual(replay.bytes, accepted.bytes);
  assert.deepEqual(await record(replay), ['accepted', true]);
  assert.equal(
    (await page.evaluate(() => retiredDevice.outbound.deliveryStatus())).acceptedThrough,
    1,
  );
  assert.deepEqual((await inspector()).capsules.at(-1), a.root);
  await close();
  console.log(
    'Restore after sealing and before submission signing: regenerated the exact submission, recovered acceptance through 1.',
  );
  for (const [name, root, kind] of [
    ['one', a.root, 'same capture'],
    ['two', b.root, 'different text'],
    ['three', copy.root, 'same text, fresh capture'],
  ]) {
    await restore(name, 95);
    assert.deepEqual((await inspector()).capsules.at(-1), root);
    await allocate();
    const other = await sign();
    assert.notDeepEqual(other, signed);
    const reply = await send(other);
    assert.deepEqual(reply.bytes, accepted.bytes);
    const status = () => page.evaluate(() => retiredDevice.outbound.deliveryStatus());
    assert.equal((await status()).state, 'ready');
    // The write validates and persists the contradiction. A subsequent
    // selection to describe the result is already barred by the new conflict.
    await assert.rejects(record(reply), /Publication halted by inbound conflict/);
    const blocked = await status();
    assert.equal(blocked.state, 'conflict');
    assert.equal(blocked.acceptedThrough, 0);
    assert.deepEqual(blocked.responses, [{ position: 1, count: 1 }]);
    await close();
    await open();
    assert.deepEqual(await status(), blocked);
    const current = await inspector();
    assert.equal(current.text, (name === 'two' ? 'B' : 'A') + initial.text);
    assert.deepEqual(current.capsules.at(-1), root);
    console.log(
      'Earlier restore (' +
        kind +
        '): service returned first receipt, owner blocked publication, retained response and text on reopen, accepted through 0.',
    );
    await close();
  }
}
