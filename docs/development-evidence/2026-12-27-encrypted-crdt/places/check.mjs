// Tries to break the places, then says how fast hostile typing makes them grow.
//   node check.mjs                        a few seconds
//   node check.mjs /path/to/lean/bin      also compares hundreds of places with the ones the Lean definitions give
import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { copyFileSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { Source, begins, between, compare, fullSize, recordSize, writeOut } from './places.mjs';
import { names } from './measure.mjs';

const need = (ok, why) => {
  if (!ok) throw new Error(why);
};
const random = (seed) => {
  const next = names(seed);
  return (n) => next() % n;
};
/** Compares two places written out, a place that stops being read as if 0 came next. */
const plain = (a, b) => {
  const x = [...writeOut(a), 0], y = [...writeOut(b), 0];
  for (let i = 0; ; i++) if (x[i] !== y[i]) return x[i] - y[i];
    else if (i === x.length - 1) return 0;
};
/** Several devices that type, delete, meet and restart. Each remembers what it deleted until it restarts, or forgets it at once. */
function session(seed, { devices = 4, turns = 400, restart = (device, freshName) => new Source(freshName()) } = {}) {
  const pick = random(seed), freshName = names(seed + 1);
  // A few small names now and then, so that ties and neighbours in value do occur.
  const name = () => (pick(3) ? freshName() : 1 + pick(50) * 1000 + freshName() % 1000);
  const all = Array.from({ length: devices }, (_, i) => ({ doc: [], gone: new Set(), known: [], remembers: i % 2 === 0, source: new Source(name()) }));
  const drop = (me, x) => {
    me.gone.add(x);
    if (me.remembers) (me.known.push(x), me.known.sort(compare));
  };
  const made = [];
  for (let t = 0; t < turns; t++) {
    const me = all[pick(devices)];
    const act = pick(12);
    if (act < 6) {
      let i = pick(me.doc.length + 1);
      const down = pick(3) > 0;
      for (let k = pick(5); k >= 0; k--) {
        const p = me.doc[i - 1] ?? null, shown = me.doc[i] ?? null;
        const q = me.known.find((d) => (!p || compare(d, p) > 0) && (!shown || compare(d, shown) < 0)) ?? shown;
        const x = between(p, q, me.source, name);
        need(p === null || plain(p, x) < 0, 'above its upper neighbour');
        need(q === null || plain(x, q) < 0, 'below its lower neighbour');
        made.push({ x, p, q });
        me.doc.splice(i, 0, x);
        if (down) i++;
        // Sometimes a slip is deleted and typing goes on.
        if (pick(4) === 0) (drop(me, x), me.doc.splice(me.doc.indexOf(x), 1), down && i--);
      }
    } else if (act < 8 && me.doc.length) {
      for (const x of me.doc.splice(pick(me.doc.length), 1 + pick(4))) drop(me, x);
    } else if (act < 11) {
      const you = all[pick(devices)];
      for (const x of you.gone) me.gone.add(x);
      me.doc = [...new Set([...me.doc, ...you.doc])].filter((x) => !me.gone.has(x)).sort(compare);
    } else (me.source = restart(me, name)), (me.known = []);
  }
  return { all, made };
}

const sessions = Array.from({ length: 60 }, (_, i) => session(i * 7 + 1));
let pairs = 0;
for (const { made } of sessions) {
  const xs = made.map((m) => m.x);
  for (let i = 0; i < xs.length; i += 3) for (let j = 0; j < i; j += 5) {
    const c = plain(xs[i], xs[j]);
    need(c !== 0, 'two letters have one place');
    need(Math.sign(c) === Math.sign(compare(xs[i], xs[j])), 'the short way of comparing gives another order');
    const a = writeOut(xs[i]), b = writeOut(xs[j]);
    need(begins(xs[i], xs[j]) === (a.length <= b.length && a.every((v, k) => v === b[k])), 'the short way of asking whether one place begins another');
    pairs++;
  }
  const seen = new Set(xs.map((x) => writeOut(x).join()));
  need(seen.size === xs.length, 'two letters have one place');
}
console.log(`${sessions.length} sessions of four devices, ${sessions.reduce((n, s) => n + s.made.length, 0)} letters: each lands where it was put, no place is used twice, ${pairs} pairs compared both ways`);

// People who type at one spot without seeing each other, downwards or upwards, with slips and restarts.
const timesMixed = (between, compare) => {
  let mixed = 0;
  for (let seed = 0; seed < 400; seed++) {
    const pick = random(seed + 5000), freshName = names(seed + 9000), base = new Source(freshName());
    const doc = [];
    for (let i = 0; i < 6; i++) {
      const at = pick(doc.length + 1);
      doc.splice(at, 0, between(doc[at - 1] ?? null, doc[at] ?? null, base, freshName));
    }
    const at = pick(doc.length + 1), p = doc[at - 1] ?? null, q = doc[at] ?? null;
    const people = Array.from({ length: 3 }, (_, who) => {
      let source = new Source(freshName());
      const mine = [], down = pick(2) === 0;
      for (let k = 0; k < 12; k++) {
        if (pick(5) === 0) source = new Source(freshName());
        const x = down ? between(mine.at(-1) ?? p, q, source, freshName) : between(p, mine[0] ?? q, source, freshName);
        x.who = who;
        if (pick(6)) down ? mine.push(x) : mine.unshift(x);
      }
      return mine;
    });
    const order = people.flat().sort(compare).map((x) => x.who).join('');
    if (!/^(.)\1*(.)\2*(.)\3*$/.test(order)) mixed++;
  }
  return mixed;
};
need(timesMixed(between, compare) === 0, 'what people typed at one spot was mixed');
// The same question put to fractions, which are known to mix.
const fractions = timesMixed(
  (p, q, source) => ({ top: (p?.top ?? 0) + (q?.top ?? 1), low: (p?.low ?? 1) + (q?.low ?? 0), name: source.name }),
  (a, b) => a.top * b.low - b.top * a.low || a.name - b.name,
);
need(fractions > 200, 'the check for mixing finds nothing');
console.log(`400 times three people typed at one spot unseen, upwards or downwards, with slips and restarts: never mixed. Plain fractions mix ${fractions} times`);

// Alice corrects a full stop to a comma while Bob types on behind it. The comma has to stay in front of what Bob typed.
const corrected = (remembers) => {
  let wrong = 0;
  for (let seed = 1; seed <= 200; seed++) {
    const freshName = names(seed), before = new Source(freshName()), alice = new Source(freshName()), bob = new Source(freshName());
    const s = between(null, null, before, freshName), stop = between(s, null, before, freshName), end = between(stop, null, new Source(freshName()), freshName);
    const comma = between(s, remembers ? stop : end, alice, freshName), the = between(stop, end, bob, freshName);
    if (compare(comma, the) > 0) wrong++;
  }
  return wrong;
};
need(corrected(true) === 0, 'a correction went behind what somebody else typed meanwhile');
need(corrected(false) > 50, 'the check for corrections finds nothing');
console.log(`200 times a full stop became a comma while somebody typed on behind it: always in front. If the full stop is forgotten first, it is wrong ${corrected(false)} times`);

// Without the rule about restarts, a copy put back to an earlier state uses places again.
let twice = 0;
for (let seed = 1; seed <= 20; seed++) {
  const freshName = names(seed), source = new Source(freshName());
  const first = between(null, null, source, freshName);
  const backup = { run: first.run, used: first.run.used };
  const lost = between(first, null, source, freshName);
  backup.run.used = backup.used; // The device is restored and goes on as if nothing had happened.
  if (compare(lost, between(first, null, source, freshName)) === 0) twice++;
  need(compare(lost, between(first, null, new Source(freshName()), freshName)) !== 0, 'a fresh source used an old place');
}
need(twice === 20, 'the check for places used twice finds nothing');
console.log('A restored device that continues its old run uses a place twice, 20 times of 20. One that begins a new run never does');

// A run may be forgotten by some readers and known to others. Its name vouches for where it hangs.
const nameOf = (r) => createHash('sha256').update(JSON.stringify([r.parent, r.count, r.side, r.source, r.number])).digest('hex');
const honest = { parent: 'run 1', count: 4, side: 1, source: 'Dave', number: 0 };
need([{ parent: 'run 2' }, { count: 3 }, { side: -1 }, { source: 'Bob' }, { number: 1 }].every((lie) => nameOf({ ...honest, ...lie }) !== nameOf(honest)), 'a false record has the right name');
console.log('A record that lies about where a forgotten run hangs does not fit the name of that run');

console.log('\n| Hostile edits, each between the last two letters | Steps | Full place, bytes | The same, restarting each time | New run by reference |\n|---|---|---|---|---|');
const grow = (restarts) => {
  const freshName = names(3), at = [];
  let source = new Source(freshName()), p = null, q = null;
  for (let n = 1; n <= 10_000; n++) {
    if (restarts) source = new Source(freshName());
    const x = between(p, q, source, freshName);
    need(x.run.depth <= Math.max(p?.run.depth ?? 0, q?.run.depth ?? 0) + 1, 'one edit added two steps');
    n % 2 ? (p = x) : (q = x);
    if ([10, 100, 1000, 10_000].includes(n)) at.push([n, x.run.depth, fullSize(x), recordSize(x.run)]);
  }
  return at;
};
const f = (n) => n.toLocaleString('en'), again = grow(true);
grow(false).forEach(([n, steps, full, first], i) => console.log(`| ${f(n)} | ${f(steps)} | ${f(full)} | ${f(again[i][2])} | ${first} |`));

if (process.argv[2]) {
  // Small names, because Lean writes a place out in full.
  const cases = [];
  for (let seed = 1; cases.length < 600; seed++) for (const { x, p, q } of session(seed * 13, { devices: 3, turns: 25 }).made)
    if (p && q && writeOut(x).length < 60) cases.push([writeOut(p), writeOut(q), x.run.name, writeOut(x)]);
  const folder = mkdtempSync(join(tmpdir(), 'places-'));
  try {
    const lean = (...args) => execFileSync(join(process.argv[2], 'lean'), args, { cwd: folder, env: { LEAN_PATH: folder, PATH: '/usr/bin:/bin', HOME: folder }, encoding: 'utf8' });
    for (const n of ['Order', 'Growth']) (copyFileSync(join(import.meta.dirname, '..', 'lean', `${n}.lean`), join(folder, `${n}.lean`)), lean('-o', `${n}.olean`, `${n}.lean`));
    const list = (l) => `[${l.join(', ')}]`;
    const row = ([p, q, n, x]) => `(${list(p)}, ${list(q)}, ${n - 1}, ${list(x)})`;
    const parts = Array.from({ length: Math.ceil(cases.length / 20) }, (_, i) => cases.slice(i * 20, i * 20 + 20).map(row).join(', '));
    writeFileSync(join(folder, 'Cases.lean'), `import Growth
open Ecrdt.Order Ecrdt.Growth
def right (l : List (List Int × List Int × Nat × List Int)) : Bool := l.all fun (p, q, n, x) => paths.before p q && (List.range 60).any fun k => hang p q n ++ List.replicate k (Int.ofNat n + 1) == x || hang p q n ++ List.replicate k (Int.negSucc n) == x
${parts.map((l, i) => `def r${i} := right [${l}]`).join('\n')}
#eval s!"${cases.length} {${parts.map((_, i) => `r${i}`).join(' && ')}}"
`);
    const said = lean('Cases.lean').trim();
    need(said === `"${cases.length} true"`, `Lean disagrees: ${said}`);
    console.log(`\n${cases.length} places are the ones the Lean definition gives`);
  } finally {
    rmSync(folder, { recursive: true });
  }
}
