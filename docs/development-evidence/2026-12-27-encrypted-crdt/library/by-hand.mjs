// The formats of the library, written a second time for the checks. A check that used the library to read a message would miss whatever the library
// overlooks. Only node:crypto and ../proofs/proofs.mjs are used here.
import { createCipheriv, createDecipheriv, createHash, createPrivateKey, createPublicKey, diffieHellman, generateKeyPairSync, hkdfSync, sign, verify } from 'node:crypto';
import { rebuild } from '../proofs/proofs.mjs';

export const b64 = (buffer) => Buffer.from(buffer).toString('base64url');
export const raw = (words) => Buffer.from(words, 'base64url');
export const sha = (words) => createHash('sha256').update(words).digest('base64url');
export const derive = (secret, ...about) => Buffer.from(hkdfSync('sha256', secret, '', JSON.stringify(about), 32));
const key = (type, secret) => createPrivateKey({ key: secret, format: 'raw-private', asymmetricKeyType: type });
const halfOf = (k) => createPublicKey(k).export({ format: 'raw-public' });

export function keysOf(secret) {
  const signs = key('ed25519', derive(secret, 'sign')), opens = key('x25519', derive(secret, 'open'));
  return { name: b64(Buffer.concat([halfOf(signs), halfOf(opens)])), signs, opens, stores: derive(secret, 'store') };
}
export const docOf = ({ founder, nonce }) => sha(JSON.stringify([founder, nonce]));
/** Signs whatever Mallory likes, and gives the text that travels. */
export const say = (me, said) => JSON.stringify([said, b64(sign(null, Buffer.from(JSON.stringify(said)), me.signs))]);

/** The bytes in a box, or nothing if the key does not fit. */
export function unbox(k, bytes) {
  try {
    const d = createDecipheriv('chacha20-poly1305', k, Buffer.alloc(12), { authTagLength: 16 });
    d.setAuthTag(bytes.subarray(bytes.length - 16));
    return Buffer.concat([d.update(bytes.subarray(0, bytes.length - 16)), d.final()]);
  } catch {
    return null;
  }
}
/** What somebody can get out of some bytes: the boxes they can open, one after the other, and how many other people it is for. */
export function openByHand(me, doc, bytes) {
  const once = bytes.subarray(8, 40), own = unbox(derive(me.stores, doc, b64(once)), bytes.subarray(40));
  if (own) return { boxes: [own], own: true };
  let shared;
  try {
    shared = diffieHellman({ privateKey: me.opens, publicKey: createPublicKey({ key: once, format: 'raw-public', asymmetricKeyType: 'x25519' }) });
  } catch {
    return { boxes: [] };
  }
  const k = derive(shared, 'entry', doc, b64(once));
  for (let at = 40; at + 92 <= bytes.length; at += 92) {
    const entry = unbox(k, bytes.subarray(at, at + 92));
    if (!entry) continue;
    const [from, first, second] = [0, 4, 8].map((i) => entry.readUInt32BE(i)), cuts = [from, from + first, from + first + second];
    return { boxes: [0, 1].map((i) => unbox(entry.subarray(12 + 32 * i, 44 + 32 * i), bytes.subarray(cuts[i], cuts[i + 1]))).filter(Boolean), entry, cuts, place: (at - 40) / 92, people: (from - 40) / 92 };
  }
  return { boxes: [] };
}
/** What the boxes say, as texts. A record of a row that has no signature of its own is given as [what is said], and the seed of a sitting as
    { first, seed }, with the name of its first edit. */
export const factsIn = (me, doc, bytes) => {
  const { boxes, own, entry } = openByHand(me, doc, bytes), facts = [];
  for (const box of boxes)
    for (let at = 0; at < box.length && (box.length < at + 4 || box.readUInt32BE(at)); at += 4 + box.readUInt32BE(at)) {
      if (box.length < at + 4) return { facts: [], own, open: false };
      const fact = box.subarray(at + 4, at + 4 + box.readUInt32BE(at));
      facts.push(...(fact[0] === 1 ? rowsByHand(fact, doc).texts : [fact.toString()]));
    }
  return { facts, own, open: Boolean(own || entry) };
};
/** Puts any bytes at all into a box for one person. */
export function boxByHand(name, doc, plain) {
  const once = generateKeyPairSync('x25519'), start = once.publicKey.export({ format: 'raw-public' }), where = Buffer.alloc(76), k = Buffer.alloc(32, 9);
  const shut = (key, x) => { const c = createCipheriv('chacha20-poly1305', key, Buffer.alloc(12), { authTagLength: 16 }); return Buffer.concat([c.update(x), c.final(), c.getAuthTag()]); };
  [132, plain.length + 16, 0].forEach((n, i) => where.writeUInt32BE(n, 4 * i)), k.copy(where, 12);
  const shared = diffieHellman({ privateKey: once.privateKey, publicKey: createPublicKey({ key: raw(name).subarray(32), format: 'raw-public', asymmetricKeyType: 'x25519' }) });
  return Buffer.concat([Buffer.alloc(8), start, shut(derive(shared, 'entry', doc, b64(start)), where), shut(k, plain)]);
}

// Rows.

const hashed = (...parts) => createHash('sha256').update(Buffer.concat(parts)).digest();
const FIELDS = ['kind', 'doc', 'author', 'part', 'permits', 'under', 'nonce', 'before', 'count', 'after', 'heard', 'despite', 'makes', 'lock', 'place', 'needs', 'hides', 'reverses', 'erases', 'undoes'];
/** The seeds of all 256 edits of a sitting, or `null` for each that cannot be known. */
export function leaves(node, n = 256) {
  if (node === null) return Array(n).fill(null);
  if (n === 1) return [node];
  const two = Array.isArray(node) ? node : [0, 1].map((side) => b64(hashed(Buffer.from([side]), raw(node)).subarray(0, 16)));
  return two.flatMap((x) => leaves(x, n / 2));
}
/** This seed and those that follow from it, three times cut in two. That is enough for eight letters. */
export const under = (seed, times = 3) => [seed, ...(times ? [0, 1].flatMap((side) => under(b64(hashed(Buffer.from([side]), raw(seed)).subarray(0, 16)), times - 1)) : [])];
/** Reads rows one field after the other. Stops at the first one that is wrong. */
export function rowsByHand(bytes, doc) {
  const names = [], texts = [], rows = [];
  let at = 1;
  const take = (n) => { if (!(n >= 0) || at + n > bytes.length) throw new Error('cut off'); return bytes.subarray(at, (at += n)); };
  const number = () => { let n = 0, unit = 1, b; do { [b] = take(1), (n += (b & 127) * unit), (unit *= 128); } while (b > 127); return n; };
  const met = (x) => { if (!names.includes(x)) names.push(x); return x; };
  const name = (size = 32) => { const ago = number(); return ago ? names[names.length - ago] : met(b64(take(size))); };
  const item = () => { const edit = name(); return `${edit}/${number()}`; };
  const many = (one) => { const all = []; for (let n = number(); n > 0; n--) all.push(one()); return all; };
  const atMost = (most, n) => { if (n > most) throw new Error('too many'); return n; };
  const stretches = (most = 4096) => {
    const all = [];
    many(() => { const edit = name(), first = number(), n = atMost(most - all.length, number()); for (let i = 0; i < n; i++) all.push(`${edit}/${first + i}`); });
    return all;
  };
  const seeds = () => [() => null, () => b64(take(16)), () => [seeds(), seeds()]][number()]();
  const letters = (n) => take(3 * n).toString('hex'), half = (n) => 1 << (31 - Math.clz32(n - 1));
  const tree = (n) => [() => b64(take(32)), () => ({ seed: b64(take(16)), letters: letters(n) }), () => [tree(half(n)), tree(n - half(n))]][number()]();
  const or = (one) => () => (number() ? one() : null);
  const row = () => {
    const author = name(64), part = take(number()).toString(), seed = seeds(), own = leaves(seed), what = number(), edits = [];
    for (let i = 0, full = 0; i < Math.floor(what / 2); i++) {
      const made = number(), makes = atMost(4096, Math.floor(made / 4)), opened = [null, null, () => ({ seed: own[i], letters: letters(makes) }), () => tree(makes)][made % 4]?.() ?? null;
      const said = { kind: 'edit', doc, author, part, nonce: null, reverses: [], erases: [], hides: [], undoes: null, makes }, before = edits.at(-1), alike = edits.findLast((e) => e.said.makes > 0 === makes > 0);
      said.lock = made % 4 === 0 ? null : made % 4 === 1 ? b64(take(32)) : readTree(opened, makes).lock;
      for (const f of ['permits', 'under', 'heard']) said[f] = before ? before.said[f] : f === 'under' ? 0 : [];
      for (const f of ['needs', 'despite']) said[f] = alike ? alike.said[f] : f === 'needs' ? [] : null;
      said.before = before?.name ?? null, said.count = (before?.said.count ?? 0) + 1;
      said.after = makes && before ? `${before.name}/0` : null, said.place = makes && alike ? [`${alike.name}/${alike.said.makes - 1}`, 'below'] : null;
      const flags = number(), changed = (bit, field, one) => { if (Math.floor(flags / 2 ** bit) % 2) said[field] = one(); };
      changed(0, 'after', or(item)), changed(1, 'hides', stretches), changed(2, 'place', or(() => { const x = item(); return [x, number() ? 'above' : 'below']; })), changed(3, 'needs', stretches), changed(4, 'despite', or(number));
      changed(5, 'permits', () => many(name)), changed(6, 'under', number), changed(7, 'heard', () => many(name)), changed(8, 'before', or(name)), changed(9, 'count', number), changed(10, 'nonce', or(() => take(number()).toString()));
      changed(11, 'reverses', () => many(() => [item(), item()])), changed(12, 'erases', stretches), changed(13, 'undoes', or(item));
      full = atMost(65536, full + Math.max(256, makes + said.needs.length + said.hides.length + said.reverses.length + said.erases.length));
      const whole = Object.fromEntries(FIELDS.map((f) => [f, said[f]]));
      edits.push({ said: whole, name: met(sha(JSON.stringify(whole))), tree: opened });
    }
    const last = edits.at(-1), word = what % 2 ? { kind: 'word', doc, author, part, permits: last?.said.permits ?? [], under: last?.said.under ?? 0, before: last?.name ?? null, from: edits[0]?.said.before ?? null, touches: [] } : null;
    if (word) [['permits', () => many(name)], ['under', number], ['before', name], ['from', or(name)], ['touches', () => stretches(65536)]].reduce((flags, [f, one]) => (flags % 2 && (word[f] = one()), flags >> 1), number());
    const signature = take(64), all = [...edits.map((e) => e.said), ...(word ? [word] : [])];
    if (!all.every((said, i) => i === 0 || said.before === edits[i - 1].name)) throw new Error('a row that does not hang together');
    if (!verify(null, Buffer.from(JSON.stringify(all.at(-1))), createPublicKey({ key: raw(author).subarray(0, 32), format: 'raw-public', asymmetricKeyType: 'ed25519' }), signature)) throw new Error('not signed');
    return { edits, word, seed, own, all, signature: b64(signature) };
  };
  try {
    while (at < bytes.length) {
      const one = row();
      rows.push(one), texts.push(...one.all.map((said, i, all) => JSON.stringify(i === all.length - 1 ? [said, one.signature] : [said])));
      for (const e of one.edits) if (e.tree) texts.push(JSON.stringify({ edit: e.name, tree: e.tree }));
      if (one.seed) texts.push(JSON.stringify({ first: one.edits[0].name, seed: one.seed }));
    }
  } catch {
    // Nothing after this can be read.
  }
  return { rows, texts };
}
/** Writes edits, and a later word if there is one, into one row, whether they belong together or not. Nothing is left out, not even what a reader could work out. In a list of items,
    [first, n] stands for n of them. */
export function rowOfAll(edits, signature, word) {
  const done = [], put = (x) => done.push(Buffer.from(x)), list = (all, one) => { number(all.length), all.forEach(one); }, or = (one) => (x) => (x === null ? put([0]) : (put([1]), one(x)));
  const number = (n) => { for (; n > 127; n = Math.floor(n / 128)) put([(n % 128) + 128]); put([n]); }, name = (x) => (put([0]), put(raw(x)));
  // A name counts back to where it came up first. So here each is told in full, and a reader has to put up with that.
  const item = (x) => (name(x.slice(0, 43)), number(Number(x.slice(44)))), items = (all) => list(all, (x) => { const [first, n = 1] = [x].flat(); item(first), number(n); }), words = (x) => (number(Buffer.byteLength(x)), put(x));
  put([1]), name(edits[0].author), words(edits[0].part), put([0]), number(2 * edits.length + (word ? 1 : 0));
  for (const e of edits) {
    number(4 * e.makes + (e.lock ? 1 : 0)), e.lock && put(raw(e.lock)), number(2 ** 14 - 1);
    or(item)(e.after), items(e.hides), or((x) => (item(x[0]), put([x[1] === 'above' ? 1 : 0])))(e.place), items(e.needs), or(number)(e.despite), list(e.permits, name), number(e.under), list(e.heard, name);
    or(name)(e.before), number(e.count), or(words)(e.nonce), list(e.reverses, (x) => x.forEach(item)), items(e.erases), or(item)(e.undoes);
  }
  if (word) number(31), list(word.permits, name), number(word.under), name(word.before), or(name)(word.from), items(word.touches);
  put(raw(signature));
  return Buffer.concat(done);
}
/** The letters in a tree for `n` letters, `undefined` where one is gone, and the hash that stands for all, worked out by the code of the experiment.
    Nothing if this is no such tree. */
export function readTree(tree, n) {
  const letters = [];
  const walk = (t, size) => {
    if (typeof t === 'string') return letters.push(...Array(size).fill(undefined)), raw(t);
    if (Array.isArray(t)) {
      if (size < 2) throw new Error('cut too often');
      const at = 1 << (31 - Math.clz32(size - 1)), first = walk(t[0], at);
      return createHash('sha256').update(Buffer.concat([Buffer.from([3]), first, walk(t[1], size - at)])).digest();
    }
    const here = /^([0-9a-f]{6})+$/.test(t.letters) ? t.letters.match(/.{6}/g).map((six) => String.fromCodePoint(parseInt(six, 16))) : [];
    if (here.length !== size || !here.every((x) => x.isWellFormed())) throw new Error('not so many letters');
    letters.push(...here);
    return rebuild(here, [raw(t.seed)]);
  };
  try {
    return { lock: b64(walk(tree, n)), letters };
  } catch {
    return null;
  }
}
