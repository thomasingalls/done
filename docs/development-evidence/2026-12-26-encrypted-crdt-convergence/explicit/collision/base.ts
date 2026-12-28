import { test, expect } from 'vitest';
import { Y, hasPendingUpdates } from '../../../../../src/crdt/yjs';
import { edit, type Original } from '../original';
import { letter, erase, authority } from '../fixtures';
import { view } from '../replica';
import { event, project } from '../mailbox/facts';

export function basic() {
  const base = letter('ac', 'before');
  const fork = (s: string, id = 73) =>
    edit([base], 'A', id, 'same', (d) => d.getText('body').insert(1, s));
  const left = fork('X'),
    right = fork('Y');
  const remove = erase([base, left], 1);
  return { base, left, right, remove, fork };
}
function raw(ops: Original[]) {
  const d = new Y.Doc({ gc: false });
  try {
    for (const o of ops) Y.applyUpdate(d, o.bytes);
    const t = d.getText('body');
    expect(hasPendingUpdates(d)).toBe(false);
    return { text: t.toString(), deleted: Y.getItem(d.store, Y.createID(73, 2)).deleted };
  } finally {
    d.destroy();
  }
}
test('942 · a pure delete of the restored twin gives a false success without exact evidence', () => {
  const { base, left, right, remove, fork } = basic();
  const lost = raw([base, right, left]);
  expect(lost).toEqual({ text: 'aYc', deleted: false });
  expect(raw([base, left, right]).text).toBe('aXc');
  for (const order of [
    [left, right],
    [right, left],
  ])
    expect(raw([base, ...order, remove])).toEqual({ text: 'ac', deleted: true });
  const seed = event(base);
  expect(
    project(authority(), [seed, event(left, seed), event(right, seed), event(remove)]).text,
  ).toBe('ac');
  const y = fork('Y', 76);
  const expected = view([base, left, y, remove]);
  expect(expected.pending).toBe(false);
  expect(expected.text).toBe('aYc');
  // Same raw delete, distinct logical target.
  const other = erase([base, right], 1);
  expect(other.bytes).toEqual(remove.bytes);
  expect(other.references).not.toEqual(remove.references);
  expect(view([base, left, y, erase([base, y], 1)]).text).toBe('aXc');
});
test('942 · the allocation at session start matters even if history is restored byte-for-byte', () => {
  const { base, left, right, fork } = basic();
  const b = fork('Y', 76);
  expect(view([base, left, b]).text).toBe('aXYc');
  expect(view([base, b, left]).text).toBe('aXYc');
  const old = view([base, left]);
  const d = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(d, old.bytes);
    d.clientID = 73;
    const prior = Y.getState(d.store, 73);
    Y.applyUpdate(d, right.bytes);
    expect(Y.getState(d.store, 73)).toBe(prior);
    expect(d.clientID).toBe(73);
    expect(d.getText('body').toString()).toBe('aXc');
  } finally {
    d.destroy();
  }
});
