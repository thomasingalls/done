// People, and what a relay carries between them.
// A message is a label, a one-time public key, an entry for each person it is for, two sealed boxes, and chance up to a step in size.
// Whoever finds their entry learns where the boxes are, and gets the keys of those that are for them. One box holds records, the other letters.
// A relay cannot tell where anything ends.
import { createCipheriv, createDecipheriv, createPrivateKey, createPublicKey, diffieHellman, hash, hkdfSync, randomBytes, sign, verify } from 'node:crypto';

const privateKey = (asymmetricKeyType, key) => createPrivateKey({ key, format: 'raw-private', asymmetricKeyType });
const publicKey = (asymmetricKeyType, key) => createPublicKey({ key, format: 'raw-public', asymmetricKeyType });
const publicOf = (key) => createPublicKey(key).export({ format: 'raw-public' });
const derive = (secret, ...about) => Buffer.from(hkdfSync('sha256', secret, '', JSON.stringify(about), 32));
const text = (buffer) => buffer.toString('base64url');

/** Everything a person needs follows from one secret of 32 bytes. Their name is their two public keys, so nobody has to vouch for either. */
export function person(secret) {
  const signs = privateKey('ed25519', derive(secret, 'sign')), opens = privateKey('x25519', derive(secret, 'open'));
  return { name: text(Buffer.concat([publicOf(signs), publicOf(opens)])), signs, opens, stores: derive(secret, 'store') };
}
export const signed = (me, words) => text(sign(null, Buffer.from(words), me.signs));
export function isSigned(name, words, signature) {
  const raw = Buffer.from(signature, 'base64url');
  // The last letter of a signature has room to spare, and would allow a second way to write it.
  return text(raw) === signature && verify(null, Buffer.from(words), publicKey('ed25519', Buffer.from(name, 'base64url').subarray(0, 32)), raw);
}

const LABEL = 8, KEY = 32, TAG = 16, FROM = LABEL + KEY, ENTRY = 12 + 2 * KEY + TAG;
/** Large enough for one act of typing, deleting or allowing among ten people. Whatever is larger takes more steps. */
export const STEP = 2048;
/** What is left of a step for the boxes then. They are filled up to this by themselves, or among fifteen people typing would take a step more than
    deleting. */
const ROOM = STEP - FROM - 10 * ENTRY;
const upTo = (size, step) => Math.ceil(size / step) * step;
/** The same for every message and every stored copy of a document. */
const labelOf = (doc) => hash('sha256', `label ${doc}`, 'buffer').subarray(0, LABEL);
// Every key below seals one thing only.
const NONCE = Buffer.alloc(12);
function lock(key, plain) {
  const c = createCipheriv('chacha20-poly1305', key, NONCE, { authTagLength: TAG });
  return Buffer.concat([c.update(plain), c.final(), c.getAuthTag()]);
}
/** Gives nothing if this key does not fit, or if anything was changed. */
function unlock(key, sealed) {
  if (sealed.length < TAG) return;
  const d = createDecipheriv('chacha20-poly1305', key, NONCE, { authTagLength: TAG }).setAuthTag(sealed.subarray(-TAG));
  const plain = d.update(sealed.subarray(0, -TAG));
  try {
    return d.final(), plain;
  } catch {}
}
/** What two people's keys share. A few public keys share nothing with anybody. Sealing to one must not fail, and opens for nobody. */
function shared(mine, theirs) {
  try {
    return diffieHellman({ privateKey: mine, publicKey: publicKey('x25519', theirs) });
  } catch {
    return randomBytes(KEY);
  }
}
/** The document is part of it, so nothing sealed for one document opens in another. */
const entryKey = (secret, doc, once) => derive(secret, 'entry', doc, text(once));

/** Facts one after the other, each with its length before it. A length of nothing ends them. */
const joined = (facts) => Buffer.concat(facts.flatMap((fact) => {
  const bytes = Buffer.from(fact), length = Buffer.alloc(4);
  length.writeUInt32BE(bytes.length);
  return [length, bytes];
}));
function parted(bytes) {
  const facts = [];
  for (let at = 0, n; at < bytes.length && (n = bytes.readUInt32BE(at)); at += 4 + n) facts.push(bytes.subarray(at + 4, at + 4 + n));
  return facts;
}
/** `boxes` are two, each { to: names of people, facts: texts or bytes }. */
export function sealed(doc, boxes) {
  const once = privateKey('x25519', randomBytes(KEY)), start = publicOf(once), to = [...new Set(boxes.flatMap((b) => b.to))].sort();
  const keys = boxes.map(() => randomBytes(KEY)), full = boxes.map((b, i) => lock(keys[i], joined(b.facts)));
  const entries = to.map((name) => {
    const mine = boxes.map((b) => b.to.includes(name)), where = Buffer.alloc(12);
    // Whoever may not open the second box does not learn how large it is either.
    [FROM + to.length * ENTRY, full[0].length, mine[1] ? full[1].length : 0].forEach((n, i) => where.writeUInt32BE(n, 4 * i));
    return lock(entryKey(shared(once, Buffer.from(name, 'base64url').subarray(32)), doc, start), Buffer.concat([where, ...keys.map((key, i) => (mine[i] ? key : Buffer.alloc(KEY)))]));
  });
  const all = Buffer.concat([labelOf(doc), start, ...entries, ...full]), size = FROM + to.length * ENTRY + upTo(full[0].length + full[1].length, ROOM);
  return Buffer.concat([all, randomBytes(upTo(size, STEP) - all.length)]);
}
/** The facts in a message that are for me, or `undefined` if it is for others, for another document, or damaged. */
export function opened(doc, me, bytes) {
  if (bytes.length < FROM) return;
  const start = bytes.subarray(LABEL, FROM), key = entryKey(shared(me.opens, start), doc, start);
  for (let at = FROM; at + ENTRY <= bytes.length; at += ENTRY) {
    const entry = unlock(key, bytes.subarray(at, at + ENTRY));
    if (!entry) continue;
    let from = entry.readUInt32BE(0);
    return [0, 1].flatMap((i) => {
      const box = unlock(entry.subarray(12 + i * KEY, 12 + (i + 1) * KEY), bytes.subarray(from, (from += entry.readUInt32BE(4 + 4 * i))));
      return box ? parted(box) : [];
    });
  }
}
/** A copy for its owner alone. It looks like a message. Nobody else can make one, so what it says about unsent writing can be believed. */
export function stored(doc, me, facts) {
  const start = publicOf(privateKey('x25519', randomBytes(KEY))), plain = Buffer.concat([joined(facts), Buffer.alloc(4)]), size = FROM + plain.length + TAG;
  return Buffer.concat([labelOf(doc), start, lock(derive(me.stores, doc, text(start)), Buffer.concat([plain, Buffer.alloc(upTo(size, STEP) - size)]))]);
}
export function fromStore(doc, me, bytes) {
  if (bytes.length < FROM) return;
  const plain = unlock(derive(me.stores, doc, text(bytes.subarray(LABEL, FROM))), bytes.subarray(FROM));
  return plain && parted(plain);
}
