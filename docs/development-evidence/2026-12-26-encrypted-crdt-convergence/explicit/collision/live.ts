// A single text, gc:false, native undo capture, no application metadata.
// Oracle executes all local actions again on its final native writer.
import { test, expect } from 'vitest';
import { Y, hasPendingUpdates } from '../../../../../src/crdt/yjs';
import { later, local, inverse } from './later';
import { address, slot, translate, type Projection } from './translate';
import { key } from './bridge';
import type { Original } from '../original';

function instance() {
  const d = new Y.Doc({ gc: false }),
    t = d.getText('body'),
    u = new Y.UndoManager(t, { captureTimeout: 0 });
  d.clientID = 90;
  return {
    d,
    t,
    u,
    close() {
      u.destroy();
      d.destroy();
    },
  };
}
type Live = ReturnType<typeof instance>;
type Remap = (id: Y.ID) => Y.ID;
type Stack = Y.UndoManager['undoStack'];
function migrate(stack: Stack, move: Remap): Stack {
  function ranges(s: Stack[number]['insertions']) {
    const dest = Y.createDeleteSet();
    for (const [client, spans] of s.clients)
      for (const { clock, len } of spans)
        for (let i = 0; i < len; i++) {
          const next = move(Y.createID(client, clock + i));
          const rs = dest.clients.get(next.client) ?? [];
          rs.push({ clock: next.clock, len: 1 });
          dest.clients.set(next.client, rs);
        }
    for (const rs of dest.clients.values()) rs.sort((a, b) => a.clock - b.clock);
    return dest;
  }
  return stack.map((item) => {
    if (item.meta.size) throw Error('unmodelled metadata');
    return {
      insertions: ranges(item.insertions),
      deletions: ranges(item.deletions),
      meta: new Map(),
    };
  });
}
function execute(
  v: Projection,
  ops: Original[],
  which: 'insert' | 'undo' | 'resurrect',
  deliverEarly = false,
) {
  const live = instance(),
    { d, t, u } = live;
  // Apply just the prefix before issuing the actual local insert.
  const name = key(ops[1]!),
    alias = v.places.get(name)!;
  Y.applyUpdate(d, v.frames.get(key(ops[0]!))!, 'remote');
  d.clientID = alias.client;
  const ch = local([ops[0]!, ops[1]!]).text[1]!;
  t.insert(1, ch);
  const cursor = Y.createRelativePositionFromTypeIndex(t, 1);
  d.clientID = 90;
  const deliver = (other: Original) => Y.applyUpdate(d, v.frames.get(key(other)!)!, 'remote');
  ops.slice(2, 3).forEach(deliver);
  if (deliverEarly) ops.slice(3).forEach(deliver);
  expect(u.undoStack).toHaveLength(1);
  const tail: Uint8Array[] = [];
  d.on('update', (bytes) => tail.push(bytes.slice()));
  if (which === 'undo') u.undo();
  if (which === 'resurrect') {
    t.delete(t.toString().indexOf(ch), 1);
    u.undo();
  }
  if (!deliverEarly) ops.slice(3).forEach(deliver);
  return { ...live, cursor, tail };
}
function observe(x: Live, cursor: Y.RelativePosition) {
  return {
    text: x.t.toString(),
    at: Y.createAbsolutePositionFromRelativePosition(cursor, x.d)?.index,
    pending: hasPendingUpdates(x.d),
    undo: x.u.undoStack.length,
    redo: x.u.redoStack.length,
  };
}

function attempt(which: 'insert' | 'undo' | 'resurrect', policy: 'raw' | 'stack' | 'all') {
  const { old, all } = later(),
    before = local(old),
    after = local(all),
    from = inverse(before);
  const source = execute(before, old, which),
    oracle = execute(after, all, which),
    copied = instance();
  try {
    const resolve = (k: string) => {
      const p = from.get(k);
      if (!p) throw Error('absent creation');
      return address(after.places, p);
    };
    // Always transfer admitted edits correctly. Only the *live* metadata
    // varies. The fresh writer has at most one one-unit new insertion.
    copied.d.clientID = 91;
    Y.applyUpdate(copied.d, after.state, 'remote');
    for (const bytes of source.tail) {
      const created = Y.decodeUpdate(bytes).structs;
      if (
        created.length &&
        (created.length !== 1 || created[0]!.id.client !== 90 || created[0]!.length !== 1)
      )
        throw Error('outside tail');
      const delta = translate(
        bytes,
        created.length ? { client: 90, clock: 0, length: 1 } : undefined,
        resolve,
      );
      Y.applyUpdate(copied.d, delta, 'remote');
    }
    copied.d.clientID = 90;
    expect(Y.encodeStateAsUpdate(copied.d)).toEqual(Y.encodeStateAsUpdate(oracle.d));
    const move = (i: Y.ID) =>
      policy === 'raw' || i.client === 90 ? Y.createID(i.client, i.clock) : resolve(slot(i));
    const u = copied.u;
    u.undoStack = migrate(source.u.undoStack, move);
    u.redoStack = migrate(source.u.redoStack, move);
    const c = source.cursor;
    const cursor = new Y.RelativePosition(
      c.type && move(c.type),
      c.tname,
      c.item && move(c.item),
      c.assoc,
    );
    if (policy === 'all') {
      for (const structs of source.d.store.clients.values())
        for (const item of structs) {
          if (!(item instanceof Y.Item) || !item.redone) continue;
          const target = Y.getItem(copied.d.store, move(item.id));
          if (target.length !== 1 || item.length !== 1) throw Error('outside single-unit control');
          target.redone = move(item.redone);
        }
    }
    const actual = [observe(copied, cursor)],
      expected = [observe(oracle, oracle.cursor)];
    for (const op of which === 'undo' ? (['redo', 'undo'] as const) : (['undo', 'redo'] as const)) {
      u[op]();
      oracle.u[op]();
      actual.push(observe(copied, cursor));
      expected.push(observe(oracle, oracle.cursor));
    }
    return { actual, expected };
  } finally {
    copied.close();
    oracle.close();
    source.close();
  }
}
test('946 · copying native undo and selection verbatim silently redirects Undo to an unrelated character', () => {
  const raw = attempt('insert', 'raw');
  expect(raw.actual[0]!.text).toBe(raw.expected[0]!.text);
  expect(raw.actual[0]!.at).not.toBe(raw.expected[0]!.at);
  expect(raw.actual[1]!.text).not.toBe(raw.expected[1]!.text);
  for (const op of ['insert', 'undo'] as const) {
    const mapped = attempt(op, 'all');
    expect(mapped.actual).toEqual(mapped.expected);
  }
});
test('946 · a live undo after resurrection also needs runtime redone links', () => {
  const missing = attempt('resurrect', 'stack');
  expect(missing.actual[1]!.text).not.toBe(missing.expected[1]!.text);
  const mapped = attempt('resurrect', 'all');
  expect(mapped.actual).toEqual(mapped.expected);
});

test('946 · issuing Undo after seeing a late insertion is a different native history', () => {
  const { all } = later(),
    v = local(all),
    onTime = execute(v, all, 'resurrect'),
    different = execute(v, all, 'resurrect', true);
  try {
    expect(Y.encodeStateAsUpdate(onTime.d)).not.toEqual(Y.encodeStateAsUpdate(different.d));
    const origin = (bytes: Uint8Array) => {
      const s = Y.decodeUpdate(bytes).structs[0]!;
      if (!(s instanceof Y.Item)) throw Error('item');
      return s.origin!.client;
    };
    expect(origin(onTime.tail[1]!)).toBe(v.places.get(key(all[0]!))!.client);
    expect(origin(different.tail[1]!)).toBe(v.places.get(key(all[3]!))!.client);
  } finally {
    onTime.close();
    different.close();
  }
});
