// Who is in, worked out from signed statements alone, and which keys a new secret is sealed to. Keys are only names here. seal.mjs has real ones.
//
// A person signs with their devices. 'bob/0' is Bob's first. A statement has an `id`, the device it is signed `by`, and `before`: the
// statement that this device signed before it. Three kinds are about one's own devices and need no right:
//   add     device, places          this one is mine too, and I gave it the secrets of these places
//   shut    device, accepts, lost   this one is out. Only what it signed up to `accepts` still counts. `lost`: until then its software was honest
//   drop    place                   the public keys of my place do not fit the secrets I was given
// The others are signed `under` an admission of the person who signs. A lower level stands higher, and an ordinary member has none:
//   admit   who, level, page        `page`: the messages that they are not shown one by one
//   place   (admits nobody)
//           Both give somebody a place, with tree, place, to, knew. `to` are the devices that got the secrets
//   remove  who, accepts            { device: the last of its statements that still count }
//   undo    what                    takes a removal back, as if it had never been
export const DEPTH = 16;
export const branch = (tree, level, index) => `${tree}/${level}/${index}`;
export const own = (device) => `own ${device}`;
export const person = (device) => device.split('/')[0];
export const first = (who) => `${who}/0`;
export const treeOf = (s) => `${s.by} ${s.under} ${s.tree}`;
export const placeOf = (s) => branch(treeOf(s), 0, s.place);
/** The secrets that come with a place: one for every branch it is in. */
export const secretsOf = (s) => Array.from({ length: DEPTH + 1 }, (_, level) => branch(treeOf(s), level, s.place >> level));

const OWN = ['add', 'shut', 'drop'];
const PLACE = ['who', 'tree', 'place', 'to', 'knew'];
/** The first is what the statement is about. */
const FIELDS = {
  add: ['device', 'places'], shut: ['device', 'accepts', 'lost'], drop: ['place'],
  admit: [...PLACE, 'level', 'page'], place: PLACE, remove: ['who', 'accepts'], undo: ['what'],
};
/** Whatever lacks something does not count, however well it is signed. It stays a link in the chain of its device. */
const isWhole = (s) => Object.hasOwn(FIELDS, s.kind) && FIELDS[s.kind].every((field) => s[field] !== undefined);

export const join = (mine, theirs) => new Map([...mine, ...theirs]);
export const RULES = {
  /** Only an admission gives a right. Otherwise Eve signs something of her own, with a level in it, and goes on under that. */
  permits: (s) => s?.kind === 'admit',
  /** Each chain holds a last statement that a removal accepts, and all that the same device signed before it. */
  accepted: (s, chains) => chains.some((c) => c.has(s.id)),
  /** A removal names the person, so it ends every admission of theirs, unless that stands as high as whoever removes. Anybody can leave. */
  ends: (removal, admission, level) => level < admission.level || person(removal.by) === removal.who,
  /** Whoever was thrown out may have kept every secret of their tree, and it stays lost when they are let back in. A lost phone had thrown
      away those of the full branches. */
  treeStays: (stands, shuts) => stands && shuts.every((t) => t.lost),
  /** Once a device of a person is shut out, their places are spoiled, except those given by somebody who knew. Somebody may have heard that
      the device is out, and not yet that it ever had the place. */
  placeStays: (gift, shuts) => shuts.every((t) => gift.knew.includes(t.id)),
  /** Somebody who gives a place may name any device as its holder. Only those of the person count. */
  holds: (device, gift) => person(device) === gift.who,
};

/** `statements` is a Map from their names. The order in it makes no difference. */
export function whoIsIn(statements, founder = 'alice', rules = RULES) {
  const whole = [...statements].filter(([, s]) => isWhole(s)), all = new Map([...whole, ['start', { id: 'start', kind: 'admit', who: founder, level: 0, knew: [] }]]);
  const about = new Map(), chains = new Map();
  for (const s of all.values()) {
    const key = `${s.kind} ${s[FIELDS[s.kind][0]]}`;
    about.has(key) ? about.get(key).push(s) : about.set(key, [s]);
  }
  const on = (kind, what) => about.get(`${kind} ${what}`) ?? [];
  const siblings = (kind, device) => on(kind, device).filter((t) => person(t.by) === person(device));
  const chain = (last) => {
    if (!chains.has(last)) {
      const ids = new Set();
      for (let s = statements.get(last); s; s = statements.get(s.before)) ids.add(s.id);
      chains.set(last, ids);
    }
    return chains.get(last);
  };
  const accepted = (s, lasts = []) => rules.accepted(s, lasts.map(chain));
  const permission = (s) => (rules.permits(all.get(s.under)) ? all.get(s.under) : undefined);
  const level = (s) => permission(s)?.level ?? Infinity;
  const leaves = (s) => s.kind === 'remove' && s.who === person(s.by);
  const mayUndo = (s, removal) => s.under === removal.under || level(s) < level(removal);
  const ends = (removal, a) => rules.ends(removal, a, level(removal)) && !(a.knew.includes(removal.id) && mayUndo(a, removal));
  const isOwn = (s) => OWN.includes(s.kind);
  const hasRight = (s) => isOwn(s) || (permission(s)?.who === person(s.by) && (leaves(s) || level(s) < (s.kind === 'admit' ? s.level : Infinity)));

  /** What would take `s` away if it counts itself. */
  const against = (s) => [
    ...siblings('shut', s.by).filter((t) => t !== s && !accepted(s, t.accepts)),
    ...(isOwn(s) || leaves(s) ? [] : on('remove', person(s.by)).filter((r) => ends(r, permission(s)) && !accepted(s, r.accepts[s.by]))),
    ...(s.kind === 'remove' && !leaves(s) ? on('undo', s.id).filter((u) => mayUndo(u, s)) : []),
  ].map((t) => says.get(t.id));
  /** What `s` rests on: that the device belongs to the person, and that they were admitted. */
  const isTheirs = (device) => {
    const adds = siblings('add', device).map((t) => says.get(t.id));
    return device === first(person(device)) || adds.includes(true) || (adds.includes(undefined) ? undefined : false);
  };
  const restsOn = (s) => [isTheirs(s.by), isOwn(s) || says.get(s.under)];

  const says = new Map([['start', true]]);
  let open = whole.map(([, s]) => s).filter((s) => hasRight(s) || !says.set(s.id, false));
  for (let left = Infinity; open.length < left; ) {
    left = open.length;
    open = open.filter((s) => {
      const hits = against(s), needs = restsOn(s);
      if (hits.includes(true) || needs.includes(false)) says.set(s.id, false);
      else if (!hits.includes(undefined) && !needs.includes(undefined)) says.set(s.id, true);
      return !says.has(s.id);
    });
  }
  // Only devices of one person that shut each other out leave anything open. Then all that they shut out are out, and nothing else they say counts.
  const counts = (s) => says.get(s.id) === true;
  const shutsOf = (device) => siblings('shut', device).filter((t) => says.get(t.id) !== false);
  const stands = (a) => counts(a) && !on('remove', a.who).some((r) => counts(r) && ends(r, a));
  const admissionsOf = (who) => on('admit', who).filter(stands);
  const added = Map.groupBy([...all.values()].filter((s) => s.kind === 'add' && person(s.by) === person(s.device) && counts(s)), (s) => person(s.device));
  const devicesOf = (who) => [...new Set([first(who), ...(added.get(who) ?? []).map((s) => s.device)])].filter((d) => !shutsOf(d).length);

  const people = new Set([...all.values()].filter((s) => s.kind === 'admit' && stands(s)).map((a) => a.who));
  const devices = new Set([...people].flatMap(devicesOf));

  // Who was given each place, in the trees that are still used.
  const used = new Map(), places = new Map();
  for (const gift of all.values()) {
    if (!['admit', 'place'].includes(gift.kind) || gift.id === 'start' || !counts(gift)) continue;
    const tree = treeOf(gift);
    if (!used.has(tree)) used.set(tree, rules.treeStays(stands(permission(gift)), shutsOf(gift.by)));
    if (!used.get(tree)) continue;
    const place = places.get(placeOf(gift)) ?? { tree, index: gift.place, given: [], holders: new Set() };
    place.given.push(gift);
    for (const d of gift.to) if (rules.holds(d, gift)) place.holders.add(d);
    places.set(placeOf(gift), place);
  }
  const isFor = (place, who) => place?.given.some((gift) => gift.who === who);
  for (const s of [...added.values()].flat()) for (const p of s.places) if (isFor(places.get(p), person(s.by))) places.get(p).holders.add(s.device);
  const shuts = Map.groupBy([...all.values()].filter((s) => s.kind === 'shut' && shutsOf(s.device).includes(s)), (s) => person(s.device));
  /** An empty place is not good. One that two people were given is good only if both are in. */
  const good = [...places].filter(([name, p]) => p.holders.size && [...p.holders].every((d) => devices.has(d)) &&
    p.given.every((gift) => rules.placeStays(gift, shuts.get(gift.who) ?? [])) && !on('drop', name).some((s) => counts(s) && isFor(p, person(s.by)))).map(([, p]) => p);

  /** Whether a message may be given to people under this admission: it was not left out then, nor for whoever admitted them. */
  const covers = (a, message) => !a.page?.includes(message) && (!a.under || covers(all.get(a.under), message));
  const mayRead = (device, message) => devices.has(device) && admissionsOf(person(device)).some((a) => covers(a, message));
  return { heard: new Set(statements.keys()), devices, devicesOf, admissionsOf, trees: Map.groupBy(good, (p) => p.tree), mayRead };
}

/** The largest branches of a tree in which every place is good. `../lean/Cover.lean` proves that they hold exactly those. */
export function cover(tree, good) {
  const found = [];
  for (let level = 0, full = new Set(good); full.size; level++) {
    const above = new Set();
    for (const i of full) if (level < DEPTH && full.has(i ^ 1)) above.add(i >> 1);
      else found.push({ level, index: i, name: branch(tree, level, i) });
    full = above;
  }
  return found;
}
/** What a new secret is sealed to: branches, largest tree first, until nobody new is reached. Then the own key of each device that is left. */
export function sealTo(here) {
  const reached = new Set(), names = [];
  const trees = [...here.trees].sort(([a, x], [b, y]) => y.length - x.length || (a < b ? -1 : 1));
  for (const [tree, places] of trees) {
    const at = new Map(places.map((p) => [p.index, p]));
    for (const { level, index, name } of cover(tree, at.keys())) {
      const before = reached.size;
      for (let i = index * 2 ** level; i < (index + 1) * 2 ** level; i++) for (const d of at.get(i).holders) reached.add(d);
      if (reached.size > before) names.push(name);
    }
  }
  return [...names, ...[...here.devices].filter((d) => !reached.has(d)).map(own)].sort();
}

/** Whether to go on with a secret that somebody made. `entries` are its [key, content] pairs, as whoever opened it can work them out again. */
export function mayReuse(here, secret, names = sealTo(here)) {
  return here.devices.has(secret.maker) && secret.entries.length === names.length && secret.entries.every(([key, content], i) => key === names[i] && content === secret.id);
}
/** Whoever passes on a message, or a page with it, has to have heard all that its writer had heard. The writer may have sealed it around
    somebody of whom one still thinks that they are in. */
export const heardAll = (here, message) => message.heard.isSubsetOf(here.heard);
/** What to give somebody who may read a message and cannot open it. Never the secret it was sealed with, which opens others as well. */
export const handOver = (here, device, message) => (heardAll(here, message) && here.mayRead(device, message.id) ? [`key ${message.id}`] : []);
/** Whether another device of one's own may have a page that somebody was given to begin with. */
export const mayHavePage = (here, device, messages) => here.devices.has(device) && messages.every((m) => heardAll(here, m));

/** One parcel that gives everybody a place in a new tree: the secret of each branch, sealed to the two below it. `keys[i]` are those of place i. */
export function freshTree(tree, keys) {
  const entries = keys.flatMap((list, i) => list.map((key) => [key, branch(tree, 0, i)]));
  for (let level = 1, n = keys.length; level <= DEPTH; level++, n = Math.ceil(n / 2))
    for (let i = 0; i < n; i++) entries.push([branch(tree, level - 1, i), branch(tree, level, i >> 1)]);
  return entries;
}
