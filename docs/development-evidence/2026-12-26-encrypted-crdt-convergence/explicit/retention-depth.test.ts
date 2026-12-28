import { expect, test } from 'vitest';
import { authority, erase, letter, row } from './fixtures';
import { edit, type Original } from './original';
import { Replica } from './replica';
import { cut, localStatus, packet, probe } from './retention';

const auth = authority();

// A second writer of A supplies independent, identical padding in both
// histories. Keep its references linear by inserting at a fresh root per
// transaction. The writer order still forces all its prior clocks.
function pad(n: number) {
  const events: Original[] = [];
  for (let i = 1; i < n; i++)
    events.push(
      edit(events, 'A', 76, 'step' + i, (d) => {
        d.getText('text' + i).insert(0, 'x');
      }),
    );
  return events;
}

test('vary how far back a direct deletion reaches, keeping the suffix identical', () => {
  for (const n of [4, 16, 64]) {
    const first = letter('A', 'accepted'),
      sibling = letter('A', 'unoffered');
    const suffix = pad(n);
    const base = [first, ...suffix];
    const rows = base.map((s, i) => row(s, i + 1));
    const other = [row(sibling), ...rows.slice(1)];
    const original = packet(first);
    const earlier = packet(erase([first]));
    const outcomes = [rows, other].map((history) => {
      const ref = new Replica(auth);
      for (const r of history) ref.deliver(r);
      ref.deliver(row(erase([first])));
      return ref.status('C', 1);
    });
    expect(outcomes).toEqual(['admitted', 'disputed']);
    const queries = base.map((_, i) => {
      const proposal = edit(base, 'C', 75, 'erase' + i, (d) =>
        d.getText(i ? 'text' + i : 'body').delete(0, 1),
      );
      const full = new Replica(auth);
      for (const r of rows) full.deliver(r);
      full.deliver(row(proposal));
      expect(full.status('C', 1)).toBe('admitted');
      return { deletion: packet(proposal), bytes: full.shared().bytes };
    });

    for (const keep of [1, 4, 16, Infinity]) {
      const one = cut(auth, rows, keep);
      const two = cut(auth, other, keep);
      const count = Math.min(n, keep);
      const entries = one.streams.get('A')!.entries;
      expect(entries.length).toBe(count);
      if (keep < n) {
        expect(one).toEqual(two);
        for (const candidate of [one, two]) {
          expect(probe(auth, candidate, 'C', 1, earlier)).toBe('unresolved');
          expect(localStatus(candidate, original)).toBe('unresolved');
        }
      } else {
        expect(one).not.toEqual(two);
        expect(probe(auth, two, 'C', 1, earlier)).toBe('disputed');
        expect(localStatus(one, original)).toBe('shared');
        expect(localStatus(two, original)).toBe('separate');
      }
      let accepted = 0;
      for (const [i, { deletion, bytes }] of queries.entries()) {
        const result = probe(auth, one, 'C', 1, deletion);
        if (i < n - count) expect(result).toBe('unresolved');
        else {
          expect(result).toEqual(bytes);
          accepted++;
        }
      }
      const labelBytes = entries.reduce(
        (total, e) => total + Buffer.from(e.label, 'hex').length,
        0,
      );
      expect([accepted, labelBytes]).toEqual([count, 32 * count]);
      console.log(
        [n, String(keep), one.bytes.length, labelBytes, accepted, n - accepted].join(' | '),
      );
    }
  }
}, 30000);
