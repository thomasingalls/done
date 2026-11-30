// @vitest-environment node
import { flight } from './fence.mjs';
import { counterPayload, reserveCounter } from '../../src/crdt/contentRecord';
import { afterEach, expect, it, vi } from 'vitest';
import { isDeepStrictEqual } from 'node:util';
import { IDBDatabase as FixtureDB } from 'fake-indexeddb';
import { Y } from '../../src/crdt/yjs';
import * as trim from '../../src/crdt/contentCompaction';
import { extendSpoolWitness } from '../../src/crdt/spoolRecord';
import { replayFullLocalHistory } from '../../src/crdt/localBaselineReplay';
import { preparationOwnerFixture, task } from '../local-baseline/preparation-owner-fixture';
import { compareCoverage } from '../coverage-identity/reference';
import { diskImage, observe } from '../coverage-identity/planner-dry-run';
import { assess, exactSurvivors, isContent, sameReplay } from './guard';
import { appendGroup } from './group.mjs';
const cleanup = [];
afterEach(() => {
  cleanup.splice(0).forEach((f) => f());
  vi.restoreAllMocks();
  vi.unstubAllGlobals();
  vi.unstubAllEnvs();
});
async function setup() {
  const fixture = await preparationOwnerFixture(cleanup);
  const { f, db } = fixture;
  const owner = fixture.makeOwner();
  await owner.initialize(task);
  async function append(action) {
    const start = f.rows.length;
    await action();
    for (const r of f.rows.slice(start)) {
      if (
        isContent(r) ||
        (r.kind === 'outbound' &&
          new TextDecoder().decode(r.bytes.subarray(0, 30)).startsWith('["done/source-capture/v1"'))
      ) {
        await owner.append(task, [r]);
      } else {
        const before = await owner.spoolWitness(task),
          after = await extendSpoolWitness(before, r.bytes, crypto.subtle);
        await owner.appendSpool(task, r, { before, after });
      }
    }
  }
  async function sample(omission) {
    const original = trim.compactContent,
      stopped = Error('proposal reached; no allocation'),
      before = await diskImage(db);
    let candidate;
    const spy = vi.spyOn(trim, 'compactContent').mockImplementation((t, o) =>
      original(t, {
        ...o,
        publish: async (bytes) => {
          candidate = bytes.slice();
          throw stopped;
        },
      }),
    );
    const tx = vi.spyOn(FixtureDB.prototype, 'transaction');
    try {
      await expect(owner.compact(task, () => {})).rejects.toBe(stopped);
      return await owner.withBaselineCensus(task, async (input) => {
        const saved = input.records.filter(isContent),
          next = { kind: 'state', gen: 1, seq: input.counter.next_seq, bytes: candidate };
        const evidence = await observe(
          () => replayFullLocalHistory(input, f.ctx),
          saved.map((r) => r.bytes),
          undefined,
          omission,
        );
        async function cold(frames) {
          const records = [...input.records.filter((r) => !isContent(r)), ...frames].sort(
            (a, b) => a.seq - b.seq,
          );
          const counter = {
            ...input.counter,
            next_seq: next.seq + 1,
            reserved: { 1: input.counter.reserved[1] + 1 },
          };
          return observe(
            () => replayFullLocalHistory({ records, counter }, f.ctx),
            frames.map((r) => r.bytes),
          );
        }
        const plan = await assess(saved, next, evidence, cold);
        return structuredClone({ saved, next, plan, evidence });
      });
    } finally {
      spy.mockRestore();
      const writes = tx.mock.calls.filter(
        (call, i) =>
          tx.mock.contexts[i]?.name === db.name && (call[1] ?? 'readonly') !== 'readonly',
      );
      tx.mockRestore();
      expect(writes).toHaveLength(0);
      expect(await diskImage(db)).toEqual(before);
    }
  }
  return {
    f,
    db,
    owner,
    append,
    sample,
    crypt: fixture.crypt,
    bare: (bytes) => owner.append(task, [{ kind: 'update', bytes }]),
  };
}
function history(word, split = false) {
  const doc = new Y.Doc({ gc: false }),
    updates = [];
  try {
    doc.clientID = 611;
    doc.on('update', (u) => updates.push(u.slice()));
    const text = doc.getText('draft');
    text.insert(0, word);
    if (split) {
      text.delete(0, 1);
      text.delete(0, 1);
    } else text.delete(0, word.length);
    return { updates, snapshot: Y.encodeStateAsUpdate(doc) };
  } finally {
    doc.destroy();
  }
}
const has = (rows, bytes) => rows.some((r) => isDeepStrictEqual(r.bytes, bytes));
const bytes = (rows) => rows.map((r) => r.bytes);
it.each(['neither', 'first', 'last'])(
  'two bare half-deletions, retained capsule %s',
  async (which) => {
    const h = await setup(),
      x = history('📝', true),
      [live, first, last] = x.updates;
    for (const u of x.updates) await h.bare(u);
    await h.bare(first); // a duplicate saved-only frame must resolve to the earlier surviving key
    await h.append(() => h.f.appendOwn('accepted', live));
    if (which !== 'neither')
      await h.append(() => h.f.appendOwn('accepted', which === 'first' ? first : last));
    await h.append(() => h.f.appendPeer(false, '', x.snapshot));
    const { plan, next, evidence, saved } = await h.sample();
    expect(plan.use).toBe(true);
    expect(plan.verdicts.cold).toBe('covered');
    expect(has(plan.kept, first)).toBe(which !== 'first');
    expect(has(plan.kept, last)).toBe(which !== 'last');
    for (const [frame, captured] of [
      [first, which === 'first'],
      [last, which === 'last'],
    ]) {
      const original = saved.find((r) => isDeepStrictEqual(r.bytes, frame));
      expect(original).toBeDefined();
      expect(plan.kept.filter((r) => isDeepStrictEqual(r.bytes, frame)).map((r) => r.seq)).toEqual(
        captured ? [] : [original.seq],
      );
    }
    expect(compareCoverage([next.bytes], evidence.originals)).toBe(
      which === 'neither' ? 'unresolved' : 'covered',
    );
  },
);
it.each([true, false])(
  'current and delayed conflicting peer receipt, live insertion captured=%s',
  async (captured) => {
    const h = await setup(),
      a = history('ABC'),
      b = history('XYZ');
    if (captured) await h.append(() => h.f.appendOwn('accepted', a.updates[0]));
    else await h.bare(a.updates[0]);
    await h.bare(a.updates[1]);
    for (let i = 0; i < 8; i++) await h.append(() => h.f.appendOwn());
    const pre = await h.sample();
    expect(pre.plan.use).toBe(true);
    expect(has(pre.plan.kept, a.updates[0])).toBe(!captured);
    await h.append(() => h.f.appendPeer(false, '', b.snapshot)); // real signed receipt arrives AFTER decision
    const post = await h.sample();
    expect(post.plan.verdicts.source).toBe('coverage-identity-conflict');
    expect(post.plan.use).toBe(false);
    await h.owner.withBaselineCensus(task, async (input) => {
      // Insert the already-projected state at its reserved key. Move the subsequently arrived
      // content and receipt to the next two sequence numbers, exactly as a cold disk would order them.
      const oldProtocol = input.records.filter((r) => r.seq < pre.next.seq && !isContent(r));
      const late = input.records
        .filter((r) => r.seq >= pre.next.seq)
        .map((r) => ({ ...r, seq: r.seq + 1 }));
      expect(late.map((r) => r.kind)).toEqual(['update', 'heads']);
      const counter = reserveCounter(input.counter, 1, 1);
      for (const [projected, expected] of [
        [pre.plan.next, 'coverage-identity-conflict'],
        [[pre.next], captured ? 'coverage-identity-conflict' : 'covered'],
      ]) {
        const records = [...oldProtocol, ...projected, ...late].sort((x, y) => x.seq - y.seq);
        const saved = bytes(records.filter(isContent));
        const observed = await observe(
          () => replayFullLocalHistory({ records, counter }, h.f.ctx),
          saved,
        );
        expect(observed.complete).toBe(true);
        expect(compareCoverage(saved, observed.originals)).toBe(expected);
      }
    });
  },
);
it('grouped receipt and signed checkpoint cold-open together', async () => {
  const h = await setup();
  await h.append(() => appendGroup(h.f));
  await h.append(() => h.f.appendHistory());
  const x = await h.sample();
  expect(x.plan.verdicts).toEqual({
    source: 'covered',
    transfer: 'covered',
    cold: 'covered',
    coexist: 'covered',
  });
  expect(x.plan.use).toBe(true);
});
it('a missing source index cannot be hidden by successful coverage', async () => {
  const h = await setup(),
    u = history('ABC').updates[0];
  await h.append(() => h.f.appendOwn('accepted', u, [u]));
  await expect(h.sample('carried source index 1')).rejects.toThrow('incomplete source inventory');
  const good = await h.sample();
  await expect(
    assess(good.saved, good.next, good.evidence, async () => ({
      complete: false,
      originals: good.evidence.originals,
    })),
  ).rejects.toThrow('incomplete projected inventory');
});
it('substituted map key, merged delete, journal-only proof, circular mapping and extra writing', async () => {
  const mapUpdate = (key) => {
    const d = new Y.Doc();
    try {
      d.clientID = 311;
      d.getMap('root').set(key, 1);
      return Y.encodeStateAsUpdate(d);
    } finally {
      d.destroy();
    }
  };
  const a = mapUpdate('a'),
    b = mapUpdate('b');
  const h = await setup();
  await h.bare(a);
  const x = await h.sample();
  expect(compareCoverage([...bytes(x.saved), b], x.evidence.originals)).toBe(
    'coverage-identity-conflict',
  );
  const wrong = await assess(x.saved, { ...x.next, bytes: b }, x.evidence, async () => x.evidence);
  expect(wrong.verdicts.transfer).toBe('coverage-identity-conflict');
  expect(wrong.use).toBe(false);
  const none = { complete: true, originals: [] },
    row = (seq, bytes) => ({ seq, kind: 'update', bytes });
  const [_, one, two] = history('📝', true).updates;
  expect(exactSurvivors([row(1, one)], [row(4, Y.mergeUpdates([one, two]))], none)).toBe(false);
  // A temporary journal is deliberately outside the cold inventory's admissible evidence.
  const journalOnly = { ...none, journal: [row(9, a)] };
  expect(exactSurvivors([row(1, a)], [], journalOnly)).toBe(false);
  expect(exactSurvivors([row(2, a), row(3, a)], [], none)).toBe(false);
  const extraDoc = new Y.Doc();
  extraDoc.getText('elsewhere').insert(0, 'extra');
  const extra = Y.mergeUpdates([x.next.bytes, Y.encodeStateAsUpdate(extraDoc)]);
  extraDoc.destroy();
  const plan = await assess(
    x.saved,
    { ...x.next, bytes: extra },
    x.evidence,
    async () => x.evidence,
  );
  expect(plan.verdicts.transfer).toBe('covered');
  expect(plan.equal).toBe(false);
  expect(plan.use).toBe(false);
});
it('invalidates detached cuts at reserve, publish, readback and delete; fresh retry includes a late key', async () => {
  const h = await setup();
  const first = await diskImage(h.db),
    hole = first.meta[1][0].next_seq;
  const late = history('late').updates[0];
  const fail = vi.spyOn(h.crypt, 'seal').mockRejectedValueOnce(Error('hold this allocation'));
  try {
    await expect(h.bare(late)).rejects.toThrow('hold this allocation');
  } finally {
    fail.mockRestore();
  }
  const lateRow = await h.crypt.seal(task, { v: 1, gen: 1, seq: hole, kind: 'update' }, late);
  await h.append(() => h.f.appendOwn());
  const pre = await h.sample(),
    disk = await diskImage(h.db);
  expect(hole).toBeLessThan(pre.next.seq);
  expect(disk.content[0]).not.toContain(hole);
  // This is the design predicate on *copies*, not an implemented native writer.
  const token = { disk, authority: 1, live: true, baseline: false, journal: [] };
  const c = reserveCounter(disk.meta[1][0], 1, 1);
  c.mac = await h.crypt.sign(task, counterPayload(h.f.ctx.identity, c));
  const sealed = await h.crypt.seal(
    task,
    { v: 1, gen: 1, seq: pre.next.seq, kind: 'state' },
    pre.next.bytes,
  );
  const removed = pre.saved
    .filter((r) => !pre.plan.kept.some((k) => k.seq === r.seq))
    .map((r) => r.seq);
  const make = () => flight(token, c, sealed, removed);
  const demo = make();
  const cuts = [token, demo.reserved, demo.coexist, demo.coexist],
    stages = ['reserve', 'publish', 'readback', 'delete'];
  const commitLate = (v) => {
    const i = v.disk.content[0].findIndex((seq) => seq > hole);
    const at = i < 0 ? v.disk.content[0].length : i;
    v.disk.content[0].splice(at, 0, hole);
    v.disk.content[1].splice(at, 0, lateRow);
  };
  for (let i = 0; i < stages.length; i++) {
    for (const mutation of [
      (v) => v.authority++,
      (v) => (v.live = false),
      (v) => (v.baseline = true),
      (v) => v.journal.push('entry'),
      (v) => v.disk.meta[1][0].next_seq++,
      commitLate,
      (v) => (v.disk.heads[1][0].ct[0] ^= 1),
    ]) {
      const run = make();
      for (let j = 0; j < i; j++) expect(run.check(stages[j], cuts[j])).toBe(true);
      const changed = structuredClone(cuts[i]);
      mutation(changed);
      expect(run.check(stages[i], changed)).toBe(false);
      expect(run.check(stages[i], cuts[i])).toBe(false);
    }
    expect(demo.check(stages[i], cuts[i])).toBe(true);
  }
  expect(demo.check('delete', demo.coexist)).toBe(false);
  expect(demo.after.disk.content[0]).toEqual(pre.plan.next.map((r) => r.seq));
  // Open each possible settled image from its sealed rows. Recreate an editing/undo session
  // on each image. A fresh Y.Doc tests replay; it does not claim a live editor survived a crash.
  for (const checkpoint of [token, demo.reserved, demo.coexist, demo.after]) {
    const restored = [];
    for (const r of checkpoint.disk.content[1])
      restored.push({ ...r, bytes: await h.crypt.open(task, r) });
    expect(sameReplay(pre.saved, restored)).toBe(true);
    const doc = new Y.Doc({ gc: false });
    try {
      for (const r of restored) Y.applyUpdate(doc, r.bytes);
      const text = doc.getText('guard-undo'),
        undo = new Y.UndoManager(text);
      try {
        text.insert(0, 'typed');
        expect(text.toString()).toBe('typed');
        undo.undo();
        expect(text.toString()).toBe('');
      } finally {
        undo.destroy();
      }
    } finally {
      doc.destroy();
    }
  }
  // A delete abort resolves to coexistence. A lost reply may resolve to the final image.
  // Neither can use the spent proof; retry requires a newly authenticated census.
  for (const retryImage of [demo.coexist, demo.after])
    expect(make().check('reserve', retryImage)).toBe(false);
  const badReadback = structuredClone(demo.coexist);
  badReadback.disk.content[1].at(-1).ct[0] ^= 1;
  await expect(h.crypt.open(task, badReadback.disk.content[1].at(-1))).rejects.toThrow();
  const interrupted = make();
  expect(interrupted.check('reserve', token)).toBe(true);
  expect(interrupted.check('publish', demo.reserved)).toBe(true);
  expect(interrupted.check('readback', badReadback)).toBe(false);
  expect(interrupted.check('delete', demo.coexist)).toBe(false);
  const freshToken = { ...token, disk: await diskImage(h.db) };
  expect(make().check('reserve', freshToken)).toBe(true);
  await new Promise((ok, no) => {
    const tx = h.db.transaction('content', 'readwrite');
    tx.objectStore('content').add(lateRow, hole);
    tx.oncomplete = ok;
    tx.onabort = () => no(tx.error);
  });
  const current = { ...token, disk: await diskImage(h.db) };
  expect(make().check('reserve', current)).toBe(false);
  const retry = await h.sample();
  expect(retry.next.seq).toBe(pre.next.seq);
  expect(has(retry.plan.kept, late)).toBe(true);
  expect(sameReplay(pre.saved, pre.plan.next)).toBe(true);
});
it('an active baseline never reaches proposal publication', async () => {
  const h = await setup();
  expect(
    (
      await h.owner.installBaseline(
        task,
        async () => {},
        () => {},
      )
    ).kind,
  ).toBe('installed');
  const before = await diskImage(h.db),
    spy = vi.spyOn(trim, 'compactContent');
  try {
    expect((await h.owner.compact(task, () => {})).status).toBe('retained');
    expect(spy).not.toHaveBeenCalled();
    expect(await diskImage(h.db)).toEqual(before);
  } finally {
    spy.mockRestore();
  }
});
