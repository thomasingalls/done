// Replays recordings of real editing with places, checks the text, and measures sizes. See README.md.
//   node measure.mjs <folder with recordings>            every recording, a fresh source after every 1,000 letters
//   node measure.mjs <folder with recordings> 100        the same, after every 100
// Each recording runs in a process of its own, a few at a time.
import { readFileSync, readdirSync } from 'node:fs';
import { execFile } from 'node:child_process';
import { availableParallelism } from 'node:os';
import { basename, join } from 'node:path';
import { promisify } from 'node:util';
import { gunzipSync } from 'node:zlib';
import { Source, between, compare, fullSize, recordSize } from './places.mjs';

/** Random names, the same at every run of this script. */
export function names(seed) {
  let a = seed >>> 0;
  const next = () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return (t ^ (t >>> 14)) >>> 0;
  };
  return () => (next() % 0x400000) * 0x4000000 + (next() % 0x4000000) + 1;
}

export class Author {
  constructor(freshName, sitting) {
    Object.assign(this, { freshName, sitting, typed: 0, source: null });
  }
  /** Where the next letter goes, given the letter above it and the next thing below that which this author knows of. */
  put(p, q) {
    if (this.typed++ % this.sitting === 0) this.source = new Source(this.freshName());
    return between(p, q, this.source, this.freshName);
  }
}

/** One author. `doc` holds only the letters that are left. What was deleted is remembered until the sitting ends:
    `after` is the next thing below a letter, shown or deleted, and counts only in the sitting that wrote it down. */
function replayLine(recording, author, typed) {
  const start = {};
  let doc = [];
  const next = (above, q) => (above.after && above.by === author.source ? above.after : q);
  for (const { patches } of recording.txns)
    for (const [pos, gone, text] of patches) {
      let above = doc[pos - 1] ?? start;
      if (gone) Object.assign(above, { after: next(above, doc[pos]), by: author.source });
      const q = doc[pos + gone] ?? null;
      const fresh = [];
      for (const ch of text) {
        const below = next(above, q);
        const x = Object.assign(author.put(above === start ? null : above, below), { ch });
        Object.assign(above, { after: x, by: author.source });
        Object.assign(x, { after: below, by: author.source });
        fresh.push((above = x));
        typed(x);
      }
      if (fresh.length < 50_000) doc.splice(pos, gone, ...fresh);
      else doc = doc.slice(0, pos).concat(fresh, doc.slice(pos + gone));
    }
  return { doc, all: null };
}

/** Several authors who see each other's work only as the recording says. */
function replayGraph(recording, authors, typed) {
  const { txns } = recording;
  let all = []; // Every letter ever typed, in order, with how it stands in the version being looked at.
  const wrote = [], removed = [];
  const turn = (i, on) => {
    for (const x of wrote[i]) x.here = on;
    for (const x of removed[i]) x.gone += on ? 1 : -1;
  };
  let version = [], ties = 0;
  const moveTo = (target) => {
    // Walk back from both versions, newest first, and split what only one of them contains.
    const side = new Map();
    const queue = [];
    const add = (i, bit) => {
      if (!side.has(i)) (side.set(i, 0), queue.push(i));
      side.set(i, side.get(i) | bit);
    };
    version.forEach((i) => add(i, 1));
    target.forEach((i) => add(i, 2));
    const off = [], on = [];
    let open = queue.filter((i) => side.get(i) !== 3).length;
    while (open > 0) {
      let k = 0;
      for (let j = 1; j < queue.length; j++) if (queue[j] > queue[k]) k = j;
      const i = queue.splice(k, 1)[0], bits = side.get(i);
      if (bits === 1) off.push(i);
      if (bits === 2) on.push(i);
      for (const parent of txns[i].parents) add(parent, bits);
      open = queue.filter((j) => side.get(j) !== 3).length;
    }
    off.forEach((i) => turn(i, false));
    on.reverse().forEach((i) => turn(i, true));
    version = target;
  };
  /** Where a letter of `all` is, or would be. */
  const find = (x, from = 0) => {
    let lo = from, hi = all.length;
    while (lo < hi) {
      const mid = (lo + hi) >> 1;
      if (compare(all[mid], x) < 0) lo = mid + 1;
      else hi = mid;
    }
    return lo;
  };
  /** Runs of others, not yet seen here, that could stand on either side of `x` as far as anyone saw. */
  const eitherWay = (x, p, q) => {
    Object.assign(x, { p, q });
    let n = 0;
    for (let k = p ? find(p) + 1 : 0, end = q ? find(q) : all.length; k < end; k++) {
      const y = all[k];
      if (!y.here && 'p' in y && (!y.p || compare(y.p, x) < 0) && (!y.q || compare(x, y.q) < 0)) n++;
    }
    return n;
  };
  txns.forEach((txn, i) => {
    moveTo(txn.parents);
    let doc = all.filter((x) => x.here && x.gone === 0);
    (wrote[i] = []), (removed[i] = []);
    // The next thing below a letter that this version contains, shown or deleted.
    const below = new Map();
    const nextKnown = (p) => {
      if (below.has(p)) return below.get(p);
      let k = p ? find(p) + 1 : 0;
      while (k < all.length && !all[k].here) k++;
      return all[k] ?? null;
    };
    for (const [pos, gone, text] of txn.patches) {
      let p = doc[pos - 1] ?? null;
      const q = nextKnown(p);
      const fresh = [];
      for (const ch of text) {
        const x = Object.assign(authors[txn.agent].put(p, q), { ch, here: true, gone: 0 });
        below.set(p, x);
        below.set(x, q);
        fresh.push((p = x));
        typed(x);
      }
      if (fresh.length) ties += eitherWay(fresh[0], doc[pos - 1] ?? null, q);
      const old = doc.slice(pos, pos + gone);
      if (fresh.length < 50_000) doc.splice(pos, gone, ...fresh);
      else doc = doc.slice(0, pos).concat(fresh, doc.slice(pos + gone));
      for (const x of old) (x.gone++, removed[i].push(x));
      wrote[i].push(...fresh);
    }
    if (wrote[i].length) {
      const fresh = wrote[i].slice().sort(compare);
      const merged = [];
      let from = 0;
      for (const x of fresh) {
        const lo = find(x, from);
        for (; from < lo; from++) merged.push(all[from]);
        merged.push(x);
      }
      for (; from < all.length; from++) merged.push(all[from]);
      all = merged;
    }
    version = [i];
  });
  moveTo(txns.map((_, i) => i).filter((i) => txns[i].numChildren === 0));
  return { doc: all.filter((x) => x.here && x.gone === 0), all, ties };
}

const at = (sorted, share) => sorted[Math.min(sorted.length - 1, Math.floor(share * sorted.length))];
export function summary(list) {
  const s = Uint32Array.from(list).sort();
  return { mean: s.reduce((a, b) => a + b, 0) / s.length, p50: at(s, 0.5), p99: at(s, 0.99), max: s[s.length - 1] };
}

export function measure(recording, sitting, seed = 1) {
  const freshName = names(seed);
  const agents = recording.kind === 'concurrent' ? recording.numAgents : 1;
  const authors = Array.from({ length: agents }, () => new Author(freshName, sitting));
  const full = [], listed = [], steps = [], first = [];
  const runs = new Set();
  let letters = 0;
  const typed = (x) => {
    letters++;
    full.push(fullSize(x));
    listed.push(fullSize(x, true));
    steps.push(x.run.depth);
    if (!runs.has(x.run)) (runs.add(x.run), first.push(recordSize(x.run)));
  };
  const { doc, all, ties = 0 } = (recording.kind === 'concurrent' ? replayGraph : replayLine)(recording, recording.kind === 'concurrent' ? authors : authors[0], typed);
  for (const list of [doc, all ?? doc]) for (let i = 1; i < list.length; i++) if (compare(list[i - 1], list[i]) >= 0) throw new Error(`letters ${i - 1} and ${i} are out of order`);
  // What has to stay for the letters that are left: their runs, and the runs those hang from.
  const kept = new Map();
  const reach = (run, count) => {
    const before = kept.get(run);
    kept.set(run, Math.max(before ?? 0, count));
    if (before === undefined && run.parent) reach(run.parent.run, run.parent.count);
    else if (run.parent) kept.set(run.parent.run, Math.max(kept.get(run.parent.run), run.parent.count));
  };
  const live = new Map();
  for (const x of doc) (reach(x.run, x.count), live.set(x.run, (live.get(x.run) ?? 0) + 1));
  let guessed = 0;
  for (const [run, count] of kept) guessed += count - (live.get(run) ?? 0);
  return {
    right: doc.map((x) => x.ch).join('') === recording.endContent, ties,
    letters, left: doc.length, full: summary(full), listed: summary(listed), steps: summary(steps), first: summary(first), runs: runs.size,
    kept: kept.size, emptyRuns: [...kept.keys()].filter((r) => !live.has(r)).length, guessed,
  };
}
export const load = (file) => JSON.parse(gunzipSync(readFileSync(file)));

if (process.argv[1] === import.meta.filename) {
  const [path, sitting = '1000'] = process.argv.slice(2);
  if (path.endsWith('.json.gz')) console.log(JSON.stringify(measure(load(path), Number(sitting))));
  else {
    const files = readdirSync(path).filter((n) => n.endsWith('.json.gz')).sort();
    const results = [];
    const work = files.map((file, i) => [file, i]);
    const one = async () => {
      for (let next = work.shift(); next; next = work.shift())
        results[next[1]] = JSON.parse((await promisify(execFile)(process.execPath, [import.meta.filename, join(path, next[0]), sitting])).stdout);
    };
    await Promise.all(Array.from({ length: Math.min(5, Math.ceil(availableParallelism() / 2)) }, one));
    const f = (n) => (n < 10 ? n.toFixed(1) : Math.round(n).toLocaleString('en'));
    const s = (x) => `${f(x.mean)}, ${f(x.p99)}, ${f(x.max)}`;
    console.log('Mean, 99 of 100, most:\n');
    console.log('| Recording | Text right | Either order fits | Letters typed | Left | Full place, bytes | With a shared list of sources | Steps |');
    console.log('|---|---|---|---|---|---|---|---|');
    results.forEach((r, i) => console.log(`| ${basename(files[i], '.json.gz')} | ${r.right ? 'yes' : '**no**'} | ${r.ties} | ${f(r.letters)} | ${f(r.left)} | ${s(r.full)} | ${s(r.listed)} | ${s(r.steps)} |`));
    console.log('\n| Recording | Runs | Letters per run | New run by reference, bytes: mean, most | Runs kept | Letters typed per kept run | Kept with no letter left | Deleted letters that show |');
    console.log('|---|---|---|---|---|---|---|---|');
    results.forEach((r, i) => console.log(`| ${basename(files[i], '.json.gz')} | ${f(r.runs)} | ${f(r.letters / r.runs)} | ${f(r.first.mean)}, ${f(r.first.max)} | ${f(r.kept)} | ${f(r.letters / r.kept)} | ${f(r.emptyRuns)} | ${f(r.guessed)} of ${f(r.letters - r.left)} |`));
  }
}
