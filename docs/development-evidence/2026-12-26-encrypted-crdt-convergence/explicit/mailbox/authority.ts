import { test, expect } from 'vitest';
import { orders, hash } from './facts';
import { world } from '../multiplayer/exchange';

type Grant = { kind: 'grant'; signer: string; parent: string; to: string; nonce: string };
type Edit = { kind: 'edit'; signer: string; parent: string; text: string };
type Withdraw = { kind: 'withdraw'; signer: string; target: string; preserve: string[] };
type Record = Grant | Edit | Withdraw;
type W = Awaited<ReturnType<typeof world>>;
const payload = (lineage: string, r: Record) =>
  new TextEncoder().encode(JSON.stringify(['rights', lineage, r]));
async function sign(w: W, r: Record) {
  const bytes = payload(w.reader().lineage, r);
  return {
    r,
    signature: new Uint8Array(await crypto.subtle.sign('Ed25519', w.sender(r.signer).sign, bytes)),
  };
}
async function authenticate(w: W, item: Awaited<ReturnType<typeof sign>>) {
  const { r, signature } = structuredClone(item),
    reader = w.reader();
  const key = reader.book.get(r.signer)!.publicKey;
  if (!(await crypto.subtle.verify('Ed25519', key, signature, payload(reader.lineage, r))))
    throw Error('signature');
  return r;
}
// Small capability policy, without time or sender-assigned precedence.
// Root editors may delegate. A root administrator can withdraw a specific
// grant including descendants. A new independent grant is a different right.
const admin = (id: string) => id === 'A' || id === 'B';
function decide(records: Record[], edit: Edit) {
  const all = new Map(records.map((r) => [hash(r), r]));
  const chain = new Set<string>();
  if (!all.has(hash(edit))) return 'absent';
  let parent = edit.parent,
    holder = edit.signer;
  while (parent !== 'root') {
    if (chain.has(parent)) return 'invalid';
    chain.add(parent);
    const grant = all.get(parent);
    if (!grant) return 'waiting';
    if (grant.kind !== 'grant' || grant.to !== holder) return 'invalid';
    parent = grant.parent;
    holder = grant.signer;
  }
  if (!admin(holder)) return 'invalid';
  for (const r of all.values())
    if (
      r.kind === 'withdraw' &&
      admin(r.signer) &&
      chain.has(r.target) &&
      !r.preserve.includes(hash(edit))
    )
      return 'withdrawn';
  return 'permitted';
}

test('3 · independently signed delegation, concurrent withdrawal and a direct competing grant', async () => {
  const w = await world();
  const bob: Grant = { kind: 'grant', parent: 'root', signer: 'A', to: 'C', nonce: 'g' };
  const carol: Grant = { kind: 'grant', parent: hash(bob), signer: 'C', to: 'D', nonce: 'h' };
  const x: Edit = { kind: 'edit', signer: 'D', parent: hash(carol), text: 'offline' };
  const remove: Withdraw = { kind: 'withdraw', signer: 'A', target: hash(bob), preserve: [] };
  const alternative: Grant = { kind: 'grant', parent: 'root', signer: 'B', to: 'D', nonce: 'i' };
  const fresh: Edit = { ...x, parent: hash(alternative) };
  const records: Record[] = [bob, carol, x, remove, alternative, fresh];
  const signed = await Promise.all(records.map((r) => sign(w, r)));
  const verified = await Promise.all(signed.map((r) => authenticate(w, r)));
  const changed = structuredClone(signed[3]!);
  changed.r.signer = 'C';
  await expect(authenticate(w, changed)).rejects.toThrow('signature');
  let count = 0,
    retracted = 0;
  for (const p of orders(verified)) {
    const current = decide(p, x);
    expect(current).toBe('withdrawn');
    expect(decide(p, fresh)).toBe('permitted');
    if (decide(p.slice(0, p.indexOf(verified[3]!)), x) === 'permitted') retracted++;
    count++;
  }
  expect([count, retracted]).toEqual([720, 180]);
  const observed = { ...remove, preserve: [hash(x)] };
  expect(decide([bob, carol, x, observed], x)).toBe('permitted');
  expect(decide([bob, carol, x, observed, { ...remove, signer: 'B' }], x)).toBe('withdrawn');
  expect(decide([bob, carol, x, { ...remove, signer: 'D' }], x)).toBe('permitted');
  expect(decide([carol, x], x)).toBe('waiting');
  const impersonated = { ...x, parent: hash(bob) };
  expect(decide([bob, impersonated], impersonated)).toBe('invalid');
  // Same signed message in two schedules, no authenticated cross-stream clock.
  expect(decide([bob, carol, x, remove], x)).toBe(decide([bob, remove, carol, x], x));
});

export { sign, authenticate, decide, type Grant, type Edit, type Withdraw };
