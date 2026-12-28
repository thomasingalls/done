// What the library sends and keeps, and how long it takes, on recordings of real editing. See README.md.
//   node measure.mjs <folder with recordings> sizes      a minute, four recordings at a time
//   node measure.mjs <folder with recordings> times      a minute, one document after the other
import { execFile } from 'node:child_process';
import { hash, randomBytes } from 'node:crypto';
import { promisify } from 'node:util';
import { RECORDINGS, load, replay } from '../proofs/recordings.mjs';
import { docOf, keysOf, openByHand } from './by-hand.mjs';
import { freshSeed, plant, root, spread } from './locks.mjs';
import { FULL, MOST, PLAIN, weigh, write } from './records.mjs';
import { Replica, begin } from './replica.mjs';
import { writeRows } from './rows.mjs';
import { person, sealed } from './sealing.mjs';

const sum = (list, f) => list.reduce((n, x) => n + f(x), 0);
const took = (what) => { const start = process.cpuUsage(), result = what(), { user, system } = process.cpuUsage(start); return [(user + system) / 1000, result]; };

/** A document with one part. Alice began it, everybody who writes may read and change it, Bob may read all of it, and Dana not what was deleted. */
function meeting(writers) {
  const secrets = Array.from({ length: writers + 3 }, () => randomBytes(32)), keys = secrets.map(keysOf), document = begin(keys[0].name), alice = new Replica(secrets[0], document);
  const permits = keys.slice(3).map((k) => alice.records.get(alice.letIn(k.name, 'plan', 'write')));
  alice.letIn(keys[1].name, 'plan', 'read', true), alice.letIn(keys[2].name, 'plan', 'read');
  return { secrets, keys, document, doc: docOf(document), alice, permits, people: secrets.slice(3).map(person), own: permits.map(() => ({ count: 0, last: null })), fresh: (k) => new Replica(secrets[k], document), rules: [...alice.records.values()].map((r) => r.words) };
}
/** Everything that a recording holds, as records of one note. The library itself would look through the whole note for each edit, so this puts together
    what it would write: one edit for each stretch that somebody typed within a second, and one for all that they deleted in it. */
function written({ edits, doc: shown }, { doc, alice, permits, people, own }, only = Infinity) {
  const note = `${alice.addNote('plan')}/0`, rules = [...alice.records.values()].filter((r) => r.kind === 'rule'), heard = alice.judge.lastRules('plan'), despite = Math.max(...rules.map((r) => r.turn));
  const items = new Map(), at = ({ run, count }) => items.get(run)?.[count], heads = new Set([note.split('/')[0]]), records = [], words = [], sent = [];
  const end = (who) => {
    if (!who.sitting?.edits.length) return;
    const { edits, seed, from, permit } = who.sitting, me = who.me;
    words.push({ words: write(me, { kind: 'word', doc, author: me.name, part: 'plan', permits: [permit.name], under: permit.turn, before: who.last, from, touches: [note] }), seed, edits });
    who.sitting = undefined;
  };
  const make = (who, more, letters) => {
    if (who.sitting && who.sitting.full + weigh({ ...PLAIN, ...more }) > FULL) end(who);
    const now = (who.sitting ??= { edits: [], seed: freshSeed(), from: who.last, full: 0, permit: who.permit }), tree = letters && plant(letters, (now.seeds ??= spread(now.seed))[now.edits.length]);
    const said = { ...PLAIN, doc, author: who.me.name, part: 'plan', permits: [who.permit.name], under: who.permit.turn, nonce: now.edits.length ? null : freshSeed(), before: who.last, count: ++who.count, heard, ...more, ...(tree ? { makes: letters.length, lock: root(tree, letters.length) } : {}) };
    const text = write(who.me, said), name = hash('sha256', JSON.stringify(said), 'base64url');
    now.edits.push(name), (now.full += weigh(said)), (who.last = name), records.push(text), heads.add(name);
    [said.after, ...said.needs, ...said.hides].forEach((x) => x && x.slice(0, 43) !== name && heads.delete(x.slice(0, 43)));
    if (tree) sent.push(JSON.stringify({ edit: name, tree }));
    return { name, facts: tree ? [text, sent.at(-1)] : [text] };
  };
  // One person's edit can go on while another's begins, and answer to that. So everybody's work is taken in turn, as soon as what it hangs from is there.
  const queues = people.map(() => []);
  for (const e of edits) {
    const queue = queues[e.sitting.author];
    let last;
    for (const x of e.typed) {
      const [from, side] = x.count > 1 ? [{ run: x.run, count: x.count - 1 }, x.run.way < 0 ? 'above' : 'below'] : [x.run.parent, x.run.side < 0 ? 'above' : 'below'], before = last?.letters.at(-1);
      if (last && side === 'below' && from?.run === before.run && from.count === before.count && last.letters.length < MOST) last.letters.push(x);
      else queue.push((last = { e, letters: [x], from, side }));
    }
    for (let k = 0; k < e.erased.length; k += MOST) queue.push({ e, gone: e.erased.slice(k, k + MOST) });
  }
  const messages = [], sitting = new Map(), order = new Map(edits.map((e, i) => [e, i])), ready = ({ from, gone }) => (gone ? gone.every(at) : !from || at(from));
  let typed = 0;
  while (typed < only) {
    const [queue] = queues.filter(([op]) => op && ready(op)).sort(([a], [b]) => order.get(a.e) - order.get(b.e));
    if (!queue) break;
    const { e, letters, from, side, gone } = queue.shift(), { author } = e.sitting, who = Object.assign(own[author], { me: people[author], permit: permits[author] });
    if (sitting.get(who) !== e.sitting) end(who), sitting.set(who, e.sitting);
    if (gone) messages.push(make(who, { hides: gone.map(at) }).facts);
    else {
      const { name, facts } = make(who, { after: `${[...heads].sort().at(-1)}/0`, despite, needs: [note], place: from && [at(from), side] }, letters.map((x) => x.ch));
      letters.forEach((x, i) => (items.get(x.run) ?? items.set(x.run, []).get(x.run))[x.count] = `${name}/${i}`), messages.push(facts), (typed += letters.length);
    }
  }
  own.forEach(end);
  return { note, records, words, trees: sent, messages, shown, typed };
}
/** What stands in the first box of a message, without what fills it up. The rows come first. */
const rowsIn = (key, doc, message) => openByHand(key, doc, message).boxes[0].readUInt32BE(0);
/** Gives a device facts of any size, as one message. */
const hand = (device, { doc, keys }, k, facts) => device.take(sealed(doc, [{ to: [keys[k].name], facts }, { to: [], facts: [] }]));
const nameOf = (words) => hash('sha256', JSON.stringify(JSON.parse(words)[0]), 'base64url'), BOB = 1, DANA = 2;
/** All later words, and for each the seed of its sitting. */
const ended = (words) => [...words.map((w) => w.words), ...words.map((w) => JSON.stringify({ word: nameOf(w.words), seed: w.seed }))];
const textOf = (device, page) => page.map((x) => device.letter(x) ?? '').join('');

const replayed = (recording) => replay(load(folder, recording), recording.by);
function kept(recording) {
  const work = replayed(recording), it = meeting(work.people), { note, records, words, trees, messages, shown, typed } = written(work, it), text = shown.map((x) => x.ch).join(''), letters = Buffer.byteLength(text);
  const first = [...it.rules, it.alice.records.get(note.slice(0, 43)).words, ...records, ...trees], each = (n) => (n - letters) / shown.length, [bob, dana] = [BOB, DANA].map(it.fresh);
  const sizes = () => [rowsIn(it.keys[BOB], it.doc, bob.pack()), rowsIn(it.keys[DANA], it.doc, bob.give(it.keys[DANA].name))].map(each);
  hand(bob, it, BOB, first);
  const single = sizes();
  hand(bob, it, BOB, ended(words));
  const joined = sizes();
  dana.take(bob.give(it.keys[DANA].name));
  // One edit on its way: a row of its own, and its letters for those who may read. The same as a message to three people.
  const to = it.keys.slice(0, 3).map((k) => k.name), at = (list, share) => list.sort((a, b) => a - b)[Math.floor(share * (list.length - 1))];
  const alone = messages.map(([record, ...tree]) => { const [said, signature] = JSON.parse(record); return [writeRows([{ author: said.author, part: said.part, edits: [{ said }], seed: null, signature }], it.doc), ...tree]; });
  const said = alone.map((facts) => sum(facts, (x) => x.length)), sent = alone.map(([row, ...tree]) => sealed(it.doc, [{ to, facts: [row] }, { to, facts: tree }]).length);
  return {
    right: textOf(dana, dana.judge.page('plan', note)) === text, shown: shown.length, typed, edits: records.length, words: words.length,
    said: [at(said, 0.5), at(said, 0.99)], sent: [at(sent, 0.5), at(sent, 0.99)], asSent: each(sum(said, (n) => n)), single, joined, spelling: (3 * shown.length - letters) / shown.length,
  };
}

/** Milliseconds of the processor, the middle one of five. */
const middle = (what) => Array.from({ length: 5 }, () => took(what)[0]).sort((a, b) => a - b)[2];
/** Somebody new opens a document of some recordings, each in a note of its own, and then somebody types one letter in the first of them. */
function times(files) {
  const it = meeting(3), notes = files.map(([file, only]) => written(replayed(RECORDINGS.find((r) => r.file === file)), it, only)), [bob, carol] = [it.fresh(BOB), it.fresh(BOB)], [{ note }] = notes, key = it.keys[DANA];
  hand(bob, it, BOB, [...it.alice.records.values()].map((r) => r.words)), hand(bob, it, BOB, notes.flatMap((n) => [...n.records, ...n.trees])), hand(bob, it, BOB, notes.flatMap((n) => ended(n.words)));
  const opening = (about) => {
    const message = bob.give(key.name, about), [give] = took(() => bob.give(key.name, about)), dana = it.fresh(DANA), take = middle(() => it.fresh(DANA).take(message));
    dana.take(message);
    const [judge] = took(() => dana.judge), [page] = took(() => textOf(dana, dana.judge.page('plan', note)));
    return { bytes: message.length, give, take, judge, page, shown: dana.judge.page('plan').length };
  };
  const whole = opening(), one = notes.length > 1 ? opening(note) : null;
  // One more letter by somebody who has everything, and how it arrives at somebody else who has.
  carol.take(it.alice.give(it.keys[BOB].name)), hand(it.alice, it, 0, notes.flatMap((n) => [...n.records, ...n.trees]));
  carol.take(it.alice.give(it.keys[BOB].name)), carol.judge.page('plan', note);
  let at = it.alice.judge.page('plan', note).at(-1);
  const all = Array.from({ length: 5 }, () => {
    let name, message;
    const [write] = took(() => { name = it.alice.type(note, at, 'x'); }), [send] = took(() => { message = it.alice.message(name); }), [look] = took(() => it.alice.judge.page('plan', note));
    const [take] = took(() => carol.take(message)), [see] = took(() => carol.judge.page('plan', note));
    at = `${name}/0`;
    return [write + send + look, take + see];
  });
  return { shown: whole.shown, inNote: it.alice.judge.page('plan', note).length, whole, one, make: all.map(([a]) => a).sort((a, b) => a - b)[2], receive: all.map(([, b]) => b).sort((a, b) => a - b)[2] };
}

const [folder, what, which] = process.argv.slice(2), POST = 'seq-json-crdt-blog-post', ALL = [[POST], ['seq-json-crdt-patch'], ['con-clownschool']];
/** Each is a document with some notes, a recording in each or the beginning of one. The first note is the one that is opened and written in. */
const DOCUMENTS = [[[POST, 1200]], [[POST, 12500]], [[POST]], ALL, [['con-friendsforever', 1200], ...ALL]];
const run = async (which) => JSON.parse((await promisify(execFile)(process.execPath, ['--max-old-space-size=6000', process.argv[1], folder, what, String(which)])).stdout), n = (x) => Math.round(x).toLocaleString('en'), two = (list, f) => list.map(f).join(', ');
const table = (head, rows) => console.log(`\n| ${head.join(' | ')} |\n|${'---|'.repeat(head.length)}\n${rows.map((row) => `| ${row.join(' | ')} |`).join('\n')}`);
if (which) console.log(JSON.stringify(what === 'sizes' ? kept(RECORDINGS[which]) : times(DOCUMENTS[which])));
else if (what === 'sizes') {
  // The largest first, four at a time.
  const jobs = [7, 8, 2, 3, 4, 6, 1, 5, 0], all = [], one = (x) => x.toFixed(1);
  await Promise.all(Array.from({ length: 4 }, async () => { for (let job; (job = jobs.shift()) !== undefined; ) all[job] = await run(job); }));
  table(['Recording', 'Text right', 'Letters shown', 'Letters typed', 'Edits', 'Later words', 'One edit, half and 99 of 100', 'The same as a message to three people'], all.map((r, i) => [RECORDINGS[i].name, r.right ? 'yes' : 'cannot tell', n(r.shown), n(r.typed), n(r.edits), n(r.words), two(r.said, n), two(r.sent, n)]));
  table(['Recording', 'Single edits, as sent', 'In rows, no later word', 'In rows, with later words', 'Of these, so that the size tells no letter'], all.map((r, i) => [RECORDINGS[i].name, n(r.asSent), two(r.single, one), two(r.joined, one), one(r.spelling)]));
} else {
  const rows = [], opened = (x) => [n(x.shown), `${n(x.bytes / 1000)} KB`, n(x.give), `${n(x.take)}, ${n(x.judge)}, ${n(x.page)}`];
  for (const which of DOCUMENTS.keys()) {
    const t = await run(which);
    rows.push([DOCUMENTS[which].length, n(t.inNote - 5), ...opened(t.whole), t.one ? opened(t.one).slice(1).join(' and ') : '', `${n(t.make)}, ${n(t.receive)}`]);
  }
  table(['Notes', 'Letters in the first', 'Letters shown', 'Everything takes', 'Milliseconds to give it', 'To read and check it, to judge it, to show the first note', 'Only the first note', 'To make one more letter there, and to receive it'], rows);
}
