import { expect, test } from 'vitest';
import { Y } from '../../../../../src/crdt/yjs';
import {
  cardBody,
  cardText,
  cardsIn,
  cardsMap,
  collectionOf,
  ensureDay,
  newCard,
  registerCard,
} from '../../../../../src/crdt/days';
import { edit, type Original } from '../original';
import { Replica, type Receipt } from '../replica';
import { letter, erase, row } from '../fixtures';
import { setup } from '../returning/lab';

function* orders(xs: Receipt[]): Generator<Receipt[]> {
  if (!xs.length) yield [];
  for (const [i, x] of xs.entries()) {
    for (const rest of orders(xs.filter((_, j) => i !== j))) yield [x, ...rest];
  }
}
function read<T>(bytes: Uint8Array, fn: (d: Y.Doc) => T) {
  const doc = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(doc, bytes);
    return fn(doc);
  } finally {
    doc.destroy();
  }
}
const date = '2030-01-02';
function card(doc: Y.Doc) {
  return cardText(cardsMap(doc).get('generated-card')!);
}
const nested = (d: Y.Doc) => d.getMap<Y.Text>('notes').get('one')!;

export function concurrent(done = false) {
  const a = edit([], 'A', 73, 'seed', (doc) => {
    if (done) {
      const day = ensureDay(doc, null, date);
      const c = newCard('ab', 'Alice', {
        id: 'generated-card',
        createdAt: '2030-01-02T00:00:00Z',
        goalsContext: [{ level: 1, title: 'Aim' }],
      });
      registerCard(doc, 'generated-card', c, { date, section: 'next' });
      collectionOf(day, 'next')!.insert(0, ['generated-card']);
    } else {
      doc.getMap('notes').set('one', new Y.Text('ab'));
    }
  });
  const field = done ? card : nested;
  const b = edit([a], 'B', 74, 'same', (d) => field(d).insert(1, 'x'));
  const c = edit([a], 'C', 75, 'same', (d) => field(d).insert(1, 'x'));
  const del = edit([a, b], 'D', 77, 'remove', (d) => field(d).delete(1, 1));
  return [a, b, c, del].map((s) => row(s));
}

export function visible(bytes: Uint8Array, done = false) {
  return read(bytes, (d) =>
    done ? cardsIn(d, date, 'next').map(cardBody).join('|') : nested(d)?.toString(),
  );
}

test('A · two independent x insertions and one exact removal on a card or a nested note', async () => {
  for (const done of [false, true]) {
    const keys = await setup(!done);
    expect(new Set([...keys.devices.values()].map((d) => d.principal)).size).toBe(done ? 1 : 3);
    const rows = concurrent(done);
    const [a, b, c, del] = rows.map((r) => r.source) as [Original, Original, Original, Original];
    expect(del.references[0]?.target.source).toEqual(b);
    const project = edit([a, c], 'C', 75, 'offline', (d) =>
      (done ? card : nested)(d).insert(3, '!'),
    );
    const oracle = new Replica(keys.grant);
    rows.forEach((r) => oracle.deliver(r));
    const expected = oracle.shared();
    expect(visible(expected.bytes, done)).toBe('axb');
    expect(expected.effects).toBe(4);
    let n = 0;
    for (const perm of orders(rows)) {
      const grant = structuredClone(keys.grant);
      grant.members.push(...grant.members.splice(0, n % 4));
      const remote = new Replica(grant, [a, c, project]);
      for (const r of perm) {
        remote.deliver(r);
        remote.deliver(r);
      }
      expect(remote.shared()).toEqual(expected);
      expect(visible(remote.localCopy().bytes, done)).toBe('axb!');
      expect(remote.localCopy().shared).toEqual([true, true, false]);
      remote.deliver(row(project, 2));
      expect(visible(remote.shared().bytes, done)).toBe('axb!');
      expect(remote.shared().pending).toBe(false);
      n++;
    }
    expect(n).toBe(24);
  }
});

test('B · removing an empty parent can hide a concurrent creation the remover never saw', async () => {
  const keys = await setup(true);
  const parent = edit([], 'A', 73, 'note', (d) => d.getMap('notes').set('one', new Y.Text()));
  const child = edit([parent], 'C', 75, 'offline', (d) => nested(d).insert(0, 'mine'));
  const remove = edit([parent], 'D', 77, 'remove', (d) => d.getMap('notes').delete('one'));
  expect(remove.references.map((e) => e.target.source)).toEqual([parent]);
  const rows = [parent, child, remove].map((s) => row(s));
  const states = [];
  for (const permutation of orders(rows)) {
    const r = new Replica(keys.grant, [parent, child]);
    permutation.forEach((e) => r.deliver(e));
    const state = r.shared();
    expect(state).toMatchObject({ pending: false, effects: 3 });
    expect(visible(state.bytes)).toBeUndefined();
    expect(visible(r.localCopy().bytes)).toBe('mine');
    expect(r.localCopy().shared).toEqual([true, true]);
    const deleted = Y.decodeUpdate(state.bytes).ds.clients.get(75);
    expect(deleted).toMatchObject([{ clock: 0, len: 4 }]);
    states.push(state);
  }
  expect(states).toHaveLength(6);
  for (const state of states) expect(state).toEqual(states[0]);
});

test('B · restored collision, preemptive misuse and withheld predecessor isolate their dependents', async () => {
  const keys = await setup(true);
  const a = letter('X', 'first'),
    twin = letter('X', 'twin');
  const bad = erase([twin]),
    independent = letter('!', 'free', 'D', 77);
  const cousin = letter('X', 'borrow', 'B', 73);
  const another = letter('z', 'later', 'C', 75);
  for (const kind of ['restored', 'misuse', 'withheld'] as const) {
    const fault =
      kind === 'restored'
        ? row(twin, 2)
        : kind === 'misuse'
          ? row(cousin)
          : row(letter('k', 'later', 'B', 74), 2);
    const set = [row(a), fault, row(bad), row(another, 2), row(independent)];
    let n = 0;
    let shared;
    for (const perm of orders(set)) {
      const r = new Replica(keys.grant, [twin, bad]);
      for (const item of perm) r.deliver(item);
      expect(r.status('C', 1)).toBe('disputed');
      expect(r.status('C', 2)).toBe('waiting-position');
      expect(r.status(fault.publisher, fault.position)).toBe(
        kind === 'withheld' ? 'waiting-position' : 'disputed',
      );
      expect(r.status('D', 1)).toBe('admitted');
      expect(r.shared().text).toBe('X!');
      expect(r.localCopy().originals).toEqual([twin, bad]);
      shared ??= r.shared();
      expect(r.shared()).toEqual(shared);
      n++;
    }
    expect(n).toBe(120);
  }
});

test('B · withholding a valid prerequisite is different from supplying a contradictory position', async () => {
  const keys = await setup(true);
  const a = letter('x', 'first'),
    remove = erase([a]);
  const r = new Replica(keys.grant);
  r.deliver(row(remove));
  r.deliver(row(letter('y', 'independent', 'D', 77)));
  expect(r.status('C', 1)).toBe('waiting-evidence');
  expect(r.status('D', 1)).toBe('admitted');
  r.deliver(row(a));
  expect(r.status('C', 1)).toBe('admitted');
  expect(r.shared().text).toBe('y');
  expect(() => r.deliver(row(letter('x', 'other')))).toThrow('signed fork');
  expect(() => r.deliver(row(a))).toThrow('signed fork');
});
