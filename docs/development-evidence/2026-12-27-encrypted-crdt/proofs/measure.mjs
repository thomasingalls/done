// What it costs to know who wrote each letter, on recordings of real editing. See README.md.
//   node measure.mjs <folder with recordings>
import assert from 'node:assert/strict';
import { execFile } from 'node:child_process';
import { generateKeyPairSync, randomBytes } from 'node:crypto';
import { promisify } from 'node:util';
import { HASH, NOTHING, SEED, describe, forget, look, mayGo, open, pack, runName, seal, size, unpack, write } from './proofs.mjs';
import { compare } from '../places/places.mjs';
import { RECORDINGS, load, replay } from './recordings.mjs';

/** On the way to the others: two seals, fresh randomness and a label for the relay. */
const WAY = 32 + 24 + 18;
const sum = (list, f) => list.reduce((n, x) => n + f(x), 0);
const bytes = (letters) => sum(letters, (x) => Buffer.byteLength(x.ch));
const deleted = (x) => x.by.length > 0;

/** The text, put in order with nothing but what the words say. */
function inOrder(items, letters) {
  const said = new Map(), runs = new Map(), name = (x) => `${x.author}/${x.sitting}/${x.run}`;
  for (const { word } of items) {
    if (word.nonce) said.set(`${word.author}/${word.sitting}`, word.nonce);
    for (const r of word.runs) said.set(name({ ...word, run: r.number }), { hangs: r.hangs, ...said.get(name({ ...word, run: r.number })), ...(r.back && { back: true }), nonce: said.get(`${word.author}/${word.sitting}`), number: r.number });
  }
  const find = (key) => {
    if (runs.has(key)) return runs.get(key);
    const { hangs, back, nonce, number } = said.get(key), parent = hangs && { run: find(name(hangs)), count: hangs.count };
    runs.set(key, { name: runName(nonce, number), parent, side: hangs?.above ? -1 : 1, way: back ? -1 : 1, depth: parent ? parent.run.depth + 1 : 1 });
    return runs.get(key);
  };
  const places = [...letters].map(([where, ch]) => { const at = where.lastIndexOf('/'); return { run: find(where.slice(0, at)), count: Number(where.slice(at + 1)), ch }; });
  return places.sort(compare).map((x) => x.ch).join('');
}
function measure({ file, by }, folder, pause, most) {
  const { doc, sittings, edits, people, right } = replay(load(folder, { file }), by, pause, most), text = doc.map((x) => x.ch).join('');
  const pairs = Array.from({ length: people }, () => generateKeyPairSync('ed25519')), keys = pairs.map(() => randomBytes(32)), document = randomBytes(32);
  const naming = (nonces) => ({ document, key: (a) => keys[a], right: () => NOTHING, sitting: (a, s) => nonces.get(`${a}/${s}`) });
  const names = naming(new Map(sittings.map((s) => [`${s.author}/${s.number}`, s.nonce])));
  /** Signs one item for each group of edits. Gives what is kept at first, and once everything is settled. */
  const make = (groups, joined) => {
    const last = [];
    return groups.map((group) => {
      const { author } = group[0].sitting, { word, letters, spare } = describe(group), item = seal({ word, letters }, last[author] ?? NOTHING, names, pairs[author].privateKey);
      last[author] = Buffer.from(item.name, 'hex');
      const goes = (x) => mayGo(x, { joined: () => joined });
      return { item, first: forget(item, (i) => !goes(letters[i])), after: forget(item, (i) => !deleted(letters[i])), back: bytes(letters.filter((x) => deleted(x) && !goes(x))), letters, spare };
    });
  };
  const words = make(sittings.map((s) => s.edits), true), singles = pause < 300 ? [] : make(edits.map((e) => [e]), false);

  /** A newcomer reads the bytes, checks every signature, says what may be shown, and puts it in order. The quickest of three, in time of the processor. */
  const opening = (items) => {
    const sent = items.map(pack), took = [];
    for (let i = 0; i < 3; i++) {
      const start = process.cpuUsage(), last = [], nonces = new Map(), known = naming(nonces);
      const read = sent.map((x) => unpack(x));
      for (const { word } of read) if (word.nonce) nonces.set(`${word.author}/${word.sitting}`, word.nonce);
      const held = read.map((item) => {
        const { author } = item.word, x = open({ ...item, before: last[author] ?? NOTHING }, known, pairs[author].publicKey);
        last[author] = Buffer.from(x.name, 'hex');
        return x;
      });
      const { letters, lacking } = look(held), shown = inOrder(held, [...letters].filter(([, says]) => says !== 'deleted'));
      const { user, system } = process.cpuUsage(start);
      took.push((user + system) / 1000);
      assert.equal(shown, text), assert.equal(lacking.length, 0);
    }
    return Math.min(...took);
  };

  const all = (items, state) => sum(items, (w) => size(w[state])), back = sum(words, (w) => w.back);
  // Deleted by the author within the sitting, after others had seen it.
  const spare = words.flatMap((w) => w.spare.filter((x) => !x.by.includes(x.edit)));
  const sent = singles.map((m) => size(m.item) + bytes(m.letters) + HASH + WAY).sort((a, b) => a - b);
  const whole = new Map(singles.map((m, i) => [edits[i], size(m.item) + bytes(m.letters)]));
  return {
    right, shown: doc.length, typed: sum(edits, (e) => e.typed.length), edits: edits.length, sittings: sittings.length, people, facts: sum(words, (w) => write(w.first.word).length), back,
    first: all(words, 'first') + back, after: all(words, 'after'), undo: bytes(spare) + words.length * SEED,
    singleFirst: all(singles, 'first') + sum(singles, (m) => m.back), singleAfter: all(singles, 'after'), sentHalf: sent[sent.length >> 1], sentMost: sent[Math.floor(0.99 * (sent.length - 1))],
    sentWords: sum(words, (w) => size(w.item) + WAY + HASH), sent: sum(sent, (n) => n), word: Math.max(...words.map((w) => size(w.item))) + WAY + HASH, bundle: Math.max(...sittings.map((s) => sum(s.edits, (e) => whole.get(e)))),
    told: sum(words, (w) => sum(w.first.word.runs, (r) => sum(r.stretches, (s) => (s.gone ? 1 : 0))) + w.first.word.erases.length),
    opening: most < Infinity || pause < 300 ? [] : [[words, 'first'], [words, 'after'], [singles, 'after']].map(([items, state]) => opening(items.map((w) => w[state]))),
  };
}
/** An answer of three letters from each of 5,000 people, all below the last letter of one question. */
function answers() {
  const nonces = Array.from({ length: 5001 }, () => randomBytes(16)), names = { document: NOTHING, key: () => NOTHING, right: () => NOTHING, sitting: (a) => nonces[a] }, { privateKey } = generateKeyPairSync('ed25519');
  const run = (sitting, parent) => ({ sitting, number: 0, side: 1, way: 1, parent }), question = { run: run({ author: 0, number: 12 }, null), count: 40 };
  const made = Array.from({ length: 5000 }, (_, i) => {
    const sitting = { author: i + 1, number: 1, nonce: nonces[i + 1] }, edit = { sitting, number: 1, time: 1.7e9, erased: [] }, own = run(sitting, question);
    edit.typed = [...'yes'].map((ch, k) => ({ ch, run: own, count: k + 1, edit, by: [] }));
    sitting.edits = [edit];
    return seal(describe([edit]), NOTHING, names, privateKey);
  });
  return { each: sum(made, size) / 5000, erased: sum(made, (x) => size(forget(x, () => false))) / 5000 };
}

const [folder, number, pause, most] = process.argv.slice(2);
if (number) console.log(JSON.stringify(measure(RECORDINGS[number], folder, Number(pause), Number(most))));
else {
  // The slowest first, four at a time.
  const jobs = [...[7, 3, 2, 8, 4, 5, 6, 1, 0].map((i) => [i, 300, Infinity]), ...[3, 2, 4, 5, 6, 1, 0].map((i) => [i, 300, 200]), ...[3, 2, 4, 5, 1, 0].map((i) => [i, 30, Infinity])];
  const all = RECORDINGS.map(() => ({}));
  const next = async () => {
    for (let job; (job = jobs.shift()); ) all[job[0]][`${job[1]} ${job[2]}`] = JSON.parse((await promisify(execFile)(process.execPath, ['--max-old-space-size=4096', process.argv[1], folder, ...job.map(String)])).stdout);
  };
  await Promise.all(Array.from({ length: 4 }, next));
  const n = (x) => Math.round(x).toLocaleString('en');
  /** One line for each recording. `columns` maps a heading to what stands below it, given the result, a way to say bytes for each letter shown, and the results with other sittings. */
  const table = (title, columns, some = () => true) => {
    console.log(`\n${title}\n\n| Recording | ${Object.keys(columns).join(' | ')} |\n|---|${'---|'.repeat(Object.keys(columns).length)}`);
    RECORDINGS.forEach(({ name }, i) => {
      const { '300 Infinity': r, '300 200': limited, '30 Infinity': short } = all[i], per = (x) => (x / r.shown).toFixed(1);
      if (some(i)) console.log(`| ${name} | ${Object.values(columns).map((f) => f(r, per, limited, short)).join(' | ')} |`);
    });
  };
  table('The recordings', {
    'Text right': (r) => (r.right ? 'yes' : 'cannot tell'), Authors: (r) => n(r.people), 'Letters shown': (r) => n(r.shown), 'Letters typed': (r) => n(r.typed), Edits: (r) => n(r.edits), Sittings: (r) => n(r.sittings),
    'Sent for an edit, half and 99 of 100': (r) => `${n(r.sentHalf)}, ${n(r.sentMost)}`, 'Largest later word': (r) => n(r.word), 'Stretches told as gone': (r) => n(r.told),
    'Opening 100,000 letters, ms of the processor, before, after, and after with no later word': (r) => r.opening.map((ms) => n((ms / r.shown) * 1e5)).join(', '),
  });
  table('Bytes for each letter shown', {
    Facts: (r, per) => per(r.facts), 'Deleted words that could come back': (r, per) => per(r.back), 'All, before anybody has settled anything': (r, per) => per(r.first), 'All, after': (r, per) => per(r.after),
    'More, if deletions can be undone for ever': (r, per) => per(r.undo), 'No later word, before': (r, per) => per(r.singleFirst), 'No later word, after': (r, per) => per(r.singleAfter),
  });
  table('Shorter sittings', {
    'Before and after, a later word after 200 edits at the latest': (r, per, s) => `${per(s.first)}, ${per(s.after)}`, 'After a pause of 30 seconds': (r, per, _, s) => (s ? `${per(s.first)}, ${per(s.after)}` : 'no times'),
    'Later words add to what is sent': (r) => `${((100 * r.sentWords) / r.sent).toFixed(1)}%`,
    'Most that goes with a removal, KB, without the limit of 200 and with it': (r, per, s) => `${n(r.bundle / 1000)}, ${n(s.bundle / 1000)}`,
  }, (i) => i < 7);
  const { each, erased } = answers();
  console.log(`\nAn answer of three letters from each of 5,000 people: ${n(each)} bytes for each beside the letters, ${n((each * 5000) / 1000)} KB for all. Once erased, ${n(erased)} for each.`);
}
