import { expect, test } from 'vitest';
import { cut, probe, localStatus, packet } from '../retention';
import { letter, row, erase } from '../fixtures';
import { Replica } from '../replica';
import { append, certify, claims, extension, recover, type Witness } from './witness';
import { setup } from './lab';
import { afterAbsence } from './history';

test('returning offline deletion with frozen evidence, two principal configurations', async () => {
  for (const multi of [false, true]) {
    const keys = await setup(multi);
    const first = letter('A', 'accepted'),
      sibling = letter('A', 'restored');
    // C may go offline with either view. Its request is frozen before A advances.
    const genuine = erase([first]),
      wrong = erase([sibling]);
    expect(genuine.bytes).toEqual(wrong.bytes);
    const requests = [genuine, wrong].map(packet);
    const { anchor, carried, log, rows } = await afterAbsence(keys, row(first));
    const old = structuredClone(anchor);
    const ask = (c: typeof anchor.checkpoint) =>
      requests.map((p) => probe(anchor.grant, c, 'C', 1, p));
    expect(ask(anchor.checkpoint)).toEqual(['unresolved', 'unresolved']);
    expect(await recover(anchor, carried, 'anchored')).toBe('needs-extension');
    const helper = extension(anchor.authority, log, carried);
    for (const mode of ['single-history', 'anchored'] as const) {
      const restored = await recover(anchor, carried, mode, mode === 'anchored' ? helper : []);
      if (typeof restored === 'string') throw Error(restored);
      const ref = new Replica(anchor.grant, [sibling]);
      for (const r of rows) ref.deliver(r);
      ref.deliver(row(genuine));
      expect(ask(restored)).toEqual([ref.shared().bytes, 'disputed']);
      expect(localStatus(restored, packet(first))).toBe('shared');
      expect(localStatus(restored, packet(sibling))).toBe('separate');
      expect(ref.localCopy().text).toBe('A');
      expect(ref.localCopy().shared).toEqual([false]);
    }
    expect(anchor).toEqual(old);
  }
});

test('different valid histories at one publisher position defeat receipt-only membership', async () => {
  const keys = await setup(true);
  const a = letter('A', 'first'),
    b = letter('A', 'restored');
  // Deliberately break the single-history premise. Same signing key in both worlds.
  const left = await afterAbsence(keys, row(a)),
    right = await afterAbsence(keys, row(b));
  const del = packet(erase([a]));
  const query = (c: typeof left.anchor.checkpoint) => probe(keys.grant, c, 'C', 1, del);
  expect(left.anchor.checkpoint).toEqual(right.anchor.checkpoint);
  expect(query(cut(keys.grant, right.rows, Infinity))).toBe('disputed');
  const mistaken = await recover(right.anchor, left.carried, 'single-history');
  if (typeof mistaken === 'string') throw Error(mistaken);
  expect(query(mistaken)).toBeInstanceOf(Uint8Array);
  for (const log of [left.log, right.log]) {
    const later = extension(keys.authority, log, left.carried);
    expect(await recover(right.anchor, left.carried, 'anchored', later)).toBe('unlinked');
  }
  const linked = await recover(
    right.anchor,
    right.carried,
    'anchored',
    extension(keys.authority, right.log, right.carried),
  );
  if (typeof linked === 'string') throw Error(linked);
  expect(query(linked)).toBe('disputed');
});

test('receipt failure is not proof of a competing creation and cannot halt another device', async () => {
  const keys = await setup(true);
  const { anchor, carried, log } = await afterAbsence(keys);
  const tail = extension(keys.authority, log, carried);
  const edits: ((w: Witness) => void)[] = [
    (w) => {
      w.entry.label = '11'.repeat(32);
    },
    (w) => {
      w.entry.span!.start++;
    },
    (w) => {
      w.entry.span!.length++;
    },
    (w) => {
      w.entry.span!.writer = 76;
    },
    (w) => {
      w.salt = '22'.repeat(32);
    },
    (w) => {
      w.cipher = '33'.repeat(32);
    },
    (w) => {
      w.previous = '44'.repeat(32);
    },
    (w) => {
      w.stamp.fill(0);
    },
    (w) => {
      w.position = 2;
    },
  ];
  for (const change of edits) {
    const bad = structuredClone(carried);
    change(bad);
    expect(await recover(anchor, bad, 'anchored', tail)).toBe('invalid');
  }
  const foreign = await setup(true);
  expect(
    await recover({ ...anchor, authority: foreign.authority }, carried, 'anchored', tail),
  ).toBe('invalid');
  expect(await recover(anchor, { ...carried, publisher: 'B' }, 'anchored', tail)).toBe(
    'outside-cut',
  );
  expect(await recover(anchor, { ...carried, position: 3 }, 'anchored', tail)).toBe('outside-cut');
  expect(await recover(anchor, carried, 'anchored', ['00'.repeat(32)])).toBe('unlinked');
  const request = packet(erase([letter('A', 'accepted')]));
  expect(probe(keys.grant, anchor.checkpoint, 'C', 1, request)).toBe('unresolved');
  const unrelated = letter('z', 'other', 'B', 74);
  expect(probe(keys.grant, anchor.checkpoint, 'B', 1, packet(unrelated))).toBeInstanceOf(
    Uint8Array,
  );
  expect(anchor.checkpoint.streams.get('A')!.entries).toHaveLength(0);
});

test('even genuine signing cannot certify an opening at odds with independent replay', async () => {
  const keys = await setup(true);
  const one = [row(letter('A', 'first'))],
    two = [row(letter('A', 'second'))];
  const bad = await append(keys, [], one, claims(keys, two));
  await expect(certify(keys, one, bad)).rejects.toThrow('unjustified opening');
  await expect(certify(keys, one, [])).rejects.toThrow('missing row');
  const twoRows = [...one, row(letter('B', 'competing', 'B'))];
  expect(() => claims(keys, twoRows)).toThrow('incomplete cut');
});
test('the origin must bind the meaning too, and an alternative at the retained tip cannot replace it', async () => {
  const keys = await setup(true);
  const old = await afterAbsence(keys, row(letter('A', 'first')), 1);
  const other = await afterAbsence(keys, row(letter('A', 'twin')), 1);
  for (const mode of ['anchored', 'single-history'] as const) {
    expect(await recover(old.anchor, other.carried, mode)).toBe('unlinked');
  }
  const edited = structuredClone(old.log);
  edited[0]!.origin.set(other.log[0]!.origin);
  await expect(certify(keys, old.rows, edited)).rejects.toThrow('origin signature');
});
