import { test, expect } from 'vitest';
import { Y } from '../../../../../src/crdt/yjs';
import { letter, erase, authority } from '../fixtures';
import { edit, type Original } from '../original';
import { observation } from '../multiplayer/stream';
import { packet } from '../retention';
import { event, project, orders, value } from './facts';

// Only generated single-character roots, one exact delete or a one-character
// left-anchored child. Construct native frames from known commands and compare
// the incoming authored bytes first. No rewriting of signed frames.
function name(source: Original) {
  return observation(packet(source)).label;
}
function reconstruct(seeds: Original[], later: Original[]) {
  const born = new Map(seeds.map((s) => [name(s), s]));
  const slots = new Map([...born.keys()].sort().map((id, i) => [id, 10 + i]));
  const materialized = new Map<string, Original>();
  for (const [id, s] of born) {
    const text = value(s.bytes);
    if (text.length !== 1 || s.references.length || s.scope !== 'generated') throw Error('root');
    const writer = Y.decodeUpdate(s.bytes).structs[0]!.id.client;
    expect(letter(text, s.occurrence, s.publisher, writer)).toEqual(s);
    materialized.set(id, letter(text, s.occurrence, s.publisher, slots.get(id)!));
  }
  const effects: Original[] = [];
  for (const s of new Map(later.map((x) => [name(x), x])).values()) {
    const edge = s.references[0]!;
    if (s.references.length !== 1 || edge.target.offset !== 0) throw Error('unsupported');
    const target = materialized.get(name(edge.target.source));
    if (!target) throw Error('missing');
    const redo = (parent: Original) => (edge.role === 'erase' ? erase([parent]) : child(parent));
    expect(redo(edge.target.source)).toEqual(s);
    effects.push(redo(target));
  }
  const d = new Y.Doc({ gc: false });
  try {
    for (const op of [...materialized.values(), ...effects]) Y.applyUpdate(d, op.bytes);
    return { slots, text: d.getText('body').toString(), state: Y.encodeStateAsUpdate(d) };
  } finally {
    d.destroy();
  }
}
function child(parent: Original) {
  return edit([parent], 'B', 74, 'child', (d) => d.getText('body').insert(1, '!'));
}

test('2 · three identity schemes on forced reuse, independent retyping and a perfect clone', () => {
  const a = letter('a', 's1'),
    b = letter('b', 's1'),
    twin = letter('a', 's2');
  const other = letter('a', 's1', 'B', 73);
  expect(project(authority(), [event(a), event(b)]).text).toBe('');
  expect(project(authority(), [event(a), event(other)]).text).toBe('a');
  const sessions = new Set(
    [a, b, twin, other].map((o) => JSON.stringify([o.publisher, o.occurrence])),
  );
  expect(sessions.size).toBe(3);
  expect(new Set([a, b, twin, other].map(name)).size).toBe(4);
  expect(name(child(a))).not.toBe(name(child(twin)));
  expect(reconstruct([a, structuredClone(a)], []).text).toBe('a');
  expect(reconstruct([a, twin], []).text).toBe('aa');
  expect(reconstruct([a, other], []).text).toBe('aa');
  const deletion = erase([b]);
  const baseline = reconstruct([a, b, twin], [deletion, child(b)]);
  for (const roots of orders([a, b, twin])) {
    const after = reconstruct(roots, [child(b), deletion, deletion]);
    expect(after.state).toEqual(baseline.state);
    expect(after.text.replace('!', '')).toBe('aa');
    expect(after.text).toContain('!');
  }
  expect(() => reconstruct([a, twin], [deletion])).toThrow('missing');
});

test('2 · deterministic dense assignment changes native slots as earlier names arrive', () => {
  const items = [letter('a', 'one'), letter('b', 'two')].sort((a, b) =>
    name(a) < name(b) ? -1 : 1,
  );
  const first = items[0]!,
    last = items[1]!;
  const old = reconstruct([last], []),
    both = reconstruct([last, first], []);
  expect(old.slots.get(name(last))).toBe(both.slots.get(name(first)));
  expect(old.slots.get(name(last))).not.toBe(both.slots.get(name(last)));
  const stale = erase([letter(old.text, last.occurrence, last.publisher, 10)]);
  const d = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(d, both.state);
    Y.applyUpdate(d, stale.bytes);
    expect(d.getText('body').toString()).toBe(old.text);
    expect(reconstruct(items, [erase([last])]).text).toBe(value(first.bytes));
  } finally {
    d.destroy();
  }
});
