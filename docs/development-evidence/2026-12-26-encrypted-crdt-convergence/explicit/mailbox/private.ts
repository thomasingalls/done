import { test, expect } from 'vitest';
import { IDBFactory } from 'fake-indexeddb';
import { Y } from '../../../../../src/crdt/yjs';
import { edit, type Original } from '../original';
import { event, project, hash, type Fact } from './facts';
import { capture } from './native';
import { world } from '../multiplayer/exchange';

// One explicit private recovery point per fixture. A later receipt cannot
// erase this store. The caller retains its in-memory test key across opens.
export class Recovery {
  private fs = new IDBFactory();
  private key = crypto.subtle.generateKey({ name: 'AES-GCM', length: 256 }, false, [
    'encrypt',
    'decrypt',
  ]);
  private open() {
    return new Promise<IDBDatabase>((ok, fail) => {
      const r = this.fs.open('local', 1);
      r.onupgradeneeded = () => r.result.createObjectStore('recovery');
      r.onsuccess = () => ok(r.result);
      r.onerror = () => fail(r.error);
    });
  }
  async save(branch: Fact[], abort = false) {
    const iv = crypto.getRandomValues(new Uint8Array(12));
    const plain = new TextEncoder().encode(
      JSON.stringify(branch, (_, x) => (x instanceof Uint8Array ? Array.from(x) : x)),
    );
    const bytes = await crypto.subtle.encrypt({ name: 'AES-GCM', iv }, await this.key, plain);
    const db = await this.open();
    try {
      await new Promise<void>((ok, fail) => {
        const tx = db.transaction('recovery', 'readwrite');
        tx.oncomplete = () => ok();
        tx.onabort = () => fail(Error('interrupted'));
        tx.objectStore('recovery').put({ iv, bytes }, 'private');
        if (abort) tx.abort();
      });
    } finally {
      db.close();
    }
  }
  async read(): Promise<Fact[]> {
    const db = await this.open();
    try {
      const row = await new Promise<{ iv: Uint8Array<ArrayBuffer>; bytes: ArrayBuffer }>(
        (ok, fail) => {
          const q = db.transaction('recovery').objectStore('recovery').get('private');
          q.onsuccess = () => ok(q.result);
          q.onerror = () => fail(q.error);
        },
      );
      const clear = await crypto.subtle.decrypt(
        { name: 'AES-GCM', iv: row.iv },
        await this.key,
        row.bytes,
      );
      return JSON.parse(new TextDecoder().decode(clear), (k, v) =>
        k === 'bytes' ? Uint8Array.from(v) : v,
      );
    } finally {
      db.close();
    }
  }
}
export function read<T>(state: Uint8Array, get: (d: Y.Doc) => T) {
  const d = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(d, state);
    return get(d);
  } finally {
    d.destroy();
  }
}
export function chain(ops: Original[]) {
  const last = new Map<string, Fact>();
  return ops.map((o) => {
    const f = event(o, last.get(o.publisher));
    last.set(o.publisher, f);
    return f;
  });
}
test('9 · recover the private child, retain peer work on undo and make a separately named copy', async () => {
  const { grant } = (await world()).reader();
  const parent = edit([], 'A', 73, 'parent', (d) => d.getMap('n').set('child', new Y.Text('my')));
  const peer = edit([parent], 'B', 74, 'peer', (d) =>
    d.getMap<Y.Text>('n').get('child')!.insert(2, ' peer'),
  );
  const drop = edit([parent], 'D', 77, 'hide', (d) => d.getMap('n').delete('child'));
  const d = new Y.Doc({ gc: false });
  Y.applyUpdate(d, parent.bytes);
  Y.applyUpdate(d, peer.bytes);
  d.clientID = 75;
  const t = d.getMap<Y.Text>('n').get('child')!,
    undo = new Y.UndoManager(t, { captureTimeout: 0 }),
    mine = capture(d, 'C', [parent, peer]);
  try {
    t.insert(t.length, '!');
    undo.undo();
    expect(t.toString()).toBe('my peer');
    undo.redo();
  } finally {
    undo.destroy();
    d.destroy();
  }
  const ops = [parent, peer, ...mine],
    local = chain(ops),
    all = [...local, event(drop)];
  const get = (xs: Fact[]) =>
    read(project(grant, xs).state.bytes, (doc) => doc.getMap<Y.Text>('n').get('child')?.toString());
  expect(get(local.slice(0, -1))).toBe('my peer');
  const record = new Recovery();
  await record.save(local);
  expect(project(grant, all).admitted).toHaveLength(all.length);
  expect(get(all)).toBeUndefined();
  await expect(record.save(all, true)).rejects.toThrow('interrupted');
  const restored = await record.read(),
    text = get(restored);
  expect(text).toBe('my peer!');
  const source = hash(restored.map((x) => x.id));
  // Explicit user copy into a new target. The text includes peer writing.
  const revive = (publisher: string, writer: number) =>
    edit([...ops, drop], publisher, writer, source, (d) =>
      d.getMap('copies').set(publisher, new Y.Text(text)),
    );
  const copy = revive('C', 75),
    sibling = revive('B', 74);
  const copies = (xs: Fact[]) =>
    read(project(grant, xs).state.bytes, (doc) => doc.getMap('copies').toJSON());
  const once = chain([...ops, drop, copy]);
  expect(copies([...once, once.at(-1)!])).toEqual({ C: text });
  expect(copies(chain([...ops, drop, copy, sibling]))).toEqual({ C: text, B: text });
  expect(get(once)).toBeUndefined();
  expect(await record.read()).toEqual(local);
});
