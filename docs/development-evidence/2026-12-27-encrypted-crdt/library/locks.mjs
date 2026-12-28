// One hash stands for all letters of an edit. Each letter has a secret of its own, and all of them follow from one short seed. ../proofs/README.md
// says why. Here a tree is what a device has of it: { seed, letters } for a stretch that is all there, a hash for one that is all gone, and
// otherwise a pair, one for each half. Letters are written in six digits each, so that the size of a tree does not tell which they are. There is one
// way to write each of these. Otherwise anybody could hang something of their own on somebody else's letters, and it would be passed on with them.
import { hash, randomBytes } from 'node:crypto';

const SEED = 16;
const h = (tag, ...parts) => hash('sha256', Buffer.concat([Buffer.from([tag]), ...parts]), 'buffer');
const half = (seed, side) => h(side, seed).subarray(0, SEED);
/** Where `n` letters are cut in two: at the largest power of two below `n`. */
export const cut = (n) => 1 << (31 - Math.clz32(n - 1));
const text = (buffer) => buffer.toString('base64url');
function raw(words, length) {
  const bytes = Buffer.from(words, 'base64url');
  if (bytes.length !== length || text(bytes) !== words) throw new Error('not a seed or a hash');
  return bytes;
}
const digits = (letter) => letter.codePointAt(0).toString(16).padStart(6, '0');
function read(letters) {
  const all = (letters.match(/.{1,6}/g) ?? []).map((six) => String.fromCodePoint(parseInt(six, 16)));
  if (!all.every((letter) => letter.isWellFormed()) || all.map(digits).join('') !== letters) throw new Error('not letters');
  return all;
}

export const freshSeed = () => text(randomBytes(SEED));
/** A tree for some letters, each one whole character. */
export function plant(letters, seed) {
  if (!letters.length) throw new Error('nothing was typed');
  return { seed, letters: letters.map(digits).join('') };
}
const isWhole = (tree) => Object.keys(tree).join() === 'seed,letters';
function halves(tree, n) {
  if (Array.isArray(tree) && tree.length === 2) return tree;
  if (!isWhole(tree)) throw new Error('no such tree');
  const seed = raw(tree.seed, SEED), at = 6 * cut(n);
  return [{ seed: text(half(seed, 0)), letters: tree.letters.slice(0, at) }, { seed: text(half(seed, 1)), letters: tree.letters.slice(at) }];
}
/** The hash that this tree has if it is for `n` letters. Anything else throws. */
export function root(tree, n) {
  if (typeof tree === 'string') return tree;
  if (n === 1 && isWhole(tree)) {
    const [letter, ...more] = read(tree.letters);
    if (more.length) throw new Error('too many letters');
    return text(h(2, raw(tree.seed, SEED), Buffer.from(letter)));
  }
  if (!(n > 1)) throw new Error('no such tree');
  const [first, second] = halves(tree, n);
  return text(h(3, raw(root(first, cut(n)), 32), raw(root(second, n - cut(n)), 32)));
}
/** The letter with this number, or `undefined` if it is gone. */
export function letterAt(tree, n, i) {
  if (typeof tree === 'string') return;
  if (!Array.isArray(tree)) return read(tree.letters.slice(6 * i, 6 * i + 6))[0];
  return i < cut(n) ? letterAt(tree[0], cut(n), i) : letterAt(tree[1], n - cut(n), i - cut(n));
}
export const lettersOf = (tree, n) => Array.from({ length: n }, (_, i) => letterAt(tree, n, i));
/** Only the letters with `stay[i]` are left. No secret stays from which one of the others would follow. */
export function prune(tree, stay) {
  if (typeof tree === 'string' || stay.every(Boolean)) return tree;
  if (!stay.some(Boolean)) return root(tree, stay.length);
  const [first, second] = halves(tree, stay.length), at = cut(stay.length);
  return [prune(first, stay.slice(0, at)), prune(second, stay.slice(at))];
}
/** What two trees with one hash show together. */
export function merge(a, b) {
  if (typeof a === 'string' || (Array.isArray(a) && !Array.isArray(b) && typeof b !== 'string')) return b;
  return Array.isArray(a) && Array.isArray(b) ? a.map((x, i) => merge(x, b[i])) : a;
}

// The seeds of the edits in one sitting follow from one seed as well, in the same way. What a device has of them is a seed for a stretch of edits, `null`
// for one that is gone, and otherwise a pair.

/** How many edits one seed is for. */
export const EDITS = 256;
function branches(node) {
  if (Array.isArray(node) && node.length === 2) return node;
  const seed = raw(node, SEED);
  return [text(half(seed, 0)), text(half(seed, 1))];
}
/** The seed for each edit of the sitting, or `null` where it is gone. */
export function spread(node, n = EDITS) {
  if (node === null) return Array(n).fill(null);
  if (n === 1) return [node];
  return branches(node).flatMap((x) => spread(x, n / 2));
}
/** Only seeds with `stay[i]` are left, and nothing from which another one would follow. The seed of one edit alone is left out as well, because it takes
    fewer bytes beside the letters of that edit. */
export function thin(node, stay) {
  if (node === null || stay.every(Boolean)) return node;
  if (!stay.some(Boolean) || stay.length === 2) return null;
  const at = stay.length / 2, [first, second] = branches(node), left = [thin(first, stay.slice(0, at)), thin(second, stay.slice(at))];
  return left.some(Boolean) ? left : null;
}
/** What two devices have together of the seeds of one sitting. */
export function gather(a, b) {
  if (a === null || typeof b === 'string') return b;
  return Array.isArray(a) && Array.isArray(b) ? a.map((x, i) => gather(x, b[i])) : a;
}
