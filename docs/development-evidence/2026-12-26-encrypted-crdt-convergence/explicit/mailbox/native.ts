import { test, expect } from 'vitest';
import { Y, hasPendingUpdates, sameDocState } from '../../../../../src/crdt/yjs';
import { authority, letter, erase, row } from '../fixtures';
import { edit, inspect, remember, type Original, type Creation } from '../original';
import { Replica } from '../replica';
import { event, project, orders, type Fact } from './facts';

export function capture(doc: Y.Doc, publisher: string, base: Original[] = []) {
  const idx = new Map<string, Creation>(),
    out: Original[] = [];
  for (const o of base) remember(idx, o, inspect(o.bytes).made.keys());
  doc.on('update', (u: Uint8Array) => {
    const bytes = u.slice(),
      { made, required } = inspect(bytes);
    const o: Original = {
      scope: 'generated',
      publisher,
      bytes,
      occurrence: publisher + ':local:' + out.length,
      references: required.map((e) => {
        const target = idx.get(e.slot);
        if (!target) throw Error('missing external edge');
        return { ...e, target };
      }),
    };
    remember(idx, o, made.keys());
    out.push(o);
  });
  return out;
}
function undoFrames() {
  const d = new Y.Doc({ gc: false });
  d.clientID = 75;
  const t = d.getText('body'),
    undo = new Y.UndoManager(t, { captureTimeout: 0 }),
    out = capture(d, 'C');
  try {
    t.insert(0, 'first');
    t.insert(3, '*');
    undo.undo();
    undo.redo();
    expect(out).toHaveLength(4);
    return out;
  } finally {
    undo.destroy();
    d.destroy();
  }
}
function history() {
  const a = letter('a🐢b'),
    b = edit([a], 'B', 74, 'style', (d) => d.getText('body').format(1, 2, { bold: true }));
  const parent = edit([], 'A', 73, 'map', (d) => d.getMap('n').set('child', new Y.Text('x')));
  const child = edit([parent], 'B', 74, 'child', (d) =>
    d.getMap<Y.Text>('n').get('child')!.insert(1, 'y'),
  );
  const drop = edit([parent], 'C', 75, 'drop', (d) => d.getMap('n').delete('child'));
  return [[a, b, erase([a], 1, 2)], [a, erase([a], 1, 1)], [parent, child, drop], undoFrames()];
}
test('4 · compare native state with both admissions at every prefix and after a common continuation', () => {
  let trials = 0,
    all = 0,
    gcDifferent = 0;
  for (const ops of history()) {
    const latest = new Map<string, Fact>();
    const rows = ops.map((o) => {
      const f = event(o, latest.get(o.publisher));
      latest.set(o.publisher, f);
      return { f, r: row(o, f.position) };
    });
    for (const order of orders(rows)) {
      const rep = new Replica(authority()),
        seen: Fact[] = [],
        native = new Y.Doc({ gc: false }),
        gc = new Y.Doc();
      try {
        for (const { f, r } of order) {
          seen.push(f);
          rep.deliver(r);
          Y.applyUpdate(native, r.source.bytes);
          Y.applyUpdate(gc, r.source.bytes);
          const v = project(authority(), seen),
            saved = rep.shared(),
            a = new Y.Doc({ gc: false }),
            b = new Y.Doc({ gc: false });
          try {
            Y.applyUpdate(a, v.state.bytes);
            Y.applyUpdate(b, saved.bytes);
            expect(v.admitted.length).toBe(saved.effects);
            expect(sameDocState(a, b)).toBe(true);
            expect(hasPendingUpdates(a)).toBe(false);
            trials++;
            if (v.admitted.length === seen.length) {
              all++;
              expect(hasPendingUpdates(native)).toBe(false);
              expect(sameDocState(a, native)).toBe(true);
              if (!sameDocState(a, gc)) gcDifferent++;
              const next = edit(
                rows.filter((e) => seen.includes(e.f)).map((e) => e.r.source),
                'A',
                76,
                'next',
                (d) => d.getText('body').insert(0, '+'),
              );
              for (const d of [a, b]) Y.applyUpdate(d, next.bytes);
              expect(sameDocState(a, b)).toBe(true);
            }
          } finally {
            a.destroy();
            b.destroy();
          }
        }
      } finally {
        native.destroy();
        gc.destroy();
      }
    }
  }
  console.log({ trials, all, gcDifferent });
});
test('4 · equal Yjs state cannot stand in for the two original creation names', () => {
  const a = letter('a'),
    b = edit([a], 'A', 73, 'next', (d) => d.getText('body').insert(1, 'b')),
    del = erase([a, b], 1);
  const merged = { ...a, bytes: Y.mergeUpdates([a.bytes, b.bytes]) };
  const first = event(a),
    full = project(authority(), [first, event(b, first), event(del)]);
  expect(full.text).toBe('a');
  const mergedOnly = project(authority(), [event(merged), event(del)]);
  expect(mergedOnly.text).toBe('ab');
  expect(mergedOnly.status.get(event(del).id)).toBe('disputed');
  const x = new Y.Doc({ gc: false }),
    y = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(x, a.bytes);
    Y.applyUpdate(x, b.bytes);
    Y.applyUpdate(y, merged.bytes);
    expect(sameDocState(x, y)).toBe(true);
  } finally {
    x.destroy();
    y.destroy();
  }
  expect(() => event({ ...a, bytes: a.bytes.slice(0, -1) })).toThrow();
});
