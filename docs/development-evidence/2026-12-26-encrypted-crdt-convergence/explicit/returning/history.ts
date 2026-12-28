import { type Keys } from './lab';
import { append, claims, certify } from './witness';
import { letter, row } from '../fixtures';
import { edit } from '../original';
import type { Receipt } from '../replica';

export async function afterAbsence(keys: Keys, first = row(letter('A', 'accepted')), n = 2) {
  const prefix = [first];
  const initial = await append(keys, [], prefix, claims(keys, prefix));
  const carried = structuredClone(initial[0]!.witness);
  const tail: Receipt[] = [];
  for (let i = 1; i < n; i++) {
    const source = edit(
      tail.map((r) => r.source),
      'A',
      76,
      'step' + i,
      (d) => d.getText('text' + i).insert(0, 'x'),
    );
    tail.push(row(source, i + 1));
  }
  const rows = [first, ...tail];
  const log = await append(keys, initial, tail, claims(keys, rows).slice(1));
  const anchor = await certify(keys, rows, log);
  return { anchor, rows, log, carried };
}
