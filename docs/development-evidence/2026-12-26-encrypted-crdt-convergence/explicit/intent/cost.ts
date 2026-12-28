import { test, expect } from 'vitest';
import { isDeepStrictEqual as same } from 'node:util';
import { Y } from '../../../../../src/crdt/yjs';
import {
  cardBody,
  cardsIn,
  collectionOf,
  ensureDay,
  newCard,
  registerCard,
} from '../../../../../src/crdt/days';
import { Incremental } from './reader';
import { Ledger } from './replacement';
import { make, parents, render, replay, type Atom } from './graph';

type View = ReturnType<Incremental['display']>;
function draw(book: boolean, view: View) {
  const d = new Y.Doc({ gc: false });
  try {
    d.clientID = 17;
    const date = '2030-01-02';
    d.transact(() => {
      if (book) {
        for (const [id, title] of view.text) d.getMap('notes').set(id, new Y.Text(title));
        for (const [id, to] of view.links) d.getMap('parents').set(id, to);
      } else {
        const day = ensureDay(d, null, date);
        for (const [id, title] of view.text) {
          const c = newCard(title, 'test', {
            id,
            createdAt: '2030-01-02T00:00:00Z',
            goalsContext: [],
          });
          registerCard(d, id, c, { date, section: 'next' });
        }
        collectionOf(day, 'next')!.insert(0, [...view.text.keys()]);
      }
    });
    if (book) {
      if (
        !same(d.getMap('notes').toJSON(), Object.fromEntries(view.text)) ||
        !same(d.getMap('parents').toJSON(), Object.fromEntries(view.links))
      )
        throw Error('outline');
    } else if (!same(cardsIn(d, date, 'next').map(cardBody), [...view.text.values()]))
      throw Error('cards');
  } finally {
    d.destroy();
  }
}
function stats(values: number[]) {
  const s = [...values].sort((a, b) => a - b);
  const at = (p: number) => Number(s[Math.ceil(s.length * p) - 1]!.toFixed(3));
  return [at(0.5), at(0.95)];
}
function run(book: boolean, count: number) {
  const archive = new Map(),
    storage = new Ledger(archive),
    reader = new Incremental(archive);
  const roots: Atom[] = [],
    tail: Atom[] = [];
  let pos = 0;
  function seed(x: Atom) {
    storage.ingest({ who: x.who, pos: ++pos, atom: x });
    reader.receive(x, pos);
  }
  for (let i = 0; i < count; i++) {
    const n = make('R', 'root' + i, ['node', String(i)]);
    roots.push(n);
    seed(n);
    let prev = '';
    for (let j = 0; j < 12; j++) {
      const add = make('S', String(pos), ['put', n.id, prev, 'x']);
      seed(add);
      prev = add.id;
      tail[i] = add;
    }
    if (book && i) seed(make('T', String(pos), ['move', n.id, roots[(i - 1) >> 1]!.id]));
  }
  const saved = storage.replace(),
    start = reader.replace();
  const reference = Ledger.reopen(saved.pin, saved.bundle, archive);
  const load = performance.now();
  const next = Incremental.reopen(archive, start);
  const reopen = performance.now() - load;
  const full: number[] = [],
    cached: number[] = [],
    graph: number[] = [],
    projection: number[] = [];
  const size = pos;
  const before = next.checked;
  for (let i = 0; i < 64; i++) {
    const field = i % count;
    const item = make('T', 'late' + i, ['put', roots[field]!.id, tail[field]!.id, '!']);
    tail[field] = item;
    pos++;
    function cold() {
      const t = performance.now();
      reference.ingest({ who: item.who, pos, atom: item });
      const result = replay(reference.commands());
      full.push(performance.now() - t);
      return result;
    }
    function fast() {
      const t = performance.now();
      next.receive(item, pos);
      cached.push(performance.now() - t);
    }
    if (i % 2 === 0) fast();
    const expected = cold();
    if (i % 2 !== 0) fast();
    const t = performance.now(),
      display = next.display();
    graph.push(performance.now() - t);
    if (!same(display, { text: render(expected.ok), links: parents(expected.ok) }))
      throw Error('view');
    const u = performance.now();
    draw(book, display);
    projection.push(performance.now() - u);
  }
  expect(next.checked - before).toBe(64);
  const previous = next.checked;
  next.permission(roots[0]!.id, false);
  const affected = next.checked - previous;
  expect(next.observe()).toEqual(replay(reference.commands(), (x) => x.id !== roots[0]!.id));
  if (count > 4)
    console.log(
      JSON.stringify({
        book,
        count,
        size,
        reopen: +reopen.toFixed(2),
        full: stats(full),
        cached: stats(cached),
        graph: stats(graph),
        app: stats(projection),
        affected,
      }),
    );
}
test('10e · compare both projections and count affected names during admission', () => {
  for (const size of [4, 16, 64]) for (const book of [false, true]) run(book, size);
}, 30000);
