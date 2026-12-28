// `paths` from ../lean/Order.lean, with a step that is repeated many times written once with a count.
// A place is { run, count }. A run hangs from another place, below it (side 1) or above it (side -1), and then goes on
// downwards or upwards (way 1 or -1). Written out in full, a place is the full place of the run's parent, then `side * name`,
// then `count - 1` times `way * name`.

/** One sitting of one device. It alone may continue the runs that it began. */
export class Source {
  constructor(name) {
    this.name = name;
    this.runs = 0;
  }
}
class Run {
  constructor(source, name, parent, side) {
    Object.assign(this, { source, name, parent, side, number: source.runs++ });
    this.way = 0; // Settled by the second letter.
    this.depth = parent ? parent.run.depth + 1 : 1;
    this.used = 0; // The highest count ever given out, also to letters that are gone.
  }
}

/** The part of `place` that lies in a run at this depth. */
function at(place, depth) {
  let { run, count } = place;
  while (run.depth > depth) ({ run, count } = run.parent);
  return { run, count };
}
/** Is the full place `p` the beginning of the full place `q`? `null` is the start of the document. */
export function begins(p, q) {
  if (p === null) return true;
  if (q.run.depth < p.run.depth) return false;
  const s = at(q, p.run.depth);
  return s.run === p.run && s.count >= p.count;
}
/** Which place comes first. A place that stops is read as if 0 came next. */
export function compare(a, b) {
  if (a.run === b.run && a.count === b.count) return 0;
  const shared = Math.min(a.run.depth, b.run.depth);
  let x = at(a, shared), y = at(b, shared);
  // Climb until both are in one run, or hang from one place.
  while (x.run !== y.run && x.run.parent && y.run.parent) {
    const p = x.run.parent, q = y.run.parent;
    if (p.run === q.run && p.count === q.count) break;
    (x = p), (y = q);
  }
  const first = (run) => run.side * run.name;
  if (x.run !== y.run) return first(x.run) - first(y.run);
  const next = (place) => (place.run.depth === x.run.depth ? 0 : first(at(place, x.run.depth + 1).run));
  const onward = x.run.way * x.run.name;
  return (x.count < y.count ? next(a) : x.count > y.count ? onward : next(a)) - (x.count < y.count ? onward : next(b));
}
/**
 * A place for something typed directly below `p`. `q` is the next thing below `p` that this device knows of, shown or deleted.
 * Either may be `null` at an end of the document. If what stood here was just deleted, it is `q`, and what replaces it goes
 * directly above it, before anything that others have typed behind it meanwhile.
 */
export function between(p, q, source, freshName) {
  const above = q !== null && begins(p, q);
  const [from, side] = above ? [q, -1] : [p, 1];
  // Continue one's own run past every count ever used in it, or begin a new one.
  let run = from?.run;
  if (!run || run.source !== source || (run.way !== side && !(run.way === 0 && from.count === 1))) run = new Run(source, freshName(), from, side);
  else run.way = side;
  return { run, count: ++run.used };
}

const varint = (n) => (n < 128 ? 1 : n < 16384 ? 2 : n < 2097152 ? 3 : 4);
const NAME = 16;
/** A count with the side and the way, two bits. */
const countSize = (place) => varint(place.count * 4);
/** Bytes for the whole place. A source is named in full once in a place, and by one byte after that.
    With a list of sources that everybody has, two bytes are enough from the start. */
export function fullSize(place, listed = false) {
  const key = listed ? 'listedSize' : 'restSize';
  let { run } = place;
  if (run[key] === undefined) {
    const seen = new Set();
    let bytes = 0;
    for (let r = run; r; r = r.parent?.run) {
      bytes += 1 + varint(r.number) + (listed ? 1 : seen.has(r.source) ? 0 : NAME) + (r.parent ? countSize(r.parent) : 0);
      seen.add(r.source);
    }
    run[key] = bytes;
  }
  return run[key] + countSize(place);
}
/** Bytes for saying where a new run hangs, to a reader who knows the run it hangs from. */
export function recordSize(run) {
  return 1 + varint(run.number) + (run.parent ? NAME + varint(run.parent.run.number) + countSize(run.parent) : 0);
}
/** The place written out as in Lean. */
export function writeOut(place) {
  const { run, count } = place;
  return [...(run.parent ? writeOut(run.parent) : []), run.side * run.name, ...Array(count - 1).fill(run.way * run.name)];
}
