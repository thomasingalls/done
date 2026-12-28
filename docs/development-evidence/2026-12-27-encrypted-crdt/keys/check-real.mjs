// What needs real keys: false and useless public keys, rubbish in an entry, and whether the sizes in measure.mjs are the real ones.
//   node check-real.mjs    seconds
import assert from 'node:assert/strict';
import { generateKeyPairSync, randomBytes } from 'node:crypto';
import { branch, first, own, person, sealTo, secretsOf, whoIsIn } from './keys.mjs';
import { random } from './group.mjs';
import { HEAD, SIGNED_KEY, derive, fits, isSigned, open, publicOf, seal, sealSize, signKey } from './seal.mjs';

// Alice owns the tree and admits 24 people. Each device has the secrets of its place and its own key.
const pick = random(3), people = Array.from({ length: 24 }, (_, i) => `p${i}`), TREE = 'alice/0 start 0';
const signers = new Map(['alice', 'mallory', ...people].map((who) => [who, generateKeyPairSync('ed25519')]));
const admissions = people.map((who, place) => ({ id: `admits ${who}`, by: 'alice/0', kind: 'admit', under: 'start', who, level: Infinity, tree: 0, place, to: [first(who)], knew: [], page: null }));
const secrets = new Map(), signed = new Map();
const make = (name, signer) => {
  if (secrets.has(name)) return;
  secrets.set(name, randomBytes(32));
  signed.set(name, signKey(signers.get(signer).privateKey, name, publicOf(secrets.get(name))));
};
for (const s of admissions) for (const name of secretsOf(s)) make(name, 'alice');
for (const who of ['alice', ...people]) make(own(first(who)), who);
const has = new Map(admissions.map((s) => [s.who, [own(first(s.who)), ...secretsOf(s)].map((name) => secrets.get(name))]));

const removal = (who) => ({ id: `removes ${who}`, by: 'alice/0', kind: 'remove', under: 'start', who, accepts: {} });
const plan = (...more) => sealTo(whoIsIn(new Map([...admissions, ...more].map((s) => [s.id, s]))));
const without = (...out) => people.filter((p) => !out.includes(p));
const opened = (parcel, secret) => people.filter((who) => open(parcel, has.get(who))?.equals(secret));
/** The keys a writer seals to. A branch has to be signed by whoever owns the tree, and a device by its own person. */
const keysOf = (names, records = signed, asks = true) => names.map((name) => {
  const by = name.startsWith('own ') ? person(name.slice(4)) : 'alice', record = records.get(name);
  assert(!asks || (record.name === name && isSigned(record, signers.get(by).publicKey)), 'signed by the wrong person');
  return record.key;
});

for (let round = 0; round < 12; round++) {
  const out = people.filter(() => pick(6) === 0), keys = keysOf(plan(...out.map(removal))), secret = randomBytes(32), parcel = seal(secret, keys);
  assert.deepEqual(opened(parcel, secret), without(...out));
  assert(fits(parcel, secret, keys));
  assert.equal(sealSize(keys.length), HEAD + parcel.length);
  for (let i = 0; i < parcel.length; i += 7) {
    const spoiled = Buffer.from(parcel);
    spoiled[i] ^= 1 << pick(8);
    assert(!fits(spoiled, secret, keys));
  }
}
const record = signed.get(own('p0/0'));
assert.equal(SIGNED_KEY, record.key.length + record.signature.length);
console.log('12 secrets sealed for a group of 24 with some out. Exactly those who are in open them, the size is the one that is counted, and no changed bit passes');

const secret = randomBytes(32);
{
  const names = plan(removal('p8')), hers = new Map(names.map((name) => [name, randomBytes(32)]));
  const false_ = new Map(names.map((name) => [name, signKey(signers.get('mallory').privateKey, name, publicOf(hers.get(name)))]));
  assert.throws(() => keysOf(names, false_), /wrong person/);
  const taken = seal(secret, keysOf(names, false_, false));
  assert(open(taken, [...hers.values()]).equals(secret));
  assert.deepEqual(opened(taken, secret), []);
  console.log('Mallory sends keys of her own for branches of a tree she does not own: refused. If nobody asks who signed them, she reads everything and all members are locked out');
}
{
  const bad = branch(TREE, 2, 3), inside = people.slice(12, 16), records = new Map(signed).set(bad, signKey(signers.get('alice').privateKey, bad, publicOf(randomBytes(32))));
  const names = plan(removal('p8'));
  assert(names.includes(bad));
  assert.deepEqual(opened(seal(secret, keysOf(names, records)), secret), without('p8', ...inside));
  const notices = admissions.filter((s) => secretsOf(s).some((name) => !publicOf(secrets.get(name)).equals(records.get(name).key))).map((s) => s.who);
  assert.deepEqual(notices, inside);
  const drop = { id: 'drop', by: 'p12/0', kind: 'drop', place: branch(TREE, 0, 12) }, better = plan(removal('p8'), drop);
  assert(!better.includes(bad));
  assert.deepEqual(opened(seal(secret, keysOf(better, records)), secret), without('p8'));
  console.log(`The owner of the tree signs a false key for one branch: exactly the ${inside.length} people in it notice when they compare. Once one of them says so, everybody opens again`);
  assert(!fits(seal(secret, keysOf([bad], records)), secret, keysOf([bad])));
  console.log('Two writers were given different keys for one branch: the entries of one do not fit for the other, who does not go on with that secret');
  // Mallory owns the tree. She shows the members the true key, and Dave another one that she has signed as well.
  const compares = (seen) => inside.filter((who) => secretsOf(admissions.find((s) => s.who === who)).some((name) => !publicOf(secrets.get(name)).equals(seen.get(name).key)));
  assert.deepEqual(compares(signed), []);
  assert.deepEqual(opened(seal(secret, keysOf(names, records)), secret), without('p8', ...inside));
  assert.deepEqual(compares(records), inside);
  console.log('She signs two keys for one branch and shows the false one only to a writer: nobody notices until his message does not open. The key he was given then shows it');
}
{
  const key = Buffer.alloc(32), mine = own('p5/0'), records = new Map(signed).set(mine, signKey(signers.get('p5').privateKey, mine, key));
  const names = plan({ id: 'drop', by: 'p5/0', kind: 'drop', place: branch(TREE, 0, 5) }), parcel = seal(secret, keysOf(names, records));
  assert(names.includes(mine) && fits(parcel, secret, keysOf(names, records)));
  assert.deepEqual(opened(parcel, secret), without('p5'));
  assert.equal(open(Buffer.concat([key, parcel.subarray(32)]), has.get('p6')), null);
  assert.throws(() => keysOf([mine], new Map([[mine, signKey(signers.get('p5').privateKey, mine, Buffer.alloc(31))]])));
  console.log('A member signs a key that shares nothing with any other, gives up her place, and sends messages with such a key: only she is locked out, and nobody stops');
}
{
  const name = own('p3/0'), records = new Map(signed).set(name, signKey(signers.get('alice').privateKey, name, publicOf(randomBytes(32))));
  assert.throws(() => keysOf([name], records), /wrong person/);
  console.log('An admitter gives out a key as somebody else\'s own: refused');
}
{
  const [one, two] = ['m1', 'm2'].map((id) => derive(secret, 'message', id));
  assert(!one.equals(two) && open(seal(secret, [publicOf(one)]), [two]) === null);
  console.log('The key of one message is not that of another');
}
