// @vitest-environment node
import { expect, it } from 'vitest';
import fc from 'fast-check';
import {
  decodePreparationValue as read,
  encodePreparationValue as write,
} from '../src/crdt/preparationValue';

it('accepts the exact encoded value, preserves BOM and returns detached byte strings', () => {
  fc.assert(
    fc.property(fc.jsonValue(), (value) => {
      // The local grammar accepts safe integers only.
      const normalize = (v: unknown): unknown =>
        typeof v === 'number'
          ? 23
          : Array.isArray(v)
            ? v.map(normalize)
            : v && typeof v === 'object'
              ? Object.fromEntries(Object.entries(v).map(([k, x]) => ['key-' + k, normalize(x)]))
              : v;
      const source = [normalize(value), '\ufeff🦦', undefined, new Uint8Array([0, 1, 127, 255])];
      const payload = write(source);
      expect(write(read(payload))).toEqual(payload);
      const decoded = read(payload);
      payload.fill(0);
      expect(decoded).toEqual(source);
    }),
    { seed: 661, numRuns: 256 },
  );
});

it('refuses nonminimal lengths, invalid UTF-8, out-of-span fields and noncanonical numbers', () => {
  const fixtures = [
    [5, 128, 0],
    [6, 128, 0],
    [7, 128, 0],
    [8, 128, 0],
    [8, 1, 128, 0, 0],
    [5, 1, 0x80],
    [5, 2, 0xc0, 0xaf],
    [5, 3, 0xed, 0xa0, 0x80],
    [5, 1],
    [6, 1],
    [7, 1],
    [4, 0, 0, 0, 0, 0, 0, 0],
    [4, 128, 0, 0, 0, 0, 0, 0, 0],
    [7, 128, 128, 128, 128, 0],
  ];
  for (const bad of fixtures) {
    // A longer backing buffer cannot satisfy a read outside the supplied subview.
    const padded = new Uint8Array(bad.length + 12);
    padded.set(bad, 3);
    expect(() => read(padded.subarray(3, 3 + bad.length))).toThrow();
  }
});

it('every accepted single-byte alteration still round trips byte for byte', () => {
  const corpus = [
    null,
    undefined,
    true,
    false,
    1,
    -3,
    Number.MAX_SAFE_INTEGER,
    '',
    '\u0000',
    '\ufeff',
    'a'.repeat(130),
    { a: 1, b: [new Uint8Array([0x80]), null] },
  ];
  for (const original of corpus) {
    const encoded = write(original);
    for (let i = 0; i < encoded.length; i++) {
      for (const value of [0, 1, 7, 127, 128, 255]) {
        const input = encoded.slice();
        input[i] = value;
        let decoded;
        try {
          decoded = read(input);
        } catch {
          continue;
        }
        expect(write(decoded)).toEqual(input);
      }
    }
  }
});
