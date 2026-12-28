import { test, expect } from 'vitest';
import { IDBFactory } from 'fake-indexeddb';
import { Y } from '../../../../../src/crdt/yjs';
import { inspect, remember, edit, type Creation, type Original } from '../original';
import { Replica, view } from '../replica';
import { packet } from '../retention';
import { row, letter } from '../fixtures';
import { setup } from '../returning/lab';
import { change, permitted } from './permission';
import { visible } from './interference';

// A generated append-only notebook per recovery branch. Nothing here opens
// browser data. End a connection on every read/write to force reconstruction.
class Diary {
  private factory = new IDBFactory();
  private open() {
    return new Promise<IDBDatabase>((ok, fail) => {
      const q = this.factory.open('generated', 1);
      q.onupgradeneeded = () => q.result.createObjectStore('local', { autoIncrement: true });
      q.onsuccess = () => ok(q.result);
      q.onerror = () => fail(q.error);
    });
  }
  async append(originals: Original[], interrupt: 'abort' | 'lost' | 'none' = 'none') {
    const own = structuredClone(originals);
    const db = await this.open();
    try {
      await new Promise<void>((ok, fail) => {
        const tx = db.transaction('local', 'readwrite');
        tx.oncomplete = () => ok();
        tx.onabort = () => fail(Error('interrupted'));
        for (const o of own) tx.objectStore('local').add(o);
        if (interrupt === 'abort') tx.abort();
      });
      if (interrupt === 'lost') throw Error('commit reply lost');
    } finally {
      db.close();
    }
  }
  async read() {
    const db = await this.open();
    try {
      return await new Promise<Original[]>((ok, fail) => {
        const tx = db.transaction('local', 'readonly');
        const q = tx.objectStore('local').getAll();
        tx.oncomplete = () => ok(q.result);
        tx.onabort = () => fail(tx.error);
      });
    } finally {
      db.close();
    }
  }
}

// Generate real undo and redo frames on a private planning document.
// Reconstruct the visible local copy from the journal, never this Doc.
function commands() {
  const doc = new Y.Doc({ gc: false });
  doc.clientID = 75;
  const t = doc.getText('body');
  const manager = new Y.UndoManager(t, { captureTimeout: 0 });
  const index = new Map<string, Creation>();
  const ops: Original[] = [];
  doc.on('update', (u: Uint8Array) => {
    const bytes = new Uint8Array(u);
    const { made, required } = inspect(bytes);
    const op: Original = {
      scope: 'generated',
      publisher: 'C',
      occurrence: 'intent-' + ops.length,
      bytes,
      references: required.map((edge) => {
        const target = index.get(edge.slot);
        if (!target) throw Error('no target');
        return { ...edge, target };
      }),
    };
    remember(index, op, made.keys());
    ops.push(op);
  });
  try {
    t.insert(0, 'first');
    manager.stopCapturing();
    t.insert(5, '!');
    manager.undo();
    manager.redo();
    expect(ops).toHaveLength(4);
    return ops;
  } finally {
    manager.destroy();
    doc.destroy();
  }
}

test('D · abort, missing completion and replay of two batches preserve actual undo and redo', async () => {
  const ops = commands();
  for (const boundary of [0, 2]) {
    for (const stop of ['abort', 'lost'] as const) {
      const log = new Diary();
      if (boundary) await log.append(ops.slice(0, boundary));
      const part = ops.slice(boundary, boundary + 2);
      await expect(log.append(part, stop)).rejects.toThrow(
        stop === 'abort' ? 'interrupted' : 'reply lost',
      );
      const count = stop === 'abort' ? boundary : boundary + 2;
      const disk = await log.read();
      expect(disk).toEqual(ops.slice(0, count));
      // Reconcile by rereading, never by creating a new occurrence.
      await log.append(ops.slice(count));
      const saved = await log.read();
      expect(saved.map(packet)).toEqual(ops.map(packet));
      expect(saved.map((_, i) => view(saved.slice(0, i + 1)).text)).toEqual([
        'first',
        'first!',
        'first',
        'first!',
      ]);
      const r = new Replica((await setup(true)).grant, saved);
      for (const i of [3, 0, 3, 1, 2, 1]) r.deliver(row(saved[i]!, i + 1));
      expect(r.shared()).toMatchObject({ pending: false, effects: 4, text: 'first!' });
      expect(r.localCopy().shared).toEqual([true, true, true, true]);
      saved[0]!.bytes.fill(0);
      expect(await log.read()).toEqual(ops);
    }
  }
});

test('D · a restored copy spending the next writer clock loses no text or later dependency', async () => {
  const initial = letter('a', 'seed');
  const add = (name: string) =>
    edit([initial], 'A', 73, name, (d) => d.getText('body').insert(1, 'b'));
  const published = add('offer'),
    local = add('restore');
  const log = new Diary(),
    backup = new Diary();
  await log.append([initial]);
  await backup.append(await log.read());
  await log.append([published]);
  const child = edit([initial, local], 'A', 73, 'after', (d) => d.getText('body').insert(2, '!'));
  await backup.append([local, child]);
  const saved = await backup.read();
  const reader = new Replica((await setup(true)).grant, saved);
  (await log.read()).forEach((event, i) => reader.deliver(row(event, i + 1)));
  reader.deliver(row(saved[1]!, 3));
  reader.deliver(row(saved[2]!, 4));
  expect(reader.status('A', 3)).toBe('disputed');
  expect(reader.status('A', 4)).toBe('waiting-position');
  expect(reader.localCopy()).toMatchObject({ text: 'ab!', shared: [true, false, false] });
  expect(reader.shared().text).toBe('ab');
  expect(view(await backup.read()).text).toBe('ab!');
});

test('D · removing a parent cannot erase a journalled descendant even when every operation was admitted', async () => {
  const seed = edit([], 'A', 73, 'root', (d) => d.getMap('notes').set('one', new Y.Text()));
  const child = edit([seed], 'C', 75, 'saved', (d) =>
    (d.getMap('notes').get('one') as Y.Text).insert(0, 'mine'),
  );
  const removal = edit([seed], 'D', 77, 'hide', (d) => d.getMap('notes').delete('one'));
  const log = new Diary();
  await log.append([seed, child]);
  const shared = new Replica((await setup(true)).grant, await log.read());
  for (const e of [removal, child, seed]) shared.deliver(row(e));
  expect(visible(shared.shared().bytes)).toBeUndefined();
  expect(shared.localCopy().shared).toEqual([true, true]);
  expect(visible(view(await log.read()).bytes)).toBe('mine');
});

export { Diary, commands };

test('D · late old acceptance and a stale undelivered batch diverge at the authenticated boundary', async () => {
  const log = new Diary(),
    ops = commands();
  await log.append(ops);
  const boundary = change();
  const saved = await log.read();
  const keys = await setup(true);
  const reader = new Replica(keys.grant, saved);
  for (const [i, op] of saved.entries()) {
    if (permitted(boundary, op.publisher, i + 1, 1)) reader.deliver(row(op, i + 1));
  }
  expect(reader.shared()).toMatchObject({ text: 'first', effects: 1 });
  expect(reader.localCopy()).toMatchObject({ text: 'first!', shared: [true, false, false, false] });
  expect(permitted(boundary, 'C', 2, 2)).toBe(false);
  expect(permitted(boundary, 'B', 2, 2)).toBe(false);
  expect(permitted(boundary, 'A', 2, 2)).toBe(true);
  expect(permitted(boundary, 'A', 1, 2)).toBe(false);
  expect(permitted(boundary, 'E', 1, 1)).toBe(false);
  expect(permitted(boundary, 'E', 1, 2)).toBe(true);
  expect(permitted(boundary, 'unknown', 1, 2)).toBe(false);
  expect((await log.read()).map(packet)).toEqual(ops.map(packet));
});
