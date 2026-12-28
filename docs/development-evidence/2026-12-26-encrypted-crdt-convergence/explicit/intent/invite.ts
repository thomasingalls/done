import { test, expect } from 'vitest';
import { hash } from '../mailbox/facts';
import { bytes, committee, certified, cryptoKeys, type Roster, type Vote } from './closure';

export const voters3 = ['R', 'S', 'T'];
export type Group = Awaited<ReturnType<typeof committee>>;
export const vote = (g: Group, msg: unknown, ids = voters3) =>
  Promise.all(ids.map((id) => g.sign(id, msg)));
async function publicName(key: CryptoKey) {
  return hash(Array.from(new Uint8Array(await crypto.subtle.exportKey('spki', key))));
}
async function roster(keys: Roster) {
  return Promise.all([...keys.keys()].sort().map(async (k) => [k, await publicName(keys.get(k)!)]));
}
async function transition(head: string, keys: Roster) {
  return ['trial', 'replace', head, await roster(keys)];
}

async function member() {
  return {
    sign: await cryptoKeys(),
    box: await crypto.subtle.generateKey(
      {
        name: 'RSA-OAEP',
        modulusLength: 2048,
        publicExponent: new Uint8Array([1, 0, 1]),
        hash: 'SHA-256',
      },
      false,
      ['encrypt', 'decrypt'],
    ),
  };
}
type Member = Awaited<ReturnType<typeof member>>;
const challenge = () => Array.from(crypto.getRandomValues(new Uint8Array(16)));
const fingerprint = async (joiner: Member) => [
  await publicName(joiner.sign.publicKey),
  await publicName(joiner.box.publicKey),
];
export const contentKey = () => crypto.getRandomValues(new Uint8Array(32));
export async function welcome(
  head: string,
  w: Group,
  recipient: Member,
  nonce: number[],
  key: Uint8Array<ArrayBuffer>,
) {
  const request = ['trial', 'invite', head, nonce, await fingerprint(recipient), 'editor'];
  const proof = await crypto.subtle.sign('Ed25519', recipient.sign.privateKey, bytes(request));
  if (!(await crypto.subtle.verify('Ed25519', recipient.sign.publicKey, proof, bytes(request))))
    throw Error('holder');
  const votes = await vote(w, request);
  if (!(await certified(w.publicKeys, request, votes))) throw Error('approval');
  const encrypted = await crypto.subtle.encrypt(
    { name: 'RSA-OAEP', label: bytes(request) },
    recipient.box.publicKey,
    key,
  );
  const approved = await vote(w, [request, hash([...new Uint8Array(encrypted)])]);
  return { encrypted, approved };
}
export async function exerciseInvite() {
  const initial = await committee(),
    rotated = await committee(['R', 'S', 'T', 'V']);
  const root = hash(['trial', 'initial', await roster(initial.publicKeys)]);
  const change = await transition(root, rotated.publicKeys),
    head = hash(change);
  const signatures = await vote(initial, change);
  const invitee = await member(),
    nonce = challenge(),
    key = contentKey();
  const current = await welcome(head, rotated, invitee, nonce, key);
  async function receive(
    expected: string,
    trusted: Roster,
    r: Member,
    fresh: number[],
    box: typeof current,
  ) {
    const request = ['trial', 'invite', expected, fresh, await fingerprint(r), 'editor'];
    const statement = [request, hash([...new Uint8Array(box.encrypted)])];
    if (!(await certified(trusted, statement, box.approved))) throw Error('wrong invitation');
    return new Uint8Array(
      await crypto.subtle.decrypt(
        { name: 'RSA-OAEP', label: bytes(request) },
        r.box.privateKey,
        box.encrypted,
      ),
    );
  }
  async function follow(parent: string, prior: Roster, next: Roster, votes: Vote[]) {
    const step = await transition(parent, next);
    if (!(await certified(prior, step, votes))) throw Error('wrong successor');
    return { head: hash(step), keys: next };
  }
  const active = await follow(root, initial.publicKeys, rotated.publicKeys, signatures);
  const got = await receive(active.head, active.keys, invitee, nonce, current);
  return {
    initial,
    rotated,
    root,
    active,
    invitee,
    nonce,
    key,
    got,
    current,
    receive,
    follow,
    signatures,
  };
}
test('5 · invited member pins a prior roster, follows replacement and checks a fresh encrypted grant', async () => {
  const { initial, root, active, invitee, nonce, key, got, current, receive, follow, signatures } =
    await exerciseInvite();
  expect(got).toEqual(key);
  const competing = await committee();
  await expect(follow(root, initial.publicKeys, competing.publicKeys, signatures)).rejects.toThrow(
    'wrong successor',
  );
  const one = await vote(initial, await transition(root, competing.publicKeys), ['U']);
  await expect(
    follow(root, initial.publicKeys, competing.publicKeys, [...one, ...one, ...one]),
  ).rejects.toThrow('wrong successor');
  const staleKey = contentKey();
  const stale = await welcome(root, initial, invitee, nonce, staleKey);
  await expect(receive(active.head, active.keys, invitee, nonce, stale)).rejects.toThrow();
  await expect(receive(active.head, active.keys, invitee, challenge(), current)).rejects.toThrow();
  await expect(receive(active.head, active.keys, await member(), nonce, current)).rejects.toThrow();
  const damaged = structuredClone(current);
  new Uint8Array(damaged.encrypted).fill(0);
  await expect(receive(active.head, active.keys, invitee, nonce, damaged)).rejects.toThrow();
  // With no information about the newer head, a real approval from the stale committee still works.
  expect(await receive(root, initial.publicKeys, invitee, nonce, stale)).toEqual(staleKey);
});
