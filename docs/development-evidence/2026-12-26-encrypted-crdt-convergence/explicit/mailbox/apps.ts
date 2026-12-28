import { test, expect } from 'vitest';
import { Y } from '../../../../../src/crdt/yjs';
import {
  cardText,
  cardsMap,
  collectionOf,
  ensureDay,
  newCard,
  registerCard,
} from '../../../../../src/crdt/days';
import { world } from '../multiplayer/exchange';
import { edit, type Original } from '../original';
import { Replica } from '../replica';
import { row } from '../fixtures';
import { packet, probe } from '../retention';
import { publish, open, project, orders } from './facts';
import { read, Recovery } from './private';
const note = (d: Y.Doc) => d.getMap<Y.Text>('notes').get('one')!;
const card = (d: Y.Doc) => cardText(cardsMap(d).get('card')!);
const tree = (d: Y.Doc) => d.getMap<string>('parents');
function root(d: Y.Doc) {
  const day = ensureDay(d, null, '2030-01-02');
  const c = newCard('ab', 'Alice', {
    id: 'card',
    createdAt: '2030-01-02T00:00:00Z',
    goalsContext: [],
  });
  registerCard(d, 'card', c, { date: '2030-01-02', section: 'next' });
  collectionOf(day, 'next')!.insert(0, ['card']);
}
function outline(d: Y.Doc) {
  d.getMap('notes').set('one', new Y.Text('ab'));
  d.getMap('notes').set('two', new Y.Text('cd'));
  tree(d).set('one', 'root');
  tree(d).set('two', 'root');
}
function inputs(book: boolean) {
  const text = book ? note : card;
  const a = edit([], 'A', 73, 'seed', book ? outline : root);
  const b = edit([a], 'B', 74, 'b', (d) => {
    text(d).insert(1, 'x');
    if (book) tree(d).set('one', 'two');
  });
  const c = edit([a], 'C', 75, 'c', (d) => {
    text(d).insert(1, 'x');
    if (book) tree(d).set('two', 'one');
  });
  const del = edit([a, b], 'D', 77, 'remove', (d) => text(d).delete(1, 1));
  const late = edit([a, c], 'C', 75, 'late', (d) => text(d).insert(3, '!'));
  return { ops: [a, b, c, del], text, late };
}
// Same private checkpoint, encrypted transport, replay and restart for both.
async function exercise(multi: boolean, ops: Original[], later: Original) {
  const w = await world(multi),
    { lineage, book, grant, keys } = w.reader();
  const originals = await Promise.all(
    ops.map(async (o) =>
      open((await publish(w.sender(o.publisher), o)).wire, { lineage, book, grant, keys }),
    ),
  );
  const recovery = new Recovery();
  await recovery.save(originals);
  const back = await recovery.read();
  expect(back).toEqual(originals);
  const ref = new Replica(grant);
  for (const o of ops) ref.deliver(row(o));
  const expected = ref.shared().bytes;
  ref.deliver(row(later, 2));
  const final = ref.shared().bytes;
  const sent = await publish(w.sender('C'), later, 2, originals[2]!.id);
  const tail = await open(sent.wire, { lineage, book, grant, keys });
  let n = 0;
  for (const perm of orders(back)) {
    const result = project(grant, [...perm, ...perm]);
    expect(result.admitted.length).toBe(4);
    expect(result.state.bytes).toEqual(expected);
    expect(probe(grant, structuredClone(result.state), 'C', 2, packet(later))).toEqual(final);
    const advanced = project(grant, [tail, ...perm, tail]);
    expect(advanced.admitted.length).toBe(5);
    expect(advanced.state.bytes).toEqual(final);
    n++;
  }
  expect(n).toBe(24);
  return { expected, final };
}
test('10 · one encrypted pipeline for generated cards and a collaborative outline', async () => {
  for (const multi of [false, true]) {
    const { ops, text, late } = inputs(multi);
    const { expected, final } = await exercise(multi, ops, late);
    expect(read(expected, (d) => text(d).toString())).toBe('axb');
    expect(read(final, (d) => text(d).toString())).toBe('axb!');
    if (multi) {
      const parents = read(final, (d) => tree(d).toJSON());
      expect(parents).toEqual({ one: 'two', two: 'one' });
      // Only a two-node example. Choose an edge to hide for display, keep both claims.
      const shown = { ...parents };
      if (shown['one'] === 'two' && shown['two'] === 'one') shown['one'] = 'root';
      expect(shown).toEqual({ one: 'root', two: 'one' });
      expect(read(final, (d) => tree(d).toJSON())).toEqual(parents);
    }
  }
});
test('10 · a string-valued destination is invisible to native dependency extraction', () => {
  const first = edit([], 'A', 73, 'first', (d) => d.getMap('notes').set('one', new Y.Text('a')));
  const from = (text: string) =>
    edit([], 'B', 74, text, (d) => d.getMap('notes').set('two', new Y.Text(text)));
  const move = (target: Original) =>
    edit([first, target], 'C', 75, 'move', (d) => tree(d).set('one', 'two'));
  const x = from('X'),
    y = from('Y');
  expect(x.bytes).not.toEqual(y.bytes);
  expect(move(x).references).toEqual([]);
  expect(move(x)).toEqual(move(y));
});
