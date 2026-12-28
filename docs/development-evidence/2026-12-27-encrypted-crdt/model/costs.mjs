// What the library takes for a given application, on given devices and a given network. The library sets no limit here. The application does.
//   import { costs, limits } from './costs.mjs'
// Every number below was measured in one of the three experiments, or is a sum of fields from them. check.mjs compares.

/** One edit on its way: signature, hash, seals, label and the rest, without its letters. */
const EDIT = 212, STEP = 256;
/** Kept for each letter ever typed, and for each later word. Few authors: the dearest of seven recordings. A crowd that rewrites one text: the dearer of two. */
const KEPT = { few: 1.5, crowd: 3.7 }, WORD = 120;
const HEAD = 84, ENTRY = 48, SIGNED_KEY = 96;
/** Who somebody is, who admitted them, and their own key. A removal takes less. */
const ADMITTED = 408;
/** Seconds on one laptop. A phone is given as so many times slower. */
const SECONDS = { signature: 0.00009, agreement: 0.000035, letter: 0.000009 };

/** The branches of one tree of `n` places in which everybody is in, on average, if `out` of them are out by chance. */
export function branches(n, out) {
  if (out >= n) return 0;
  // The chance that none of `size` places is out.
  const none = (size) => { let p = 1; for (let i = 0; i < size && p > 0; i++) p *= Math.max(0, n - out - i) / (n - i); return p; };
  let sum = 0;
  for (let level = 0, size = 1; size <= n; level++, size *= 2) {
    const whole = Math.floor(n / size), pairs = Math.floor(n / (2 * size));
    // A branch counts if everybody in it is in and the larger one around it has somebody out, or is not full.
    sum += none(size) * whole - (pairs && none(2 * size) * 2 * pairs);
  }
  return sum;
}
const secret = (entries) => HEAD + 32 + ENTRY * entries;

/** How many new secrets a day takes. Whoever has not heard of one that fits what they know has to make one. News takes `minutes` on average. */
export function newSecrets({ writers, messages, changes, minutes, hours = 8, seed = 5 }) {
  let a = seed;
  const chance = () => ((a = (Math.imul(a, 1664525) + 1013904223) >>> 0) + 0.5) / 2 ** 32;
  const wait = () => -Math.log(chance()) * minutes, make = () => ({ at: chance() * hours * 60, by: Math.floor(chance() * writers) });
  // When each writer hears of it, worked out only for those who are asked about.
  const heard = (x, by) => (by === x.by ? x.at : ((x.heard ??= new Map()).get(by) ?? (x.heard.set(by, x.at + wait()), x.heard.get(by))));
  const news = Array.from({ length: changes }, make), made = new Map();
  let count = 0;
  for (const m of Array.from({ length: messages }, make).sort((x, y) => x.at - y.at)) {
    const known = news.map((c, i) => (heard(c, m.by) <= m.at ? i : '')).join(), fitting = made.get(known) ?? made.set(known, []).get(known);
    if (!fitting.some((s) => heard(s, m.by) <= m.at)) (fitting.push(m), count++);
  }
  return count;
}

/** `app` says how it is used, on an ordinary day. `stays` is the share of what is typed that is still shown at the end, and `first` how many letters
    somebody wants to see at once, about ten pages if nothing is said. */
export function costs(app) {
  const { people, devices = 1.5, admitters = 1, out = 0, changes = 1, writers = people, edits, letters = 8, sittings = 2, stays = 0.5, crowd = false, minutes = 1, days = 365, first = 20000 } = app;
  const sent = writers * edits, message = Math.ceil((EDIT + letters) / STEP) * STEP;
  const own = Math.round(people * devices);
  const each = people / admitters, tree = secret(admitters * branches(Math.round(each), Math.round(out / admitters))), direct = secret(own);
  // Large days are counted from a part of them, because each change is paid for by those who write soon after it.
  const secrets = newSecrets({ writers, messages: Math.min(sent, 20000), changes, minutes });
  const words = writers * sittings, typed = sent * letters, kept = (typed * days) * KEPT[crowd ? 'crowd' : 'few'] + words * days * WORD;
  const shown = typed * days * stays, statements = (people + out) * ADMITTED;
  const oneSecret = Math.min(tree, direct), keys = SIGNED_KEY * (oneSecret === tree ? admitters * branches(Math.round(each), Math.round(out / admitters)) : own);
  const part = Math.min(1, first / shown), who = 2 * people * SECONDS.signature;
  return {
    'one edit, sent': message,
    'a new secret, by branches': tree, 'a new secret, to each device': direct, 'new secrets in a day': secrets,
    'one device receives in a day': sent * message * 1.03 + secrets * oneSecret + changes * ADMITTED,
    'one writer sends in a day': edits * message * 1.03 + (secrets / writers) * oneSecret,
    'one device keeps after that time': shown + kept + statements,
    'somebody new receives, for the first pages': (shown + kept) * part + statements + keys, 'and for everything': shown + kept + statements + keys,
    'work in a day, seconds': sent * SECONDS.signature + secrets * (SECONDS.agreement * (oneSecret - HEAD) / ENTRY) + typed * SECONDS.letter,
    'work for the first pages, seconds': (shown * SECONDS.letter + words * days * SECONDS.signature) * part + who,
    'work for everything, seconds': shown * SECONDS.letter + words * days * SECONDS.signature + who,
  };
}

/** `device` says what one has and how fast it is, and `network` how fast the line is. Gives every limit with the share of it that is used, the tightest first. */
export function limits(app, device, network) {
  const c = costs(app), slow = device.slower ?? 1, line = (bytes) => network.wait + bytes / network.bytes;
  const of = (what, used, limit) => ({ what, used, limit, share: used / limit });
  return [
    of('received in a day, bytes', c['one device receives in a day'], device.receives),
    of('sent in a day, bytes', c['one writer sends in a day'], device.sends),
    of('kept, bytes', c['one device keeps after that time'], device.keeps),
    of('work in a day, seconds', c['work in a day, seconds'] * slow, device.works),
    of('time until somebody new sees the first pages, seconds', line(c['somebody new receives, for the first pages']) + c['work for the first pages, seconds'] * slow, device.joins),
    of('first letter after somebody was removed, seconds', line(Math.min(c['a new secret, by branches'], c['a new secret, to each device'])), device.waits),
  ].sort((x, y) => y.share - x.share);
}
