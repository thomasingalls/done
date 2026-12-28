import { expect, test } from 'vitest';
import { Y } from '../../../../src/crdt/yjs';
import {
  decodeIdentityFrame as decode,
  identityOverlap as overlap,
} from '../../../../src/crdt/identityCoverage';
import { weigh } from '../hold/weigh.mjs';
import { authority, erase, letter, row } from './fixtures';
import { edit, type Original } from './original';
import { Replica, view, type Receipt } from './replica';

// A conservative presentation for the experiment only. Expose the common
// view independently. Retain the whole offline branch until every original
// is known to have been admitted, without reapplying local commands.
function projection(reader: Replica) {
  const local = reader.localCopy();
  const separate = local.shared.includes(false);
  const showing = separate ? local : reader.shared();
  return { separate, text: showing.text, pending: showing.pending };
}

// Compare with the phase 889 experimental rule. The creator's own position
// is reference evidence only. It does not get replayed into the private draft.
function readingOrder(local: Original, accepted: Original, del: Original) {
  const evidence = [
    { publisher: 'A', position: 1, updates: [accepted.bytes], reference: true, own: true },
    { publisher: 'C', position: 1, updates: [del.bytes] },
  ];
  const result = weigh({ Y, decode, overlap }, [local.bytes], evidence, {
    hidden: new Set(['73:0', '73:1']),
  });
  return view(result.held.length ? [local] : [local, del]).text;
}

test('independent identical typing survives while a genuinely accepted copy follows the deletion', () => {
  const accepted = letter('B!', 'original');
  const sibling = letter('B!', 'independent');
  const deletion = erase([accepted]);
  expect(sibling.bytes).toEqual(accepted.bytes);
  expect(readingOrder(sibling, accepted, deletion)).toBe('!');
  expect(readingOrder(accepted, accepted, deletion)).toBe('!');
  for (const local of [accepted, sibling]) {
    for (const order of [
      [row(deletion), row(accepted)],
      [row(accepted), row(deletion)],
    ]) {
      const reader = new Replica(authority(), [local]);
      reader.deliver(order[0]!);
      expect(projection(reader).text).toBe('B!');
      reader.deliver(order[1]!);
      const lostReply = local === accepted;
      expect(projection(reader)).toEqual({
        separate: !lostReply,
        text: lostReply ? '!' : 'B!',
        pending: false,
      });
      expect(reader.shared().text).toBe('!');
      expect(reader.shared().streams.map((s) => s.through)).toEqual([1, 0, 1]);
      // Reconstruct from copied observations alone. No disk or protocol step.
      const copy = reader.localCopy();
      const again = new Replica(authority(), copy.originals);
      for (const stream of reader.shared().streams)
        for (const entry of stream.rows) again.deliver(entry.receipt);
      expect(again.shared()).toEqual(reader.shared());
      expect(projection(again)).toEqual(projection(reader));
      expect(again.localCopy()).toEqual(copy);
    }
  }
});

test('sibling spent the position on another writer, unrelated accepted content continues', () => {
  const grants = authority();
  const prepared = letter('B!');
  const other = letter('B!', 'restored', 'A', 76);
  const invisible = letter('A', 'absent');
  const local = edit([prepared], 'A', 73, 'continuation', (d) => d.getText('body').insert(2, '?'));
  const reader = new Replica(grants, [prepared, local]);
  const del = erase([invisible]);
  expect(readingOrder(prepared, other, del)).toBe('B!');
  for (const event of [row(del), row(other), row(letter('Z', 'independent', 'B', 74))])
    reader.deliver(event);
  expect(reader.status('C', 1)).toBe('waiting-evidence');
  expect(reader.status('B', 1)).toBe('admitted');
  expect(reader.localCopy().shared).toEqual([false, false]);
  expect(projection(reader)).toEqual({ separate: true, text: 'B!?', pending: false });
  expect(reader.shared().pending).toBe(false);
  expect(reader.shared().text).toBe('ZB!');
  // Even when the local insertion later reaches A's signed prefix, C's
  // earlier unseen target is not suddenly this insertion.
  reader.deliver(row(prepared, 2));
  expect(reader.status('C', 1)).toBe('disputed');
  expect(reader.localCopy().shared).toEqual([true, false]);
  expect(projection(reader).text).toBe('B!?');
  reader.deliver(row(local, 3));
  expect(projection(reader).separate).toBe(false);
  expect(reader.shared().text).toContain('B!?');
});

test('an atomic mixed edit never applies the convenient half', () => {
  const a = letter('A'),
    b = letter('B');
  const replace = edit([b], 'C', 75, 'replace', (d) => {
    const t = d.getText('body');
    t.delete(0, 1);
    t.insert(0, 'C');
  });
  const reader = new Replica(authority(), [b, replace]);
  reader.deliver(row(replace));
  expect(reader.shared().effects).toBe(0);
  reader.deliver(row(a));
  expect(reader.status('C', 1)).toBe('disputed');
  expect(reader.shared().text).toBe('A');
  expect(reader.shared().creations.map(([slot]) => slot)).toEqual(['73:0']);
  expect(projection(reader).text).toBe('C');
});

function reversedAndForward(rows: Receipt[]) {
  const readers = [new Replica(authority()), new Replica(authority())];
  for (const [i, r] of readers.entries()) {
    for (const entry of i ? rows : [...rows].reverse()) r.deliver(entry);
  }
  expect(readers[0]!.shared()).toEqual(readers[1]!.shared());
  return readers[0]!;
}

test('phase 884 letters remain distinct even after both originals delete their own content', () => {
  const gone = (s: string) =>
    edit([], 'A', 73, 'restore', (d) => {
      const t = d.getText('body');
      t.insert(0, s);
      t.delete(0, 1);
    });
  const a = gone('A'),
    c = gone('C');
  const reader = reversedAndForward([row(a), row(c, 2), row(letter('A'), 3)]);
  expect(reader.shared().text).toBe('');
  expect(reader.status('A', 1)).toBe('admitted');
  expect(reader.status('A', 2)).toBe('disputed');
  expect(reader.status('A', 3)).toBe('waiting-position');
  expect(reader.shared().creations[0]![1].source).toEqual(a);
  expect(reader.shared().streams[0]!.rows[1]!.receipt.source).toEqual(c);
});

test('phase 884 split emoji retains the pre-split observation even when Yjs state agrees', () => {
  const x = letter('😀'),
    y = letter('😁');
  const first = (event: Original) =>
    edit([event], 'A', 73, 'half', (d) => d.getText('body').delete(0, 1));
  const other = erase([y, first(y)]);
  const good = erase([x, first(x)]);
  expect(other.bytes).toEqual(good.bytes);
  expect(view([x, first(x)])).toEqual(view([y, first(y)]));
  for (const del of [good, other]) {
    const reader = reversedAndForward([row(x), row(first(x), 2), row(y, 3), row(del)]);
    expect(reader.status('A', 3)).toBe('disputed');
    expect(reader.status('C', 1)).toBe(del === good ? 'admitted' : 'disputed');
    expect(reader.shared().text).toBe(del === good ? '' : '�');
  }
});
