// The tables in README.md. Sizes are sums over what whoIsIn and sealTo give. check-real.mjs compares the size of a sealed secret with real bytes.
//   node measure.mjs    half a minute
import { randomBytes } from 'node:crypto';
import { DEPTH, first, freshTree, own, person, sealTo, whoIsIn } from './keys.mjs';
import { random } from './group.mjs';
import { ENTRY, HEAD, SIGNED_KEY, open, publicOf, seal, sealSize } from './seal.mjs';

const NAME = 32, PEOPLE = 40000;
const LINKS = 2 * NAME; // The statement that this device signed before, and the last one that it had heard. More if several were signed apart.
const removalSize = (devices) => HEAD + LINKS + (2 + devices) * NAME; // The permission, who, and the last accepted statement of each device.
const shutSize = HEAD + LINKS + 2 * NAME; // Which device, and its last accepted statement.
const addSize = HEAD + LINKS + 2 * NAME + SIGNED_KEY; // The new device, what is sealed, and its own key.
const admissionSize = HEAD + LINKS + 5 * NAME + 4; // The permission, who, their device, the page, what is sealed; and the place.
const placeSize = 32 + 16 + 32 * (DEPTH + 1); // A secret for each branch, sealed at once.

const pick = random(11), f = (n) => n.toLocaleString('en');
const size = (n) => (n < 1000 ? `${Math.round(n)} B` : n < 1e6 ? `${(n / 1000).toFixed(1)} KB` : `${(n / 1e6).toFixed(1)} MB`);
const middle = (times, make) => Array.from({ length: times }, make).sort((a, b) => a - b)[times >> 1];
const table = (head, rows) => console.log(`\n| ${head.join(' | ')} |\n|${head.map(() => '---|').join('')}\n${rows.map((r) => `| ${r.join(' | ')} |`).join('\n')}`);

/** `trees` people admit the others apart, as many each. Everybody has one device. */
function group(people, trees = 1) {
  const statements = new Map(), last = new Map();
  const say = (s) => {
    s.before = last.get(s.by);
    last.set(s.by, s.id);
    statements.set(s.id, s);
  };
  const give = (kind, by, under, who, tree, place, more) => say({ id: `${by} ${tree} ${place}`, by, kind, under, who, tree, place, to: [first(who)], knew: [], ...more });
  const admit = (by, under, who, level, tree, place) => give('admit', by, under, who, tree, place, { level, page: null });
  give('place', 'alice/0', 'start', 'alice', 0, 0);
  for (let i = 1; i < trees; i++) admit('alice/0', 'start', `a${i}`, 1, 0, i);
  for (let i = trees; i < people; i++) {
    const by = i % trees, turn = Math.floor(i / trees) - 1;
    by ? admit(`a${by}/0`, `alice/0 0 ${by}`, `p${i}`, Infinity, 0, turn) : admit('alice/0', 'start', `p${i}`, Infinity, 0, trees + turn);
  }
  const remove = (who) => say({ id: `removes ${who}`, by: 'alice/0', kind: 'remove', under: 'start', who, accepts: { [first(who)]: [last.get(first(who))] } });
  return {
    say, remove, last,
    removeSome(n) {
      const out = new Set();
      while (out.size < n) out.add(`p${trees + pick(people - trees)}`);
      for (const who of out) remove(who);
      return this;
    },
    newPlaces() {
      [...whoIsIn(statements).devices].forEach((d, i) => give('place', 'alice/0', 'start', person(d), 'fresh', i));
      return this;
    },
    entries: () => sealTo(whoIsIn(statements)).length,
  };
}
const outs = [0, 1, 2, 10, 100, 1000];
table(['People', ...outs.map((n) => (n ? `${f(n)} out` : 'Nobody out')), 'Sealed to each person instead'],
  [10, 100, 1000, PEOPLE].map((n) => [f(n), ...outs.map((o) => (o < n / 2 ? size(sealSize(middle(n < PEOPLE ? 101 : 7, () => group(n).removeSome(o).entries()))) : '')), size(sealSize(n))]));

table([`${f(PEOPLE)} people, admitted by`, 'Nobody out', '2 out', 'The tree of one of them is lost', '2 out, after one of them gave everybody a new place'], [1, 5, 40, 400, 4000].map((n) => {
  const cheated = group(PEOPLE, n);
  if (n > 1) cheated.remove('a1');
  const cells = [group(PEOPLE, n).entries(), middle(3, () => group(PEOPLE, n).removeSome(2).entries()), n > 1 ? cheated.entries() : PEOPLE, group(PEOPLE, n).newPlaces().removeSome(2).entries()];
  return [f(n), ...cells.map((c) => size(sealSize(c)))];
}));

/** Somebody with three devices loses the first of them. */
const lostPhone = (who) => {
  const g = group(PEOPLE), accepts = () => [g.last.get(`${who}/0`)];
  for (const n of [1, 2]) g.say({ id: `${who} adds ${n}`, by: `${who}/0`, kind: 'add', device: `${who}/${n}`, places: [] });
  g.say({ id: 'lost', by: `${who}/1`, kind: 'shut', device: `${who}/0`, accepts: accepts(), lost: true });
  return size(sealSize(g.entries()));
};
const tree = freshTree('fresh', Array.from({ length: PEOPLE }, (_, i) => [own(`p${i}`)])), branches = new Set(tree.map(([, name]) => name)).size;
const treeSize = tree.length * ENTRY + branches * SIGNED_KEY;
table([`In a group of ${f(PEOPLE)} that one person admitted`, 'Everybody gets', 'Sent besides', 'Every new secret then takes'], [
  ['An ordinary member with one device, or with ten, is removed', `${size(removalSize(1))}, or ${size(removalSize(10))}`, '', size(sealSize(middle(7, () => group(PEOPLE).removeSome(1).entries())))],
  ['Somebody is admitted', size(admissionSize + SIGNED_KEY), `${size(placeSize + 2 * SIGNED_KEY)} on average, ${size(placeSize + (DEPTH + 1) * SIGNED_KEY)} at most, and the page`, size(sealSize(group(PEOPLE + 1).entries()))],
  ['An ordinary member loses one phone of three', size(shutSize), '', lostPhone('p20000')],
  ['The person who admitted everybody loses one of three, and knows when', size(shutSize), '', lostPhone('alice')],
  ['The secrets of that tree may have been copied', size(shutSize), '', size(sealSize(PEOPLE))],
  // Everybody who is in, by what its maker had heard, in the order of their names. So nobody has to be told who got which place.
  ['Everybody gets a place in a fresh tree', size(HEAD + LINKS + 2 * NAME), `${size(PEOPLE * SIGNED_KEY)} of own keys fetched by one device, then ${size(treeSize)}, of which each fetches ${size((DEPTH + 1) * (ENTRY + SIGNED_KEY))}`, size(sealSize(group(PEOPLE).entries()))],
]);

table(['People', 'What everybody keeps to know who is in', 'All public keys of the branches, signed', 'Keys to fetch for a first secret with 2 out', 'With 100 out'], [100, 1000, PEOPLE].map((n) => {
  const all = new Set(freshTree('t', Array.from({ length: n }, () => ['k'])).map(([, name]) => name)).size;
  return [f(n), size(n * (admissionSize + SIGNED_KEY)), size(all * SIGNED_KEY), ...[2, 100].map((o) => (o < n / 2 ? size(SIGNED_KEY * middle(5, () => group(n).removeSome(o).entries())) : ''))];
}));

/** A working day in the large group. A hundred people write a thousand messages, and ten changes are made. News and new secrets take a while.
    A message names its secret and the last statements that its writer had heard, which are more than one if they were signed apart. */
const day = (minutes) => {
  const at = () => pick(480 * 60) / 60, reaches = (from, by) => Array.from({ length: 100 }, (_, i) => (i === by ? from : from - Math.log(1 - (1 + pick(1e6 - 1)) / 1e6) * minutes));
  const make = () => ({ at: at(), by: pick(100) }), knows = (one, other) => other.heard[one.by] <= one.at;
  const changes = Array.from({ length: 10 }, make).map((c) => ({ ...c, heard: reaches(c.at, c.by) })), secrets = [];
  let unaware = 0, lasts = 0;
  for (const m of Array.from({ length: 1000 }, make).sort((a, b) => a.at - b.at)) {
    const known = changes.filter((c) => knows(m, c));
    unaware += changes.filter((c) => c.at <= m.at && !known.includes(c)).length;
    lasts += Math.max(1, known.filter((c) => !known.some((later) => later !== c && knows(later, c))).length);
    if (!secrets.some((s) => s.known.join() === known.map((c) => c.at).join() && knows(m, s))) secrets.push({ known: known.map((c) => c.at), heard: reaches(m.at, m.by) });
  }
  return { secrets: secrets.length, unaware: unaware / changes.length, lasts: lasts / 1000 };
};
const large = middle(5, () => group(PEOPLE).removeSome(25).entries()), largeSize = sealSize(large);
table(['News takes, on average', 'New secrets in a day', `Together, at ${size(largeSize)} each`, 'For each of the 1,000 messages', 'Messages that a newcomer has to be handed'],
  [[1 / 60, 'A second'], [1, 'A minute'], [10, 'Ten minutes'], [60, 'An hour'], [Infinity, 'Nobody hears anything all day']].map(([minutes, name]) => {
    const [n, unaware, lasts] = ['secrets', 'unaware', 'lasts'].map((what) => middle(9, () => day(minutes)[what]));
    return [name, n, size(n * largeSize), size((n * largeSize) / 1000 + NAME * (1 + lasts)), unaware < 1 ? 'Fewer than 1' : `${Math.round(unaware)}, ${size(HEAD + 32 + 16 + 32 * unaware)}`];
  }));

/** The fastest of five, because other programs run here too. */
const time = (work) => `${Math.min(...Array.from({ length: 5 }, () => { const t = performance.now(); work(); return performance.now() - t; })).toFixed(1)} ms`;
const mine = Array.from({ length: DEPTH + 2 }, () => randomBytes(32)), secret = randomBytes(32);
const publics = (n) => [...Array.from({ length: n - 1 }, () => publicOf(randomBytes(32))), publicOf(mine[0])];
const few = publics(large), many = publics(5000), sealed = seal(secret, few), crowd = group(PEOPLE).removeSome(25);
console.log(`\nOn this computer: sealing to ${large} keys, or redoing that, ${time(() => seal(secret, few))}. Opening it ${time(() => open(sealed, mine))}. Sealing to 5,000 keys ${time(() => seal(secret, many))}.`);
console.log(`Before everything old can be erased at a relay, every device needs a new own key: ${size(addSize + shutSize)} each, ${size(PEOPLE * (addSize + shutSize))} together.`);
console.log(`Working out from scratch who is in and what to seal to, ${f(PEOPLE)} people: ${time(() => crowd.entries())}.`);
