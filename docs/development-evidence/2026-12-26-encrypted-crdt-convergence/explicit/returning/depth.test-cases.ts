import { expect, test } from 'vitest';
import { letter, erase, row } from '../fixtures';
import { edit, type Original } from '../original';
import { Replica, type Receipt } from '../replica';
import { cut, probe, localStatus, packet, type Cut } from '../retention';
import { setup, type Keys } from './lab';
import { append, certify, claims, extension, recover } from './witness';
import { afterAbsence } from './history';

function replay(keys: Keys, rows: Receipt[], source: Original, position = 1) {
  const ref = new Replica(keys.grant);
  for (const r of rows) ref.deliver(r);
  ref.deliver(row(source, position));
  expect(ref.status(source.publisher, position)).toBe('admitted');
  return ref.shared().bytes;
}

function checked(c: Cut | string) {
  if (typeof c === 'string') throw Error(c);
  return c;
}

test('older deletions use only evidence available at disconnection plus an optional later extension', async () => {
  for (const n of [4, 16, 64]) {
    const keys = await setup(true);
    const { anchor, rows, log, carried } = await afterAbsence(keys, undefined, n);
    expect(carried).toEqual(log[0]!.witness);
    expect(anchor.checkpoint.streams.get('A')!.entries).toHaveLength(0);
    let unassisted = 0,
      single = 0,
      alone = 0,
      bridged = 0,
      bytes = 0,
      max = 0;
    const stampLengths = new Set<number>();
    for (let i = 0; i < n; i++) {
      // Each query is independent. The returning writer has only the prefix
      // through its target at edit time and cannot see any later position.
      const prefix = rows.slice(0, i + 1).map((r) => r.source);
      const editHere = edit(prefix, 'C', 75, 'del' + i, (d) =>
        d.getText(i ? 'text' + i : 'body').delete(0, 1),
      );
      const query = packet(editHere);
      expect(query.links).toHaveLength(1);
      const oracle = replay(keys, rows, editHere);
      const ask = (c: Cut) => probe(keys.grant, c, 'C', 1, query);
      const w = structuredClone(log[i]!.witness);
      stampLengths.add(w.stamp.byteLength);
      const result = ask(anchor.checkpoint);
      if (result === 'unresolved') unassisted++;
      const signed = await recover(anchor, w, 'single-history');
      expect(ask(checked(signed))).toEqual(oracle);
      single++;
      const solo = await recover(anchor, w, 'anchored');
      if (i === n - 1) {
        expect(ask(checked(solo))).toEqual(oracle);
        alone++;
      } else expect(solo).toBe('needs-extension');
      const more = extension(anchor.authority, log, w);
      expect(more.length).toBe(n - i - 1);
      const cost = more.reduce((s, d) => s + Buffer.from(d, 'hex').byteLength, 0);
      bytes += cost;
      max = Math.max(max, cost);
      const proven = checked(await recover(anchor, w, 'anchored', more));
      expect(ask(proven)).toEqual(oracle);
      expect(proven.through).toEqual(anchor.checkpoint.through);
      bridged++;
    }
    expect([unassisted, single, alone, bridged]).toEqual([n, n, 1, n]);
    expect([max, bytes / n]).toEqual([32 * (n - 1), 16 * (n - 1)]);
    const bad = extension(anchor.authority, log, carried);
    expect(await recover(anchor, carried, 'anchored', bad.slice(1))).toBe('needs-extension');
    expect(await recover(anchor, carried, 'anchored', bad.reverse())).toBe('unlinked');
    console.log({
      n,
      unresolved: unassisted,
      single,
      alone,
      bridged,
      max,
      mean: bytes / n,
      stampBytes: [...stampLengths],
    });
  }
}, 30000);

async function fixture(rows: Receipt[]) {
  const keys = await setup(true);
  const log = await append(keys, [], rows, claims(keys, rows));
  const anchor = await certify(keys, rows, log);
  async function restore(i: number, c = anchor.checkpoint) {
    const w = log[i]!.witness;
    return checked(
      await recover(
        { ...anchor, checkpoint: c },
        w,
        'anchored',
        extension(anchor.authority, log, w),
      ),
    );
  }
  return { anchor, keys, restore };
}

test('one known target cannot release half a multi-source deletion', async () => {
  const a = letter('xy', 'left');
  const b = edit([a], 'B', 74, 'right', (d) => d.getText('body').insert(2, 'z'));
  const rows = [row(a), row(b)];
  const { anchor, keys, restore } = await fixture(rows);
  const both = erase([a, b], 1, 2);
  const query = packet(both);
  expect(query.links.map((e) => e.offset)).toEqual(expect.arrayContaining([0, 1]));
  const ask = (c: Cut) => probe(keys.grant, c, 'C', 1, query);
  const base = structuredClone(anchor);
  for (const [first, second] of [
    [0, 1],
    [1, 0],
  ] as const) {
    const some = await restore(first);
    expect(ask(some)).toBe('unresolved');
    const complete = await restore(second, some);
    expect(ask(complete)).toEqual(replay(keys, rows, both));
    const broken = structuredClone(query);
    broken.links[0]!.offset++;
    expect(probe(keys.grant, complete, 'C', 1, broken)).toBe('disputed');
  }
  expect(anchor).toEqual(base);
});

test('a later child proves its exact ancestry even after the reader forgets the parent', async () => {
  const left = letter('x', 'first'),
    right = letter('x', 'twin');
  const child = (root: Original) =>
    edit([root], 'B', 74, 'child', (d) => d.getText('body').insert(1, '!'));
  const b = child(left),
    twin = child(right);
  expect(b.bytes).toEqual(twin.bytes);
  const rows = [row(left), row(b)];
  const { keys, restore } = await fixture(rows);
  const c = await restore(1);
  expect(c.streams.get('A')!.entries).toHaveLength(0);
  const del = erase([left, b], 1),
    wrong = erase([right, twin], 1);
  expect(del.bytes).toEqual(wrong.bytes);
  expect(probe(keys.grant, c, 'C', 1, packet(del))).toEqual(replay(keys, rows, del));
  expect(probe(keys.grant, c, 'C', 1, packet(wrong))).toBe('disputed');
});

test('lost reply, unoffered target and positively identified repeat stay distinct', async () => {
  const accepted = letter('x', 'accepted'),
    sibling = letter('x', 'new-offline');
  const { anchor, keys, restore } = await fixture([row(accepted)]);
  const noProof = anchor.checkpoint;
  for (const source of [accepted, sibling]) {
    expect(localStatus(noProof, packet(source))).toBe('unresolved');
    expect(probe(keys.grant, noProof, 'A', 2, packet(source))).toBe('unresolved');
  }
  // The author has no reply. A second party that kept it can help.
  const back = await restore(0);
  expect(probe(keys.grant, back, 'A', 2, packet(accepted))).toBe('repeat');
  expect(probe(keys.grant, back, 'A', 2, packet(sibling))).toBe('disputed');
  expect(localStatus(back, packet(sibling))).toBe('separate');
  const empty = cut(keys.grant, [], 0);
  expect(probe(keys.grant, empty, 'C', 1, packet(erase([sibling])))).toBe('waiting-evidence');
  expect(empty.through.get('A')).toBe(0);
});

test('an old delete can be proved present without proving a different delete is new', async () => {
  const a = letter('xy', 'target'),
    first = erase([a]);
  const later = edit([a, first], 'C', 75, 'later', (d) => d.getText('body').insert(1, '!'));
  const rows = [row(a), row(first), row(later, 2)];
  const { anchor, keys, restore } = await fixture(rows);
  const fresh = edit([a, first, later], 'C', 75, 'delete-again', (d) =>
    d.getText('body').delete(0, 1),
  );
  const all = cut(keys.grant, rows, Infinity);
  const ask = (c: Cut, src: Original) => probe(keys.grant, c, 'C', 3, packet(src));
  expect(ask(anchor.checkpoint, first)).toBe('unresolved');
  const withTarget = await restore(0);
  expect(ask(withTarget, first)).toBe('unresolved');
  const withRepeat = await restore(1, withTarget);
  expect(ask(withRepeat, first)).toBe('repeat');
  expect(ask(all, first)).toBe('repeat');
  expect(ask(withRepeat, fresh)).toBe('unresolved');
  expect(ask(all, fresh)).toEqual(replay(keys, rows, fresh, 3));
});

test('63 uploads by another credential do not move the named creation further from its own head', async () => {
  const keys = await setup(true);
  const a = letter('A', 'accepted');
  const initial = [row(a)];
  const early = await append(keys, [], initial, claims(keys, initial));
  const proof = structuredClone(early[0]!.witness);
  const del = erase([a]);
  const tail: Receipt[] = [];
  for (let i = 1; i <= 63; i++) {
    const event = edit(
      tail.map((r) => r.source),
      'B',
      74,
      'independent' + i,
      (d) => d.getText('text' + i).insert(0, 'x'),
    );
    tail.push(row(event, i));
  }
  const rows = [...initial, ...tail];
  const later = await append(keys, early, tail, claims(keys, rows).slice(1));
  const anchor = await certify(keys, rows, later);
  expect(anchor.checkpoint.through.get('A')).toBe(1);
  expect(anchor.checkpoint.through.get('B')).toBe(63);
  const known = checked(await recover(anchor, proof, 'anchored'));
  expect(probe(keys.grant, known, 'C', 1, packet(del))).toEqual(replay(keys, rows, del));
  const rogue = letter('A', 'accepted', 'C', 73);
  expect(probe(keys.grant, known, 'C', 1, packet(rogue))).toBe('disputed');
  expect(probe(keys.grant, known, 'C', 2, packet(del))).toBe('waiting-position');
}, 30000);
