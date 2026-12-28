import './returning/first.test-cases';
import './returning/depth.test-cases';
import { expect, test } from 'vitest';
import { encodeEnvelopeBody } from '../../../../account-protocol/envelope';
import { edit } from './original';
import { letter, row, erase } from './fixtures';
import { packet } from './retention';
import { setup, control } from './returning/lab';

test('a verified position and opened current body cannot assign an independent occurrence or ancestry', async () => {
  for (const multi of [false, true]) {
    const keys = await setup(multi);
    const a = letter('A', 'one'),
      twin = letter('A', 'two'),
      other = letter('B', 'one');
    const child = (root: typeof a) =>
      edit([root], 'C', 75, 'child', (d) => d.getText('body').insert(1, '!'));
    for (const [first, second] of [
      [a, twin],
      [child(a), child(other)],
      [erase([a]), erase([other])],
    ] as const) {
      expect(packet(first)).not.toEqual(packet(second));
      const body = await control(keys, row(first));
      // One actual accepted envelope. No reuse of an encryption nonce and
      // no assumption that two seals would have the same digest or signature.
      const alternative = { ...body, updates: [new Uint8Array(second.bytes)] };
      expect(encodeEnvelopeBody(body)).toEqual(encodeEnvelopeBody(alternative));
    }
  }
});
