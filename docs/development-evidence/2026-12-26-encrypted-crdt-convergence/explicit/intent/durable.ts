import { test, expect } from 'vitest';
import { IDBFactory } from 'fake-indexeddb';
import { hash } from '../mailbox/facts';
import { make, replay, render, type Atom } from './graph';
import { seal, decrypt } from './start';
import { contentKey } from './invite';
type Payload = { private: Atom[]; rejected: string[]; copy: Atom | null; released: boolean };
const initial: Payload = { private: [], rejected: [], copy: null, released: false };
type Stored = { rev: number; box: Awaited<ReturnType<typeof seal>> };
export class Device {
  private dbs = new IDBFactory();
  private key = contentKey();
  private open() {
    return new Promise<IDBDatabase>((ok, fail) => {
      const q = this.dbs.open('generated', 1);
      q.onupgradeneeded = () => q.result.createObjectStore('local');
      q.onsuccess = () => ok(q.result);
      q.onerror = () => fail(q.error);
    });
  }
  async load() {
    const db = await this.open();
    try {
      const saved = await new Promise<Stored | undefined>((ok, fail) => {
        const r = db.transaction('local').objectStore('local').get('head');
        r.onsuccess = () => ok(r.result);
        r.onerror = () => fail(r.error);
      });
      if (!saved) return { rev: 0, payload: structuredClone(initial) };
      return {
        rev: saved.rev,
        payload: (await decrypt(this.key, ['branch', saved.rev], saved.box)) as Payload,
      };
    } finally {
      db.close();
    }
  }
  async save(base: number, payload: Payload, cut: 'abort' | 'lost' | 'ok' = 'ok') {
    const rev = base + 1,
      box = await seal(this.key, ['branch', rev], payload);
    const db = await this.open();
    try {
      await new Promise<void>((ok, fail) => {
        const tx = db.transaction('local', 'readwrite'),
          store = tx.objectStore('local'),
          old = store.get('head');
        old.onsuccess = () => {
          if ((old.result?.rev ?? 0) !== base) {
            tx.abort();
            return;
          }
          store.put({ rev, box }, 'head');
          if (cut === 'abort') tx.abort();
        };
        tx.onabort = () => fail(Error('aborted'));
        tx.oncomplete = () => (cut === 'lost' ? fail(Error('lost')) : ok());
      });
    } finally {
      db.close();
    }
  }
}
const root = make('A', 'doc', ['node', 'shared']),
  p = make('B', 'b', ['put', root.id, '', 'b']),
  child = make('C', 'c', ['put', root.id, p.id, '!']);
const draft = [root, p, child];
function apply(s: Payload, action: number): Payload {
  const x = structuredClone(s);
  if (action === 1) x.private = draft;
  if (action === 2) x.rejected = [p.id];
  if (action === 3) {
    if (!x.private.length || !x.rejected.includes(p.id)) throw Error('wrong source');
    x.copy = make('C', hash(['recover', child.id, root.id]), ['put', root.id, '', '!']);
  }
  if (action === 4) x.released = true;
  return x;
}
function retire(x: Payload, confirmed: string | undefined, exported: string | undefined) {
  if (!x.released || !x.copy || x.copy.id !== confirmed || exported !== hash(x.private))
    throw Error('keep');
  return { ...x, private: [] };
}
test('8 · local save, withdrawal, restoration, release and retirement survive each interrupted boundary', async () => {
  for (const boundary of [1, 2, 3, 4, 5])
    for (const fault of ['abort', 'lost'] as const) {
      const db = new Device(),
        other = new Device();
      for (let action = 1; action <= 5; action++) {
        const { rev, payload } = await db.load();
        expect(rev).toBe(action - 1);
        if (action === 5) await other.save(0, payload);
        const next =
          action === 5
            ? retire(payload, payload.copy!.id, hash((await other.load()).payload.private))
            : apply(payload, action);
        if (boundary === action) {
          await expect(db.save(rev, next, fault)).rejects.toThrow();
          const reopened = await db.load();
          expect(reopened).toEqual(
            fault === 'abort' ? { rev, payload } : { rev: rev + 1, payload: next },
          );
          if (reopened.rev === rev) await db.save(rev, next);
        } else await db.save(rev, next);
        const after = await db.load();
        expect(after).toEqual({ rev: action, payload: next });
        if (action < 5) expect(render(replay(after.payload.private).ok).get(root.id)).toBe('b!');
        if (action === 4) {
          expect(() => retire(next, next.copy!.id, undefined)).toThrow('keep');
          expect(() => retire(next, 'another', hash(draft))).toThrow('keep');
        }
      }
      await expect(db.save(1, initial)).rejects.toThrow('aborted');
      expect((await db.load()).rev).toBe(5);
      expect((await db.load()).payload.private).toEqual([]);
      expect(render(replay((await other.load()).payload.private).ok).get(root.id)).toBe('b!');
    }
});
test('8 · simultaneous release attempts from two restored copies and one device', async () => {
  const saved = apply(apply(initial, 1), 2);
  const a = new Device(),
    b = new Device();
  await Promise.all([a.save(0, saved), b.save(0, saved)]);
  const restore = async (db: Device) => {
    const x = await db.load(),
      copy = apply(x.payload, 3);
    await db.save(x.rev, copy);
    await db.save(x.rev + 1, apply(copy, 4));
    return (await db.load()).payload.copy!;
  };
  const [l, r] = await Promise.all([restore(a), restore(b)]);
  expect(l).toEqual(r);
  expect(render(replay([root, l, r]).ok).get(root.id)).toBe('!');
  const different = make('D', r.stamp, r.op);
  expect(render(replay([root, l, different]).ok).get(root.id)).toBe('!!');
  const final = (await a.load()).payload;
  const outcomes = await Promise.allSettled([a.save(3, final), a.save(3, final)]);
  expect(outcomes.filter((x) => x.status === 'fulfilled')).toHaveLength(1);
});
