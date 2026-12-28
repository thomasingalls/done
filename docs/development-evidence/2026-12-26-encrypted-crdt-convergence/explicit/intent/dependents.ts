import { test, expect } from 'vitest';
import { needs, make, replay, render, type Atom } from './graph';

function ancestors(all: Atom[], id: string) {
  const byId = new Map(all.map((x) => [x.id, x])),
    seen = new Set<string>();
  function walk(k: string) {
    if (seen.has(k)) return;
    const item = byId.get(k);
    if (!item) throw Error('parent absent');
    seen.add(k);
    for (const target of needs(item)) walk(target);
  }
  walk(id);
  return seen;
}

test('4 · minimal ancestor preservation can redisclose erased text', () => {
  const n = make('A', 's', ['node', 'shared']);
  const b = make('B', 'b', ['put', n.id, '', 'b']),
    child = make('C', 'c', ['put', n.id, b.id, '!']);
  const hidden = make('B', 'h', ['erase', n.id, b.id]);
  const unrelated = make('A', 'u', ['put', n.id, '', 'z']);
  const history = [n, b, child, hidden, unrelated];
  const view = (xs: Atom[], keep = new Set<string>()) =>
    replay(xs, (x) => x.who !== 'B' || keep.has(x.id));
  const text = (r: ReturnType<typeof replay>) => render(r.ok).get(n.id)!;
  const previous = text(replay(history));
  expect(previous).not.toContain('b');
  expect(previous).toContain('!');
  const denied = view(history);
  expect(denied.no).toEqual(new Set([b.id, hidden.id, child.id]));
  expect(text(denied)).toBe('z');
  const min = ancestors(history, child.id);
  expect(min).toEqual(new Set([n.id, b.id, child.id]));
  const minimal = text(view(history, min));
  expect(minimal).toContain('b!');
  expect(text(view(history, new Set([...min, hidden.id])))).toBe(previous);
  const missing = view([child, n, unrelated]);
  expect(missing.waiting.has(child.id)).toBe(true);
  // Only an independently authenticated exclusion can settle the same local absence.
  const withheld = new Set([b.id]);
  const classify = (excluded: Set<string>, denied: Set<string>) =>
    needs(child).some((x) => denied.has(x))
      ? 'denied'
      : needs(child).some((x) => excluded.has(x))
        ? 'undisclosed'
        : 'missing';
  expect([
    classify(new Set(), denied.no),
    classify(withheld, new Set()),
    classify(new Set(), new Set()),
  ]).toEqual(['denied', 'undisclosed', 'missing']);
  const reissue = make('C', 'copy', ['put', n.id, '', '!']);
  const copied = text(view([...history, reissue]));
  expect([...copied].sort()).toEqual(['!', 'z']);
  expect(reissue.id).not.toBe(child.id);
  const late = text(view([...history, reissue], new Set([b.id, hidden.id])));
  expect(late.split('!').length - 1).toBe(2);
  expect(text(replay(history))).toBe(previous);
});
