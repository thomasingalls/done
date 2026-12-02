// @vitest-environment node
import { expect, it } from 'vitest';
import { sameRetentionInventory, type RetentionInventory } from '../src/crdt/localRetentionPlan';

// The previous physical evidence comparator, independent of the production key-set check.
function reference(a: unknown, b: unknown): boolean {
  if (a === b) return true;
  if (a instanceof Uint8Array || b instanceof Uint8Array)
    return (
      a instanceof Uint8Array &&
      b instanceof Uint8Array &&
      a.length === b.length &&
      a.every((byte, i) => byte === b[i])
    );
  if (Array.isArray(a) || Array.isArray(b))
    return (
      Array.isArray(a) &&
      Array.isArray(b) &&
      a.length === b.length &&
      a.every((value, i) => reference(value, b[i]))
    );
  if (
    !a ||
    !b ||
    typeof a !== 'object' ||
    typeof b !== 'object' ||
    Object.getPrototypeOf(a) !== Object.prototype ||
    Object.getPrototypeOf(b) !== Object.prototype
  )
    return false;
  const keys = Object.keys(a).sort();
  return (
    reference(keys, Object.keys(b).sort()) &&
    keys.every((k) =>
      reference((a as Record<string, unknown>)[k], (b as Record<string, unknown>)[k]),
    )
  );
}

it('the exact key and byte comparison agrees with the sorted-key reference', () => {
  const values: unknown[] = [
    undefined,
    null,
    {},
    { x: undefined },
    { y: undefined },
    { v: 1, n: [0, 1] },
    { n: [0, 1], v: 1 },
    { v: 1, n: [0, 1], extra: true },
    { ct: Uint8Array.of(0, 1, 2) },
    { ct: Uint8Array.of(0, 1, 3) },
    Object.defineProperty({ y: undefined }, 'x', { value: undefined, enumerable: false }),
  ];
  for (let i = 0; i < 32; i++) {
    const bytes = Uint8Array.of(i, 0, 255 - i);
    values.push(
      ...[
        { seq: i, nonce: bytes, ct: bytes.slice() },
        { ct: bytes.slice(), nonce: bytes, seq: i },
      ],
    );
  }
  const inventory = (value: unknown): RetentionInventory => ({
    rows: [{ store: 'content', key: 1, value }],
    metadata: [],
  });
  for (const a of values)
    for (const b of values)
      expect(sameRetentionInventory(inventory(a), inventory(b))).toBe(reference(a, b));
});
