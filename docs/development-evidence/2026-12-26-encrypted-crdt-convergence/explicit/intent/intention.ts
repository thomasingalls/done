import { test, expect } from 'vitest';
import { Y } from '../../../../../src/crdt/yjs';
import { make, render, replay, parents } from './graph';
import { Incremental } from './reader';

// Full replay and incremental admission share a renderer. Challenge it with
// a separate user action oracle, including wholly sequential commands.
test('10f · compare unambiguous single-author cursor positions with native local editing', () => {
  const misses = [0, 0, 0, 0];
  let oldMove = 0;
  for (let run = 0; run < 32; run++) {
    const root = make('R', 'root' + run, ['node', 'text']);
    const chars = [root];
    for (const c of 'abc')
      chars.push(make('R', c, ['put', root.id, chars.length === 1 ? '' : chars.at(-1)!.id, c]));
    for (let pos = 0; pos <= 3; pos++) {
      const doc = new Y.Doc();
      try {
        const field = doc.getText('body');
        field.insert(0, 'abc');
        field.insert(pos, 'X');
        const intended = 'abc'.slice(0, pos) + 'X' + 'abc'.slice(pos);
        expect(field.toString()).toBe(intended);
        const insert = make('R', 'X', ['put', root.id, pos === 0 ? '' : chars[pos]!.id, 'X']);
        const edits = [...chars, insert];
        const inc = new Incremental();
        edits.forEach((op, i) => inc.receive(op, i + 1));
        const result = render(replay(edits).ok).get(root.id);
        expect(inc.display().text.get(root.id)).toBe(result);
        if (result !== intended) misses[pos] = misses[pos]! + 1;
      } finally {
        doc.destroy();
      }
    }
    const first = make('R', 'folder', ['node', 'one']),
      second = make('R', 'next', ['node', 'two']);
    const initial = make('R', 'move1', ['move', root.id, first.id]),
      later = make('R', 'move2', ['move', root.id, second.id]);
    const view = parents(replay([root, first, second, initial, later]).ok);
    if (view.get(root.id) !== second.id) oldMove++;
  }
  expect(misses).toEqual([15, 20, 14, 0]);
  expect(oldMove).toBe(16);
  console.log({ misses, oldMove });
});

test('10f · opposite intentions can yield the same set of position-bound facts', () => {
  const n = make('R', 'root', ['node', 'doc']);
  const f = make('R', 'one', ['node', 'one']),
    g = make('R', 'two', ['node', 'two']);
  const prefix = make('R', 'p', ['put', n.id, '', 'p']);
  function sequence(order: string) {
    const inputs = new Incremental();
    [n, f, g, prefix].forEach((a, i) => inputs.receive(a, i + 1));
    let text = 'p',
      parent = '';
    for (const who of order) {
      // Each device sees the preceding action and places its own character
      // immediately after p. Each also moves the note from its current location.
      const target = who === 'X' ? f : g;
      inputs.receive(make(who, '1', ['put', n.id, prefix.id, who]), 1);
      inputs.receive(make(who, '2', ['move', n.id, target.id]), 2);
      text = 'p' + who + text.slice(1);
      parent = target.id;
    }
    return { facts: inputs.observe().ok, display: inputs.display(), text, parent };
  }
  const xy = sequence('XY'),
    yx = sequence('YX');
  expect(xy.facts).toEqual(yx.facts);
  expect(xy.display).toEqual(yx.display);
  expect(xy.text).toBe('pYX');
  expect(yx.text).toBe('pXY');
  expect(xy.parent).not.toBe(yx.parent);
});
