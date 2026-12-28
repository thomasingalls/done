// Tries to break what authors sign, with real signatures, and judges it by plain rules that use none of the code in proofs.mjs. See README.md.
//   node check.mjs [number]
import assert from 'node:assert/strict';
import { generateKeyPairSync, hash, randomBytes, sign, verify } from 'node:crypto';
import { HASH, NOTHING, SEED, compare, describe, forget, look, mayGo, open, pack, prune, rebuild, seal, size, unpack } from './proofs.mjs';

let state = Number(process.argv[2] ?? 1);
const chance = () => ((state = (Math.imul(state, 1103515245) + 12345) >>> 0), (state >>> 8) / 2 ** 24);
const pick = (n) => Math.floor(chance() * n), any = (list) => list[pick(list.length)];
const PEOPLE = 4, pairs = Array.from({ length: PEOPLE }, () => generateKeyPairSync('ed25519'));
const people = pairs.map(() => randomBytes(32)), nonces = new Map();
const names = { document: randomBytes(32), key: (a) => people[a], right: (r) => hash('sha256', `right ${r}`, 'buffer'), sitting: (a, s) => nonces.get(`${a}/${s}`) };
const put = (says, before = NOTHING, seeds) => seal(says, before, names, pairs[says.word.author].privateKey, seeds);
const see = (item) => open(item, names, pairs[item.word.author].publicKey);
/** What another device makes of it once it has gone there as bytes. */
const sent = (item) => see({ ...unpack(pack(item)), before: item.before });
const nameOf = (item) => Buffer.from(item.name, 'hex');

// A small world: people type into and delete from one text. The letters, runs and edits are plain objects, as a replay makes them.
function begin(author, number) {
  const sitting = { author, number, nonce: randomBytes(16), edits: [], runs: 0 };
  nonces.set(`${author}/${number}`, sitting.nonce);
  return sitting;
}
function addEdit(sitting, number, text, parent, erased, goOn = chance() < 0.5) {
  const edit = { sitting, number, time: 1.7e9 + number, typed: [], erased };
  if (!sitting.run || !goOn) sitting.run = { sitting, number: sitting.runs++, parent, side: any([1, -1]), way: any([1, -1]), used: 0 };
  for (const ch of text) edit.typed.push({ ch, run: sitting.run, count: ++sitting.run.used, edit, by: [] });
  erased.forEach((x) => x.by.push(edit));
  sitting.edits.push(edit);
  return edit;
}
const words = (n) => Array.from({ length: n }, () => String.fromCharCode(97 + pick(26)));
/** One sitting with one run, for the stories. `below` is the letter that it hangs from. */
function story(author, number, texts, below = null) {
  const sitting = begin(author, number);
  texts.forEach((text, i) => addEdit(sitting, i + 1, text, below, [], true));
  return Object.assign(sitting.run, { side: 1, way: 1 }).sitting;
}
/** One deletion, signed. */
const erase = (author, number, letters) => put(describe([addEdit(begin(author, number), 1, '', null, letters)]));
const page = (items, removals) => [...look(items, removals).letters.values()].map((x) => (x.length > 1 ? `[${x}]` : x)).join('').replace(/(\[\w+\])\1+/g, '$1');

// 1. What is left can always be checked, and no change to it passes.
{
  let changes = 0, careless = 0;
  for (let round = 0; round < 400; round++) {
    const a = begin(1, 1), other = begin(2, 1), foreign = addEdit(other, 1, words(9), null, []).typed;
    for (let n = 1, count = 2 + pick(5); n <= count; n++) addEdit(a, n, words(1 + pick(20)), any([null, ...foreign]), n > 1 ? any(a.edits).typed.filter((x) => !x.by.length && chance() < 0.3) : foreign.slice(0, 3));
    const says = describe(a.edits), item = put(says, randomBytes(32));
    const share = chance(), first = item.letters.map(() => chance() < share), less = first.map((l) => l && chance() < 0.5);
    const left = forget(item, (i) => first[i], () => chance() < 0.5);
    // Forgetting twice is the same as forgetting at once.
    assert.deepEqual(prune(left.letters, left.kept, less), prune(item.letters, item.kept, less));
    for (const x of [item, left, forget(left, (i) => less[i])]) assert.deepEqual([sent(x).letters, sent(x).spare], [x.letters, x.spare]);
    const i = left.letters.findIndex((x) => x !== undefined), j = left.letters.findLastIndex((x) => x !== undefined);
    const edit = (change) => { const x = structuredClone({ word: left.word, letters: left.letters }); change(x.word, x.letters); return { ...left, ...x, word: { ...x.word, nonce: left.word.nonce } }; };
    const run = left.word.runs.findIndex((r) => r.stretches.some((s) => !s.gone)), at = left.word.runs[run].stretches.findIndex((s) => !s.gone);
    const wrong = {
      'a letter': i >= 0 && edit((w, l) => (l[i] = l[i] === 'a' ? 'b' : 'a')),
      'the order': i >= 0 && left.letters[i] !== left.letters[j] && edit((w, l) => ([l[i], l[j]] = [l[j], l[i]])),
      'a length': edit((w, l) => (w.runs[run].stretches[at].n++, l.push(undefined))),
      'a gone length': left.spare.length && { ...edit((w) => w.runs.flatMap((r) => r.stretches).find((s) => s.gone).n++), spare: [...left.spare, undefined] },
      'which edit it came with': edit((w) => (w.runs[run].stretches[at].edit = (w.runs[run].stretches[at].edit % w.edits) + 1)),
      'the count of edits': edit((w) => w.edits++),
      'where a run hangs': edit((w) => (w.runs[0].hangs = { author: 2, sitting: 1, run: 0, count: 9, above: !w.runs[0].hangs?.above })),
      'where a run begins': edit((w) => ((w.runs[0].first = 0), delete w.runs[0].hangs)),
      'which way a run goes': edit((w) => (w.runs[0].back = !w.runs[0].back)),
      'what it deleted': edit((w) => w.erases.push({ edit: w.first, author: 2, sitting: 1, run: 0, first: 8, n: 1 })),
      'a letter that could be brought back': item.spare.some(Boolean) && { ...item, spare: item.spare.map((ch) => (ch === 'a' ? 'b' : 'a')) },
      'the permission': edit((w) => (w.right = 2)),
      'the time': edit((w) => (w.time -= 1000)),
      'the word before': { ...left, before: randomBytes(32) },
    };
    // The careless version signs the letters and nothing else.
    const bare = (x) => { try { return Buffer.concat([rebuild(x.letters, x.kept), rebuild(x.spare, x.spareKept)]); } catch { return NOTHING; } };
    const signature = sign(null, bare(left), pairs[1].privateKey);
    for (const [what, x] of Object.entries(wrong)) if (x) (assert(!see(x), what), changes++, (careless += verify(null, bare(x), pairs[1].publicKey, signature) ? 1 : 0));
    assert(!open(left, { ...names, document: randomBytes(32) }, pairs[1].publicKey) && !open(left, names, pairs[2].publicKey));
    // Another sitting of person 2 stands under the short number that the word uses.
    const mixed = { ...names, sitting: (a, s) => (a === 2 ? NOTHING.subarray(0, 16) : names.sitting(a, s)) };
    if (left.word.erases.some((e) => e.author === 2) || left.word.runs.some((r) => r.hangs?.author === 2)) assert(!open(left, mixed, pairs[1].publicKey));
  }
  assert(careless > changes / 2);
  console.log(`1. 400 words with letters taken away twice: all can be checked from their bytes. ${changes} changes of fourteen kinds: none passes. ${careless} pass if only the letters are signed`);

  // Whoever hands a word on can also change its bytes. Each byte becomes each other one, or two.
  const alice = story(1, 1, ['I owe Bob 14', '0']), whole = forget(put(describe(alice.edits)), (i) => i !== 3), bytes = pack(whole), plain = JSON.stringify(unpack(bytes)), proof = size(whole) - SEED - 2 * HASH;
  let tried = 0, read = 0;
  const attempt = (b) => {
    tried++;
    let x;
    try { x = unpack(b); } catch { return; }
    assert(JSON.stringify(x) !== plain, 'one word, written in two ways'), assert(!open({ ...x, before: NOTHING }, names, pairs[1].publicKey), 'changed bytes pass'), read++;
  };
  for (let i = 0; i < bytes.length; i++) for (let v = 0; v < 256; v++) {
    const [begins, ends] = [bytes.subarray(0, i), bytes.subarray(i + 1)];
    if (v !== bytes[i]) attempt(Buffer.concat([begins, Buffer.from([v]), ends]));
    // Two in place of one can hide a number in a longer form. That is of use only before the signature.
    if (i < proof && v > 127) for (const u of [0, 1, 2, pick(256)]) attempt(Buffer.concat([begins, Buffer.from([v, u]), ends]));
  }
  // What one of these changes is good for: the count of Alice's letters begins one lower, and Bob's deletion of the 1 takes the 4.
  const word = structuredClone(whole.word), full = put(describe(alice.edits)), bobs = erase(2, 1, [alice.edits[0].typed[10]]);
  (word.runs[0].first = 0), delete word.runs[0].hangs;
  const moved = { ...full, word: { ...word, nonce: full.word.nonce } };
  assert(!see(moved)), assert.deepEqual([full, moved].map((x) => page([x, bobs])), ['I owe Bob [deleted]40', 'I owe Bob 1[deleted]0']);
  console.log(`   ${tried} changes to the bytes of one word: ${read} can be read, and none of those passes. If one did, Bob's deletion could take another letter, and "I owe Bob 40" would read "I owe Bob 10"`);
}

// 2. A guess at what is gone cannot be confirmed from what is kept, not even by trying every short secret.
{
  // The attacker's own version of the tree, for two digits that were cut off as one branch.
  const H = (tag, ...parts) => hash('sha256', Buffer.concat([Buffer.from([tag]), ...parts]), 'buffer');
  const down = (seed, path) => path.reduce((s, side) => H(side, s).subarray(0, 16), seed);
  const pair = (s, a, b) => H(3, H(2, down(s, [0]), Buffer.from(a)), H(2, down(s, [1]), Buffer.from(b))).toString('hex');
  const digits = [...'0123456789'], short = Array.from({ length: 256 }, (_, b) => Buffer.alloc(SEED, b)), shared = randomBytes(SEED);
  const guess = (kept, more = []) => {
    const hashes = new Set(kept.filter((k) => k.length === HASH).map((k) => k.toString('hex'))), plain = new Map(digits.map((d) => [hash('sha256', d), d]));
    const known = kept.filter((k) => k.length === SEED), below = known.flatMap((s) => [down(s, [0]), down(s, [1]), down(s, [1, 0]), down(s, [0, 1])]);
    // The number stands at the third pair of eight letters: right, then left.
    const seeds = [...known, ...below, ...[...known, ...more, ...short, shared].map((s) => down(s, [1, 0]))];
    for (const s of seeds) for (const a of digits) for (const b of digits) if (hashes.has(pair(s, a, b))) return a + b;
    const single = kept.map((k) => plain.get(k.toString('hex'))).filter(Boolean);
    return single.length === 2 ? single.join('') : undefined;
  };
  assert.equal(new Set(Array.from({ length: 1000 }, () => put(describe(story(1, 1, ['same']).edits)).kept[0].toString('hex'))).size, 1000);
  const found = { 'as it is': 0, 'a secret of one byte': 0, 'one secret for everybody': 0, 'the first seed is kept': 0, 'one seed for what stays and what goes': 0, 'a plain hash for each letter': 0 };
  for (let round = 0; round < 40; round++) {
    const number = String(10 + pick(90)), a = story(1, 1, [`Age ${number}!!`]), erased = (seeds) => forget(put(describe(a.edits), NOTHING, seeds), (i) => i < 4 || i > 5).kept;
    const seed = randomBytes(SEED), hit = (what, kept, more) => (found[what] += guess(kept, more) === number ? 1 : 0);
    // The same number, deleted by its author within the sitting.
    const own = story(1, 1, ['Age ', number]), within = (seeds) => { const x = forget(put(describe(own.edits), NOTHING, seeds), () => true); return [...x.kept, ...x.spareKept]; };
    addEdit(own, 3, '', null, own.edits[1].typed);
    hit('as it is', [...erased(), ...within()]), hit('one seed for what stays and what goes', within([seed, seed])), hit('a secret of one byte', erased([any(short), seed])), hit('one secret for everybody', erased([shared, seed]));
    hit('the first seed is kept', erased([seed, seed]), [seed]), hit('a plain hash for each letter', [...number].map((d) => hash('sha256', d, 'buffer')));
  }
  assert.deepEqual(Object.values(found), [0, 40, 40, 40, 40, 40]);
  // What went before anybody could see it never leaves the device. What others saw goes when the time for undoing is over.
  const holds = (item) => pack(item).includes('4071'), pin = story(1, 1, ['PIN ', '4071']), item = put(describe(pin.edits));
  addEdit(pin, 3, '', null, pin.edits[1].typed);
  const undone = put(describe(pin.edits)), alone = story(1, 1, ['PIN 4071']);
  alone.edits[0].typed.slice(4).forEach((x) => x.by.push(alone.edits[0]));
  assert.deepEqual([item, undone, forget(undone, () => true), put(describe(alone.edits))].map(holds), [true, true, false, false]);
  console.log('2. 40 erased numbers, by the same attack:', Object.entries(found).map(([k, v]) => `${k}: ${v} found`).join(', '));
}

// 3. A hole counts as deleted only if a signed deletion names exactly those letters. What others point at and is not here is reported.
{
  const alice = story(1, 1, ['I do ', 'not ', 'agree']), said = put(describe(alice.edits)), cutOut = sent(forget(said, (i) => i < 5 || i > 8));
  // The careless version is content with the signature.
  assert.equal(cutOut.letters.join(''), 'I do agree');
  const four = alice.edits[1].typed, asIs = page([cutOut]);
  assert.equal(asIs, 'I do [missing]agree');
  assert.equal(page([cutOut, erase(1, 2, four)]), 'I do [deleted]agree');
  assert.equal(page([cutOut, erase(1, 2, four.slice(0, 3))]), 'I do [deleted][missing]agree');
  // Mallory deletes it herself, although she is out.
  assert.equal(page([cutOut, erase(3, 1, four)], [{ who: 3, last: [] }]), 'I do [missing]agree');
  // She deletes something before Alice's sitting is over. A careless word leaves out what is gone by then, also what others deleted.
  const owes = story(2, 1, ['Mallory owes ', '400']), hers = erase(3, 2, owes.edits[1].typed), full = put(describe(owes.edits));
  const careless = put(describe(owes.edits.map((e) => ({ ...e, typed: e.typed.filter((x) => !x.by.length) }))));
  assert.deepEqual([full, careless].map((item) => page([item, hers])), ['Mallory owes [deleted]', 'Mallory owes ']);
  assert.deepEqual([full, careless].map((item) => page([item, hers], [{ who: 3, last: [] }])), ['Mallory owes 400', 'Mallory owes ']);
  // Three words in a row, and the middle one left out.
  const row = [];
  for (const n of [4, 5, 6]) row.push(put(describe([addEdit(begin(1, n), n, '', null, [])]), row.length ? nameOf(row.at(-1)) : NOTHING));
  assert.deepEqual([look(row).lacking, look([row[0], row[2]]).lacking, look([row[2]], [{ who: 1, last: [row[1].name] }]).lacking], [[], [row[1].name], [row[1].name]]);
  // Alice's last word is kept back. Nothing shows it, unless somebody typed below it or deleted in it.
  const no = story(1, 7, ['Do not']), below = put(describe(story(2, 7, [' sign'], no.edits[0].typed[5]).edits)), cut = erase(0, 7, no.edits[0].typed.slice(0, 1)), last = put(describe(no.edits));
  assert.deepEqual([[below], [cut], [below, last], [cut, last]].map((items) => look(items).lacking), [['1/7/0'], ['1/7/0'], [], []]);
  // The careless version is content with what it was given, and shows Bob's word alone.
  assert.equal(page([below]), ' sign');
  assert.deepEqual([1, 3].map((who) => look([below], [{ who, last: [] }]).lacking), [[], ['1/7/0']]);
  // Only the last letter is kept back.
  const wait = story(1, 9, ['Do no', 't']), [begun, ended] = wait.edits, some = put(describe([begun])), beside = put(describe(story(2, 9, [' sign'], ended.typed[0]).edits)), both = erase(0, 9, [begun.typed[4], ended.typed[0]]);
  assert.deepEqual([[some, beside], [some, both], [put(describe(wait.edits)), beside, both]].map((items) => look(items).lacking), [['1/9/0'], ['1/9/0'], []]);
  // Two words by Mallory that contradict each other. The page does not depend on which came first.
  const [forty, ten] = ['I owe Bob 40', 'I owe Bob 10'].map((text) => put(describe(story(3, 8, [text]).edits)));
  assert.deepEqual([[forty, ten], [ten, forty], [forty, ten, forty]].map((items) => page(items)), Array(3).fill('I owe Bob [disputed]0'));
  // The careless version lets the later one win.
  assert.deepEqual([[forty, ten], [ten, forty]].map((items) => [...new Map(items.flatMap((x) => [...look([x]).letters])).values()].join('')), ['I owe Bob 10', 'I owe Bob 40']);
  console.log(`3. "not " cut out by whoever hands it on reads "${asIs}", and "I do agree" if only the signature is checked. A signed deletion of those four letters makes it "deleted", one of three letters does not. A word left out between two others is noticed, and one left out at the end if somebody typed below it or deleted in it. Two words that say 40 and 10 read "${page([forty, ten])}" in any order, and 10 or 40 if the last one to come wins`);
}

// 4. Any device says what a plain list of edits says, whoever is removed at whatever point, and however much was forgotten.
{
  const caught = { 'a later word by somebody who is out counts': 0, 'deleted words go at once': 0, 'the single edits do not go with the removal': 0, 'words deleted in a sitting go before its later word is there': 0 };
  let worlds = 0, inside = 0, cuts = 0;
  for (let round = 0; round < 300; round++) {
    const now = [], edits = [], all = [], done = Array(PEOPLE).fill(0), counted = Array(PEOPLE).fill(0), sittings = [];
    for (let n = 0; n < 24; n++) {
      const a = pick(PEOPLE);
      if (!now[a] || chance() < 0.25) sittings.push((now[a] = begin(a, ++done[a])));
      const erased = all.filter((x) => chance() < 0.12 && !x.by.some((d) => d.sitting.author === a));
      const edit = addEdit(now[a], ++counted[a], words(pick(5)), any([null, ...all]), erased);
      edits.push(edit), all.push(...edit.typed);
    }
    // Everybody signs each edit, and one later word for each sitting that is over.
    const single = new Map(), word = new Map(), last = [], line = [], text = new Map();
    const id = (x) => `${x.run.sitting.author}/${x.run.sitting.number}/${x.run.number}/${x.count}`;
    const keep = (says, before = NOTHING) => { const item = see(put(says, before)); text.set(item, says.letters); return item; };
    for (const s of sittings) {
      const a = s.author;
      for (const e of s.edits) single.set(e, keep(describe([e]), line[a])), (line[a] = nameOf(single.get(e)));
      if (s === now[a]) continue;
      word.set(s, keep(describe(s.edits), last[a])), (last[a] = line[a] = nameOf(word.get(s)));
    }
    const thin = (items, stays) => items.map((item) => {
      const less = sent(forget(item, (i) => stays(text.get(item)[i])));
      text.set(less, text.get(item));
      return less;
    });
    // Carol removes Mallory, person 3, and honours what she has: up to some edit. If that is a whole sitting, she may have the later word or not.
    const hers = edits.filter((x) => x.sitting.author === 3), point = pick(hers.length + 1), e = hers[point - 1];
    const whole = e && e === e.sitting.edits.at(-1) && word.has(e.sitting) && chance() < 0.5;
    const removal = { who: 3, last: e ? [(whole ? word.get(e.sitting) : single.get(e)).name] : [] };
    // Something was settled before, at most up to there.
    const over = (n, a) => (a < 3 ? n - 1 : !e ? 0 : whole ? e.sitting.number : e.sitting.number - 1);
    const upTo = done.map((n, a) => pick(over(n, a) + 1)), settled = (s) => s.number <= upTo[s.author];
    // The single edits that go along are the ones that Carol still has. No later word for that sitting has reached her.
    const goes = (joined) => (!e || whole ? [] : thin(e.sitting.edits.filter((x) => x.number <= e.number).map((x) => single.get(x)), (x) => !mayGo(x, { settled, joined: () => joined })));

    const kept = (e) => e.sitting.author !== 3 || e.number <= point;
    const expected = new Map(all.filter((x) => kept(x.edit) && !x.by.some(kept)).map((x) => [id(x), x.ch]));
    const wrongs = (items, removals) => {
      const shown = new Map([...look(items, removals).letters].filter(([, s]) => s !== 'deleted'));
      return [...new Set([...shown.keys(), ...expected.keys()])].filter((k) => shown.get(k) !== expected.get(k)).length;
    };
    const everything = [...single.values(), ...word.values()].sort(() => chance() - 0.5);
    const usual = [...word.values(), ...sittings.filter((s) => !word.has(s)).flatMap((s) => s.edits.map((x) => single.get(x)))];
    const own = thin(usual, (x) => !mayGo(x, { settled, joined: (s) => word.has(s) })), device = [...own, ...goes(false)];
    const newcomer = thin([...usual, ...goes(false)], (x) => expected.has(id(x)));
    for (const items of [everything, device, newcomer]) assert.deepEqual([wrongs(items, [removal]), look(items, [removal]).lacking], [0, []]);
    // Somebody who missed some single edits learns what they did from the later words.
    assert.equal(wrongs([...device, ...[...single.values()].filter(() => chance() < 0.5)], [removal]), 0);
    worlds++, (inside += e && !whole ? 1 : 0);

    const newest = usual.findLast((x) => x.word.author === 3);
    if (newest && wrongs([...device, ...everything], [{ who: 3, last: [...removal.last, newest.name] }])) caught['a later word by somebody who is out counts']++;
    if (wrongs([...thin(usual, (x) => !x.by.length), ...goes(false)], [removal])) caught['deleted words go at once']++;
    if (e && !whole && wrongs(own, [removal])) caught['the single edits do not go with the removal']++;
    if (wrongs([...own, ...goes(true)], [removal])) caught['words deleted in a sitting go before its later word is there']++;
    // Whoever hands it to a newcomer takes one letter out.
    const taken = any(all.filter((x) => expected.has(id(x))));
    if (taken) {
      const { letters } = look(thin(newcomer, (x) => x !== taken && expected.has(id(x))), [removal]);
      assert.deepEqual([...letters].filter(([, s]) => s === 'missing'), [[id(taken), 'missing']]), cuts++;
    }
  }
  for (const [what, n] of Object.entries(caught)) assert(n > 0, what);
  console.log(`4. ${worlds} texts by four people, one removed, ${inside} times inside a sitting: four devices that hold different things all say the same as a plain list. ${cuts} times a letter was taken out on the way, and each was reported. Careless versions that went wrong: ${Object.entries(caught).map(([k, v]) => `${k}, ${v}`).join('; ')}`);
}

// 5. Two words by one author contradict each other only where both show or say different things.
{
  const seen = { agree: 0, 'cannot tell': 0, contradiction: 0 }, lies = {};
  let accused = 0, missed = 0;
  for (let round = 0; round < 1500; round++) {
    const other = begin(2, 1), foreign = addEdit(other, 1, words(12), null, []).typed, a = begin(1, 1), count = 2 + pick(4);
    for (let n = 1; n <= count; n++) addEdit(a, n, words(1 + pick(6)), any([null, ...foreign]), [...a.edits.flatMap((e) => e.typed), ...foreign].filter((x) => !x.by.length && chance() < 0.1));
    // A single edit, the word for all, or one by a restored copy that had only the first few.
    const some = () => { const kind = pick(3); return kind === 0 ? [any(a.edits)] : a.edits.slice(0, kind === 1 ? count : 1 + pick(count)); };
    const less = (says) => {
      const share = any([1, 1, 0.7, 0]), item = forget(put(says), () => chance() < share, () => chance() < share);
      return { item, there: new Set([...says.letters.filter((_, i) => item.letters[i] !== undefined), ...says.spare.filter((_, i) => item.spare[i] !== undefined)]) };
    };
    const one = some(), two = some(), A = describe(one), B = describe(two), x = less(A), y = less(B), all = ({ letters, spare }) => [...letters, ...spare], both = all(A).filter((l) => all(B).includes(l));
    const verdict = compare(x.item, y.item);
    assert.equal(verdict, both.every((l) => x.there.has(l) && y.there.has(l)) ? 'agree' : 'cannot tell'), seen[verdict]++;
    // The careless version accuses whoever signed two different hashes for the same edits.
    if (one.length === two.length && one[0] === two[0] && !rebuild(x.item.letters, x.item.kept).equals(rebuild(y.item.letters, y.item.kept))) accused++;

    // Mallory's second word for the same edits differs in one thing.
    const lie = structuredClone(A.word), letters = [...A.letters], spare = [...A.spare], at = pick(letters.length), run = lie.runs.at(-1), stretch = run.stretches.at(-1), changed = (l) => ({ ...l, ch: l.ch === 'a' ? 'b' : 'a' });
    const back = spare.findIndex((l) => !l.by.includes(l.edit)), far = lie.runs.findIndex((r) => r.first + r.stretches.reduce((n, s) => n + s.n, 0) > 2);
    lie.nonce = A.word.nonce;
    const kinds = {
      'a letter': letters.length && (() => (letters[at] = changed(letters[at]))),
      'a letter that could be brought back': back >= 0 && (() => (spare[back] = changed(spare[back]))),
      'a length': !stretch.gone && (() => (stretch.n++, letters.push({ ch: 'x', by: [] }))),
      'a deleted letter more': () => (run.stretches.push({ n: 1, gone: true }), spare.push({ ch: 'x', by: [] })),
      'which edit': one.length > 1 && !stretch.gone && (() => (stretch.edit = stretch.edit === lie.first ? lie.first + 1 : lie.first)),
      'where it hangs': run.first === 1 && (() => (run.hangs = { author: 2, sitting: 1, run: 0, count: 12, above: !run.hangs?.above })),
      'which way it goes': far >= 0 && (() => (lie.runs[far].back = !lie.runs[far].back)),
      'what it deleted': lie.erases.some((e) => e.author === 2) && (() => lie.erases.splice(lie.erases.findIndex((e) => e.author === 2), 1)),
      'the permission': () => (lie.right = 2),
      'the time': () => (lie.time -= 1000),
    };
    const kind = any(Object.keys(kinds).filter((k) => kinds[k]));
    kinds[kind]();
    const liar = forget(put({ word: lie, letters, spare }), () => chance() < 0.7, () => chance() < 0.7), found = compare(x.item, liar);
    const told = kind === 'a letter' ? x.there.has(A.letters[at]) && liar.letters[at] !== undefined : kind !== 'a letter that could be brought back' || (x.there.has(A.spare[back]) && liar.spare[back] !== undefined);
    assert.equal(found, told ? 'contradiction' : 'cannot tell', kind), assert.equal(compare(liar, x.item), found), (lies[kind] = (lies[kind] ?? 0) + (told ? 1 : 0)), seen[found]++;
    // The careless version compares nothing but the letters.
    if (told && !kind.startsWith('a letter')) missed++;
  }
  assert(accused > 0 && missed > 0);
  assert(Object.keys(lies).length === 10 && Object.values(lies).every(Boolean) && seen['cannot tell'] > 0);
  console.log(`5. 1,500 honest pairs, none accused, and 1,500 with one lie: ${JSON.stringify(lies)} found, the rest "cannot tell". Comparing hashes would accuse ${accused} honest pairs. Comparing only letters would miss ${missed} lies`);
  const first = put(describe(story(1, 1, ['I owe Bob 40']).edits)), second = put(describe(story(1, 1, ['I owe Bob 10']).edits)), blank = (x) => forget(x, (i) => i < 10);
  assert.deepEqual([compare(first, second), compare(blank(first), blank(second))], ['contradiction', 'cannot tell']);
  // Where nobody can undo, a word says nothing about the letters that its author deleted, and there is nothing to compare.
  const typo = story(1, 1, ['teh', 'the']);
  addEdit(typo, 3, '', null, typo.edits[0].typed);
  assert.equal(compare(put({ ...describe(typo.edits), spare: [] }), put(describe(typo.edits.slice(0, 1)))), 'agree');

  // A laptop and its restored copy both go on with sitting 9. Each drew a number of its own, so this device calls the second one 10.
  const [milk, bob] = [[9, 'Buy milk'], [10, 'Call Bob']].map(([n, text]) => put(describe(story(1, n, [text]).edits)));
  assert.deepEqual([compare(milk, bob), page([milk, bob])], ['agree', 'Buy milkCall Bob']);
  // What was signed does not hold the short number. The careless version goes by that number, and accuses Alice.
  nonces.set('1/11', nonces.get('1/10')), assert(see({ ...bob, word: { ...bob.word, sitting: 11 } })), assert(!see({ ...bob, word: { ...bob.word, sitting: 9 } }));
  assert.equal(compare(milk, { ...bob, word: { ...bob.word, sitting: 9 } }), 'contradiction');
  console.log('   A laptop and its restored copy that both write on are two sittings and no contradiction. If sittings were known by their count, Alice would be accused');
}

// 6. What has to be kept is exactly what some later action could still show. The judge tries every action that the lists allow.
{
  const careless = { 'only the time for undoing counts': 0, 'only the settling counts': 0, 'the stated time counts': 0, 'nobody waits for the later word': 0 };
  let must = 0, may = 0;
  for (let round = 0; round < 3000; round++) {
    const undo = any([0, 30, 1000]), now = 100, upTo = [pick(4), pick(4), pick(4)], joined = chance() < 0.5;
    // `heard` is when this device got it. Some state an earlier time.
    const act = (author, number) => { const heard = 30 * number - pick(25); return { sitting: { author, number }, heard, time: heard - any([0, 0, 2000]) }; };
    const typed = act(pick(3), 1 + pick(3)), sitting = typed.sitting;
    const by = [0, 1, 2].filter(() => chance() < 0.6).map((a) => (a === sitting.author ? act(a, sitting.number + pick(4 - sitting.number)) : act(a, 1 + pick(3))));
    by.forEach((d) => d.sitting.author === sitting.author && d.sitting.number === sitting.number && (d.sitting = sitting));
    if (!by.length) continue;
    // Each person stays, or is removed with their work honoured up to the end of some sitting, not before what is settled (FORGET-23, FORGET-25).
    // Then their work stays, or all of it goes, or only what they made (RIGHTS-33). Deletions too old to be undone stay (RIGHTS-37).
    const fates = upTo.map((s) => [{ to: 3 }, ...Array.from({ length: 4 - s }, (_, i) => ['stays', 'all', 'made'].map((goes) => ({ to: s + i, goes }))).flat()]);
    // While the later word for the letter's sitting is not here, a removal can also end between the letter and what its author deleted after it.
    if (!joined && sitting.number > upTo[sitting.author]) fates[sitting.author].push({ to: sitting.number, between: true });
    const young = (d) => now - d.heard <= undo, settled = (d) => d.sitting.number <= upTo[d.sitting.author];
    let shown = false;
    for (const f0 of fates[0]) for (const f1 of fates[1]) for (const f2 of fates[2]) {
      const fate = (x) => [f0, f1, f2][x.sitting.author];
      const isThere = settled(typed) || (typed.sitting.number <= fate(typed).to && !['all', 'made'].includes(fate(typed).goes));
      // Anybody can take back a young deletion (UNDO-7).
      const stands = (d) => !young(d) && (settled(d) || (d.sitting.number <= fate(d).to && !(fate(d).between && d.sitting === sitting)));
      if (isThere && !by.some(stands)) shown = true;
    }
    const letter = { edit: typed, by }, rules = { over: (d) => now - d.heard > undo, joined: () => joined, settled: (s) => s.number <= upTo[s.author] };
    assert.equal(mayGo(letter, rules), !shown), shown ? must++ : may++;
    if (shown && by.some((d) => !young(d))) careless['only the time for undoing counts']++;
    if (shown && by.some(settled)) careless['only the settling counts']++;
    if (shown && mayGo(letter, { ...rules, over: (d) => now - d.time > undo })) careless['the stated time counts']++;
    if (shown && mayGo(letter, { ...rules, joined: () => true })) careless['nobody waits for the later word']++;
  }
  assert(Object.values(careless).every(Boolean) && may > 100);
  console.log(`6. ${must + may} deleted letters: ${must} must be kept and ${may} may go, exactly as when every later action is tried. Careless versions drop too early: ${Object.entries(careless).map(([k, v]) => `${k}, ${v}`).join('; ')}`);
}

// 7. Odd input is refused, also when its author signed it.
{
  const { word } = describe(story(1, 1, ['x']).edits), [r] = word.runs, x = { ch: 'x', by: [] }, half = (ch) => ({ word, letters: [{ ch, by: [] }] });
  assert.throws(() => put(half('\ud83d'))), assert.throws(() => put(half('ab')));
  assert(!see({ ...put(half('\ufffd')), letters: ['\ud83d'] }));
  // As bytes, every half is the same.
  assert(Buffer.from('\ud83d').equals(Buffer.from('\ud83e')));
  const signed = (change, n = 1) => put({ word: { ...word, ...change }, letters: Array(n).fill(x) }), refused = (item) => { assert(!see(item)); return item; };
  assert(see(signed({})));
  const huge = refused(signed({ erases: [{ edit: 1, author: 2, sitting: 1, run: 0, first: 1, n: 2 ** 40 }] }));
  assert.throws(() => pack(huge));
  refused(signed({ runs: [{ ...r, stretches: [{ n: 1, edit: 9 }] }] }));
  refused(signed({ runs: [{ ...r, hangs: { author: 1, sitting: 1, run: 0, count: 1, above: false } }] }));
  refused(signed({ nonce: randomBytes(16) }));
  // One place with two letters would let whoever hands it on choose which of them is read.
  const two = refused(signed({ runs: [r, r] }, 2));
  assert.deepEqual([0, 1].map((k) => look([forget(two, (i) => i === k)]).letters.size), [1, 1]);
  const bytes = pack(signed({}));
  assert.throws(() => unpack(bytes.subarray(0, -1))), assert.throws(() => unpack(Buffer.concat([bytes, Buffer.alloc(1)])));
  console.log('7. Refused, although signed: half a character, a deletion of a million million letters in a few bytes, an edit that the word does not stand for, a run that is there twice or hangs from itself, another name for the sitting. And bytes that are missing or left over');
}

// 8. What the facts tell, and the worst that deleting can do.
{
  const told = ['yes', 'no'].map((answer) => [...look([forget(put(describe(story(1, 1, [`Did you take it? ${answer}.`]).edits)), (i) => i < 17 || i === 17 + answer.length)]).letters.values()].filter((x) => x.length > 1).length);
  assert.deepEqual(told, [3, 2]);
  const many = put(describe(story(1, 1, ['x'.repeat(1024)]).edits)), alone = forget(many, (i) => i === 500);
  console.log(`8. An erased "yes" leaves ${told[0]} letters gone, an erased "no" ${told[1]}. One letter left out of 1,024 takes ${size(alone)} bytes beside itself`);
  const long = story(1, 1, ['x'.repeat(10_000)]), full = put(describe(long.edits)), holes = forget(full, (i) => i % 2 === 0), hers = erase(3, 1, long.edits[0].typed.filter((_, i) => i % 2));
  console.log(`   Mallory deletes every second letter of 10,000 in one edit. Her edit takes ${size(hers)} bytes, and Alice's word grows from ${size(full)} to ${size(holes)}: together ${Math.round((size(hers) + size(holes)) / 5000)} for each letter left`);
  const claim = { ...long.edits[0].typed[0], ch: 'x' }, names = 2 ** 20 - 1, short = describe(story(1, 1, ['x']).edits).word;
  const empty = forget(put({ word: { ...short, runs: [{ ...short.runs[0], stretches: [{ n: names, edit: 1 }] }] }, letters: Array(names).fill(claim) }), () => false), start = performance.now();
  look([sent(empty)]);
  console.log(`   ${pack(empty).length} bytes that name a million letters keep a device busy for ${Math.round(performance.now() - start)} ms`);
}
