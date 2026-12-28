// One group whose members admit, remove, write, lose phones and cheat, by chance. News gets about by chance too. A relay keeps every parcel
// for good and gives it to anybody. Afterwards the judge says who opened what they should not, and who cannot open what they should.
import * as keys from './keys.mjs';
import { Judge } from './judge.mjs';

const { branch, first, own, person, placeOf, secretsOf, treeOf } = keys;
const isPage = (name) => name.startsWith('page ');
export const random = (seed) => (n) => {
  seed = (seed + 0x6d2b79f5) | 0;
  let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) % n;
};

export class Group {
  constructor(seed, method = {}) {
    this.method = { ...keys, throwsAway: true, backsUpTree: false, compares: true, ...method };
    this.pick = random(seed);
    this.one = (list) => list[this.pick(list.length)];
    this.hidden = this.pick(2) === 0;
    this.judge = new Judge('alice');
    this.devices = new Map();
    this.parcels = new Map();
    this.messages = new Map();
    this.pages = new Map();
    this.people = new Map(); // Each with whether they cheat.
    this.lost = [];
    this.count = 0;
    // What went wrong: opened by somebody who is out, shut to somebody who is in, another answer about who is in, never opened at all.
    this.wrong = { opened: 0, locked: 0, differs: 0, left: 0 };
    this.seen = { messages: 0, reused: 0, apart: 0, admitterOut: 0, phoneOut: 0, badPlace: 0 };
    const alice = this.enter('alice');
    this.givePlace(alice, 'alice', 'start');
    for (const [name, level] of [['carol', 1], ['mallory', 1], ['dave', Infinity], ['bob', Infinity], ['eve', Infinity]]) {
      this.enter(name, name === 'mallory' || name === 'eve');
      this.admit(alice, name, 'start', { level });
    }
    for (const d of this.devices.values()) this.meet(alice, d);
    for (const name of ['alice', 'carol', 'dave']) this.addDevice(this.devices.get(first(name)));
  }

  enter(name, cheats = false) {
    this.people.set(name, cheats);
    return this.device(first(name), cheats);
  }
  device(id, cheats) {
    const d = { id, cheats, statements: new Map(), messages: new Set(), gone: new Set(), held: new Set([own(id)]), ever: new Set([own(id)]), tree: 0, next: new Map(), thrown: new Set(), last: undefined };
    this.devices.set(id, d);
    return d;
  }
  keep(device, name) {
    device.held.add(name);
    device.ever.add(name);
  }
  parcel(lock, names) {
    this.parcels.set(lock, [...(this.parcels.get(lock) ?? []), ...names]);
  }
  /** Everything that follows from these secrets and all that the relay kept, `without` using some. */
  reach(names, without = () => false) {
    const has = new Set(names);
    for (const n of has) if (!without(n)) for (const m of this.parcels.get(n) ?? []) has.add(m);
    return has;
  }
  right(who) {
    return [...this.devices.get('alice/0').statements.values()].find((s) => s.kind === 'admit' && s.who === who).id;
  }
  /** The places somebody was given whose secrets are not all there, as far as `statements` say and nobody has complained in them. In
      seal.mjs they show because the public keys do not fit. */
  spoiled(device, statements = device.statements) {
    const has = this.reach(device.held), who = person(device.id), all = [...statements.values()];
    const said = new Set(all.filter((s) => s.kind === 'drop' && person(s.by) === who).map((s) => s.place));
    return all.filter((s) => s.who === who && s.to?.includes(device.id) && !said.has(placeOf(s)) && !secretsOf(s).every((n) => has.has(n)));
  }
  complain(device) {
    if (device.cheats || !this.method.compares) return;
    for (const place of new Set(this.spoiled(device).map(placeOf))) this.say(device, { kind: 'drop', place });
  }
  here(device) {
    if (device.asked !== device.statements.size) [device.asked, device.view] = [device.statements.size, this.method.whoIsIn(device.statements, 'alice', this.method.RULES)];
    return device.view;
  }
  say(device, fields) {
    // A cheater may leave out what they signed last, and so sign two different things after one.
    const earlier = [...device.statements.values()].filter((s) => s.by === device.id);
    const before = device.cheats && earlier.length && this.pick(4) === 0 ? this.one(earlier).before : device.last;
    const s = { id: `${device.id}#${++this.count}`, by: device.id, before, ...fields };
    device.last = s.id;
    device.statements.set(s.id, s);
    this.judge.reached(device.id, s);
    return s;
  }
  meet(a, b) {
    // The relay may hold back single statements, half of the time, until the end.
    const held = this.gaps && this.pick(2) ? new Set([...a.statements.keys(), ...b.statements.keys()].filter(() => !this.pick(6))) : new Set();
    const pieces = (d) => new Map([...d.statements].filter(([id]) => !held.has(id)));
    this.judge.met(a.id, b.id, held);
    [a.statements, b.statements] = [this.method.join(a.statements, pieces(b), a.id), this.method.join(b.statements, pieces(a), b.id)];
    for (const what of ['messages', 'gone']) a[what] = b[what] = new Set([...a[what], ...b[what]]);
    for (const what of ['messages', 'gone']) b[what] = new Set(a[what]);
    this.complain(a), this.complain(b);
  }

  /** What an admission of somebody says it knew of: their removals, if they are let back in, and which of their devices are out. */
  heardOf(device, who, kinds = ['remove', 'shut']) {
    return [...device.statements.values()].filter((s) => kinds.includes(s.kind) && person(s.device ?? s.who ?? '/') === who).map((s) => s.id);
  }
  /** The messages that a device can show, and may pass on. */
  shows(device) {
    const has = this.reach(device.held), here = this.here(device);
    return [...device.messages].filter((m) => has.has(`text ${m}`) && this.method.heardAll(here, this.messages.get(m)));
  }
  /** Signs that somebody gets the next place in the tree of this device, or the one named. */
  sign(device, who, under, { knew = this.heardOf(device, who, ['shut']), place, ...fields }) {
    const tree = `${under} ${device.tree}`;
    if (place === undefined) device.next.set(tree, (place = device.next.get(tree) ?? 0) + 1);
    return this.say(device, { under, who, tree: device.tree, place, to: this.here(device).devicesOf(who), knew, ...fields });
  }
  givePlace(device, who, under, { missing = device.cheats && !this.pick(4) ? this.pick(4) : -1, ...fields } = {}) {
    const s = this.sign(device, who, under, { kind: 'place', ...fields });
    this.hand(device, s, missing);
  }
  admit(device, who, under, { hidden = this.hidden, level = Infinity, missing = device.cheats && !this.pick(4) ? this.pick(4) : -1, ...fields } = {}) {
    const known = this.shows(device), has = this.reach(device.held), s = this.sign(device, who, under, { kind: 'admit', level, page: hidden ? known : null, ...fields });
    // An admission that does not count by one's own list gives nothing.
    if (!device.cheats && !s.to.every((d) => this.here(device).devices.has(d))) return s;
    this.hand(device, s, missing);
    if (device.cheats) return s;
    // The page as it stands, sealed anew, and the key of each message if the past is shared.
    const page = known.filter((m) => !device.gone.has(m)), shared = hidden ? [] : known.filter((m) => has.has(`key ${m}`)), name = `page ${s.id}`;
    this.parcel(name, page.map((m) => `text ${m}`));
    this.pages.set(name, page);
    for (const d of s.to) this.parcel(own(d), [name, ...shared.map((m) => `key ${m}`)]);
    this.passed(device, s.to, page, true);
    this.passed(device, s.to, shared);
    return s;
  }
  /** The judge's own answer to whether this was rightly passed on, and to which devices. Whoever is in may see the page as it stands. */
  passed(helper, devices, messages, asPage = false) {
    const opinion = this.judge.opinion(helper.id), inside = opinion.devices();
    for (const m of messages) for (const d of devices) {
      const message = this.messages.get(m);
      if (inside.has(d) && opinion.knowsAllOf(message.opinion) && (asPage || opinion.entitled(person(d), m))) message.given.add(d);
    }
  }
  /** Sends the secrets of a place, all but one if somebody cheats. A thief who uses a phone cannot send what it has thrown away. */
  hand(device, s, missing) {
    const names = secretsOf(s).filter((n, level) => !device.thrown.has(n) && level !== missing);
    names.forEach((n) => this.keep(device, n));
    for (const d of s.to) this.parcel(own(d), names);
    this.throwAway(device, s, s.place + 1);
  }
  /** Once `given` places of a tree are given, honest software forgets the secrets of the branches that are full. */
  throwAway(device, s, given) {
    if (device.cheats || !this.method.throwsAway) return;
    secretsOf(s).forEach((n, level) => {
      if (((s.place >> level) + 1) * 2 ** level > given) return;
      device.held.delete(n);
      device.thrown.add(n);
    });
  }
  startFreshTree(device, under) {
    device.tree = `fresh ${++this.count}`;
    const made = [...new Set([...this.here(device).devices].map(person))].map((who) => this.sign(device, who, under, { kind: 'place' }));
    for (const [lock, name] of keys.freshTree(treeOf(made[0]), made.map((s) => s.to.map(own)))) this.parcel(lock, [name]);
    for (const s of made) secretsOf(s).forEach((n) => this.keep(device, n));
    for (const s of made) this.throwAway(device, s, made.length);
  }
  /** The last statements that each device of somebody signed, as far as heard. Two, if it was put back to an earlier state in between. */
  lastOf(device, who) {
    const theirs = [...device.statements.values()].filter((s) => person(s.by) === who), named = new Set(theirs.map((s) => s.before));
    return Object.fromEntries(Object.entries(Object.groupBy(theirs.filter((s) => !named.has(s.id)), (s) => s.by)).map(([d, list]) => [d, list.map((s) => s.id)]));
  }
  /** `knewOf` is there for one of the careless versions only. */
  remove(device, who, under) {
    return this.say(device, { kind: 'remove', under, who, accepts: this.lastOf(device, who), knewOf: this.here(device).admissionsOf(who).map((a) => a.id) });
  }
  addDevice(device) {
    const who = person(device.id), id = `${who}/${[...this.devices.keys()].filter((d) => person(d) === who).length}`, has = this.reach(device.held);
    const places = [...device.statements.values()].filter((s) => ['admit', 'place'].includes(s.kind) && s.who === who && has.has(placeOf(s)));
    const added = this.device(id, device.cheats);
    this.say(device, { kind: 'add', device: id, places: places.map(placeOf) });
    this.parcel(own(id), [...places.flatMap(secretsOf), ...[...has].filter(isPage)]);
    for (const m of this.messages.values()) if (m.given.has(device.id)) m.given.add(id);
    this.meet(device, added);
    return added;
  }
  /** A thief has all that the phone held at that moment, and goes on signing with it. */
  steal(device) {
    this.lost.push({ device, last: device.last });
    device.cheats = true;
    device.ever = new Set(device.held);
  }
  shutLost(device) {
    const i = this.lost.findIndex((l) => person(l.device.id) === person(device.id) && l.device !== device);
    if (i < 0) return;
    const [{ device: phone, last }] = this.lost.splice(i, 1);
    let s = phone.statements.get(last);
    while (s && !device.statements.has(s.id)) s = phone.statements.get(s.before);
    this.say(device, { kind: 'shut', device: phone.id, accepts: s ? [s.id] : [], lost: true });
  }
  /** A device is put back to an earlier state. It cannot tell, but finds no secrets of a tree of its own, and so begins a new tree. */
  backUp(device) {
    const { statements, messages, gone, last, tree, next } = device, held = [...device.held].filter((n) => this.method.backsUpTree || !n.startsWith(`${device.id} `));
    device.backup = { statements: new Map(statements), messages: new Set(messages), gone: new Set(gone), last, tree, next: new Map(next), thrown: new Set(device.thrown), held: new Set(held) };
  }
  putBack(device) {
    if (!device.backup) return;
    Object.assign(device, device.backup, { backup: null, asked: undefined });
    if (!this.method.backsUpTree) device.tree = `new ${++this.count}`;
    this.judge.putBack(device.id, device.statements.values());
    this.complain(device);
  }

  /** Goes on with a secret if that is safe, or makes a new one. */
  write(device, secret) {
    const has = this.reach(device.held), here = this.here(device), id = `m${++this.count}`, names = this.method.sealTo(here);
    const known = [...device.messages].reverse().map((m) => this.messages.get(m).secret);
    const old = secret ? null : known.find((s) => has.has(s.id) && this.method.mayReuse(here, s, names));
    secret ??= old ?? this.newSecret(device, names);
    this.parcel(secret.id, [`key ${id}`]);
    this.parcel(`key ${id}`, [`text ${id}`]);
    const opinion = this.judge.opinion(device.id), devices = opinion.devices();
    const message = { id, secret, honest: !device.cheats, heard: new Set(device.statements.keys()), opinion, given: new Set() };
    this.messages.set(id, message);
    device.messages.add(id);
    if (device.cheats) return message;
    if (devices.symmetricDifference(here.devices).size) this.wrong.differs++;
    // Whoever was given a place that does not work may be locked out until they have heard of it, and the writer has heard them say so.
    const isSaid = (d, place) => !this.spoiled(d).some((s) => placeOf(s) === place);
    const letOff = (d) => this.spoiled(d, device.statements).some((s) => d.cheats || !d.statements.has(s.id) || isSaid(d, placeOf(s)));
    const lockedOut = [...devices].map((d) => this.devices.get(d)).filter((d) => !this.reach(d.held).has(`text ${id}`));
    this.seen.badPlace += lockedOut.some(letOff);
    this.wrong.locked += !lockedOut.every(letOff);
    const taken = opinion.taken();
    this.seen.messages++;
    this.seen.reused += !!old;
    this.seen.apart += new Set(taken.removals.map((s) => person(s.by))).size > 1;
    this.seen.admitterOut += taken.admitter;
    this.seen.phoneOut += taken.phone;
    return message;
  }
  /** What others will seal to once they have heard that the owner of this device was removed. */
  withoutMe(device) {
    const who = person(device.id), expected = { id: 'expected', kind: 'remove', by: 'alice/0', under: 'start', who, accepts: this.lastOf(device, who) };
    return this.method.sealTo(this.method.whoIsIn(new Map([...device.statements, ['expected', expected]])));
  }
  newSecret(device, names, spoiled = -1) {
    const secret = { id: `secret ${++this.count}`, maker: device.id };
    secret.entries = names.map((n, i) => [n, i === spoiled ? 'rubbish' : secret.id]);
    for (const [lock, name] of secret.entries) this.parcel(lock, [name]);
    this.keep(device, secret.id);
    return secret;
  }
  /** Somebody asks another for the keys of the messages that they cannot open. One's own other devices give the pages too. */
  ask(device, helper) {
    const has = this.reach(device.held), theirs = this.reach(helper.held), here = this.here(helper), given = [];
    const pages = person(helper.id) === person(device.id) ? [...theirs].filter((n) => isPage(n) && !has.has(n)) : [];
    for (const name of pages) {
      const inside = this.pages.get(name);
      if (!this.method.mayHavePage(here, device.id, inside.map((m) => this.messages.get(m)))) continue;
      this.parcel(own(device.id), [name]);
      this.passed(helper, [device.id], inside, true);
    }
    for (const m of device.messages) {
      if (has.has(`text ${m}`) || !theirs.has(`key ${m}`)) continue;
      const names = this.method.handOver(here, device.id, this.messages.get(m));
      this.parcel(own(device.id), names);
      if (names.length) given.push(m);
    }
    if (given.length) this.passed(helper, [device.id], given);
  }

  step() {
    const device = this.one([...this.devices.values()]), act = this.pick(100);
    if (act < 38) return this.meet(device, this.one([...this.devices.values()]));
    if (device.cheats && this.pick(3)) return this.cheat(device);
    if (act < 40) return device.cheats || !device.backup || this.pick(2) ? this.backUp(device) : this.putBack(device);
    const here = this.here(device), me = person(device.id);
    if (!here.devices.has(device.id)) return;
    if (act < 62) return this.write(device);
    if (act < 68) return device.messages.size && device.gone.add(this.one([...device.messages]));
    if (act < 76) return this.ask(device, this.one([...this.devices.values()].filter((d) => !d.cheats)));
    if (act < 79) return this.addDevice(device);
    if (act < 81 && !device.cheats && here.devicesOf(me).length > 1) return this.steal(device);
    if (act < 86) return this.shutLost(device);
    if (act < 87 && me !== 'alice' && !this.pick(3)) return this.remove(device, me, here.admissionsOf(me)[0].id);
    const mine = here.admissionsOf(me).filter((a) => a.level < Infinity).sort((a, b) => a.level - b.level)[0];
    if (mine) this.manage(device, here, mine);
  }
  manage(device, here, mine) {
    const act = this.pick(20), inside = [...new Set([...here.devices].map(person))], heard = [...device.statements.values()];
    if (act < 7) {
      const name = `p${++this.count}`;
      this.enter(name, this.pick(5) === 0);
      return this.admit(device, name, mine.id, { level: this.pick(4) ? Infinity : mine.level + 1, hidden: this.hidden || !this.pick(4) });
    }
    if (act < 12) {
      const below = inside.filter((p) => here.admissionsOf(p).every((a) => a.level > mine.level)), bad = below.filter((p) => this.people.get(p));
      return below.length && this.remove(device, this.one(bad.length && this.pick(2) ? bad : below), mine.id);
    }
    if (act < 14) {
      const removal = this.one(heard.filter((s) => s.kind === 'remove'));
      return removal && this.say(device, { kind: 'undo', under: mine.id, what: removal.id });
    }
    if (act < 16) {
      const out = [...this.people.keys()].filter((p) => !inside.includes(p) && heard.some((s) => s.kind === 'admit' && s.who === p));
      const who = this.one(out);
      return who && this.admit(device, who, mine.id, { knew: this.heardOf(device, who) });
    }
    if (act < 19) return this.givePlace(device, this.one(inside), mine.id);
    return this.startFreshTree(device, mine.id);
  }
  /** What cheaters try, as long as they are in and after that. */
  cheat(device) {
    const me = person(device.id), heard = [...device.statements.values()], permission = heard.filter((s) => s.kind === 'admit' && s.who === me).sort((a, b) => a.level - b.level)[0];
    if (!permission) return;
    const under = permission.id, act = this.pick(13), others = [...this.people.keys()].filter((p) => p !== me);
    const removals = this.heardOf(device, me, ['remove']);
    if (act === 0) return this.admit(device, me, under, { knew: this.heardOf(device, me) });
    if (act === 1) return this.enter(`p${++this.count}`, true) && this.admit(device, `p${this.count}`, under);
    if (act === 2) return this.say(device, { kind: 'remove', under, who: this.one(others), accepts: {} });
    if (act === 3) return removals.length && this.say(device, { kind: 'undo', under, what: this.one(removals) });
    if (act === 4) {
      const who = this.one([...this.people].filter(([, cheats]) => cheats).map(([name]) => name));
      return this.admit(device, who, under, { knew: this.heardOf(device, who), place: 0 });
    }
    if (act === 5) return this.say(device, { kind: 'drop', place: this.one([...this.one([[], ...this.here(device).trees.values()]), { tree: 'none', index: 0 }].map((p) => branch(p.tree, 0, p.index))) });
    if (act === 6) return this.ask(device, this.one([...this.devices.values()].filter((d) => !d.cheats)));
    if (act === 7) return this.pretend(device);
    if (act === 8) return this.givePlaceOf(device, under, this.one([...this.people].filter(([, cheats]) => cheats).map(([name]) => name)), this.one([...this.devices.keys()]));
    const here = this.here(device);
    if (!here.devices.has(device.id)) return;
    if (act === 9) {
      const names = this.method.sealTo(here);
      return this.write(device, this.newSecret(device, names, this.pick(names.length)));
    }
    if (act === 10) return this.write(device, this.newSecret(device, this.withoutMe(device)));
    const sibling = here.devicesOf(me).find((d) => d !== device.id);
    if (sibling) this.say(device, { kind: 'shut', device: sibling, accepts: [], lost: false });
  }

  /** Signs something of one's own that looks like an admission, lets a friend in under it and throws somebody out. Or names no permission. */
  pretend(device, friend = `p${++this.count}`, victim = this.one([...this.people.keys()])) {
    this.enter(friend, true);
    const looks = this.say(device, { kind: 'drop', place: 'none', who: person(device.id), level: -1, knew: [] });
    for (const under of [looks.id, undefined]) {
      this.hand(device, this.sign(device, friend, under, { kind: 'admit', level: 0, page: null, to: [first(friend)] }));
      this.say(device, { kind: 'remove', under, who: victim, accepts: {} });
    }
  }
  /** Gives a friend a place, and signs that somebody else's device holds it. */
  givePlaceOf(device, under, friend, victim) {
    const s = this.sign(device, friend, under, { kind: 'place', to: [victim] });
    secretsOf(s).forEach((n) => this.keep(device, n));
    this.parcel(own(first(friend)), secretsOf(s));
  }

  /** Everybody hears everything and asks for what they still lack. Then the judge looks at every message and every device. */
  finish() {
    const all = [...this.devices.values()], alice = all[0];
    this.gaps = false;
    for (const d of [...all, ...all]) this.meet(alice, d);
    const honest = all.filter((d) => !d.cheats && this.here(d).devices.has(d.id));
    for (const d of honest) for (const helper of honest) if (d !== helper) this.ask(d, helper);
    const opinion = this.judge.opinion(alice.id), atLast = opinion.devices(), can = new Map(all.map((d) => [d, this.reach(d.ever)])), has = new Map(honest.map((d) => [d, this.reach(d.held)]));
    for (const message of this.messages.values()) {
      const opens = (d) => can.get(d).has(`text ${message.id}`);
      const inside = (d) => message.opinion.people.has(person(d.id)) && !message.opinion.isShut(d.id), mayOpen = (d) => inside(d) || message.given.has(d.id);
      // A cheater who was in when it was written can give secrets of their own tree to anybody. Nothing prevents that, so it is left out.
      // A tree that they had before they were thrown out and let back in is not.
      const leaks = all.filter((d) => d.cheats && inside(d)).flatMap((d) => message.opinion.permissionsOf(person(d.id)).map((id) => `${d.id} ${id} `));
      const leak = (name) => leaks.some((tree) => name.startsWith(tree));
      if (message.honest && all.some((d) => !mayOpen(d) && opens(d) && this.reach(d.ever, leak).has(`text ${message.id}`))) this.wrong.opened++;
      const readers = honest.filter((d) => atLast.has(d.id) && opinion.entitled(person(d.id), message.id));
      if (alice.messages.has(message.id) && readers.some((d) => has.get(d).has(`key ${message.id}`)) && !readers.every((d) => has.get(d).has(`text ${message.id}`))) this.wrong.left++;
    }
  }
}

export function play(seed, method, steps = 100) {
  const group = new Group(seed, method);
  group.gaps = group.pick(2) === 0;
  for (let i = 0; i < steps; i++) group.step();
  group.finish();
  return group;
}
