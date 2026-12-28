import { test, expect } from 'vitest';
import { hash } from '../mailbox/facts';
import { make, replay, render, type Atom } from './graph';

export const bytes = (value: unknown) => new TextEncoder().encode(JSON.stringify(value));
export const cryptoKeys = () => crypto.subtle.generateKey('Ed25519', false, ['sign', 'verify']);
export const voters = ['R', 'S', 'T', 'U'];
export type Roster = Map<string, CryptoKey>;
export async function committee(ids = voters) {
  const pairs = new Map(
    await Promise.all(ids.map(async (id) => [id, await cryptoKeys()] as const)),
  );
  const publicKeys: Roster = new Map([...pairs].map(([id, k]) => [id, k.publicKey]));
  return {
    publicKeys,
    async sign(id: string, value: unknown) {
      const signature = await crypto.subtle.sign(
        'Ed25519',
        pairs.get(id)!.privateKey,
        bytes(value),
      );
      return { id, signature };
    },
  };
}
export type Vote = { id: string; signature: ArrayBuffer };
export async function certified(known: Roster, value: unknown, votes: Vote[]) {
  if (known.size !== 4) throw Error('roster');
  const valid = new Set<string>();
  for (const { id, signature } of votes) {
    const key = known.get(id);
    if (key && (await crypto.subtle.verify('Ed25519', key, signature, bytes(value)))) valid.add(id);
  }
  return valid.size >= 3;
}
export function close(parent: string, items: Atom[]) {
  const r = replay(items);
  if (r.no.size || r.waiting.size) throw Error('incomplete');
  return ['trial', 'close', parent, [...r.ok.keys()].sort()];
}
test('3 · one stable decision per parent under an explicit voting assumption', async () => {
  const w = await committee();
  const n = make('A', 'base', ['node', 'doc']),
    x = make('A', 'offline', ['put', n.id, '', 'x']);
  const full = close('G', [n, x]),
    smaller = close('G', [n]);
  expect(hash(full)).not.toBe(hash(smaller));
  expect(() => close('G', [x])).toThrow('incomplete');
  const votes = await Promise.all(voters.map((id) => w.sign(id, full)));
  expect(await certified(w.publicKeys, full, votes.slice(1))).toBe(true);
  expect(await certified(w.publicKeys, full, [votes[0]!, votes[0]!, votes[1]!])).toBe(false);
  expect(await certified(w.publicKeys, smaller, votes)).toBe(false);
  expect(await certified(w.publicKeys, close('other', [n, x]), votes)).toBe(false);
  let blocked = 0,
    either = 0,
    both = 0;
  // Each signer either signs neither, left, right, or both. Model restoration as double signing.
  for (let mask = 0; mask < 256; mask++) {
    const signed = voters.map((_, i) => (mask >> (2 * i)) & 3);
    const l = signed.filter((m) => m & 1).length >= 3,
      r = signed.filter((m) => m & 2).length >= 3;
    if (l && r) {
      both++;
      expect(signed.filter((m) => m === 3).length).toBeGreaterThanOrEqual(2);
    } else if (l || r) either++;
    else blocked++;
  }
  expect([blocked, either, both]).toEqual([121, 110, 25]);
  const competing = await Promise.all(['R', 'S', 'U'].map((id) => w.sign(id, smaller)));
  expect(await certified(w.publicKeys, full, votes.slice(0, 3))).toBe(true);
  expect(await certified(w.publicKeys, smaller, competing)).toBe(true);
  // A closed generation cannot include a late operation. The private document still can.
  expect(render(replay([n]).ok).get(n.id)).toBe('');
  expect(render(replay([x, n]).ok).get(n.id)).toBe('x');
});
