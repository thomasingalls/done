// What an author signs, what can be taken out of it later, and what a device may conclude from what is left. See README.md.
// A word is one signed statement. A single edit and a later word for a whole sitting have one form. The later word stands for more edits.
import { hash as digest, randomBytes, sign, verify } from 'node:crypto';

export const SEED = 16, HASH = 32, SIGNATURE = 64;
export const NOTHING = Buffer.alloc(HASH);
/** The most letters that one word may name. Without a limit a few bytes could keep a device busy for hours. */
const MOST = 2 ** 20;

// The letters of a word. Each has a secret of its own, and all of them come from one short seed.

const h = (tag, ...parts) => digest('sha256', Buffer.concat([Buffer.from([tag]), ...parts]), 'buffer');
const child = (seed, side) => h(side, seed).subarray(0, SEED);
const join = (left, right) => h(3, left, right);
/** A run's name follows from its sitting and its number, so it needs no bytes. It decides who comes first where two people typed at one spot. */
export const runName = (nonce, number) => h(5, nonce, Buffer.from(`${number}`)).readUIntBE(0, 6) + 1;
/** Where `n` things are cut in two: at the largest power of two below `n`. */
const cut = (n) => 1 << (31 - Math.clz32(n - 1));
/** How many of the things before each one are there. */
function sums(flags) {
  const all = new Uint32Array(flags.length + 1);
  flags.forEach((flag, i) => (all[i + 1] = all[i] + (flag ? 1 : 0)));
  return all;
}
function top(letters, seed, from = 0, n = letters.length) {
  if (n === 1) return h(2, seed, Buffer.from(letters[from]));
  const m = cut(n);
  return join(top(letters, child(seed, 0), from, m), top(letters, child(seed, 1), from + m, n - m));
}
/** One hash over all letters, worked out from those that are left and what was kept: a seed for each whole branch that is left, a hash for each that is gone. */
export function rebuild(letters, kept) {
  if (!letters.length && !kept.length) return NOTHING;
  const there = sums(letters.map((x) => x !== undefined));
  let k = 0;
  const next = (size) => {
    if (kept[k]?.length !== size) throw new Error('a seed or a hash is missing');
    return kept[k++];
  };
  const walk = (from, n) => {
    const left = there[from + n] - there[from];
    if (left === n) return top(letters, next(SEED), from, n);
    if (left === 0) return next(HASH);
    const m = cut(n), first = walk(from, m);
    return join(first, walk(from + m, n - m));
  };
  const all = walk(0, letters.length);
  if (k !== kept.length) throw new Error('something is left over');
  return all;
}
/** How long each kept thing is, given what is there. */
function shape(there, from, n) {
  const left = there[from + n] - there[from], m = cut(n);
  return left === n ? [SEED] : left === 0 ? [HASH] : [...shape(there, from, m), ...shape(there, from + m, n - m)];
}
/** What has to be kept once only the letters with `left[i]` stay. It can be used again on its own result. */
export function prune(letters, kept, left) {
  if (!letters.length) return kept;
  const there = sums(letters.map((x) => x !== undefined)), stay = sums(left);
  let k = 0;
  const walk = (seed, from, n) => {
    const had = there[from + n] - there[from], keep = stay[from + n] - stay[from];
    if (!seed && had === 0) return [kept[k++]];
    if (!seed && had === n) seed = kept[k++];
    if (seed && keep === n) return [seed];
    if (seed && keep === 0) return [top(letters, seed, from, n)];
    const m = cut(n);
    const a = walk(seed && child(seed, 0), from, m), b = walk(seed && child(seed, 1), from + m, n - m);
    return keep === 0 ? [join(a[0], b[0])] : [...a, ...b];
  };
  return walk(undefined, 0, letters.length);
}

// The bytes of a word.

/** Stands for a letter that went before anybody could see it. No letter has this byte. */
const UNSEEN = 255;
/** Writes numbers in as few bytes as they need. With `names`, people, permissions and sittings get their full names. That is what is signed.
    A sitting's full name is the random number drawn when it began. Its short number is only this device's, so two restored copies never share one. */
class Writer {
  bytes = [];
  constructor(names) { this.names = names; }
  raw(buffer) { for (const b of buffer) this.bytes.push(b); return buffer; }
  number(n) {
    let rest = n;
    for (; rest > 127; rest = Math.floor(rest / 128)) this.bytes.push((rest % 128) + 128);
    this.bytes.push(rest);
    return n;
  }
  step(from, to) { this.number(to < from ? 2 * (from - to) - 1 : 2 * (to - from)); return to; }
  own({ author, sitting }) {
    if (this.names) this.raw(this.names.key(author)), this.raw(this.names.sitting(author, sitting));
    else this.number(author), this.number(sitting);
    return { author, sitting };
  }
  right(r) { this.names ? this.raw(this.names.right(r)) : this.number(r); return r; }
  /** 0 for the author's own sitting, 1 for the one last mentioned, else whose and which. */
  sitting(x, own) {
    if (x.author === own.author && x.sitting === own.sitting) return this.number(0), own;
    if (x.author === this.last?.author && x.sitting === this.last.sitting) return this.number(1), this.last;
    if (this.names) this.number(2), this.raw(this.names.key(x.author)), this.raw(this.names.sitting(x.author, x.sitting));
    else this.number(x.author + 2), this.number(x.sitting);
    return (this.last = { author: x.author, sitting: x.sitting });
  }
}
class Reader {
  at = 0;
  constructor(bytes) { this.bytes = bytes; }
  raw(_, n) {
    if (this.at + n > this.bytes.length) throw new Error('cut off');
    return this.bytes.subarray(this.at, (this.at += n));
  }
  number() {
    for (let n = 0, unit = 1; ; unit *= 128) {
      const [b] = this.raw(0, 1);
      n += (b % 128) * unit;
      if (n > Number.MAX_SAFE_INTEGER) throw new Error('too large');
      if (b < 128) return n;
    }
  }
  step(from) { const d = this.number(); return d % 2 ? from - (d + 1) / 2 : from + d / 2; }
  own() { return { author: this.number(), sitting: this.number() }; }
  /** One letter, and nothing for one that nobody ever saw. */
  letter() {
    const [b] = this.raw(0, 1), more = b < 128 ? 0 : b < 224 ? 1 : b < 240 ? 2 : 3;
    if (b === UNSEEN) return '';
    this.at--;
    return this.raw(0, 1 + more).toString();
  }
  right() { return this.number(); }
  sitting(_, own) {
    const a = this.number();
    if (a === 1 && !this.last) throw new Error('the last one of none');
    return a === 0 ? own : a === 1 ? this.last : (this.last = { author: a - 2, sitting: this.number() });
  }
}
const list = (n, one) => { const all = []; for (let i = 0; i < n; i++) all.push(one(i)); return all; };
/** Writes `w`, or reads a word if there is none. One description for both, so that they cannot differ. */
function form(io, w) {
  const own = io.own(w);
  const out = { ...own, first: io.number(w?.first), edits: io.number(w?.edits), right: io.right(w?.right), time: io.number(w?.time) };
  if (io.number(w?.nonce ? 1 : 0)) out.nonce = io.raw(w?.nonce, 16);
  let number = -1, edit = out.first;
  out.runs = list(io.number(w?.runs.length), (i) => {
    const r = w?.runs[i], run = { number: (number = io.step(number + 1, r?.number)) };
    const head = io.number(r && r.stretches.length * 4 + (r.back ? 2 : 0) + (r.first === 1 ? 0 : 1));
    run.back = Math.floor(head / 2) % 2 === 1;
    run.first = head % 2 ? io.number(r?.first) : 1;
    if (run.first === 1) {
      // Where the run hangs: 0 at the start of the document, else below or above a letter.
      const x = r?.hangs, count = io.number(r && (x ? x.count * 2 + (x.above ? 1 : 0) : 0));
      run.hangs = count ? { ...io.sitting(x, own), run: io.number(x?.run), count: Math.floor(count / 2), above: count % 2 === 1 } : null;
    }
    run.stretches = list(Math.floor(head / 4), (j) => {
      const s = r?.stretches[j], n = io.number(s && s.n * 2 + (s.gone ? 1 : 0));
      return n % 2 ? { n: (n - 1) / 2, gone: true } : { n: n / 2, edit: (edit = io.step(edit, s?.edit)) };
    });
    return run;
  });
  (edit = out.first), (number = 0);
  out.erases = list(io.number(w?.erases.length), (i) => {
    const e = w?.erases[i];
    return { edit: (edit = io.step(edit, e?.edit)), ...io.sitting(e, own), run: (number = io.step(number, e?.run)), first: io.number(e?.first), n: io.number(e?.n) };
  });
  return out;
}
export function write(word, names) {
  const io = new Writer(names);
  form(io, word);
  return Buffer.from(io.bytes);
}
const total = (all) => all.reduce((n, s) => n + s.n, 0);
/** How many letters a word covers, and how many its author deleted within it. */
function counts({ runs, erases }) {
  const all = runs.flatMap((r) => r.stretches), gone = total(all.filter((s) => s.gone));
  if (total(all) + total(erases) > MOST) throw new Error('too many letters');
  return [total(all) - gone, gone];
}
/** All that is kept of an item, as bytes. Only the name of the word before is left out, because whoever has that word can work it out. */
export function pack({ word, signature, letters, kept, spare, spareKept }) {
  const io = new Writer();
  form(io, word), io.raw(signature);
  [[letters, kept], [spare, spareKept]].forEach(([letters, kept], i) => {
    if (!counts(word)[i] || !io.number(kept.length ? 1 : 0)) return;
    // How many letters in a row are there, then how many are not, and so on.
    for (let from = 0, to = 0, there = true; from < letters.length; from = to, there = !there) {
      while (to < letters.length && (letters[to] !== undefined) === there) to++;
      io.number(to - from);
    }
    kept.forEach((k) => io.raw(k));
    for (const ch of letters) if (ch !== undefined) io.raw(ch ? Buffer.from(ch) : [UNSEEN]);
  });
  return Buffer.from(io.bytes);
}
/** Reads what `pack` wrote. Anything that `pack` would write in another way is refused, so that no bytes can be read in two ways. */
export function unpack(bytes) {
  const io = new Reader(bytes), word = form(io), signature = io.raw(0, SIGNATURE);
  const [[letters, kept], [spare, spareKept]] = counts(word).map((n) => {
    const letters = [];
    if (!n || !io.number()) return [letters, []];
    for (let there = true; letters.length < n; there = !there) {
      const row = io.number();
      if (letters.length + row > n) throw new Error('too many letters');
      for (let i = 0; i < row; i++) letters.push(there ? '' : undefined);
    }
    const kept = shape(sums(letters.map((x) => x !== undefined)), 0, n).map((size) => io.raw(0, size));
    return [letters.map((x) => (x === undefined ? x : io.letter())), kept];
  });
  const item = { word, signature, letters, kept, spare, spareKept };
  if (!pack(item).equals(bytes)) throw new Error('not written in the one way');
  return item;
}

// What an author says.

const order = (a, b) => a.edit - b.edit || a.author - b.author || a.sitting - b.sitting || a.run - b.run || a.first - b.first;
/** What an author says about some edits of one sitting: the letters it covers, and `spare`, those that the same edits deleted again.
    The word tells only how many went where. An application that lets people undo keeps the spare ones for that time. */
export function describe(edits) {
  const { sitting } = edits[0], inside = new Set(edits), gone = (x) => inside.has(x.edit) && x.by.some((d) => inside.has(d));
  const typed = Map.groupBy(edits.flatMap((e) => e.typed), (x) => x.run), letters = [], spare = [], erases = [];
  const runs = [...typed].map(([run, all]) => {
    const stretches = [], first = all[0].count, p = run.parent;
    for (const x of all) {
      const end = stretches.at(-1), s = gone(x) ? { n: 1, gone: true } : { n: 1, edit: x.edit.number };
      (s.gone ? spare : letters).push(x);
      if (end && end.gone === s.gone && end.edit === s.edit) end.n++;
      else stretches.push(s);
    }
    const hangs = first > 1 ? {} : { hangs: p && { author: p.run.sitting.author, sitting: p.run.sitting.number, run: p.run.number, count: p.count, above: run.side < 0 } };
    return { number: run.number, back: run.way < 0 && all.at(-1).count > 1, first, stretches, ...hangs };
  });
  const each = edits.flatMap((e) => e.erased.filter((x) => !gone(x)).map(({ run, count }) => ({ edit: e.number, author: run.sitting.author, sitting: run.sitting.number, run: run.number, first: count, n: 1 })));
  for (const s of each.sort(order)) {
    const end = erases.at(-1);
    if (end && order({ ...end, first: 0 }, { ...s, first: 0 }) === 0 && s.first === end.first + end.n) end.n++;
    else erases.push(s);
  }
  // Whoever begins a sitting draws a random number for it. Two restored copies then never use one name for two sittings.
  const nonce = edits[0] === sitting.edits[0] ? sitting.nonce : undefined;
  const word = { author: sitting.author, sitting: sitting.number, first: edits[0].number, edits: edits.length, right: 1, time: Math.floor(edits[0].time), nonce, runs, erases };
  return { word, letters, spare };
}
const within = (edit, { first, edits }) => edit >= first && edit < first + edits;
/** Half of a character has no bytes of its own, so any other half would pass for it. */
const whole = (ch) => ch.isWellFormed() && [...ch].length === 1;
/** The document, the name of the author's word before, all that the word says with full names, and the letters. */
const nameOf = ({ word, before, letters, kept, spare, spareKept }, names) => h(4, names.document, before, write(word, names), rebuild(letters, kept), rebuild(spare, spareKept));
/** `letters` and `spare` as `describe` gives them. What went before anybody could see it is sealed as nothing. */
export function seal({ word, letters, spare = [] }, before, names, key, seeds = [randomBytes(SEED), randomBytes(SEED)]) {
  const item = {
    word, before, letters: letters.map((x) => x.ch), kept: letters.length ? [seeds[0]] : [],
    spare: spare.map((x) => (x.by.includes(x.edit) ? '' : x.ch)), spareKept: spare.length ? [seeds[1]] : [],
  };
  if (!item.letters.every(whole) || !item.spare.every((ch) => ch === '' || whole(ch))) throw new Error('not one whole character');
  const name = nameOf(item, names);
  return { ...item, name: name.toString('hex'), signature: sign(null, name, key) };
}
/** Every run once, and none that hangs from itself or from one that its author began later. */
const sound = ({ author, sitting, runs }) =>
  new Set(runs.map((r) => r.number)).size === runs.length && !runs.some(({ number, hangs: x }) => x && x.author === author && x.sitting === sitting && x.run >= number);
/** Gives an item back with its name if its author signed exactly this. */
export function open(item, names, key) {
  try {
    const { word, letters, spare } = item, [left, gone] = counts(word);
    if (letters.length !== left || (spare.length && spare.length !== gone) || !sound(word)) return;
    if (word.nonce && !word.nonce.equals(names.sitting(word.author, word.sitting))) return;
    if (![...word.runs.flatMap((r) => r.stretches), ...word.erases].every((s) => s.gone || within(s.edit, word))) return;
    if (!letters.every((ch) => ch === undefined || whole(ch)) || !spare.every((ch) => !ch || whole(ch))) return;
    const name = nameOf(item, names);
    if (verify(null, name, key, item.signature)) return { ...item, name: name.toString('hex') };
  } catch {
    // What cannot be put together was not signed like this.
  }
}
/** The same item with only the letters that stay. The spare ones stay only as long as people may still undo. */
export function forget(item, stays, spareStays = () => false) {
  const some = (letters, kept, left) => ({ letters: letters.map((ch, i) => (left[i] ? ch : undefined)), kept: prune(letters, kept, left) });
  const { letters, kept } = some(item.letters, item.kept, item.letters.map((ch, i) => ch !== undefined && stays(i))), spare = some(item.spare, item.spareKept, item.spare.map((ch, i) => ch !== undefined && spareStays(i)));
  return { ...item, letters, kept, spare: spare.letters, spareKept: spare.kept };
}
/** What an item takes, beside its letters. */
export const size = (item) => pack(item).length - [...item.letters, ...item.spare].reduce((n, ch) => n + Buffer.byteLength(ch ?? ''), 0);

// What a device concludes.

/** Every letter that a word speaks of. */
function* places({ word, letters, spare }) {
  let i = 0, j = 0;
  for (const r of word.runs) {
    let count = r.first;
    for (const s of r.stretches) for (let k = 0; k < s.n; k++) yield { run: r.number, count: count++, edit: s.edit, gone: s.gone, ch: s.gone ? spare[j++] : letters[i++] };
  }
}
const place = (x, run = x.run) => `${x.author}/${x.sitting}/${run}`;
/** What to say about each covered letter: the letter, 'deleted', 'disputed' where two words show different ones, or 'missing' where it is
    not there and no deletion that counts names it. The order of the items makes no difference.
    A removal, { who, last }, names the last items that it honours. Each of those names the one before. Nothing else by that person counts.
    `lacking` are items that others name, and runs that others typed beside or deleted in, that are not here. */
export function look(items, removals = []) {
  const byName = new Map(items.map((x) => [x.name, x])), out = new Set(removals.map((r) => r.who)), honoured = new Set(), lacking = new Set();
  const back = (name) => {
    for (; name !== NOTHING.toString('hex') && !honoured.has(name); name = byName.get(name).before.toString('hex')) {
      if (!byName.has(name)) return lacking.add(name);
      honoured.add(name);
    }
  };
  removals.forEach((r) => r.last.forEach(back));
  const count = items.filter((x) => !out.has(x.word.author) || honoured.has(x.name));
  count.forEach((x) => back(x.name));
  const gone = new Map(), ends = new Map(), says = new Map(), add = (k, first, n) => (gone.get(k) ?? gone.set(k, []).get(k)).push([first, first + n]);
  for (const { word } of count) {
    for (const e of word.erases) add(place(e), e.first, e.n);
    for (const r of word.runs) {
      const k = place(word, r.number), end = r.stretches.reduce((first, s) => (s.gone && add(k, first, s.n), first + s.n), r.first);
      ends.set(k, Math.max(end, ends.get(k) ?? 0));
    }
  }
  const need = (x, count) => out.has(x.author) || count < (ends.get(place(x)) ?? 0) || lacking.add(place(x));
  for (const { word } of count) word.erases.forEach((e) => need(e, e.first + e.n - 1)), word.runs.forEach(({ hangs }) => hangs && need(hangs, hangs.count));
  for (const all of gone.values()) all.sort((a, b) => a[0] - b[0]);
  for (const item of count) {
    let last, all, k, end;
    for (const p of places(item)) {
      if (p.gone) continue;
      if (p.run !== last) (last = p.run), (all = gone.get(place(item.word, p.run)) ?? []), (k = end = 0);
      while (k < all.length && all[k][0] <= p.count) end = Math.max(end, all[k++][1]);
      const where = `${place(item.word, p.run)}/${p.count}`, now = p.count < end ? 'deleted' : (p.ch ?? 'missing'), had = says.get(where) ?? 'missing';
      says.set(where, had === 'missing' || had === now ? now : now === 'missing' ? had : 'disputed');
    }
  }
  return { letters: says, lacking: [...lacking] };
}
/** Compares two items: 'contradiction', 'cannot tell' where a letter is not there in both, or 'agree'. Two sittings have nothing in common. */
export function compare(a, b) {
  if (a.word.author !== b.word.author || a.word.sitting !== b.word.sitting) return 'agree';
  if (a.word.right !== b.word.right || (a.word.first === b.word.first && a.word.time !== b.word.time)) return 'contradiction';
  const [A, B] = [a, b].map((item) => ({
    word: item.word, undo: item.spare.length > 0, letters: new Map([...places(item)].map((p) => [`${p.run}/${p.count}`, p])), runs: new Map(item.word.runs.map((r) => [r.number, r])),
    erases: new Map(item.word.erases.flatMap((e) => list(e.n, (i) => [`${e.edit} ${place(e)}/${e.first + i}`, { ...e, count: e.first + i }]))),
  }));
  // Only the second letter of a run says which way it goes.
  const goes = (r) => r.first + total(r.stretches) > 2;
  let sure = true;
  for (const [x, y] of [[A, B], [B, A]]) {
    const spans = within(x.word.first, y.word) && within(x.word.first + x.word.edits - 1, y.word);
    for (const [number, r] of x.runs) {
      const other = y.runs.get(number);
      if (other && goes(r) && goes(other) && r.back !== other.back) return 'contradiction';
      if (other && r.first === 1 && other.first === 1 && JSON.stringify(r.hangs) !== JSON.stringify(other.hangs)) return 'contradiction';
    }
    for (const [where, p] of x.letters) {
      const q = y.letters.get(where);
      // The other stands for the same edit and does not know this letter.
      if (!q && (p.gone ? spans : within(p.edit, y.word))) return 'contradiction';
      if (q && !p.gone && !q.gone && p.edit !== q.edit) return 'contradiction';
      // Where nobody can undo, a word does not say what its author deleted.
      if (!q || (p.gone && !x.undo) || (q.gone && !y.undo)) continue;
      if (p.ch === undefined || q.ch === undefined) sure = false;
      else if (p.ch !== q.ch) return 'contradiction';
    }
    for (const [what, e] of x.erases) {
      if (!within(e.edit, y.word) || y.erases.has(what)) continue;
      // A deletion within the sitting may be told by leaving the letter out.
      const own = place(e) === place(x.word, e.run) ? y.letters.get(`${e.run}/${e.count}`) : undefined;
      if (!own?.gone) return 'contradiction';
    }
  }
  return sure || a.name === b.name ? 'agree' : 'cannot tell';
}
/** May a deleted letter itself go? Only if one of its deletions can neither be undone nor fall any more.
    `over`: the time for undoing it is over, by a clock that this device trusts and from when it first heard of it. The stated time proves nothing.
    `settled`: no removal can reach that sitting any more. `joined`: a later word for that sitting is here. What an author deleted within it then
    falls only together with the letter. Before that, a removal can still end between the two. */
export const mayGo = (letter, { over = () => true, settled = () => false, joined = () => true } = {}) =>
  letter.by.some((d) => over(d) && (settled(d.sitting) || (d.sitting === letter.edit.sitting && joined(d.sitting))));
