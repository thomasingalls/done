// Tries to open what nobody should, and to lock out people who are in. A judge of its own decides (judge.mjs).
//   node check.mjs                         about 20 seconds
//   node check.mjs /path/to/lean/bin       also compares the branches with those that Cover.lean gives
//   node check.mjs careless                only how often each careless version shows in groups by chance
//   node check.mjs more 10000 6000 100     only groups by chance: the first, how many, and how long
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join as path } from 'node:path';
import * as keys from './keys.mjs';
import { Group, play, random } from './group.mjs';
import { Judge } from './judge.mjs';

const { RULES, branch, cover, freshTree, mayReuse, own, sealTo, secretsOf, whoIsIn } = keys;
const f = (n) => n.toLocaleString('en');

// The same by chance, all mixed together.
const none = { opened: 0, locked: 0, differs: 0, left: 0 };
const many = (groups, method, from = 1, steps) => {
  const seen = {}, wrong = { ...none };
  let groupsWrong = 0;
  for (let seed = from; seed < from + groups; seed++) {
    const g = play(seed, method, steps);
    for (const k in g.seen) seen[k] = (seen[k] ?? 0) + g.seen[k];
    for (const k in wrong) wrong[k] += g.wrong[k];
    groupsWrong += Object.values(g.wrong).some(Boolean);
  }
  return { seen, wrong, groupsWrong };
};
if (process.argv[2] === 'more') {
  const [from, groups, steps] = process.argv.slice(3).map(Number), { seen, wrong } = many(groups, {}, from, steps);
  assert.deepEqual(wrong, none);
  console.log(`${f(groups)} groups by chance, ${steps} steps each, ${f(seen.messages)} messages by honest people. Nothing went wrong`);
  process.exit();
}

// 1. Who is in. The answers are written down by hand, and both the method and the judge have to give them.
// Alice founded it and stands above all. Carol and Mallory may admit and remove. Dave, Bob and Eve are ordinary members.
const rules = [
  ['two are removed apart', ({ say }) => (say('alice/0', 'remove', { who: 'bob' }), say('carol/0', 'remove', { who: 'eve' })), 'alice carol mallory dave'],
  ['somebody without the right removes', ({ say }) => say('eve/0', 'remove', { who: 'dave' }), 'alice carol mallory dave bob eve'],
  ['somebody signs under the permission of somebody else', ({ say }) => say('eve/0', 'remove', { who: 'dave', under: 'start' }), 'alice carol mallory dave bob eve'],
  ['somebody names no permission at all', ({ say }) => (say('eve/0', 'admit', { who: 'pal', level: 0, under: undefined }), say('zed/0', 'admit', { who: 'zed', level: 0 })), 'alice carol mallory dave bob eve'],
  ['an ordinary member signs under something of hers that only looks like an admission', ({ say }) => {
    const looks = say('eve/0', 'drop', { place: 'none', who: 'eve', level: -1, knew: [] });
    say('eve/0', 'admit', { who: 'pal', level: 0, under: looks.id });
    say('eve/0', 'remove', { who: 'alice', under: looks.id });
  }, 'alice carol mallory dave bob eve'],
  ['statements that lack something', ({ say }) => (say('mallory/0', 'admit', { who: 'pal', knew: undefined }), say('mallory/0', 'remove', { who: 'dave', accepts: undefined }), say('mallory/0', 'joke', {})), 'alice carol mallory dave bob eve'],
  ['nobody removes somebody who stands as high', ({ say }) => say('mallory/0', 'remove', { who: 'carol' }), 'alice carol mallory dave bob eve'],
  ['nobody places somebody as high as they stand themselves', ({ say }) => say('mallory/0', 'admit', { who: 'pal', level: 1 }), 'alice carol mallory dave bob eve'],
  ['a removed person goes on removing and admitting', ({ say }) => (say('alice/0', 'remove', { who: 'mallory' }), say('mallory/0', 'remove', { who: 'dave' }), say('mallory/0', 'admit', { who: 'pal' })), 'alice carol dave bob eve'],
  ['what the removal accepts still counts', ({ say }) => {
    const pal = say('mallory/0', 'admit', { who: 'pal' });
    say('mallory/0', 'admit', { who: 'dana' });
    say('alice/0', 'remove', { who: 'mallory', accepts: { 'mallory/0': [pal.id] } });
  }, 'alice carol dave bob eve pal'],
  ['a second statement signed after the same one is not among the accepted', ({ say }) => {
    const pal = say('mallory/0', 'admit', { who: 'pal' });
    say('alice/0', 'remove', { who: 'mallory', accepts: { 'mallory/0': [pal.id] } });
    say('mallory/0', 'admit', { who: 'dana', before: pal.before });
  }, 'alice carol dave bob eve pal'],
  ['a statement that lacks something, between two others, does not cut off what came before it', ({ say }) => {
    say('mallory/0', 'admit', { who: 'pal' });
    say('mallory/0', 'joke', {});
    const last = say('mallory/0', 'admit', { who: 'dana' });
    say('alice/0', 'remove', { who: 'mallory', accepts: { 'mallory/0': [last.id] } });
  }, 'alice carol dave bob eve pal dana'],
  ['two removals accept different amounts, and the smaller counts', ({ say }) => {
    const a = say('mallory/0', 'admit', { who: 'pal' }), b = say('mallory/0', 'admit', { who: 'dana' });
    say('alice/0', 'remove', { who: 'mallory', accepts: { 'mallory/0': [b.id] } });
    say('alice/1', 'remove', { who: 'mallory', accepts: { 'mallory/0': [a.id] } });
  }, 'alice carol dave bob eve pal'],
  ['admitted twice, removed once', ({ say }) => (say('mallory/0', 'admit', { who: 'dana' }), say('carol/0', 'admit', { who: 'dana' }), say('alice/0', 'remove', { who: 'dana' })), 'alice carol mallory dave bob eve'],
  ['let back in by whoever removed them', ({ say }) => { const r = say('carol/0', 'remove', { who: 'bob' }); say('carol/0', 'admit', { who: 'bob', knew: [r.id] }); }, 'alice carol mallory dave bob eve'],
  ['let back in by somebody who may not', ({ say }) => { const r = say('alice/0', 'remove', { who: 'bob' }); say('mallory/0', 'admit', { who: 'bob', knew: [r.id] }); }, 'alice carol mallory dave eve'],
  ['a removal is taken back', ({ say }) => { const r = say('carol/0', 'remove', { who: 'bob' }); say('carol/0', 'undo', { what: r.id }); }, 'alice carol mallory dave bob eve'],
  ['a removal is refused by somebody above', ({ say }) => { const r = say('carol/0', 'remove', { who: 'bob' }); say('alice/0', 'undo', { what: r.id }); }, 'alice carol mallory dave bob eve'],
  ['a removal is refused by somebody who may not', ({ say }) => { const r = say('carol/0', 'remove', { who: 'bob' }); say('mallory/0', 'undo', { what: r.id }); }, 'alice carol mallory dave eve'],
  ['what somebody signed while out does not count once they are back', ({ say }) => {
    const r = say('alice/0', 'remove', { who: 'mallory' });
    say('mallory/0', 'admit', { who: 'pal' });
    say('alice/0', 'admit', { who: 'mallory', level: 1, knew: [r.id] });
  }, 'alice carol mallory dave bob eve'],
  ['once a removal is taken back, what they signed meanwhile does count', ({ say }) => {
    const r = say('alice/0', 'remove', { who: 'mallory' });
    say('mallory/0', 'admit', { who: 'pal' });
    say('alice/0', 'undo', { what: r.id });
  }, 'alice carol mallory dave bob eve pal'],
  ['a new place admits nobody', ({ say }) => {
    say('mallory/0', 'admit', { who: 'pal' });
    say('alice/0', 'place', { who: 'pal' });
    say('alice/0', 'remove', { who: 'mallory' });
  }, 'alice carol dave bob eve'],
  ['somebody leaves with both devices apart', ({ say }) => (say('dave/0', 'remove', { who: 'dave' }), say('dave/1', 'remove', { who: 'dave' })), 'alice carol mallory bob eve'],
  ['a phone is lost', ({ say }) => say('dave/1', 'shut', { device: 'dave/0', accepts: ['dave/0 adds'] }), 'alice carol mallory dave/1 bob eve'],
  ['the thief answers from the lost phone, with a new device too', ({ say }) => {
    say('dave/1', 'shut', { device: 'dave/0', accepts: ['dave/0 adds'] });
    say('dave/0', 'add', { device: 'dave/2', places: [] });
    say('dave/2', 'shut', { device: 'dave/1', accepts: [] });
  }, 'alice carol mallory bob eve'],
  ['the thief answers, and a third device that did nothing is out as well', ({ say }) => {
    const add = say('dave/0', 'add', { device: 'dave/2', places: [] });
    say('dave/1', 'shut', { device: 'dave/0', accepts: [add.id] });
    for (const device of ['dave/1', 'dave/2']) say('dave/0', 'shut', { device, accepts: ['dave/0 adds'] });
  }, 'alice carol mallory bob eve'],
  ['a device signs itself off, and does not accept what it signed last', ({ say }) => {
    const earlier = say('alice/0', 'add', { device: 'alice/2', places: [] });
    say('alice/0', 'remove', { who: 'bob' });
    say('alice/0', 'shut', { device: 'alice/0', accepts: [earlier.id] });
  }, 'alice/1 alice/2 carol mallory dave bob eve'],
  ['what is out can shut out nobody', ({ say }) => {
    const add = say('dave/0', 'add', { device: 'dave/2', places: [] });
    say('dave/1', 'shut', { device: 'dave/0', accepts: [add.id] });
    say('dave/0', 'shut', { device: 'dave/2', accepts: [] });
  }, 'alice carol mallory dave/1 dave/2 bob eve'],
  ['somebody shuts out a device of somebody else', ({ say }) => say('alice/0', 'shut', { device: 'dave/0', accepts: [] }), 'alice carol mallory dave bob eve'],
];
for (const [name, tell, expected] of rules) {
  const statements = new Map(), judge = new Judge('alice'), last = {}, under = { alice: 'start' };
  const say = (by, kind, fields) => {
    const s = { id: `${by} ${kind}s ${fields.who ?? ''}${statements.size}`, by, before: last[by], kind, ...(['admit', 'place', 'remove', 'undo'].includes(kind) && { under: under[keys.person(by)] }) };
    if (kind === 'admit') Object.assign(s, { level: Infinity, page: null });
    if (kind === 'admit' || kind === 'place') Object.assign(s, { tree: 0, place: statements.size, to: [keys.first(fields.who)], knew: [] });
    if (kind === 'remove') s.accepts = {};
    if (kind === 'shut') s.lost = true;
    if (kind === 'add') s.id = [...statements.keys()].includes(`${by} adds`) ? s.id : `${by} adds`;
    Object.assign(s, fields);
    last[by] = s.id;
    statements.set(s.id, s);
    judge.reached('reader', s);
    return s;
  };
  for (const [who, level] of [['carol', 1], ['mallory', 1], ['dave'], ['bob'], ['eve']]) under[who] = say('alice/0', 'admit', { who, ...(level && { level }) }).id;
  for (const who of ['alice', 'dave']) say(`${who}/0`, 'add', { device: `${who}/1`, places: [] });
  tell({ say });
  // A name alone stands for all devices that the person had at the start.
  const devices = expected.split(' ').flatMap((w) => (w.includes('/') ? [w] : ['alice', 'dave'].includes(w) ? [`${w}/0`, `${w}/1`] : [`${w}/0`])).sort().join(' ');
  assert.equal([...whoIsIn(statements).devices].sort().join(' '), devices, name);
  assert.equal([...whoIsIn(new Map([...statements].reverse())).devices].sort().join(' '), devices, `${name}, heard in another order`);
  assert.equal([...judge.opinion('reader').devices()].sort().join(' '), devices, `${name}, the judge`);
}
console.log(`${rules.length} cases of who is in: the method and the judge both give the answer written down by hand`);

{
  // Statements at random, most of which no honest software would sign. The method and the judge have to say the same.
  const sets = 5000, people = ['alice', 'carol', 'mallory', 'dave', 'bob'];
  for (let seed = 1; seed <= sets; seed++) {
    const pick = random(seed), one = (list) => list[pick(list.length)], list = [], judge = new Judge('alice');
    const devices = () => [...people.map(keys.first), ...list.filter((s) => s.kind === 'add').map((s) => s.device)];
    const say = (by, kind, fields) => {
      const mine = list.filter((s) => s.by === by), before = (pick(5) ? mine.at(-1) : one(mine)?.before && one(mine))?.id;
      list.push({ id: `s${list.length}`, by, before, kind, tree: 0, place: list.length, to: [], page: null, lost: true, places: [], ...fields });
    };
    for (const [i, who] of people.slice(1).entries()) say('alice/0', 'admit', { under: 'start', who, level: i < 2 ? 1 + pick(2) : Infinity, knew: [] });
    for (let i = 3 + pick(12); i--; ) {
      const by = one(devices()), me = keys.person(by), names = list.map((s) => s.id), some = (from) => from.filter(() => !pick(4)), who = one(people);
      const under = pick(8) ? one(list.filter((s) => s.kind === 'admit' && s.who === me))?.id ?? 'start' : one(['start', undefined, ...names]);
      const device = pick(6) ? one(devices().filter((d) => keys.person(d) === me)) : one(devices()), last = (d) => some(list.filter((s) => s.by === d).map((s) => s.id));
      say(...one([
        [by, 'admit', { under, who, level: one([0, 1, 2, 3, Infinity]), knew: some(names) }],
        [by, 'place', { under, who, knew: pick(3) ? some(names) : undefined }],
        [by, 'remove', { under, who, accepts: Object.fromEntries(some(devices()).map((d) => [d, last(d)])) }],
        [by, 'undo', { under, what: one([...names, ...list.filter((s) => s.kind === 'remove').map((s) => s.id)]) }],
        [by, 'add', { device: `${me}/${1 + pick(3)}`, who }],
        [by, 'shut', { device, accepts: last(device) }],
        [by, 'drop', { who: me, level: -1, knew: [] }],
      ]));
    }
    for (const s of list) judge.reached('reader', s);
    const said = [...whoIsIn(new Map(list.map((s) => [s.id, s]))).devices].sort().join(' ');
    assert.equal(said, [...judge.opinion('reader').devices()].sort().join(' '), `random statements ${seed}`);
  }
  console.log(`${f(sets)} sets of random statements, most of which no honest software would sign: the method and the judge agree`);
}

{
  // A fresh tree gives each place the branches it is in, and nothing else.
  const has = freshTree('t', Array.from({ length: 23 }, (_, i) => [`key ${i}`]));
  for (let i = 0; i < 23; i++) {
    const names = new Set([`key ${i}`]);
    for (const n of names) for (const [lock, name] of has) if (lock === n) names.add(name);
    assert.deepEqual([...names].slice(1), Array.from({ length: keys.DEPTH + 1 }, (_, level) => branch('t', level, Math.floor(i / 2 ** level))));
  }
  // Nobody can spoil the place of somebody else, and so make every message larger. Dave can give up his own.
  const g = new Group(1), dave = g.devices.get('dave/0'), eve = g.devices.get('eve/0'), place = branch('alice/0 start 0', 0, 3);
  const isGood = () => [...g.here(eve).trees.values()].flat().some((p) => branch(p.tree, 0, p.index) === place);
  g.say(eve, { kind: 'drop', place });
  g.say(eve, { kind: 'add', device: 'eve/1', places: [place] });
  g.say(eve, { kind: 'shut', device: 'eve/1', accepts: [], lost: true });
  assert(isGood());
  g.say(dave, { kind: 'drop', place });
  g.meet(dave, eve);
  assert(!isGood());
}

// 2. Attacks. Each is played with the method, where nothing may go wrong, and with a careless version, where the judge has to notice.
const withRule = (rule) => ({ RULES: { ...RULES, ...rule } });
/** Carol has lost a phone, was removed, and is back in with a page that shows what was written meanwhile. */
const letBackIn = (g, d) => {
  const alice = d('alice/0'), carol = d('carol/0'), phone = g.addDevice(carol);
  g.steal(phone);
  g.shutLost(carol);
  g.meet(carol, alice);
  g.remove(alice, 'carol', 'start');
  g.write(alice);
  g.admit(alice, 'carol', 'start', { hidden: true, knew: g.heardOf(alice, 'carol') });
  g.meet(alice, carol);
  return phone;
};
const attacks = [
  ['Two are removed apart, and Dave has heard of both', 'Removals are lost when lists are joined', { join: (mine, theirs, me) => new Map([...mine, ...[...theirs].filter(([, s]) => s.kind !== 'remove' || s.by === me)]) }, 'opened', (g, d) => {
    g.remove(d('alice/0'), 'bob', 'start');
    g.remove(d('carol/0'), 'eve', g.right('carol'));
    g.meet(d('alice/0'), d('dave/0')), g.meet(d('carol/0'), d('dave/0'));
    g.write(d('dave/0'));
  }],
  ['Somebody is given an empty place later', 'Empty places count as in', { sealTo: (here) => sealTo({ ...here, trees: new Map([...here.trees].map(([tree, places]) => {
    const at = new Map(places.map((p) => [p.index, p])), size = 2 ** Math.ceil(Math.log2(Math.max(...at.keys()) + 1));
    return [tree, Array.from({ length: size }, (_, index) => at.get(index) ?? { tree, index, holders: new Set() })];
  })) }) }, 'opened', (g, d) => {
    g.write(d('dave/0'));
    g.enter('dana'), g.admit(d('alice/0'), 'dana', 'start');
  }],
  ['Mallory, who admitted people, is removed', 'The tree of a removed admitter is used further', withRule({ treeStays: () => true }), 'opened', (g, d) => {
    for (const p of ['pat', 'dana']) g.enter(p), g.admit(d('mallory/0'), p, g.right('mallory'));
    g.meet(d('alice/0'), d('mallory/0'));
    g.remove(d('alice/0'), 'mallory', 'start');
    g.write(d('alice/0'));
  }],
  ['Mallory is thrown out, gives Bob the secrets of her tree, and is let back in', 'The tree of a removed admitter is used further', withRule({ treeStays: () => true }), 'opened', (g, d) => {
    const mallory = d('mallory/0');
    for (const p of ['pat', 'dana']) g.enter(p), g.admit(mallory, p, g.right('mallory'));
    g.meet(d('alice/0'), mallory);
    for (const p of ['mallory', 'bob']) g.remove(d('alice/0'), p, 'start');
    for (const name of mallory.held) if (name.startsWith('mallory/0 ')) g.keep(d('bob/0'), name);
    g.admit(d('alice/0'), 'mallory', 'start', { knew: g.heardOf(d('alice/0'), 'mallory') });
    g.write(d('alice/0'));
  }],
  ['Alice gives everybody a new place, and then throws out Mallory with all whom she admitted', 'A new place counts as an admission', { whoIsIn: (statements, ...more) =>
    whoIsIn(new Map([...statements].map(([id, s]) => [id, s.kind === 'place' ? { ...s, kind: 'admit', level: Infinity, page: null } : s])), ...more) }, 'opened', (g, d) => {
    g.enter('pal', true), g.admit(d('mallory/0'), 'pal', g.right('mallory'));
    g.meet(d('alice/0'), d('mallory/0'));
    g.startFreshTree(d('alice/0'), 'start');
    g.say(d('alice/0'), { kind: 'remove', under: 'start', who: 'mallory', accepts: {} });
    g.write(d('alice/0'));
  }],
  ['Eve, an ordinary member, signs something that looks like an admission, and lets a friend in under it', 'Nobody asks whether it is one', withRule({ permits: (s) => !!s }), 'opened', (g, d) => {
    g.pretend(d('eve/0'), 'pal', 'alice');
    g.meet(d('eve/0'), d('dave/0'));
    g.write(d('dave/0'));
  }],
  ['Mallory gives a friend places, and signs that the devices of Bob and Eve hold them', 'Nobody asks whose devices they are', withRule({ holds: () => true }), 'locked', (g, d) => {
    g.enter('pal', true);
    for (let i = 0; i < 8; i++) g.givePlaceOf(d('mallory/0'), g.right('mallory'), 'pal', i % 2 ? 'bob/0' : 'eve/0');
    g.meet(d('mallory/0'), d('dave/0'));
    g.write(d('dave/0'));
  }],
  ['Mallory goes on admitting after her removal', 'A removed admitter still counts', withRule({ accepted: () => true }), 'opened', (g, d) => {
    g.remove(d('alice/0'), 'mallory', 'start');
    g.enter('pal', true), g.admit(d('mallory/0'), 'pal', g.right('mallory'));
    g.meet(d('alice/0'), d('mallory/0'));
    g.write(d('alice/0'));
  }],
  ['Two people admit Dana apart, and she is removed once', 'A removal ends only the admission it knew of', withRule({ ends: (r, a, level) => RULES.ends(r, a, level) && (r.knewOf?.includes(a.id) ?? true) }), 'opened', (g, d) => {
    g.enter('dana');
    g.admit(d('alice/0'), 'dana', 'start');
    g.admit(d('carol/0'), 'dana', g.right('carol'));
    g.remove(d('alice/0'), 'dana', 'start');
    g.meet(d('alice/0'), d('carol/0'));
    g.write(d('alice/0'));
  }],
  ['Mallory removes Carol, who stands as high as she does', 'Nobody asks for the right', withRule({ ends: () => true }), 'locked', (g, d) => {
    g.say(d('mallory/0'), { kind: 'remove', under: g.right('mallory'), who: 'carol', accepts: {} });
    g.meet(d('mallory/0'), d('dave/0'));
    g.write(d('dave/0'));
  }],
  ['The phone that admitted everybody is stolen', 'It had kept the secrets of full branches', { throwsAway: false }, 'opened', (g, d) => {
    g.steal(d('alice/0'));
    g.shutLost(d('alice/1'));
    g.write(d('alice/1'));
  }],
  ['The same, and nobody knows since when the thief had a copy', 'Nobody looks at whether that is known', { throwsAway: false, ...withRule({ treeStays: (stands) => stands }) }, 'opened', (g, d) => {
    g.steal(d('alice/0'));
    g.say(d('alice/1'), { kind: 'shut', device: 'alice/0', accepts: [d('alice/0').last], lost: false });
    g.write(d('alice/1'));
  }, { throwsAway: false }],
  ["Dave's tablet is out, and the writer has not heard that it ever had the place", 'Only the devices known to have the place are looked at', withRule({ placeStays: () => true }), 'opened', (g, d) => {
    g.addDevice(d('dave/0'));
    g.steal(d('dave/2'));
    g.shutLost(d('dave/1'));
    g.write(d('dave/1'));
  }],
  ['An admitter is put back from a backup and gives one place twice', 'The backup holds the secrets of the tree', { backsUpTree: true }, 'opened', (g, d) => {
    const alice = d('alice/0'), carol = d('carol/0');
    for (const p of ['dana', 'pat']) g.enter(p);
    g.admit(carol, 'pat', g.right('carol'));
    g.backUp(alice);
    g.admit(alice, 'dana', 'start');
    g.meet(alice, d('dave/0'));
    g.putBack(alice);
    g.admit(alice, 'pat', 'start');
    g.remove(carol, 'pat', g.right('carol'));
    g.meet(carol, d('dave/0'));
    g.write(d('dave/0'));
  }],
  ['The same with a clone that has all secrets, and the writer has heard of both', 'If a place was given twice, only the later one counts', { backsUpTree: true, whoIsIn: (statements, ...more) => {
    const last = new Map([...statements.values()].filter((s) => s.kind === 'admit').map((s) => [keys.placeOf(s), s]));
    return whoIsIn(new Map([...statements].map(([id, s], i) => [id, s.kind === 'admit' && last.get(keys.placeOf(s)) !== s ? { ...s, place: 5000 + i } : s])), ...more);
  } }, 'opened', (g, d) => {
    const alice = d('alice/0');
    for (const p of ['dana', 'pat']) g.enter(p);
    g.backUp(alice);
    g.admit(alice, 'pat', 'start');
    g.meet(alice, d('dave/0'));
    g.putBack(alice);
    g.admit(alice, 'dana', 'start');
    g.meet(alice, d('dave/0'));
    g.remove(alice, 'pat', 'start');
    g.meet(alice, d('dave/0'));
    g.write(d('dave/0'));
  }, { backsUpTree: true }],
  ['Mallory seals a secret to all but herself, and is removed', 'A secret is used again whoever made it', { mayReuse: (here, secret, names) => mayReuse({ devices: new Set([secret.maker]) }, secret, names) }, 'opened', (g, d) => {
    g.write(d('mallory/0'), g.newSecret(d('mallory/0'), g.withoutMe(d('mallory/0'))));
    g.meet(d('mallory/0'), d('alice/0'));
    g.remove(d('alice/0'), 'mallory', 'start');
    g.write(d('alice/0'));
  }],
  ['The thief of a phone seals a secret to all who will be left without it', 'It is asked whether the person is in, and not the device', { mayReuse: (here, secret, names) => mayReuse({ devices: new Set(here.admissionsOf(keys.person(secret.maker)).length ? [secret.maker] : []) }, secret, names) }, 'opened', (g, d) => {
    const phone = g.addDevice(d('dave/0')), shut = { id: 'later', by: 'dave/0', before: d('dave/0').last, kind: 'shut', device: phone.id, accepts: [], lost: true };
    g.steal(phone);
    g.write(phone, g.newSecret(phone, sealTo(whoIsIn(new Map([...phone.statements, ['later', shut]])))));
    g.meet(phone, d('dave/0'));
    g.shutLost(d('dave/0'));
    g.write(d('dave/0'));
  }],
  ['Mallory puts rubbish into one entry', 'Whoever goes on with a secret does not redo its entries', { mayReuse: (here, secret, names) => here.devices.has(secret.maker) && secret.entries.map(([name]) => name).join() === names.join() }, 'locked', (g, d) => {
    const mallory = d('mallory/0'), names = sealTo(g.here(mallory));
    g.write(mallory, g.newSecret(mallory, names, 0));
    for (const reader of ['alice/0', 'dave/0', 'bob/0', 'eve/0']) g.meet(mallory, d(reader)), g.write(d(reader));
  }],
  ['Mallory gives Dana a place whose secrets do not work', 'Dana does not compare them with the public keys', { compares: false }, 'locked', (g, d) => {
    g.enter('dana'), g.admit(d('mallory/0'), 'dana', g.right('mallory'), { missing: 0 });
    g.meet(d('dana/0'), d('mallory/0')), g.meet(d('dana/0'), d('dave/0'));
    g.write(d('dave/0'));
  }],
  ['Dana has been admitted, and there is an older secret', 'A secret is used again as long as everybody who is out is shut out', { mayReuse: (here, secret, names) => here.devices.has(secret.maker) && secret.entries.length <= names.length }, 'locked', (g, d) => {
    g.write(d('alice/0'));
    g.enter('dana'), g.admit(d('alice/0'), 'dana', 'start');
    g.write(d('alice/0'));
  }],
  ['Dana is given what Dave wrote before he had heard of her, and is removed', 'She is given the secret, and not the key of the message', { handOver: (here, device, m) => (here.mayRead(device, m.id) ? [m.secret.id] : []) }, 'opened', (g, d) => {
    g.enter('dana'), g.admit(d('alice/0'), 'dana', 'start');
    const { secret } = g.write(d('dave/0'));
    g.meet(d('dana/0'), d('dave/0')), g.meet(d('dana/0'), d('alice/0'));
    g.ask(d('dana/0'), d('alice/0'));
    g.remove(d('alice/0'), 'dana', 'start');
    g.meet(d('alice/0'), d('dave/0'));
    assert.equal(g.write(d('dave/0')).secret, secret);
  }],
  ['Dave knows that Bob is out. Bob asks Carol, whom the relay has not told', 'She does not look at what Dave had heard', { heardAll: () => true, handOver: (here, device, m) => (here.mayRead(device, m.id) ? [`key ${m.id}`] : []) }, 'opened', (g, d) => {
    g.remove(d('alice/0'), 'bob', 'start');
    g.meet(d('alice/0'), d('dave/0'));
    const { id } = g.write(d('dave/0'));
    for (const reader of ['carol/0', 'bob/0']) d(reader).messages.add(id);
    g.ask(d('bob/0'), d('carol/0'));
  }],
  ['A thief asks from a phone that has been shut out', 'Only the person is looked up, and not the device', { handOver: (here, device, m) => (here.admissionsOf(keys.person(device)).length ? [`key ${m.id}`] : []) }, 'opened', (g, d) => {
    const phone = g.addDevice(d('dave/0'));
    g.steal(phone);
    g.shutLost(d('dave/0'));
    g.write(d('dave/0'));
    g.meet(phone, d('dave/0'));
    g.ask(phone, d('dave/0'));
  }],
  ["Carol is let back in and given the page. A thief asks her for it from a phone of hers that is out", "Between one's own devices nobody asks", { mayHavePage: () => true }, 'opened', (g, d) => g.ask(letBackIn(g, d), d('carol/0'))],
  ['The same, and the thief asks her tablet, which has not heard that the phone is out', 'It does not look at what the writers had heard', { mayHavePage: (here, device) => here.devices.has(device) }, 'opened', (g, d) => {
    const phone = letBackIn(g, d);
    g.meet(phone, d('carol/1'));
    g.ask(phone, d('carol/1'));
  }],
  ['Dana may not see the past, and asks for something older', 'She is asked only whether she is in', { handOver: (here, device, m) => (here.devices.has(device) ? [`key ${m.id}`] : []) }, 'opened', (g, d) => {
    g.write(d('dave/0'));
    g.meet(d('alice/0'), d('dave/0'));
    d('alice/0').gone.add([...g.messages.keys()][0]);
    g.enter('dana'), g.admit(d('alice/0'), 'dana', 'start', { hidden: true });
    g.meet(d('dana/0'), d('alice/0'));
    g.ask(d('dana/0'), d('alice/0'));
  }],
  ['Dana is admitted, and somebody writes who has not heard', 'Nobody hands anything on', { handOver: () => [] }, 'left', (g, d) => {
    g.enter('dana'), g.admit(d('alice/0'), 'dana', 'start');
    g.write(d('dave/0'));
  }],
];
if (process.argv[2] === 'careless') {
  for (const [careless, change] of new Map(attacks.map((a) => a.slice(1, 3)))) console.log(`${careless}: noticed in ${many(100, change).groupsWrong} of 100 groups`);
  process.exit();
}
const wrongIn = (method, play) => {
  const g = new Group(1, method);
  play(g, (id) => g.devices.get(id));
  g.finish();
  return g.wrong;
};
const said = { opened: 'somebody who is out opens it', locked: 'somebody who is in is locked out', left: 'somebody who is in never opens it' };
console.log(`\n${attacks.length} attacks. With the method nothing goes wrong. With a careless version:`);
for (const [name, careless, change, kind, tell, method = {}] of attacks) {
  assert.deepEqual(wrongIn(method, tell), none, name);
  assert(wrongIn(change, tell)[kind] > 0, `not noticed: ${careless}`);
  console.log(`  ${name}. ${careless}: ${said[kind]}`);
}

// 3. The same by chance.
const { seen, wrong } = many(2000);
assert.deepEqual(wrong, none);
assert(Math.min(...Object.values(seen)) > 50, 'too few of the hard cases');
console.log(`\n2,000 groups by chance, ${f(seen.messages)} messages by honest people. Everybody who was in opens them, and all others together open none.`);
console.log(`  ${f(seen.reused)} went on with an older secret. The writer of ${f(seen.apart)} knew of removals by two people, of ${f(seen.admitterOut)} of a removed admitter, of ${f(seen.phoneOut)} of a lost phone.`);
console.log(`  For ${f(seen.badPlace)} messages somebody had just been given a place that does not work, and had to ask for the message`);

// 4. Erasing, at a relay that kept every parcel. A thief takes the phone afterwards. What must the phone have thrown away?
const tree = secretsOf({ by: 'alice/0', under: 'start', tree: 0, place: 3 });
const fresh = (key) => freshTree('new tree', [[key], ['somebody else']]).map(([lock, name]) => [lock, [name]]);
const parcels = (key) => [
  ['one-time key of the invitation', tree],
  [tree[2], ['old secret']], ['old secret', ['key of the message', 'key of another']], ['key of the message', ['the address']], ['key of another', ['the rest']],
  ['key of the page she began with', ['the address', 'the rest']],
  [own('dana/0'), ['key of the message']], // Somebody handed it to her once.
  ...fresh(key), [branch('new tree', 1, 0), ['new secret']], ['new secret', ['the rest, sealed anew', 'what came later']],
];
const reach = (list, names) => {
  const has = new Set(names);
  for (const n of has) for (const [lock, inside] of list) if (lock === n) for (const m of inside) has.add(m);
  return has;
};
const now = reach(fresh('new one-time key'), ['new one-time key']), after = parcels('new one-time key');
now.delete('new one-time key');
assert(reach(after, now).has('the rest, sealed anew') && !reach(after, now).has('the address'));
const mustGo = ['one-time key of the invitation', tree[2], 'old secret', 'key of the message', 'key of the page she began with', own('dana/0')];
for (const name of mustGo) assert(reach(after, [...now, name]).has('the address'), `${name} could stay`);
const copied = [...tree, 'old secret', own('dana/0')];
assert(!reach(after, copied).has('what came later') && reach(parcels(own('dana/0')), copied).has('what came later'));
console.log(`\nErasing: ${mustGo.length} kinds of secret have to go. With any one of them kept, the thief of a phone opens the address from the relay's copy`);
console.log('  A thief who copied the phone earlier opens nothing new, unless the new tree is sealed to the old key of the device');

// 5. The branches are the ones that the Lean definition gives, for any answer to who is in.
if (process.argv[2]) {
  const pick = random(5), folder = mkdtempSync(path(tmpdir(), 'keys-'));
  const cases = Array.from({ length: 100 }, () => {
    const size = 1 + pick(40), good = Array.from({ length: size }, (_, i) => i).filter(() => pick(6));
    return [good, cover('t', good).map(({ level, index }) => [index * 2 ** level, level]).sort((a, b) => a[0] - b[0])];
  });
  const rows = cases.map(([good, found]) => `([${good}], [${found.map((b) => `(${b})`)}])`);
  try {
    const parts = Array.from({ length: 5 }, (_, i) => `def r${i} := right [${rows.slice(i * 20, i * 20 + 20).join(', ')}]`);
    writeFileSync(path(folder, 'Cases.lean'), `${readFileSync(path(import.meta.dirname, '../lean/Cover.lean'), 'utf8')}
def right (l : List (List Nat × List (Nat × Nat))) : Bool := l.all fun (g, b) => Ecrdt.Cover.cover g.contains ${keys.DEPTH} 0 == b
${parts.join('\n')}
#eval ${parts.map((_, i) => `r${i}`).join(' && ')}
`);
    const answer = execFileSync(path(process.argv[2], 'lean'), ['Cases.lean'], { cwd: folder, env: { PATH: '/usr/bin:/bin', HOME: folder }, encoding: 'utf8' }).trim();
    assert.equal(answer, 'true');
    console.log(`\n${cases.length} times the branches are the ones that the Lean definition gives`);
  } finally {
    rmSync(folder, { recursive: true });
  }
}
