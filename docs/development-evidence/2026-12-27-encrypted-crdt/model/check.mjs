// Compares the model with what the experiments measured, and prints the examples of README.md.
//   node check.mjs    seconds
import assert from 'node:assert/strict';
import { branches, costs, limits, newSecrets } from './costs.mjs';

const near = (what, says, measured, within) => {
  assert(Math.abs(says - measured) <= within * measured, `${what}: ${says}, measured ${measured}`);
  return Math.abs(says - measured) / measured;
};
// ../keys/README.md, what a new secret takes: people, people out, bytes.
const SECRETS = [[100, 0, 260], [100, 1, 500], [100, 2, 692], [100, 10, 1400], [1000, 0, 404], [1000, 1, 740], [1000, 2, 1100], [1000, 10, 3000], [1000, 100, 12900],
  [40000, 0, 356], [40000, 1, 1000], [40000, 2, 1600], [40000, 10, 5600], [40000, 100, 37100], [40000, 1000, 215000]];
const worst = Math.max(...SECRETS.map(([people, out, bytes]) => near(`${people} people, ${out} out`, 116 + 48 * branches(people, out), bytes, 0.07)));
// The same page, new secrets in a day: a hundred writers, a thousand messages, ten changes.
const DAYS = [[1 / 60, 11], [10, 57], [60, 163], [1e9, 109]], middle = (list) => list.sort((a, b) => a - b)[list.length >> 1];
const days = Math.max(...DAYS.map(([minutes, n]) => near(`news takes ${minutes} minutes`, middle(Array.from({ length: 9 }, (_, i) => newSecrets({ writers: 100, messages: 1000, changes: 10, minutes, seed: 7919 * i + 5 }))), n, 0.07)));
// ../proofs/README.md, all that is kept beside the letters shown: typed, later words, shown, bytes for each letter shown, whether a crowd rewrites it.
const KEPT = [[41470, 16, 31510, 0.8], [85334, 32, 49302, 0.7], [522531, 95, 65218, 3.7], [212489, 67, 56769, 5.7], [93984, 44, 18451, 5.2], [22737, 3, 21148, 0.7], [23720, 27, 21362, 1.6], [458778, 3210, 225684, 7.3, true], [488767, 955, 38142, 28.6, true]];
for (const [typed, words, shown, each, crowd] of KEPT) {
  const c = costs({ people: 1, edits: typed, letters: 1, sittings: words, stays: shown / typed, days: 1, crowd }), says = (c['one device keeps after that time'] - shown - 408) / shown;
  assert(says >= each * 0.95 && says < each * 8, `${typed} letters typed: ${says}, measured ${each}`);
}
console.log(`New secrets: within ${(100 * worst).toFixed(0)}% of 15 measured sizes. New secrets in a day: within ${(100 * days).toFixed(0)}% of 4 counts. Kept: never below any of 9 recordings by more than 5%.`);
// A model that forgets who is out would not pass.
assert.throws(() => SECRETS.forEach(([people, , bytes]) => near('careless', 116 + 48 * branches(people, 0), bytes, 0.07)));

const PHONE = { slower: 5, receives: 50e6, sends: 20e6, keeps: 500e6, works: 300, joins: 10, waits: 3 }, SLOW = { bytes: 250e3, wait: 0.3 };
const APPS = {
  'Five people, a shared notebook for ten years': { people: 5, edits: 40, days: 3650 },
  'Ten authors, a book in a year': { people: 10, edits: 300, stays: 0.2 },
  'A thousand people, a notice board: fifty write ten times a day': { people: 1000, writers: 50, edits: 10, letters: 20, out: 20, changes: 5, stays: 1, sittings: 5 },
  'A thousand people, each hands in one form of 300 letters': { people: 1000, edits: 1, letters: 300, sittings: 1, stays: 1, days: 1 },
  'A thousand people, a chat: each writes twenty messages a day': { people: 1000, edits: 20, letters: 60, sittings: 20, out: 100, changes: 10, stays: 1 },
};
const size = (n) => (n < 1000 ? `${Math.round(n)} B` : n < 1e6 ? `${(n / 1e3).toFixed(0)} KB` : `${(n / 1e6).toFixed(n < 1e7 ? 1 : 0)} MB`);
console.log('\n| Application | A new secret, by branches or to each device | One device receives in a day | It keeps at the end | Somebody new sees the first pages after, and has everything after | Tightest limit, and how much of it is used |\n|---|---|---|---|---|---|');
for (const [name, app] of Object.entries(APPS)) {
  const c = costs(app), all = limits(app, PHONE, SLOW), [first] = all, seconds = (n) => (n < 100 ? `${n.toFixed(0)} s` : `${(n / 60).toFixed(0)} min`);
  const everything = SLOW.wait + c['and for everything'] / SLOW.bytes + c['work for everything, seconds'] * PHONE.slower;
  console.log(`| ${name} | ${size(c['a new secret, by branches'])}, ${size(c['a new secret, to each device'])} | ${size(c['one device receives in a day'])} | ${size(c['one device keeps after that time'])} | ${seconds(all.find((x) => x.what.startsWith('time until')).used)}, ${seconds(everything)} | ${first.what.split(',')[0]}, ${first.share < 0.1 ? (100 * first.share).toFixed(1) : (100 * first.share).toFixed(0)}% |`);
}
