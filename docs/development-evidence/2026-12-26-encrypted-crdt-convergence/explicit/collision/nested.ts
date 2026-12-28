import { test, expect } from 'vitest';
import { Y } from '../../../../../src/crdt/yjs';
import { edit, type Original } from '../original';
import { packet } from '../retention';
import { key } from './bridge';
import { authority } from '../fixtures';
import { rebuild } from './translate';
const local = (ops: Original[]) => rebuild(authority(), ops.map(packet), 'initial');

export function nested() {
  const inNote = (parents: Original[], name: string, client = 73) =>
    edit(parents, 'A', client, 'slot', (d) => d.getText(name).insert(0, 'p'));
  const common = inNote([], 'shared');
  const roots = [inNote([common], 'first'), inNote([common], 'second')].sort((a, b) =>
    key(a) < key(b) ? -1 : 1,
  );
  const [first, second] = [roots[0]!, roots[1]!];
  const child = (root: Original, branch: Original, char: string, writer = 73) =>
    edit([root, branch], 'A', writer, 'child', (d) => {
      d.getText('body').insert(0, char);
      d.getMap('meta').set('active', char);
    });
  const x = child(common, first, 'x'),
    y = child(common, second, 'y');
  const z = inNote([common, first], 'unrelated');
  const old = [common, first, second, x, y],
    all = [...old, z];
  return { old, all, inNote, child };
}
export function display(state: Uint8Array) {
  const d = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(d, state);
    return [
      d.getText('body').toString(),
      d.getMap('meta').get('active'),
      d.getText('unrelated').toString(),
    ];
  } finally {
    d.destroy();
  }
}
test('949 · the initial numbering lets an unrelated late note reverse text and change the map winner', () => {
  const { old, all } = nested();
  const before = local(old),
    after = local(all);
  expect(display(before.state)).toEqual(['xy', 'y', '']);
  expect(display(after.state)).toEqual(['yx', 'x', 'p']);
  expect(packet(all[5]!).links.map((e) => e.role)).toEqual(['prior']);
  expect(local(all.slice().reverse()).state).toEqual(after.state);
});
