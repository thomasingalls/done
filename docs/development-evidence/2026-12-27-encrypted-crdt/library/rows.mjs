// The short form of many edits. A row is what one person did in one part, one edit after the other: a sitting, and its later word if there is one. Only the
// last of them has a signature, because each names the one before it. Whatever can be worked out from the rest is left out, above all the names of the
// edits and the hashes of letters that are here. Whoever reads a row puts each edit together again to the last letter. If anything was changed, the
// names come out different, and the signature does not fit.
import { hash } from 'node:crypto';
import { EDITS, cut, root, spread } from './locks.mjs';
import { FULL, MOST, PLAIN, weigh } from './records.mjs';

/** With this byte rows begin. Everything else that travels is text. */
export const ROWS = 1;
const b64 = (buffer) => buffer.toString('base64url'), same = (a, b) => a === b || JSON.stringify(a) === JSON.stringify(b);

/** Numbers take as few bytes as they need. A name takes 32 bytes the first time, and then only how long ago it came up. */
class Names {
  at = new Map();
  all = [];
  learn(name) {
    if (!this.at.has(name)) this.at.set(name, this.all.push(name) - 1);
    return name;
  }
}
class Writer extends Names {
  done = [];
  raw(words) { this.done.push(Buffer.from(words, 'base64url')); return words; }
  number(n) {
    const bytes = [];
    for (let rest = n; bytes.push(rest % 128 + (rest > 127 ? 128 : 0)) && rest > 127; ) rest = Math.floor(rest / 128);
    this.done.push(Buffer.from(bytes));
    return n;
  }
  name(x) {
    const at = this.at.get(x);
    this.number(at === undefined ? 0 : this.all.length - at);
    return at === undefined ? this.learn(this.raw(x)) : x;
  }
  text(x) { this.number(Buffer.byteLength(x)), this.done.push(Buffer.from(x)); return x; }
}
class Reader extends Names {
  from = 0;
  constructor(bytes) { super(), (this.bytes = bytes); }
  take(n) {
    if (this.from + n > this.bytes.length) throw new Error('cut off');
    return this.bytes.subarray(this.from, (this.from += n));
  }
  raw(_, n) { return b64(this.take(n)); }
  number() {
    for (let n = 0, unit = 1; ; unit *= 128) {
      const [b] = this.take(1);
      n += (b % 128) * unit;
      if (!Number.isSafeInteger(n)) throw new Error('too large');
      if (b < 128) return n;
    }
  }
  name(_, n) {
    const ago = this.number();
    if (ago > this.all.length) throw new Error('no such name');
    return ago ? this.all[this.all.length - ago] : this.learn(this.raw(_, n));
  }
  text() { return this.take(this.number()).toString(); }
}

// Each function below either writes what it is given, or reads the same if it is given nothing. So there is one description of the form for both.

const list = (io, xs, one) => { const all = []; for (let i = 0, n = io.number(xs?.length); i < n; i++) all.push(one(io, xs?.[i])); return all; };
const orNothing = (one) => (io, x) => (io.number(x === undefined ? undefined : x === null ? 0 : 1) ? one(io, x) : null);
const name = (io, x) => io.name(x, 32), number = (io, x) => io.number(x), names = (io, xs) => list(io, xs, name);
const item = (io, x) => `${name(io, x?.slice(0, 43))}/${io.number(x && Number(x.slice(44)))}`;
/** Items. Those that follow each other in one edit are said together, so a few bytes can name many, and there has to be a limit. */
function items(io, xs, most = MOST) {
  const rows = [], all = [];
  for (const x of xs ?? []) {
    const edit = x.slice(0, 43), i = Number(x.slice(44)), last = rows.at(-1);
    last?.edit === edit && last.first + last.n === i ? last.n++ : rows.push({ edit, first: i, n: 1 });
  }
  list(io, xs && rows, (_, row) => {
    const edit = name(io, row?.edit), first = io.number(row?.first), n = io.number(row?.n);
    if (all.length + n > most) throw new Error('too many things');
    for (let i = 0; i < n; i++) all.push(`${edit}/${first + i}`);
  });
  return all;
}
const pairs = (io, xs) => list(io, xs, (_, x) => [item(io, x?.[0]), item(io, x?.[1])]);
const place = (io, x) => [item(io, x?.[0]), io.number(x && (x[1] === 'above' ? 1 : 0)) ? 'above' : 'below'];
/** The fields that are only written where they are not as expected. Those that seldom are as expected come first. */
const EDIT = {
  after: orNothing(item), hides: items, place: orNothing(place), needs: items, despite: orNothing(number), permits: names, under: number, heard: names,
  before: orNothing(name), count: number, nonce: orNothing((io, x) => io.text(x)), reverses: pairs, erases: items, undoes: orNothing(item),
};
const WORD = { permits: names, under: number, before: name, from: orNothing(name), touches: (io, xs) => items(io, xs, FULL) };
function differing(io, x, expected, fields) {
  const all = Object.entries(fields), flags = io.number(x && all.reduce((sum, [f], i) => sum + (same(x[f], expected[f]) ? 0 : 2 ** i), 0));
  return Object.fromEntries(all.map(([f, form], i) => [f, Math.floor(flags / 2 ** i) % 2 ? form(io, x?.[f]) : expected[f]]));
}
/** A seed, or a tree of them, down to `n` edits. */
function seeds(io, x, n) {
  const kind = io.number(x === undefined ? undefined : x === null ? 0 : Array.isArray(x) ? 2 : 1);
  if (kind === 2 && n === 1) throw new Error('cut too often');
  return kind === 0 ? null : kind === 1 ? io.raw(x, 16) : [seeds(io, x?.[0], n / 2), seeds(io, x?.[1], n / 2)];
}
/** Three bytes for each letter, whatever it is. */
const letters = (io, x, n) => Buffer.from(io.raw(x && Buffer.from(x, 'hex').toString('base64url'), 3 * n), 'base64url').toString('hex');
function tree(io, x, n) {
  const kind = io.number(x && (typeof x === 'string' ? 0 : Array.isArray(x) ? 2 : 1));
  if (kind === 2 && n < 2) throw new Error('cut too often');
  return kind === 0 ? io.raw(x, 32) : kind === 1 ? { seed: io.raw(x?.seed, 16), letters: letters(io, x?.letters, n) } : [tree(io, x?.[0], cut(n)), tree(io, x?.[1], n - cut(n))];
}
/** How the lock of an edit is told. There is none, it is written out, or it follows from the letters: with a seed from the sitting, or from their own. */
const NONE = 0, WRITTEN = 1, SITTING = 2, OWN = 3;

/** One edit, { said, name, tree }, after those that came before it in the row. Without a tree only the lock goes along. `seed` is what the sitting has
    for it. `own` is what is the same in the whole row. */
function edit(io, x, edits, seed, own) {
  const { said, name, tree: open } = x ?? {}, how = !x ? undefined : said.lock === null ? NONE : !open ? WRITTEN : open.seed && open.seed === seed ? SITTING : OWN;
  const made = io.number(x && said.makes * 4 + how), makes = Math.floor(made / 4), told = made % 4;
  if (makes > MOST) throw new Error('too many letters');
  const letter = told === SITTING ? { seed, letters: letters(io, open?.letters, makes) } : told === OWN ? tree(io, open, makes) : undefined;
  const lock = told === NONE ? null : told === WRITTEN ? io.raw(said?.lock, 32) : root(letter, makes);
  // Mostly somebody types on, in the same note and under the same rules as before, and nobody else has done anything there.
  const last = edits.at(-1), { permits, under, heard, count } = last?.said ?? PLAIN, alike = edits.findLast((e) => e.said.makes > 0 === makes > 0), typed = makes > 0;
  const expected = {
    ...PLAIN, permits, under, heard, needs: alike?.said.needs ?? [], despite: alike?.said.despite ?? null, before: last?.name ?? null, count: count + 1,
    after: typed && last ? `${last.name}/0` : null, place: typed && alike ? [`${alike.name}/${alike.said.makes - 1}`, 'below'] : null,
  };
  const all = { ...PLAIN, ...own, ...differing(io, said, expected, EDIT), makes, lock };
  return { said: all, name: io.learn(name ?? hash('sha256', JSON.stringify(all), 'base64url')), tree: letter };
}
/** A row, { author, part, seed, edits, word, signature }. The seed is that of the sitting, or what is left of it. */
function form(io, row, doc) {
  const own = { doc, author: io.name(row?.author, 64), part: io.text(row?.part) }, seed = seeds(io, row && row.seed, EDITS), each = spread(seed), edits = [];
  const what = io.number(row && row.edits.length * 2 + (row.word ? 1 : 0));
  for (let i = 0, full = 0; i < Math.floor(what / 2); i++) {
    edits.push(edit(io, row?.edits[i], edits, each[i], own));
    if ((full += weigh(edits[i].said)) > FULL) throw new Error('too much in one row');
  }
  const { permits, under } = edits.at(-1)?.said ?? PLAIN, expected = { permits, under, before: edits.at(-1)?.name ?? null, from: edits[0]?.said.before ?? null, touches: [] };
  const word = what % 2 ? { kind: 'word', ...own, ...differing(io, row?.word, expected, WORD) } : undefined;
  return { edits, word, seed, signature: io.raw(row?.signature, 64) };
}

/** Rows, one after the other. A row that names something of another one takes fewer bytes if it comes later. */
export function writeRows(rows, doc) {
  const io = new Writer();
  io.number(ROWS), rows.forEach((row) => form(io, row, doc));
  return Buffer.concat(io.done);
}
/** Gives each row that can be read. Whatever comes after one that cannot is lost, because it may refer to that one. */
export function* readRows(bytes, doc) {
  const io = new Reader(bytes);
  for (io.number(); io.from < bytes.length; ) yield form(io, undefined, doc);
}
