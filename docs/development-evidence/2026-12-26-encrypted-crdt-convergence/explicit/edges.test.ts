import { test, expect } from 'vitest';
import { erase, letter, authority, row } from './fixtures';
import { Replica } from './replica';

for (const fault of ['offset', 'role', 'slot', 'extra edge'] as const) {
  test(
    'changed ' + fault + ' on a genuine multi-unit deletion refuses the whole transaction',
    () => {
      const a = letter('xy');
      const change = erase([a], 0, 2);
      const ref = change.references[1]!;
      if (fault === 'offset') ref.target.offset = 0;
      if (fault === 'role') ref.role = 'left';
      if (fault === 'slot') ref.slot = '73:0';
      if (fault === 'extra edge') change.references.push(ref);
      const reader = new Replica(authority());
      reader.deliver(row(a));
      reader.deliver(row(change));
      expect(reader.status('C', 1)).toBe('disputed');
      expect(reader.shared().text).toBe('xy');
    },
  );
}
