import { test, expect } from 'vitest';
import { Y, hasPendingUpdates } from '../../../../../src/crdt/yjs';
import { inspect, type Original } from '../original';
import { packet } from '../retention';
import type { Proposal } from '../multiplayer/exchange';
import { observation } from '../multiplayer/stream';
import { authority } from '../fixtures';
import { basic } from './base';
import { id, key } from './bridge';
import { address, slot, translate, rebuild, type Projection, type Point } from './translate';

export function inverse(v: Projection) {
  const map = new Map<string, Point>();
  for (const [label, r] of v.places)
    for (let offset = 0; offset < r.length; offset++) {
      const k = slot(Y.createID(r.client, r.clock + offset));
      if (map.has(k)) throw Error('aliased');
      map.set(k, { label, offset });
    }
  return map;
}

export function later() {
  const { base, left, right, fork } = basic();
  const siblings = [left, right, ...['Z', 'W', 'Q'].map((c) => fork(c))];
  siblings.sort((a, b) => (key(a) < key(b) ? -1 : 1));
  const old = [base, siblings[1]!, siblings[2]!],
    all = [...old, siblings[0]!];
  return { old, all };
}
export function local(ops: Original[]) {
  return rebuild(authority(), ops.map(packet));
}
function act(state: Uint8Array, op: (t: Y.Text) => void) {
  const d = new Y.Doc({ gc: false }),
    t = d.getText('body'),
    out: Uint8Array[] = [];
  try {
    Y.applyUpdate(d, state);
    if (Y.getState(d.store, 75)) throw Error('writer not fresh');
    d.clientID = 75;
    d.on('update', (b) => out.push(b.slice()));
    d.transact(() => op(t));
    expect(out.length).toBe(1);
    return out[0]!;
  } finally {
    d.destroy();
  }
}
function read(state: Uint8Array, delta: Uint8Array) {
  const d = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(d, state);
    Y.applyUpdate(d, delta);
    if (hasPendingUpdates(d)) throw Error('pending');
    return d.getText('body').toString();
  } finally {
    d.destroy();
  }
}

// The observed set and claims would have to be authenticated together.
// Model one follow-up by C with a new writer, no other C operations.
function issue(old: Original[], work: (t: Y.Text) => void) {
  const source = local(old),
    table = inverse(source),
    bytes = act(source.state, work);
  return {
    basis: old.map(key),
    bytes,
    edges: inspect(bytes).required.map((e) => ({ ...e, ...table.get(e.slot)! })),
  };
}
function receive(edit: ReturnType<typeof issue>, available: Proposal[]) {
  const auth = authority(),
    index = new Map(available.map((o) => [observation(o).label, o]));
  const then = rebuild(
    auth,
    edit.basis.map((k) => {
      const p = index.get(k);
      if (!p) throw Error('missing basis');
      return p;
    }),
  );
  const now = rebuild(auth, available),
    { required, made } = inspect(edit.bytes);
  if (required.length !== edit.edges.length) throw Error('edge count');
  const targets = new Map<string, Y.ID>();
  for (const [i, e] of required.entries()) {
    const ref = edit.edges[i]!;
    if (e.role !== ref.role || e.slot !== ref.slot || slot(address(then.places, ref)) !== e.slot)
      throw Error('wrong basis');
    targets.set(e.slot, address(now.places, ref));
  }
  if (
    [...made.keys()].some((k, i) => k !== '75:' + i) ||
    [...then.places.values(), ...now.places.values()].some((r) => r.client >= 75)
  )
    throw Error('outside fresh final writer fixture');
  return translate(
    edit.bytes,
    made.size ? { client: 75, clock: 0, length: made.size } : undefined,
    (k) => targets.get(k)!,
  );
}

test('945 · a late third branch silently redirects raw deletes and anchors but a checked earlier basis does not', () => {
  const { old, all } = later(),
    before = local(old),
    after = local(all),
    target = old[1]!;
  expect(id(before, target)).toBe(id(after, all[3]!));
  expect(id(after, target)).not.toBe(id(before, target));
  const erase = issue(old, (t) => t.delete(1, 1));
  const targetChar = before.text[1]!;
  expect(read(after.state, erase.bytes)).toBe(before.text);
  expect(read(after.state, erase.bytes)).toContain(targetChar);
  for (const kind of ['erase', 'insert', 'both']) {
    const perform = (t: Y.Text, at: number) => {
      if (kind === 'erase') t.delete(at, 1);
      if (kind === 'insert') t.insert(at + 1, '!');
      if (kind === 'both') t.delete(at, 2);
    };
    const proposal = issue(old, (t) => perform(t, 1));
    const native = act(after.state, (t) => perform(t, after.text.indexOf(targetChar)));
    expect(proposal.bytes).not.toEqual(native);
    for (const set of [all, [...all].reverse()]) {
      const delta = receive(proposal, set.map(packet));
      expect(delta).toEqual(native);
      expect(read(after.state, delta)).toBe(read(after.state, native));
    }
  }
});
test('945 · reject substitution and missing evidence instead of resolving against the latest numeric table', () => {
  const { old, all } = later(),
    edit = issue(old, (t) => t.delete(1, 1));
  expect(() => receive({ ...edit, basis: all.map(key) }, all.map(packet))).toThrow('wrong basis');
  expect(() => receive(edit, [all[0]!, all[1]!, all[3]!].map(packet))).toThrow('missing basis');
  edit.edges[0]!.label = key(old[2]!);
  expect(() => receive(edit, all.map(packet))).toThrow('wrong basis');
});
