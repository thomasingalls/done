import { test, expect } from 'vitest';
import { hash } from '../mailbox/facts';
import { make, replay, render, type Atom } from './graph';

type Row = { who: string; pos: number; atom: Atom };
type Entry = [string, string[]];
export type Archive = Map<string, Entry[]>;
const bucket = (k: string) => parseInt(hash(k).slice(0, 2), 16);
const empty = () => Array<string>(256).fill('');
const slot = (r: Row) => JSON.stringify([r.who, r.pos]);
const operation = (id: string) => 'command/' + id;
export type Pin = { parent: string; sequence: number; root: string; state: string };
type Bundle = { pages: string[]; items: Atom[] };
function page(dir: string[], archive: Archive, i: number) {
  const expected = dir[i]!;
  if (!expected) return [];
  const items = archive.get(expected);
  if (!items || hash([i, items]) !== expected) throw Error('evidence unavailable');
  return structuredClone(items);
}
function lookup(dir: string[], archive: Archive, k: string) {
  return page(dir, archive, bucket(k)).find(([key]) => key === k)?.[1] ?? [];
}
function save(dir: string[], archive: Archive, k: string, id: string) {
  const i = bucket(k),
    values = new Map(page(dir, archive, i));
  values.set(k, [...new Set([...(values.get(k) ?? []), id])].sort());
  const entries = [...values.entries()].sort(([a], [b]) => (a < b ? -1 : 1));
  dir[i] = hash([i, entries]);
  archive.set(dir[i]!, entries);
}
export class Ledger {
  private last: Pin | undefined;
  private dir = empty();
  private live: Row[] = [];
  private state: Atom[] = [];
  constructor(public archive: Archive) {}
  slot(who: string, pos: number) {
    const key = JSON.stringify([who, pos]);
    return [
      ...new Set([
        ...lookup(this.dir, this.archive, key),
        ...this.live.filter((r) => slot(r) === key).map((r) => r.atom.id),
      ]),
    ].sort();
  }
  has(id: string) {
    return (
      this.live.some((r) => r.atom.id === id) ||
      lookup(this.dir, this.archive, operation(id)).includes(id)
    );
  }
  ingest(r: Row) {
    if (r.who !== r.atom.who || !Number.isSafeInteger(r.pos) || r.pos < 1) throw Error('row');
    const known = this.slot(r.who, r.pos);
    if (known.includes(r.atom.id)) return 'retry';
    const repeat = this.has(r.atom.id);
    const x = make(r.atom.who, r.atom.stamp, r.atom.op);
    if (x.id !== r.atom.id) throw Error('binding');
    this.live.push({ who: r.who, pos: r.pos, atom: x });
    return known.length ? 'split' : repeat ? 'repeat' : 'new';
  }
  commands() {
    return structuredClone([...this.state, ...this.live.map((r) => r.atom)]);
  }
  replace() {
    const last = this.last;
    const pages = this.dir.slice();
    for (const r of this.live) {
      save(pages, this.archive, slot(r), r.atom.id);
      save(pages, this.archive, operation(r.atom.id), r.atom.id);
    }
    const items = [...new Map(this.commands().map((x) => [x.id, x])).values()];
    const pin = {
      sequence: (last?.sequence ?? 0) + 1,
      parent: hash(last ?? 'genesis'),
      root: hash(pages),
      state: hash(items),
    };
    const bundle = { pages, items };
    return { pin, bundle };
  }
  // pin supplied independently by the previous local verifier.
  static reopen(pin: Pin, b: Bundle, archive: Archive) {
    if (pin.root !== hash(b.pages) || pin.state !== hash(b.items)) throw Error('wrong baseline');
    const l = new Ledger(archive);
    l.state = structuredClone(b.items);
    l.last = structuredClone(pin);
    l.dir = b.pages.slice();
    return l;
  }
}
test('7 · two replacements retain late fork evidence, negative answers and pending commands', () => {
  const n = make('A', 's', ['node', 'doc']),
    x = make('A', '2', ['put', n.id, '', 'x']),
    twin = make('A', '2', ['put', n.id, '', 'y']);
  const child = make('B', '1', ['put', n.id, twin.id, '!']),
    del = make('C', '1', ['erase', n.id, x.id]),
    undo = make('C', '2', ['undo', del.id]);
  const other = make('D', '1', ['node', 'other']);
  const row = (atom: Atom, pos: number): Row => ({ who: atom.who, pos, atom });
  const rows = [
    row(n, 1),
    row(x, 2),
    row(child, 1),
    row(del, 1),
    row(twin, 2),
    row(del, 1),
    row(del, 2),
    row(undo, 3),
    row(x, 2),
  ];
  const archive: Archive = new Map(),
    initial = new Ledger(archive);
  const full: Row[] = [];
  let comparisons = 0;
  function compare(l: Ledger) {
    const actual = replay(l.commands()),
      expected = replay(full.map((r) => r.atom));
    expect(actual).toEqual(expected);
    expect(render(actual.ok)).toEqual(render(expected.ok));
    for (const r of [...rows, row(other, 1)]) {
      expect(l.slot(r.who, r.pos)).toEqual(
        [
          ...new Set(full.filter((v) => v.who === r.who && v.pos === r.pos).map((q) => q.atom.id)),
        ].sort(),
      );
      expect(l.has(r.atom.id)).toBe(full.some((v) => v.atom.id === r.atom.id));
      comparisons += 2;
    }
  }
  function batch(l: Ledger, start: number, stop: number) {
    for (const r of rows.slice(start, stop)) {
      const seen = full.filter((v) => v.who === r.who && v.pos === r.pos);
      const expected = seen.some((v) => v.atom.id === r.atom.id)
        ? 'retry'
        : seen.length
          ? 'split'
          : full.some((v) => v.atom.id === r.atom.id)
            ? 'repeat'
            : 'new';
      expect(l.ingest(r)).toBe(expected);
      full.push(r);
      compare(l);
    }
  }
  batch(initial, 0, 4);
  const a = initial.replace(),
    first = Ledger.reopen(a.pin, a.bundle, archive);
  compare(first);
  batch(first, 4, 7);
  const b = first.replace();
  expect(b.pin.parent).toBe(hash(a.pin));
  expect(b.pin.sequence).toBe(2);
  expect(() => Ledger.reopen(b.pin, a.bundle, archive)).toThrow('wrong baseline');
  expect(() =>
    Ledger.reopen(b.pin, { ...b.bundle, items: b.bundle.items.slice(1) }, archive),
  ).toThrow();
  const second = Ledger.reopen(b.pin, b.bundle, archive);
  compare(second);
  batch(second, 7, 9);
  expect(comparisons).toBe(220);
  const key = b.bundle.pages[bucket(slot(row(x, 2)))]!;
  const missing = Array.from({ length: 4096 }, (_, i) => i + 10).find(
    (pos) => bucket(slot(row(x, pos))) === bucket(slot(row(x, 2))),
  )!;
  expect(second.slot('A', missing)).toEqual([]);
  archive.set(key, []);
  expect(() => second.slot('A', 2)).toThrow();
  archive.clear();
  expect(() => second.slot('A', missing)).toThrow('evidence unavailable');
  expect(() => second.ingest(row(twin, 2))).toThrow('evidence unavailable');
  expect(second.ingest(row(other, 1))).toBe('new');
  expect(replay(second.commands()).ok.has(other.id)).toBe(true);
  console.log({
    comparisons,
    pages: b.bundle.pages.filter(Boolean).length,
    atoms: b.bundle.items.length,
  });
});
