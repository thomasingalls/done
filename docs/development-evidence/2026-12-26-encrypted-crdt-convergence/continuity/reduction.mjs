import assert from 'node:assert/strict';
import { device, original } from './device.mjs';
export async function check(env) {
  const { Y, source } = env,
    d = device(env);
  const initial = source.getText('master').toString();
  await d.read(initial);
  await d.reopen(73);
  const startup = await d.captures();
  assert(startup.length && startup.every((c) => c.sources.every((s) => s.kind === 'system')));
  const setup = await d.submit(1);
  const a = await d.edit('A', 0);
  const first = d.bind(d.seed, a);
  assert(first.next.has('73:0'));
  await d.save('local');
  let accepted;
  for (const stage of ['local', 'tip', 'earlier']) {
    if (stage === 'tip') {
      await d.restore('local', 74);
      accepted = await d.submit(2);
      await d.save('accepted');
    }
    const later = stage === 'earlier';
    await d.restore(stage === 'local' ? 'local' : 'accepted', 74);
    await d.read('A' + initial);
    let tip = stage === 'local' ? setup : accepted;
    if (later) {
      await d.edit('.', initial.length + 1);
      tip = await d.submit(3);
      await d.reopen(91);
    }
    const child = await d.edit('!', 1);
    const frozen = d.bind(first.next, child);
    assert(
      frozen.event.dependencies.some((e) => e.slot === '73:0' && e.birth.event.local.id === a.id),
    );
    assert((await d.captures()).some((c) => c.id === a.id));
    const expected = 'A!' + initial + (later ? '.' : '');
    const removed = await d.reduce();
    await d.reopen();
    await d.read(expected);
    const b = await d.base();
    assert.equal(b.revision, 1);
    assert.equal(b.own, stage === 'local' ? 1 : later ? 3 : 2);
    assert.deepEqual(b.ownReceipt, tip);
    assert.equal(b.tip.position, b.own);
    assert.equal(
      b.tip.frames.some((f) => Buffer.from(f).equals(original(a).bytes)),
      stage === 'tip',
    );
    const held = stage === 'local' ? [a, child] : [child];
    assert.deepEqual(
      b.sources,
      held.map((c) => ({ ...c, consumed: [] })),
    );
    assert.equal(b.history, false);
    const doc = new Y.Doc({ gc: false });
    try {
      Y.applyUpdate(doc, Uint8Array.from(b.snapshot));
      assert.equal(doc.getText('master').toString(), expected);
      assert(doc.store.clients.has(73));
    } finally {
      doc.destroy();
    }
    const observed = b.sources;
    const pre = stage === 'local' ? d.bind(d.seed, observed[0]).next : d.seed;
    const rebuilt = d.basis.capture(pre, original(observed.at(-1)));
    if (stage === 'local') assert.deepEqual(rebuilt.event, frozen.event);
    else assert.equal(rebuilt.kind, 'pending');
    assert.equal(d.basis.check(first.next, frozen.event), 'match');
    console.log(
      stage +
        ' | removed ' +
        removed.rows +
        ' | own tip ' +
        b.own +
        ' | sources ' +
        b.sources.length +
        ' | carried-only ' +
        rebuilt.kind +
        ' | cold text intact',
    );
    await d.close();
  }
}
