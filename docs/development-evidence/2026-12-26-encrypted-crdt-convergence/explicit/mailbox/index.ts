import { test, expect } from 'vitest';
import { Y } from '../../../../../src/crdt/yjs';
import { authority, letter, erase } from '../fixtures';
import { inspect, type Original } from '../original';
import { probe, packet, type Cut } from '../retention';
import { observation } from '../multiplayer/stream';
import { event, project, hash, zero, type Fact } from './facts';
import { capture } from './native';

type Entry = ReturnType<typeof observation>;
type Node = { key: string; entry: Entry; left: string; right: string };
const bytes = (x: unknown) => Buffer.byteLength(JSON.stringify(x));
function archive(state: Cut) {
  const pairs = new Map<string, Entry>();
  for (const [id, s] of state.streams) {
    if (s.forgotDelete) throw Error('incomplete');
    for (const e of s.entries) {
      pairs.set(id + '/' + e.label, e);
      if (e.span)
        for (let i = 0; i < e.span.length; i++)
          pairs.set(e.span.writer + ':' + (e.span.start + i), e);
    }
  }
  const keys = [...pairs.keys()].sort(),
    nodes = new Map<string, Node>();
  function make(lo: number, hi: number): string {
    if (lo === hi) return zero;
    const at = (lo + hi) >>> 1,
      key = keys[at]!;
    const node = { key, entry: pairs.get(key)!, left: make(lo, at), right: make(at + 1, hi) };
    const id = hash(node);
    nodes.set(id, node);
    return id;
  }
  return { root: make(0, keys.length), nodes };
}
// The reader kept the exact root with its verified checkpoint and lineage.
// Empty subtree and unavailable answer must be distinguishable.
function query(empty: Cut, root: string, get: (id: string) => Node | undefined, o: Original) {
  const cache = new Map<string, Node>();
  function find(key: string): Entry | undefined {
    let id = root;
    while (id !== zero) {
      const n = cache.get(id) ?? get(id);
      if (!n || hash(n) !== id) throw Error('proof unavailable');
      cache.set(id, n);
      if (n.key === key) return n.entry;
      id = key < n.key ? n.left : n.right;
    }
    return undefined;
  }
  const c = structuredClone(empty),
    op = packet(o),
    id = o.publisher;
  const record = find(id + '/' + observation(op).label);
  const s = c.streams.get(id)!;
  if (record) s.entries.push(record);
  // Negative lookup covers only this operation. Never save this temporary view.
  s.forgotDelete = false;
  const { made, required } = inspect(o.bytes);
  const auth = authority();
  for (const slot of [...made.keys(), ...required.map((r) => r.slot)]) {
    const e = find(slot);
    if (e) c.streams.get(auth.grants.get(e.span!.writer)!)!.entries.push(e);
  }
  return {
    verdict: probe(auth, c, id, c.through.get(id)! + 1, op),
    cost: [cache.size, bytes([...cache.values()])],
  };
}
test('7 · checked search paths cover a target and prove repeat or absence of pure deletion', () => {
  for (const size of [4, 16, 64, 128]) {
    const d = new Y.Doc({ gc: false });
    d.clientID = 73;
    const t = d.getText('body'),
      ops = capture(d, 'A');
    t.insert(0, 'ab');
    for (let i = 1; i < size; i++) t.insert(t.length, 'x');
    d.destroy();
    const root = ops[0]!,
      before = erase([root]),
      next = erase([root], 1),
      alt = erase([letter('ab', 'restored')], 1);
    let prev: Fact | undefined;
    const facts = ops.map((o) => (prev = event(o, prev)));
    const { state, admitted } = project(authority(), [...facts, event(before)]);
    expect(admitted).toHaveLength(size + 1);
    const tree = archive(state),
      empty = structuredClone(state);
    for (const s of empty.streams.values()) {
      s.forgotDelete = s.entries.some((e) => !e.span);
      s.entries = [];
    }
    const costs = [];
    for (const o of [before, next, alt]) {
      const expected = probe(authority(), state, 'C', 2, packet(o));
      expect(probe(authority(), empty, 'C', 2, packet(o))).toBe('unresolved');
      const result = query(empty, tree.root, (k) => tree.nodes.get(k), o);
      expect(result.verdict).toEqual(expected);
      expect(
        o === before
          ? expected === 'repeat'
          : o === alt
            ? expected === 'disputed'
            : typeof expected !== 'string',
      ).toBe(true);
      costs.push(result.cost);
      expect(() => query(empty, tree.root, () => undefined, o)).toThrow('proof unavailable');
      expect(() =>
        query(empty, tree.root, (k) => ({ ...tree.nodes.get(k)!, key: 'wrong' }), o),
      ).toThrow('proof unavailable');
    }
    console.log(JSON.stringify({ size, full: bytes([...tree.nodes.values()]), costs }));
  }
});
