// The records that people sign. What is said is written as text, and the name of a record is the hash of that text. So a record can only mention what was
// there before it, and no two records have one name. Alone it travels as [what is said, signature], and many together as in rows.mjs.
import { hash } from 'node:crypto';
import { isSigned, signed } from './sealing.mjs';

const like = (pattern) => (x) => typeof x === 'string' && pattern.test(x);
/** Whatever can be turned into bytes and back. Half a character cannot, and would be lost in a row. */
const text = (x) => typeof x === 'string' && x.isWellFormed();
/** Bytes, spelled in the one way. Otherwise somebody who is out could go on under another spelling of the same keys. */
const spelled = (x) => Buffer.from(x, 'base64url').toString('base64url') === x;
const name = (x) => like(/^[\w-]{43}$/)(x) && spelled(x), someone = (x) => like(/^[\w-]{86}$/)(x) && spelled(x);
const number = (x) => Number.isSafeInteger(x) && x >= 0, yesNo = (x) => typeof x === 'boolean';
const item = (x) => like(/^[\w-]{43}\/(0|[1-9]\d*)$/)(x) && spelled(x.slice(0, 43)) && number(Number(x.slice(44)));
const one = (...values) => (x) => values.includes(x), maybe = (test) => (x) => x === null || test(x);
const list = (test) => (x) => Array.isArray(x) && x.every(test), pair = (a, b) => (x) => Array.isArray(x) && x.length === 2 && a(x[0]) && b(x[1]);
/** The most letters in one edit, and the most things that one edit can name. Each letter also stands for all that the edit names, so there is a limit on
    both together. Otherwise a few bytes could keep a device busy for hours. */
export const MOST = 4096;
const named = ({ needs, hides, reverses, erases }) => needs.length + hides.length + reverses.length + erases.length;
/** How much of a sitting, or of a row, an edit fills. FULL is 256 ordinary edits, or fewer large ones. */
export const weigh = (edit) => Math.max(256, edit.makes + named(edit)), FULL = 256 * 256;

/** What every release can read of a record, also of kinds that it does not know. */
const HEAD = {
  kind: text, doc: name, author: someone, part: text,
  permits: list(name), // The permissions it was made under, by name. The founder needs none.
  under: number, // The number of the first of these.
};
/** An act has the name of its edit and a number. A letter is the act that typed it. An edit that makes nothing is one act. */
const EDIT = {
  ...HEAD,
  nonce: maybe(text), // Chance, in the first edit of a sitting. So two devices with one past never write the same edit.
  before: maybe(name), // Its author's edit before it in this part, and how many there were.
  count: number,
  after: maybe(item), // One act in the same note that its author had seen.
  heard: list(name), // The last rules about this part that its author had. Each of those names the ones before it.
  despite: maybe(number), // The highest number among them. Whoever types in a note goes on past deletions of it that were refused up to there.
  makes: (x, edit) => number(x) && Math.max(1, x) * Math.max(1, named(edit)) <= MOST, // How many items.
  lock: maybe(name), // Stands for the letters. A note has none.
  place: maybe(pair(item, one('above', 'below'))), // Where its first item hangs, or null in an empty note. The others follow below it.
  needs: list(item), // Acts that have to count for this one to count, such as the note a letter is typed in. What it makes stands behind them.
  hides: list(item), reverses: list(pair(item, item)), erases: list(item), // A pair is an act that hid something, and what comes back.
  undoes: maybe(item), // A claim to be undoing one of its author's own items.
};
const RULE = {
  kind: text, doc: name, author: someone, turn: number, who: someone, part: text, right: one('read', 'write'), allow: yesNo,
  past: yesNo, // A right to read that includes what was deleted.
  known: list(item), // Acts that a refusal still honours, or that a permission takes in.
  before: list(name), // The last rules about this part.
};
/** The later word for a sitting. */
const WORD = {
  ...HEAD,
  before: name, // The last edit of the sitting. That one names the edit before it, and so on.
  from: (x, { before }) => maybe(name)(x) && x !== before, // The last edit before the sitting.
  touches: (x) => list(item)(x) && x.length <= FULL, // Every note in which those edits did something.
};
const KINDS = new Map([['edit', EDIT], ['rule', RULE], ['word', WORD]]);

/** Throws unless this has the form of a record. A kind that this release does not know is `newer`. Whatever else that says is only kept, because its
    fields need not mean here what they mean in the other kinds. */
function understand(said) {
  const known = KINDS.get(said.kind), shape = Object.entries(known ?? HEAD), fields = Object.keys(said), about = JSON.stringify(said);
  if (known && fields.length !== shape.length) throw new Error('too much or too little');
  if (!shape.every(([field, test], i) => fields[i] === field && test(said[field], said))) throw new Error('not a record');
  return { ...Object.fromEntries(shape.map(([field]) => [field, said[field]])), newer: !known, name: hash('sha256', about, 'base64url'), about };
}
/** The records for what one person said, one after the other. Each names the one before it, so the signature under the last one stands for all. */
export function vouched(row, signature) {
  const records = row.map(understand), last = records.at(-1);
  if (!records.every((record, i) => i === 0 || record.before === records[i - 1].name)) throw new Error('one does not name the one before it');
  if (!isSigned(last.author, last.about, signature)) throw new Error('not signed by its author');
  Object.assign(last, { signature, words: JSON.stringify([row.at(-1), signature]) });
  return records;
}
/** Reads a record that travels alone. Throws unless its author signed exactly this, in the one way to write it. */
export function read(words) {
  const [said, signature] = JSON.parse(words);
  if (JSON.stringify([said, signature]) !== words) throw new Error('not written in the one way');
  return vouched([said], signature)[0];
}
export const write = (me, said) => JSON.stringify([said, signed(me, JSON.stringify(said))]);
/** What a new edit says unless told otherwise. */
export const PLAIN = {
  kind: 'edit', doc: null, author: null, part: null, permits: [], under: 0, nonce: null, before: null, count: 0, after: null, heard: [], despite: null,
  makes: 0, lock: null, place: null, needs: [], hides: [], reverses: [], erases: [], undoes: null,
};
/** The acts of an edit: one for each item, or one if it makes nothing. They share all but their name. */
export const actsOf = (edit) => Array.from({ length: Math.max(1, edit.makes) }, (_, i) => ({ ...edit, name: `${edit.name}/${i}`, edit: edit.name, number: i }));
