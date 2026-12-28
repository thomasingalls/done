import { expect, test } from 'vitest';
import { Y } from '../../../../src/crdt/yjs';
import { edit } from './original';
import { Replica } from './replica';
import { authority, erase, letter, row } from './fixtures';

test('same credential, occurrence and deletion bytes, different observed creation', () => {
  const a = letter('A'),
    b = letter('B');
  const ok = erase([a]),
    wrong = erase([b]);
  expect(wrong.bytes).toEqual(ok.bytes);
  for (const deletion of [ok, wrong]) {
    const reader = new Replica(authority());
    reader.deliver(row(deletion));
    expect(reader.status('C', 1)).toBe('waiting-evidence');
    expect(reader.shared()).toMatchObject({ pending: false, effects: 0 });
    reader.deliver(row(a));
    reader.deliver(row(deletion));
    expect(reader.status('C', 1)).toBe(deletion === ok ? 'admitted' : 'disputed');
    expect(reader.shared()).toMatchObject(
      deletion === ok
        ? { text: '', pending: false, effects: 2 }
        : { text: 'A', pending: false, effects: 1 },
    );
  }
});

test('same bytes retyped are distinct, exact reoffer is idempotent', () => {
  const a = letter('A', 'saved');
  const again = letter('A', 'retyped');
  expect(a.bytes).toEqual(again.bytes);
  const reader = new Replica(authority());
  reader.deliver(row(a));
  reader.deliver(row(a, 2));
  reader.deliver(row(erase([again])));
  expect(reader.status('A', 2)).toBe('repeat');
  expect(reader.status('C', 1)).toBe('disputed');
  expect(reader.shared().effects).toBe(1);
});

test('transitive target includes the parent even when both child updates match', () => {
  const a = letter('A'),
    b = letter('B');
  const child = (base: typeof a) =>
    edit([base], 'B', 74, 'same', (doc) => doc.getText('body').insert(1, '!'));
  const ax = child(a),
    bx = child(b);
  expect(ax.bytes).toEqual(bx.bytes);
  const reader = new Replica(authority());
  reader.deliver(row(a));
  reader.deliver(row(ax));
  reader.deliver(row(erase([b, bx], 1)));
  expect(reader.status('C', 1)).toBe('disputed');
  expect(reader.shared().text).toBe('A!');
});

test('all external edges bind before apply, including every UTF-16 deletion unit', () => {
  const root = letter('a😀b');
  const mid = edit([root], 'B', 74, 'mid', (d) => d.getText('body').insert(1, '!'));
  const tail = edit([root, mid], 'B', 74, 'tail', (d) => d.getText('other').insert(0, 't'));
  const typed = edit([root, mid, tail], 'A', 73, 'nested', (d) => {
    const v = new Y.Text();
    d.getMap('map').set('n', v);
    v.insert(0, 'nested');
  });
  const nested = edit([root, mid, tail, typed], 'B', 74, 'child', (d) => {
    (d.getMap('map').get('n') as Y.Text).insert(6, '!');
  });
  const parent = edit([], 'A', 73, 'parent', (d) => d.getMap('map').set('n', new Y.Text()));
  const first = edit([parent], 'C', 75, 'first', (d) =>
    (d.getMap('map').get('n') as Y.Text).insert(0, 'x'),
  );
  const deletion = erase([root, mid], 0, 5);
  expect(mid.references.map((e) => e.role)).toEqual(['left', 'right']);
  expect(tail.references.map((e) => e.role)).toEqual(['prior']);
  expect(first.references.map((e) => e.role)).toEqual(['parent']);
  expect(deletion.references.map((e) => e.slot).sort()).toEqual([
    '73:0',
    '73:1',
    '73:2',
    '73:3',
    '74:0',
  ]);
  const sequence = [
    row(root),
    row(mid),
    row(tail, 2),
    row(typed, 2),
    row(nested, 3),
    row(deletion),
  ];
  for (const rows of [sequence, [row(parent), row(first)]]) {
    const good = new Replica(authority());
    for (const r of rows) {
      good.deliver(r);
      expect(good.status(r.publisher, r.position)).toBe('admitted');
      for (let i = 0; i < r.source.references.length; i++) {
        const bad = new Replica(authority());
        for (const before of rows.slice(0, rows.indexOf(r))) bad.deliver(before);
        const changed = structuredClone(r);
        changed.source.references.splice(i, 1);
        bad.deliver(changed);
        expect(bad.status(r.publisher, r.position)).toBe('disputed');
      }
    }
  }
});

test('receipt scope, publisher and grant are independent of what a writer claims', () => {
  const a = letter('a');
  for (const receipt of [
    row({ ...a, scope: 'elsewhere' }),
    { ...row(a), publisher: 'B' },
    row(letter('a', 'forged', 'B', 73)),
    row({ ...a, bytes: Uint8Array.of(...a.bytes, 0) }),
  ]) {
    const reader = new Replica(authority());
    reader.deliver(receipt);
    expect(reader.status(receipt.publisher, 1)).toBe('disputed');
    expect(reader.shared().effects).toBe(0);
  }
  const reader = new Replica(authority());
  reader.deliver(row(a));
  expect(() => reader.deliver(row(letter('b')))).toThrow('signed fork');
  expect(() => reader.deliver(row(erase([a])))).toThrow('signed fork');
});

test('delivery takes a private copy, including all references', () => {
  const a = letter('A'),
    del = erase([a]);
  const reader = new Replica(authority());
  reader.deliver(row(del));
  del.references[0]!.target.source.bytes.fill(0);
  reader.deliver(row(a));
  const result = reader.shared();
  result.creations[0]![1].source.bytes.fill(0);
  expect(reader.shared().creations[0]![1].source).toEqual(a);
  expect(reader.status('C', 1)).toBe('admitted');
});
