import assert from 'node:assert/strict';
import { cuts, online } from './cuts.mjs';
import { frame, original } from './device.mjs';

export const check = (env) => returning(env, false);

export async function returning(env, embedded) {
  const { page, source, actors, readPeer, Y, send } = env;
  const saved = new Map();
  const cases = ['observed', 'recreated', 'conflicting', 'distinct'];
  const { d, expected, initial, install, root, update } = await cuts(
    env,
    async ({ d, initial, root, afterFirst }) => {
      for (const name of cases) {
        const remote = name === 'observed',
          letter = remote || name === 'recreated' ? 'A' : 'B',
          writer = name === 'distinct' ? 74 : 73;
        await d.restore('empty', remote ? 91 : writer);
        await online(page, false);
        let parent;
        if (remote) {
          await online(page);
          const r = await readPeer(actors.existing);
          assert.equal(r.kind, 'received');
          assert.equal(r.recorded, true);
          await online(page, false);
          await d.read(afterFirst);
        } else {
          parent = await d.edit(letter, 0);
          const s = Y.decodeUpdate(frame(parent)).structs[0];
          assert.deepEqual([s.id.client, s.id.clock], [writer, 0]);
          if (name === 'recreated') assert.deepEqual(frame(parent), root);
          await d.reopen(91);
          await online(page, false);
        }
        const child = await d.edit('!', 1);
        const id = Y.decodeUpdate(frame(child)).structs[0].origin;
        assert.deepEqual([id.client, id.clock], [writer, 0]);
        const before = letter + '!' + initial;
        await d.read(before);
        saved.set(name, { before, parent, child });
        await d.save(name);
      }
    },
    embedded,
  );
  for (const name of cases.slice(1, 3))
    assert.deepEqual(frame(saved.get(name).child), frame(saved.get('observed').child));
  assert.notDeepEqual(frame(saved.get('distinct').child), frame(saved.get('observed').child));
  // Confirm preservation separately from what either projection displays.
  const unchanged = () =>
    page.evaluate(async () => {
      function rows(image) {
        const db = image.find((db) => db.stores.some((s) => s.name === 'outbound'));
        const s = db.stores.find((s) => s.name === 'outbound');
        if (!s.keys.length) throw Error('Missing original outbound evidence');
        const encode = (k, v) =>
          v instanceof ArrayBuffer
            ? [...new Uint8Array(v)]
            : ArrayBuffer.isView(v)
              ? [...new Uint8Array(v.buffer, v.byteOffset, v.byteLength)]
              : v;
        return JSON.stringify([s.keys, s.values], encode);
      }
      return rows(images.get('conflicting').db) === rows(await MembershipActivation.copyDB());
    });
  const status = () =>
    page.evaluate(async () => {
      const w = retiredDevice.workspace;
      if (w.exportEntries().find((e) => e.path === 'master.md')?.content !== w.read().master)
        throw Error('Export projection differs from editor');
      if (w.identityReadOnly)
        return { readOnly: true, text: w.read().master, exported: w.exportArchive().length > 0 };
      const r = await retiredDevice.outbound.deliveryStatus();
      return {
        cursor: r.receivedThrough,
        text: w.read().master,
        notice: !!retiredDevice.sync.status.identityConflict,
        pending: cutPending(),
      };
    });
  // The experimenter knows the root from before the prune. It is not
  // invented from the snapshot or supplied to the production reader.
  const accepted = d.basis.capture(d.seed, {
    credential: actors.existing,
    position: 1,
    index: 0,
    bytes: root,
  });
  assert.equal(accepted.kind, 'ready');
  const text = source.getText('master');
  assert.equal(text.toString(), expected);
  if (!embedded) await send('new', 1, () => text.delete(0, 1));
  assert.equal(text.toString(), initial + '.');
  for (const reduced of [false, true])
    for (const name of cases) {
      const { before, child, parent } = saved.get(name);
      await d.restore(name);
      await d.read(before);
      const pre = await status();
      assert.equal(pre.cursor, name === 'observed' ? 1 : 0);
      const branch = parent ? d.bind(d.seed, parent) : accepted;
      const frozen = d.bind(branch.next, child);
      const tested = d.basis.check(accepted.next, frozen.event);
      assert.equal(
        tested,
        name === 'observed' ? 'match' : name === 'distinct' ? 'pending' : 'disputed',
      );
      assert.equal(d.basis.capture(d.seed, original(child)).kind, 'pending');
      let verdict = '-';
      const originals = await d.captures();
      assert.deepEqual(originals.at(-1), child);
      if (parent) assert.deepEqual(originals.at(-2), parent);
      if (reduced) {
        await d.reduce();
        await d.reopen();
        await d.read(before);
        const b = await d.base();
        assert.equal(b.revision, 1);
        const carried = (c) => {
          const entry = b.sources.find((s) => s.id === c.id);
          assert.deepEqual(entry, { ...c, consumed: [] });
          return entry;
        };
        let prior;
        if (parent) {
          prior = d.bind(d.seed, carried(parent));
        } else {
          const h = b.streams.find((s) => s.publisher === actors.existing);
          assert(h.receipt);
          assert.deepEqual(h.tip, { position: 1, frames: [[...root]] });
          prior = d.basis.capture(d.seed, {
            credential: h.publisher,
            position: h.tip.position,
            index: 0,
            bytes: Uint8Array.from(h.tip.frames[0]),
          });
        }
        assert.deepEqual(d.bind(prior.next, carried(child)).event, frozen.event);
        verdict = await page.evaluate(
          ([base, cp]) =>
            MembershipActivation.compare(
              [Uint8Array.from(base), Uint8Array.from(cp)],
              [],
              () => {},
            ),
          [b.snapshot, [...update]],
        );
        assert.equal(verdict, name === 'conflicting' ? 'coverage-identity-conflict' : 'covered');
      }
      const shown = (v) => v.text.replace(initial, '_');
      const label =
        (reduced ? 'reduced' : 'full') +
        ' ' +
        name +
        ' | reference ' +
        tested +
        ' | pair ' +
        verdict;
      let outcome;
      try {
        outcome = await install();
      } catch (e) {
        if (!String(e).includes('This write capability is no longer live')) throw e;
        outcome = await page.evaluate(() => ({
          committed: !!retiredObservation.committedAt,
          published: !!retiredObservation.verifiedAt,
          decisions: retiredObservation.decisions,
        }));
      }
      if (!reduced && name === 'conflicting') {
        assert.deepEqual(outcome, { committed: true, published: false, decisions: [] });
        await d.reopen();
        const cold = await status();
        console.log(
          label,
          '| committed before stop | cold',
          shown(cold),
          '| readOnly',
          cold.readOnly,
          '| export',
          cold.exported,
        );
        assert.deepEqual(cold, {
          readOnly: true,
          exported: true,
          text: (embedded ? '!' : 'B!') + initial + '.',
        });
        assert(await unchanged());
        console.log('Original outbound rows unchanged. Export matches cold text.');
        await d.close();
        continue;
      }
      assert.deepEqual(outcome, { installed: true, decisions: ['installed'] });
      const live = await status();
      await d.reopen();
      const seen = await status();
      assert.deepEqual(seen, live);
      const later = (name === 'distinct' ? 'B!' : '!') + initial + '.';
      const prefix = name === 'distinct' ? 'AB!' : name === 'conflicting' ? 'B!' : 'A!';
      assert.deepEqual(seen, {
        text: embedded ? later : prefix + initial + '.',
        cursor: 2,
        notice: false,
        pending: false,
      });
      const last = embedded
        ? seen
        : await (async () => {
            await online(page);
            const r = await readPeer(actors.new);
            assert.equal(r.kind, 'received');
            assert.equal(r.recorded, true);
            const now = await status();
            await d.reopen();
            assert.deepEqual(await status(), now);
            return now;
          })();
      assert.deepEqual(last, {
        text: later,
        cursor: embedded ? 2 : 3,
        notice: false,
        pending: false,
      });
      console.log(
        label,
        '| cold',
        shown(seen),
        seen.cursor,
        '| final',
        shown(last),
        last.cursor,
        '| notice',
        last.notice,
      );
      if (reduced && name === 'conflicting') {
        const b = await d.base();
        assert(
          b.sources.some(
            (s) => s.id === parent.id && Buffer.from(s.sources[0].bytes).equals(frame(parent)),
          ),
        );
        assert(
          b.sources.some(
            (s) => s.id === child.id && Buffer.from(s.sources[0].bytes).equals(frame(child)),
          ),
        );
        await assert.rejects(d.reduce(1), /coverage-identity-conflict/);
        await d.reopen();
        assert.equal((await d.base()).revision, 1);
        assert.deepEqual(await status(), last);
        console.log(
          'Both local sources retained. Next reduction refused coverage-identity-conflict. Revision unchanged.',
        );
      }
      await d.close();
    }
}
