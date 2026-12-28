// What the model takes for granted, checked with real bytes, and the stories about order that chance seldom plays.
//   node check.mjs             half a minute
//   node check.mjs careless [first] [how many]    the same with careless versions, each of which has to be noticed. Two take a minute
import assert from 'node:assert/strict';
import { randomBytes, randomInt } from 'node:crypto';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { Worker } from 'node:worker_threads';
import { rebuild } from '../proofs/proofs.mjs';
import { b64, derive, docOf, factsIn, keysOf, leaves, openByHand, raw, readTree, rowOfAll, rowsByHand, say, sha, unbox, under } from './by-hand.mjs';
import { BYTES, withCareless } from './careless.mjs';

export async function checks(folder) {
  const [{ Replica, begin }, { sealed, STEP }, { lettersOf, merge, plant, prune, root }] = await Promise.all(['replica.mjs', 'sealing.mjs', 'locks.mjs'].map((file) => import(pathToFileURL(join(folder, file)))));

  /** Some people with every right in one part, a note in it, and everything that Alice has. `rights` can say who may do what. */
  const meet = (people, rights = people.slice(1).flatMap((who) => [[who, 'write', false], [who, 'read', true]])) => {
    const secrets = Object.fromEntries(people.map((who) => [who, randomBytes(32)])), keys = Object.fromEntries(people.map((who) => [who, keysOf(secrets[who])]));
    const document = begin(keys.alice.name), doc = docOf(document), fresh = (who) => new Replica(secrets[who], document), on = Object.fromEntries(people.map((who) => [who, fresh(who)]));
    for (const [who, right, past] of rights) on.alice.letIn(keys[who].name, 'plan', right, past);
    const note = `${on.alice.addNote('plan')}/0`, tell = (from, name, ...to) => { for (const who of to) on[who].take(on[from].message(name)); };
    const meetAll = () => { for (let k = 0; k < 2; k++) for (const a of people) for (const b of people) if (a !== b) on[b].take(on[a].give(keys[b].name)); };
    meetAll();
    return { secrets, keys, document, doc, fresh, on, note, tell, meetAll, text: (who) => on[who].judge.page('plan').map((item) => on[who].letter(item) ?? '').join('') };
  };
  /** How much is in the boxes, without what fills them up. */
  const boxesOf = (bytes, me, doc) => openByHand(me, doc, bytes).boxes.reduce((n, box) => n + box.length, 0);
  /** Does a device get through all of these rows within ten seconds? It tries in a thread of its own, or whoever checks would never come back either. */
  const getsThrough = (doc, all) => new Promise((done) => {
    const code = "const { workerData: w } = require('node:worker_threads'); import(w.file).then(({ readRows }) => { for (const bytes of w.all) try { [...readRows(Buffer.from(bytes), w.doc)]; } catch {} });";
    const thread = new Worker(code, { eval: true, workerData: { file: pathToFileURL(join(folder, 'rows.mjs')).href, doc, all }, resourceLimits: { maxOldGenerationSizeMb: 500 } }), late = setTimeout(() => thread.terminate(), 10000);
    thread.on('error', () => done(false)).on('exit', (code) => (clearTimeout(late), done(code === 0)));
  });
  /** Milliseconds of the processor, so that it makes no difference what else is running. */
  const took = (what) => { const start = process.cpuUsage(); what(); return process.cpuUsage(start).user / 1000; };
  const item = (name, i) => `${name}/${i}`, all = (name, n) => Array.from({ length: n }, (_, i) => item(name, i));

  // 1. No change to any byte of a record passes.
  {
    const { keys, doc, fresh, on, note } = meet(['alice', 'bob']), typed = on.bob.type(note, null, 'yes'), records = [];
    on.alice.take(on.bob.message(typed));
    const back = on.alice.remove([item(typed, 1)]);
    on.alice.bringBack([item(typed, 1)]);
    const newer = say(keys.bob, { kind: 'edit 2', doc, author: keys.bob.name, part: 'plan', permits: [], under: 0, more: [1] });
    on.alice.take(sealed(doc, [{ to: [keys.alice.name], facts: [newer] }, { to: [], facts: [] }]));
    assert(on.alice.records.has(sha(JSON.stringify(JSON.parse(newer)[0]))), 'a newer record is kept');
    let changes = 0;
    for (const { words } of on.alice.records.values()) {
      const bytes = Buffer.from(words), forged = [];
      for (let at = 0; at < bytes.length; at++) {
        for (const other of [bytes[at] ^ 1, bytes[at] ^ 32, randomInt(256)]) if (other !== bytes[at]) forged.push(Buffer.concat([bytes.subarray(0, at), Buffer.from([other]), bytes.subarray(at + 1)]));
        forged.push(Buffer.concat([bytes.subarray(0, at), bytes.subarray(at + 1)]), Buffer.concat([bytes.subarray(0, at), Buffer.from(' '), bytes.subarray(at)]));
      }
      const victim = fresh('bob');
      victim.take(sealed(doc, [{ to: [keys.bob.name], facts: forged.map(String) }, { to: [], facts: [] }]));
      assert.equal(victim.records.size, 0, 'a changed record was taken for a real one');
      victim.take(sealed(doc, [{ to: [keys.bob.name], facts: [words] }, { to: [], facts: [] }]));
      assert.equal(victim.records.size, 1, 'the real one is taken');
      changes += forged.length;
      records.push(words);
    }
    assert(back);
    // The same for letters, all of them or with some taken out. What is kept is what their author wrote, letter for letter, and nothing that hangs on it.
    const name = on.alice.type(note, null, 'abcde'), whole = on.alice.letters.get(name), post = (device, ...facts) => device.take(sealed(doc, [{ to: [keys.bob.name], facts: [on.alice.records.get(name).words, ...facts] }, { to: [], facts: [] }]));
    const loose = (tree) => [{ ...tree, more: 'x' }, { letters: tree.letters, seed: tree.seed }, { ...tree, seed: `${tree.seed} ` }, { ...tree, seed: `!${tree.seed}` }, { ...tree, letters: `${tree.letters}000061` }, { ...tree, letters: tree.letters.slice(6) }];
    for (const tree of [whole, prune(whole, [true, false, true, true, true])]) {
      const words = JSON.stringify({ edit: name, tree }), forged = Array.from({ length: 3 * words.length }, (_, k) => {
        const at = k % words.length, bytes = Buffer.from(words);
        return k < words.length ? words.slice(0, at) + words.slice(at + 1) : k < 2 * words.length ? `${words.slice(0, at)} ${words.slice(at)}` : ((bytes[at] = 48 + randomInt(75)), bytes.toString());
      });
      forged.push(...(tree === whole ? loose(tree) : [[...tree, 'x'], [tree[0]], ...loose(tree[1]).map((second) => [tree[0], second])]).map((t) => JSON.stringify({ edit: name, tree: t })));
      for (const text of forged) {
        const bob = fresh('bob');
        post(bob, text);
        assert([undefined, JSON.stringify(tree)].includes(JSON.stringify(bob.letters.get(name))), `letters can be written in another way: ${text}`);
      }
      changes += forged.length;
    }
    console.log(`1. ${changes} changes to the bytes of ${records.length} records and two sets of letters: none passes`);
  }

  // 2. A stored copy opens only for its owner, and nobody can make one for somebody else.
  {
    const { on, note, keys, doc, document, fresh, secrets, text } = meet(['alice', 'bob']), { alice } = on;
    alice.type(note, null, 'mine'), alice.draft(note, null, 'not yet');
    const copy = alice.pack(), again = fresh('alice');
    again.take(copy);
    assert.deepEqual([again.records.size, again.drafts.size, again.judge.page('plan')], [alice.records.size, 1, alice.judge.page('plan')], 'it opens for its owner');
    assert.equal(openByHand(keys.bob, doc, copy).boxes.length, 0), assert.equal(openByHand(keys.bob, doc, alice.give(keys.alice.name)).boxes.length, 0);
    const bob = fresh('bob'), elsewhere = new Replica(secrets.alice, begin(keys.alice.name));
    bob.take(copy), elsewhere.take(copy), elsewhere.take(alice.give(keys.alice.name)), elsewhere.take(alice.message([...alice.records.keys()][0]));
    assert.deepEqual([bob.records.size, elsewhere.records.size], [0, 0], 'a copy opens for somebody else, or in another document');
    for (let k = 0; k < 300; k++) {
      const bad = Buffer.from(copy), empty = fresh('alice');
      bad[8 + randomInt(copy.length - 8)] ^= 1 << randomInt(8);
      assert(!empty.take(bad) && !empty.take(copy.subarray(0, randomInt(copy.length))), 'nothing says that the copy is damaged');
      assert.equal(empty.records.size + empty.drafts.size, 0, 'a damaged copy opens');
    }
    const invented = JSON.stringify({ draft: b64(randomBytes(16)), note, place: null, tree: plant(['x'], b64(randomBytes(16))), makes: 1 }), victim = new Replica(secrets.alice, document);
    victim.take(sealed(doc, [{ to: [keys.alice.name], facts: [invented] }, { to: [], facts: [] }]));
    assert.equal(victim.drafts.size, 0, 'somebody put words in her mouth');
    assert(text('alice').includes('mine'));
    console.log('2. A stored copy opens for its owner in its document, and for nobody else. No message opens in another document. 600 damaged ones open for nobody');
  }

  // 3. A message with a changed byte says the same, or less, and never something else.
  {
    const { keys, doc, fresh, on, note } = meet(['alice', 'bob']), message = on.alice.message(on.alice.type(note, null, 'pay Bob 40'));
    const whole = new Set(factsIn(keys.bob, doc, message).facts), said = { all: 0, some: 0, nothing: 0 };
    for (let at = 0; at < message.length; at++) {
      const bytes = Buffer.from(message), bob = fresh('bob');
      bytes[at] ^= 1 << randomInt(8);
      bob.take(bytes);
      const has = [...bob.records.values()].map((r) => r.words).concat([...bob.letters].map(([edit, tree]) => JSON.stringify({ edit, tree })), factsIn(keys.bob, doc, bob.pack()).facts);
      assert(has.every((words) => whole.has(words)), 'a changed message says something else');
      said[bob.records.size && bob.letters.size ? 'all' : has.length ? 'some' : 'nothing']++;
    }
    assert(said.some > 400 && said.nothing > 100, `a change should do harm: ${JSON.stringify(said)}`);
    console.log(`3. One bit changed in each of ${message.length} bytes of a message: ${said.nothing} times it says nothing, ${said.some} times less, ${said.all} times the same`);
  }

  // 4. What a relay sees: a label and a size in steps. Neither tells what kind of change was made.
  {
    for (const n of [2, 3, 5, 10]) {
      const people = ['alice', 'bob', 'carol', 'dave', 'dana', 'mallory', 'p7', 'p8', 'p9', 'p10'].slice(0, n), { on, note, keys, tell } = meet(people), { alice, bob } = on, sent = new Map();
      const send = (what, who, name) => (sent.set(what, on[who].message(name)), tell(who, name, 'alice', 'bob'), name);
      const one = send('a letter', 'bob', bob.type(note, null, 'i')), four = send('four letters', 'alice', alice.type(note, item(one, 0), '漢🙂é漢'));
      send('a note', 'bob', bob.addNote('plan', note)), send('a deletion', 'bob', bob.remove([item(four, 0)])), send('bringing back', 'bob', bob.bringBack([item(four, 0)])), send('erasing', 'alice', alice.erase([item(one, 0)]));
      send('a later word', 'bob', bob.rest()[0]), send('a right to read', 'alice', alice.letIn(keys.bob.name, 'plan', 'read', true)), send('the end of a right to read', 'alice', alice.shut(keys.bob.name, 'plan')), send('a right to change', 'alice', alice.letIn(keys.bob.name, 'plan', 'write'));
      send('the end of a right to change', 'alice', alice.discard(keys.bob.name, 'plan')), sent.set('a stored copy of nothing much', new Replica(randomBytes(32), begin(keys.bob.name)).pack());
      assert.deepEqual([...new Set([...sent.values()].map((m) => m.length))], [STEP], `with ${n} people a size tells what was done: ${[...sent].map(([what, m]) => `${what} ${m.length}`)}`);
      assert.equal(new Set([...sent.values()].slice(0, -1).map((m) => m.subarray(0, 8).toString('hex'))).size, 1, 'one label for one document');
      // Nothing else repeats, not even in the same message sealed twice. So nothing tells which messages have to do with each other.
      const windows = new Map(), again = [...sent.values()].concat(on.alice.message(four), on.alice.message(four), alice.give(keys.bob.name), alice.pack(), alice.pack());
      again.forEach((m, k) => {
        assert.equal(m.length % STEP, 0);
        for (let at = 8; at + 8 <= m.length; at++) {
          const w = m.toString('latin1', at, at + 8);
          assert((windows.get(w) ?? k) === k, 'two messages have bytes in common');
          windows.set(w, k);
        }
      });
    }
    // Nor does the size with any other number of people, or two documents their labels, or a message how much is in it to somebody who may not read.
    const labels = new Set();
    for (let n = 2; n <= 40; n++) {
      const crowd = Array.from({ length: n }, () => randomBytes(32)), names = crowd.map((secret) => keysOf(secret).name), document = begin(names[0]), alice = new Replica(crowd[0], document);
      for (const who of names.slice(1)) alice.letIn(who, 'plan', 'write'), who !== names[1] && alice.letIn(who, 'plan', 'read');
      const note = `${alice.addNote('plan')}/0`, sent = [], send = (name) => (sent.push(alice.message(name)), name);
      const one = send(alice.type(note, null, 'i')), four = send(alice.type(note, item(one, 0), 'four'));
      send(alice.addNote('plan', note)), send(alice.remove([item(four, 0)])), send(alice.bringBack([item(four, 0)])), send(alice.erase([item(one, 0)])), send(alice.rest()[0]), send(alice.letIn(names[1], 'plan', 'write'));
      assert.equal(new Set(sent.map((m) => m.length)).size, 1, `among ${n} people a size tells what was done: ${sent.map((m) => m.length)}`);
      labels.add(sent[0].toString('hex', 0, 8));
      for (const m of sent.slice(0, 2)) {
        const { boxes, entry } = openByHand(keysOf(crowd[1]), docOf(document), m), { cuts } = openByHand(keysOf(crowd[0]), docOf(document), m);
        assert.deepEqual([boxes.length, entry.readUInt32BE(8), entry.toString('hex', 44)], [1, 0, '00'.repeat(32)], 'whoever may not read learns how much there is to read');
        assert.equal(unbox(entry.subarray(12, 44), m.subarray(cuts[1], cuts[2])), null, 'the key of the records opens the letters');
        // Where somebody's entry stands does not tell when they were let in.
        if (n < 9) assert.deepEqual(names.toSorted(), names.toSorted((a, b) => { const [x, y] = [a, b].map((name) => openByHand(keysOf(crowd[names.indexOf(name)]), docOf(document), m).place); return x - y; }));
      }
    }
    assert.equal(labels.size, 39, 'one label for several documents');
    // What the letters are does not show in the size either, also in longer texts, replies and stored copies.
    const sizes = ['i', 'é', '漢', '🙂'].map((letter) => {
      const { on, note, keys } = meet(['alice', 'bob']), name = on.alice.type(note, null, letter.repeat(3000));
      on.alice.remove(all(name, 3000).filter((_, i) => i % 97 === 0));
      return [on.alice.message(name), on.alice.give(keys.bob.name), on.alice.pack()].map((m) => m.length).join();
    });
    assert.equal(new Set(sizes).size, 1, `the size tells which letters they are: ${sizes}`);
    console.log(`4. With two to ten people eleven kinds of change each take ${STEP} bytes, with one label and nothing else in common. Up to forty people no kind is larger than another. 3,000 letters take as much whatever they are`);
  }

  // 5. Nobody can open, or guess, what they may not read. The guesser has everything that people were ever given, tries every letter, and every seed.
  const ALPHABET = [...'abcdefghij'], EMPTY = Buffer.alloc(16), GUESSED = leaves(b64(EMPTY)).slice(0, 3).flatMap((x) => under(x)).map(raw);
  const words = (n) => (n === 0 ? [[]] : words(n - 1).flatMap((w) => ALPHABET.map((x) => [...w, x])));
  const WORDS = [1, 2].map(words);
  /** What the letters behind a hash for one or two of them can be. */
  const guess = (hash, n, seeds) => {
    for (const letters of WORDS[n - 1]) {
      if ([sha(letters.join('')), sha(Buffer.concat([Buffer.from([2]), Buffer.from(letters.join(''))]))].includes(hash)) return letters.join('');
      for (const seed of seeds) if (b64(rebuild(letters, [seed])) === hash) return letters.join('');
    }
  };
  /** Everything that can be found out about the letters of an edit from these texts, by position. */
  const findOut = (texts, edit, n) => {
    const sittings = texts.filter((x) => /^{"(first|word)"/.test(x)).flatMap((x) => leaves(JSON.parse(x).seed)).filter(Boolean).flatMap((x) => under(x));
    const seeds = [EMPTY, ...GUESSED, ...sittings.map(raw), ...[...texts.join('\n').matchAll(/"seed\\*":\\*"([\w-]{22})/g)].map(([, s]) => raw(s))], found = new Map();
    const look = (tree, size, from) => {
      if (typeof tree === 'string') {
        const known = size <= 2 && guess(tree, size, seeds);
        if (known) [...known].forEach((x, i) => found.set(from + i, x));
      } else if (Array.isArray(tree)) {
        const at = 1 << (31 - Math.clz32(size - 1));
        look(tree[0], at, from), look(tree[1], size - at, from + at);
      } else readTree(tree, size)?.letters.forEach((x, i) => found.set(from + i, x));
    };
    for (const fact of texts.map((words) => JSON.parse(words))) {
      if (Array.isArray(fact) && fact[0].lock && sha(JSON.stringify(fact[0])) === edit) look(fact[0].lock, n, 0);
      else if (fact.edit === edit) look(fact.tree, n, 0);
    }
    return found;
  };
  {
    let tries = 0;
    for (let round = 0; round < 20; round++) {
      // Bob may read what was deleted, Dana not, Carol may only change things, and Mallory is out.
      const { on, note, keys, doc, tell } = meet(['alice', 'bob', 'carol', 'dana', 'mallory'], [['bob', 'write', false], ['bob', 'read', true], ['carol', 'write', false], ['dana', 'read', false], ['mallory', 'read', true]]);
      const { alice, bob } = on, has = { bob: [], carol: [], dana: [], mallory: [] }, n = 1 + randomInt(6), letters = Array.from({ length: n }, () => ALPHABET[randomInt(10)]);
      const catchAll = (bytes) => { for (const who of Object.keys(has)) has[who].push(...factsIn(keys[who], doc, bytes).facts), on[who].take(bytes); };
      catchAll(alice.message(alice.shut(keys.mallory.name, 'plan')));
      const one = alice.type(note, null, letters.join('')), other = bob.type(note, null, 'j'), gone = letters.map((_, i) => i).filter(() => randomInt(2)), erased = gone.filter(() => randomInt(2));
      const draft = alice.draft(note, null, 'abc');
      // Alice sends what she typed and ends her sitting before she deletes something, or ends it after that, or not at all.
      const early = round % 3 === 0, rest = () => alice.rest().forEach((name) => catchAll(alice.message(name)));
      if (early) catchAll(alice.message(one)), rest();
      if (gone.length) alice.remove(gone.map((i) => item(one, i)));
      if (round % 3 === 1) rest();
      if (erased.length) alice.erase(erased.map((i) => item(one, i)));
      alice.take(bob.message(other));
      if (round % 2) alice.tidy();
      for (const { name } of [...alice.records.values()]) catchAll(alice.message(name));
      for (const who of Object.keys(has)) catchAll(alice.give(keys[who].name)), catchAll(bob.give(keys[who].name));
      const all = letters.map((_, i) => i), knows = (who) => [...findOut(has[who], one, n)].sort(([a], [b]) => a - b), may = (which) => which.map((i) => [i, letters[i]]);
      assert.deepEqual(knows('bob'), may(all.filter((i) => early || !erased.includes(i))), 'whoever may read what was deleted finds that, and nothing erased');
      assert.deepEqual(knows('dana'), may(all.filter((i) => early || !gone.includes(i))), 'whoever may read what is on view finds that and no more');
      for (const who of ['carol', 'mallory']) assert.deepEqual([knows(who), [...findOut(has[who], other, 1)]], [[], []], 'whoever may not read finds nothing');
      // Bob tidies up. Whoever takes his device, and even his secret, finds nothing that was erased.
      bob.tidy();
      assert.deepEqual([...findOut(factsIn(keys.bob, doc, bob.pack()).facts, one, n)].sort(([a], [b]) => a - b), may(all.filter((i) => !erased.includes(i))), 'something erased can still be found on a device that was tidied');
      const everything = Object.values(has).flat().join('\n');
      assert(!everything.includes(draft) && !everything.includes(alice.drafts.get(draft).tree.seed), 'a draft stays at home');
      tries += gone.length;
    }
    console.log(`5. ${tries} letters that were deleted or erased, looked for with all that four people were given, and on a device that was tidied: found only by whoever may read them`);
  }

  // 6. Whatever arrives, nothing breaks and nothing is lost.
  {
    const { on, note, keys, doc, meetAll, text, tell } = meet(['alice', 'bob', 'mallory']), { alice, bob } = on, m = keys.mallory;
    const useless = b64(Buffer.concat([raw(m.name).subarray(0, 32), Buffer.alloc(32)])), nobody = b64(randomBytes(64));
    for (const name of [useless, nobody]) alice.letIn(name, 'plan', 'read'), alice.letIn(name, 'plan', 'write');
    tell('alice', alice.type(note, null, 'still here'), 'bob', 'mallory');
    alice.give(useless), meetAll();
    assert.equal(text('bob'), 'still here', 'a public key that is good for nothing stops everybody');
    // Everybody can guess what such a key shares, nothing but zeros. So a message for it must not be sealed with that.
    for (const shared of [Buffer.alloc(32), Buffer.alloc(0)]) {
      const bytes = alice.give(useless);
      assert.equal(unbox(derive(shared, 'entry', doc, b64(bytes.subarray(8, 40))), bytes.subarray(40, 132)), null, 'a message for a useless key opens for everybody');
    }
    for (let k = 0; k < 2000; k++) bob.take(randomBytes(randomInt(200))), bob.take(randomBytes(4096));
    const permit = [...alice.records.values()].find((r) => r.who === m.name && r.right === 'write'), post = (...facts) => bob.take(sealed(doc, [{ to: [keys.bob.name], facts }, { to: [], facts: [] }]));
    const edit = (more) => say(m, { kind: 'edit', doc, author: m.name, part: 'plan', permits: [permit.name], under: permit.turn, nonce: b64(randomBytes(16)), before: null, count: 1, after: null, heard: [], despite: null, makes: 0, lock: null, place: null, needs: [], hides: [], reverses: [], erases: [], undoes: null, ...more });
    post('['.repeat(100000), edit({ makes: 2 ** 40 }), edit({ makes: 1, place: [`${sha('x')}/0`, 'above'] }), edit({ needs: ['x/0'] }), edit({ under: -1 }), edit({ despite: 2 ** 50 }), edit({ makes: 4096, needs: Array(5000).fill(note) }), edit({ makes: 4096, hides: [note, note] }), JSON.stringify({ edit: sha('x'), tree: [[[[]]]] }));
    assert([...bob.records.values()].every((r) => r.kind === 'rule' || r.makes * (r.needs.length + r.hides.length) <= 4096), 'a few bytes keep a device busy for hours');
    // What could not be written in a row without a change is no record at all. Otherwise it would get lost on the way.
    for (const odd of [{ part: 'plan\ud83d' }, { nonce: '\udc00' }, { needs: [`${'x'.repeat(43)}/0`] }, { before: 'x'.repeat(43) }, { hides: [`${sha('x')}/${2 ** 60}`] }, { hides: Array(4097).fill(note) }]) {
      const size = bob.records.size;
      post(edit(odd)), assert.equal(bob.records.size, size, `something that no row can hold is kept: ${JSON.stringify(odd).slice(0, 80)}`);
    }
    const word = { kind: 'word', doc, author: m.name, part: 'plan', permits: [permit.name], under: permit.turn, before: sha('x'), from: null, touches: [] };
    for (const odd of [{ from: sha('x') }, { before: 'x' }, { more: 1 }, { touches: ['x'] }, { touches: Array(65537).fill(note) }]) post(say(m, { ...word, ...odd }));
    assert.equal([...bob.records.values()].filter((r) => r.kind === 'word').length, 0, 'a later word for nothing, or one that no row can hold');
    // A few bytes in a row can name any number of things, and must not make them.
    {
      const empty = JSON.parse(edit({}))[0], signature = b64(randomBytes(64));
      for (const bytes of [rowOfAll([{ ...empty, hides: [[note, 3e6]] }], signature), rowOfAll([empty], signature, { ...word, touches: [[note, 3e6]] })]) {
        const ms = took(() => post(bytes));
        assert(ms < 100, `${bytes.length} bytes keep a device busy for ${ms} ms`);
      }
    }
    // Letters that each rest on the one before, and letters that each hang from the one before.
    let last = note;
    const chain = Array.from({ length: 12000 }, (_, i) => {
      const words = edit(i < 10000 ? { makes: 1, needs: [last] } : { makes: 1, needs: [note], place: i === 10000 ? null : [last, 'below'] });
      last = `${sha(JSON.stringify(JSON.parse(words)[0]))}/0`;
      return words;
    });
    post(...chain);
    const ms = took(() => bob.judge.page('plan'));
    assert.equal(bob.judge.page('plan').length, 12011, 'all that arrived counts'), assert.equal(text('bob'), 'still here', 'something was lost');
    console.log(`6. Rubbish, useless keys, and a chain of 10,000 acts that rest on each other: nothing breaks. A page of 12,011 things takes ${Math.round(ms)} ms`);
  }

  // 7. A device and its clone write apart. Both go on, and nothing that they write is the same thing.
  {
    const { on, note, doc, fresh, keys, meetAll, text, tell } = meet(['alice', 'bob', 'carol']), { alice, bob, carol } = on, clone = fresh('bob');
    const word = bob.type(note, null, 'abc');
    tell('bob', word, 'alice', 'carol'), clone.take(bob.pack());
    const [one, two] = [bob, clone].map((device) => device.remove([item(word, 1)])), [three, four] = [bob, clone].map((device) => device.type(note, item(word, 0), 'XY'));
    assert(one !== two && three !== four, 'two acts have one name');
    for (const [device, name] of [[bob, one], [clone, two], [bob, three], [clone, four]]) carol.take(device.message(name));
    assert.equal(text('carol'), 'aXYXYc', 'both count, and neither is mixed with the other');
    meetAll(), assert.equal(text('alice'), 'aXYXYc');
    // Alice as well, who gives rights on both.
    const twin = fresh('alice');
    twin.take(alice.pack()), carol.take(alice.message(alice.letIn(keys.carol.name, 'plan', 'read'))), carol.take(twin.message(twin.letIn(keys.bob.name, 'plan', 'read')));
    assert(!carol.judge.caught(keys.bob.name) && !carol.judge.caught(keys.alice.name), 'somebody honest is called a cheat');
    // Two copies of one stored copy delete the same letter, each as the first thing that it does.
    const [third, fourth] = [1, 2].map(() => { const device = fresh('bob'); device.take(bob.pack()); return device.remove([item(word, 2)]); });
    assert.notEqual(third, fourth, 'two acts have one name');
    // Somebody else can copy the lock, and that does not take away what is still waiting here.
    const held = bob.draft(note, null, 'W'), other = fresh('bob');
    other.take(bob.pack()), carol.take(bob.message(bob.share(held)));
    const stolen = say(keys.carol, { ...JSON.parse(carol.records.get(carol.addNote('plan')).words)[0], lock: held });
    other.take(sealed(doc, [{ to: [keys.bob.name], facts: [stolen] }, { to: [], facts: [] }]));
    assert(other.drafts.has(held), 'somebody else took a draft away');
    // A device that dies after sharing something, and begins again from what it had saved just before, shares the same thing and not a second one.
    const waiting = bob.draft(note, null, 'Z'), saved = bob.pack(), restored = fresh('bob'), first = bob.share(waiting);
    restored.take(saved);
    assert.equal(restored.share(waiting), first, 'what was typed once comes twice');
    console.log('7. A clone goes on beside the first, and nobody is called a cheat. What was shared just before a crash is shared again as the same thing');
  }

  // 8. Order: SEQ-3, SEQ-4, SEQ-5 and SEQ-7, on real devices.
  {
    const START = 'ab';
    for (let round = 0; round < 60; round++) {
      const { on, note, meetAll, text } = meet(['alice', 'bob', 'carol']), start = on.alice.type(note, null, START);
      meetAll();
      // Each types a row of letters at one spot, in several edits, downwards or each above the last.
      const rows = Object.entries(on).map(([who, device], k) => {
        const up = randomInt(2), letter = 'xyz'[k];
        let at = item(start, 0);
        for (let i = 0; i < 4; i++) {
          const n = 1 + randomInt(3), name = device.type(note, at, letter.repeat(n));
          if (!up) at = item(name, n - 1);
        }
        return who;
      });
      const [x, y, z] = [on.alice, on.bob, on.carol].map((d, k) => [...d.judge.page('plan')].filter((i) => d.letter(i) === 'xyz'[k]).length);
      meetAll();
      assert.match(text('alice'), /^a(?=.*b$)(?:(x+)|(y+)|(z+)){3}b$/, `rows are mixed: ${text('alice')}`);
      assert.equal(text('alice').length, 2 + x + y + z);
      for (const who of rows) assert.equal(text(who), text('alice'));
      // Alice corrects the last letter while Bob types on behind it. Carol, who has not heard, types beside it as well.
      const { on: o, note: n2, meetAll: m2, text: t2 } = meet(['alice', 'bob', 'carol']), s = o.alice.type(n2, null, '90s.');
      m2(), o.alice.remove([item(s, 3)]), o.alice.type(n2, item(s, 2), ','), o.bob.type(n2, item(s, 3), ' The'), o.carol.type(n2, item(s, 3), '!'), m2();
      assert.match(t2('alice'), /^90s,(?: The!|! The)$/, `a correction went behind what others typed: ${t2('alice')}`), assert.equal(t2('carol'), t2('alice'));
    }
    console.log('8. 60 times three people typed at one spot unseen, and corrected what others typed on behind: never mixed, and each thing where it belongs');
  }

  // 9. Trees: whatever was taken out and put together again, what is left is right, and the hash stays.
  {
    for (let round = 0; round < 3000; round++) {
      const n = 1 + randomInt(9), letters = Array.from({ length: n }, () => ALPHABET[randomInt(10)]), tree = plant(letters, b64(randomBytes(16))), lock = root(tree, n), some = () => letters.map(() => randomInt(2) === 1);
      assert.equal(lock, b64(rebuild(letters, [raw(tree.seed)])), 'not the lock of the experiment');
      const [a, b, c] = [some(), some(), some()], at = (stay) => letters.map((x, i) => (stay[i] ? x : undefined)), either = a.map((x, i) => x || b[i]), pruned = prune(tree, a), both = merge(pruned, prune(tree, b));
      assert.deepEqual([root(pruned, n), root(both, n), root(prune(both, c), n)], [lock, lock, lock]);
      assert.deepEqual([lettersOf(pruned, n), lettersOf(both, n), lettersOf(prune(both, c), n)], [at(a), at(either), at(either.map((x, i) => x && c[i]))]);
      assert.deepEqual(merge(prune(tree, b), pruned), both, 'the order of arrival shows');
      assert.deepEqual(readTree(both, n), { lock, letters: at(either) });
    }
    console.log('9. 3,000 trees, pruned, joined and pruned again: the letters that should be left are left, and the lock is that of ../proofs');
  }

  // 10. Whatever a device refuses to do leaves everything as it was, and the reason does not repeat what was typed (LOCAL-4, SECRET-27).
  {
    const { on, note, keys, doc } = meet(['alice', 'bob']), { alice, bob } = on, other = `${alice.addNote('budget')}/0`, second = `${alice.addNote('plan', note)}/0`, letter = item(alice.type(note, null, 'a'), 0), nowhere = item(sha('x'), 0), all = (who) => factsIn(keys[who], doc, on[who].pack()).facts;
    const refused = [
      ['alice', () => alice.type(note, null, 'secret'.repeat(700))], ['alice', () => alice.type(note, null, '')], ['alice', () => alice.type(note, null, 'secret\ud83d')],
      ['alice', () => alice.draft(note, nowhere, 'secret')], ['alice', () => alice.type(second, letter, 'secret')], ['alice', () => alice.type(note, second, 'secret')], ['alice', () => alice.type(nowhere, null, 'secret')], ['alice', () => alice.addNote('plan', other)], ['alice', () => alice.addNote(undefined)],
      ['alice', () => alice.remove([])], ['alice', () => alice.remove([note, other])], ['alice', () => alice.erase([nowhere])],
      ['alice', () => alice.letIn('secret', 'plan', 'read')], ['alice', () => alice.letIn(keys.bob.name, 'plan', 'secret')], ['alice', () => alice.discard(keys.bob.name, 'plan', ['secret'])],
      ['bob', () => bob.letIn(keys.bob.name, 'budget', 'read')], ['bob', () => bob.shut(keys.alice.name, 'plan')],
    ];
    for (const [who, act] of refused) {
      const before = all(who);
      assert.throws(act, (error) => !error.message.includes('secret'), `this should be refused, and the reason should not repeat what was typed: ${act}`);
      assert.deepEqual(all(who), before, `something is left of what was refused: ${act}`);
    }
    assert(alice.type(note, null, 'x'.repeat(4096)), 'as many letters as one edit may hold');
    // A note can go behind a letter. It then stands behind the note that the letter is in, and before the next.
    const third = `${alice.addNote('plan', letter)}/0`, notes = alice.judge.page('plan').filter((name) => [note, second, third].includes(name));
    assert.deepEqual(notes, [note, third, second]);
    // Whatever is asked about something that is not here has an answer, and it is not that it was deleted or refused (KNOW-4).
    for (const what of [nowhere, item(note.split('/')[0], 7), 'x', '']) {
      const { judge } = alice;
      assert.deepEqual([judge.cell(what), judge.verdict(what), judge.credit(what), judge.final(what), judge.hiding(what), alice.letter(what)], ['unknown', undefined, null, false, [], undefined]);
      assert.deepEqual([judge.page(what), judge.outline(what), judge.caught(what), judge.puzzled(what), judge.may(what, 'plan', 'read'), judge.peopleIn(what)], [[], [], false, false, false, [keys.alice.name]]);
      assert(!all('alice').some((words) => factsIn(keys.alice, doc, alice.give(what)).facts.includes(words)), 'somebody unknown is given something');
    }
    console.log(`10. ${refused.length} things that a device cannot do: each is refused, and leaves nothing behind`);
  }

  // 11. Rows. Whatever is changed in one, nobody takes it for something that its author did not sign.
  {
    const { on, note, keys, doc, fresh, meetAll } = meet(['alice', 'bob', 'mallory']), { alice } = on, post = (device, who, ...facts) => device.take(sealed(doc, [{ to: [keys[who].name], facts }, { to: [], facts: [] }]));
    const one = alice.type(note, null, 'I do not'), two = alice.type(note, item(one, 7), ' agree');
    alice.remove([item(one, 0)]), alice.bringBack([item(one, 0)]), alice.rest(), alice.type(note, item(two, 5), '.'), meetAll();
    const boxes = openByHand(keys.bob, doc, alice.give(keys.bob.name)).boxes, rows = boxes[0].subarray(4, 4 + boxes[0].readUInt32BE(0)), texts = new Set(rowsByHand(rows, doc).texts.map((x) => JSON.stringify(JSON.parse(x)[0] ?? JSON.parse(x))));
    const whatIsHere = (device, who) => rowsByHand(openByHand(keys[who], doc, device.pack()).boxes[0].subarray(4), doc).texts.map((x) => JSON.stringify(JSON.parse(x)[0] ?? JSON.parse(x))).filter((x) => !x.startsWith('{"first"'));
    // Numbers that never end, and numbers so large that one more makes no difference.
    const odd = [...rows.keys()].flatMap((at) => [128, 255, 0].map((byte) => Buffer.from(rows).fill(byte, at, Math.min(at + 200, rows.length)))), first = JSON.parse(alice.records.get(one).words)[0];
    odd.push(rowOfAll([{ ...first, hides: [[`${one}/${2 ** 53 - 1}`, 9]] }], alice.records.get(one).signature));
    assert(await getsThrough(doc, odd), 'a few bytes keep a device busy for ever');
    let less = 0, tried = 0;
    for (let at = 1; at < rows.length; at++)
      for (let bit = 0; bit < 8; bit++) {
        const bytes = Buffer.from(rows), bob = fresh('bob');
        bytes[at] ^= 1 << bit, post(bob, 'bob', bytes);
        const here = whatIsHere(bob, 'bob');
        assert(here.every((x) => texts.has(x)), `a changed row says something else: ${here.find((x) => !texts.has(x))}`);
        tried++, (less += here.length < texts.size - 1);
      }
    assert(less > 0.9 * tried, `a change should do harm: ${less} of ${tried}`);
    // Mallory puts an edit that Alice never made before one that Alice did sign. She can say of it whatever she likes, except that Alice's edit names it.
    const [last] = JSON.parse(alice.records.get(two).words), invented = { ...JSON.parse(alice.records.get(one).words)[0], nonce: 'x', count: 9 }, { signature } = alice.records.get(two), victim = fresh('bob');
    post(victim, 'bob', rowOfAll([invented, last], signature)), assert.equal(victim.records.size, 0, 'somebody can put words in the mouth of somebody else');
    post(victim, 'bob', rowOfAll([JSON.parse(alice.records.get(one).words)[0], last], signature)), assert.equal(victim.records.size, 2, 'the real ones are taken, however they are written');
    // One row that is false does not take away those before it, nor what comes beside it.
    const good = rowOfAll([last], signature), bad = Buffer.from(good), other = fresh('bob');
    bad[bad.length - 1] ^= 1, post(other, 'bob', bad, good, ...factsIn(keys.bob, doc, alice.give(keys.bob.name)).facts.filter((x) => x.startsWith('[{"kind":"rule"')));
    assert.equal(other.records.size, 1 + [...alice.records.values()].filter((r) => r.kind === 'rule').length, 'a false row keeps out what is right');
    // Whatever came first, the same is passed on in the same order.
    {
      const { on, note, keys, doc, fresh, meetAll } = meet(['alice', 'bob', 'carol', 'dave']), signed = [];
      for (const device of Object.values(on)) device.type(note, null, 'x'), device.addNote('plan'), device.rest(), device.type(note, null, 'y');
      for (const device of Object.values(on)) signed.push(...[...device.records.values()].filter((r) => r.signature).map((r) => r.words));
      meetAll();
      const says = Array.from({ length: 5 }, () => {
        const device = fresh('bob');
        device.take(sealed(doc, [{ to: [keys.bob.name], facts: signed.map((x) => [randomInt(1e6), x]).sort(([a], [b]) => a - b).map(([, x]) => x) }, { to: [], facts: [] }]));
        assert.equal(device.records.size, on.alice.records.size);
        return JSON.stringify(factsIn(keys.carol, doc, device.give(keys.carol.name)).facts);
      });
      assert.equal(new Set(says).size, 1, 'a reply tells what was heard first');
    }
    console.log(`11. ${tried} changes to the bytes of ${rowsByHand(rows, doc).rows.length} rows, and an edit put in front of a genuine one: none passes`);
  }

  // 12. Rows of any shape can be passed on. Mallory begins many edits after the same one, and makes some of them huge. Three devices get them in pieces.
  {
    for (let round = 0; round < 4; round++) {
      const { keys, doc, fresh, note } = meet(['alice', 'bob', 'carol', 'dave', 'mallory']), m = keys.mallory, said = [], names = [];
      for (let k = 0; k < 700; k++) {
        const before = k ? names[Math.max(0, k - 1 - randomInt(round % 2 ? 1 : 3))] : null;
        said.push({ kind: 'edit', doc, author: m.name, part: 'plan', permits: [], under: 0, nonce: randomInt(200) ? null : b64(randomBytes(16)), before, count: k, after: null, heard: [], despite: null, makes: 0, lock: null, place: null, needs: [], hides: randomInt(25) ? [note] : all(sha('x'), 4096), reverses: [], erases: [], undoes: null });
        names.push(sha(JSON.stringify(said[k])));
      }
      const texts = said.map((x) => say(m, x)), [bob, carol, dave] = ['bob', 'carol', 'dave'].map(fresh), some = () => texts.filter(() => randomInt(2)), rows = (from, who) => openByHand(keys[who], doc, from.pack()).boxes[0];
      const pass = (from, to, who) => to.take(sealed(doc, [{ to: [keys[who].name], facts: [rows(from, from === bob ? 'bob' : 'carol').subarray(4, 4 + rows(from, from === bob ? 'bob' : 'carol').readUInt32BE(0))] }, { to: [], facts: [] }]));
      bob.take(sealed(doc, [{ to: [keys.bob.name], facts: texts }, { to: [], facts: [] }]));
      carol.take(sealed(doc, [{ to: [keys.carol.name], facts: some() }, { to: [], facts: [] }])), pass(bob, carol, 'carol');
      dave.take(sealed(doc, [{ to: [keys.dave.name], facts: some() }, { to: [], facts: [] }])), pass(carol, dave, 'dave');
      const again = fresh('dave');
      again.take(dave.pack());
      for (const device of [bob, carol, dave, again]) assert.equal(device.records.size, 700, 'something was lost on the way');
      assert(rowsByHand(rows(carol, 'carol').subarray(4), doc).rows.every((r) => r.edits.length <= 256), 'a row that is too long');
    }
    // One edit is known from two rows. In one of them it is near the end, and in the other there is a long way to go. Those before it have to find an end.
    const { keys, doc, fresh } = meet(['alice', 'bob', 'mallory']), m = keys.mallory, follow = (n, before) => {
      const made = [];
      for (let k = 0; k < n; k++) made.push({ kind: 'edit', doc, author: m.name, part: 'plan', permits: [], under: 0, nonce: null, before: k ? sha(JSON.stringify(made[k - 1])) : before, count: randomInt(1e6), after: null, heard: [], despite: null, makes: 0, lock: null, place: null, needs: [], hides: [], reverses: [], erases: [], undoes: null });
      return made;
    };
    const start = follow(200, null), branch = sha(JSON.stringify(start.at(-1))), short = [...start, ...follow(1, branch)], long = [start.at(-1), ...follow(250, branch)];
    for (const rows of [[short, long], [long, short]]) {
      const bob = fresh('bob'), again = fresh('bob');
      for (const row of rows) bob.take(sealed(doc, [{ to: [keys.bob.name], facts: [rowOfAll(row, JSON.parse(say(m, row.at(-1)))[1])] }, { to: [], facts: [] }]));
      again.take(bob.pack());
      assert.deepEqual([bob.records.size, again.records.size], [451, 451], 'something was lost where two rows meet');
    }
    // A row that is longer than any device would write says nothing. Otherwise nobody could pass it on.
    const bob = fresh('bob'), tooLong = follow(257, null);
    bob.take(sealed(doc, [{ to: [keys.bob.name], facts: [rowOfAll(tooLong, JSON.parse(say(m, tooLong.at(-1)))[1])] }, { to: [], facts: [] }])), assert.equal(bob.records.size, 0, 'a row can be of any length');
    console.log('12. 4 times 700 edits that branch, some of them huge: each arrives through three devices');
  }

  // 13. A later word. What it saves, and what it must not tell.
  {
    const { on, note, keys, doc, tell, fresh, text } = meet(['alice', 'bob', 'dana']), { alice, dana } = on, size = () => rowsByHand(openByHand(keys.bob, doc, alice.give(keys.bob.name)).boxes[0].subarray(4), doc).rows, boxOf = (x) => x.boxes[0].readUInt32BE(0);
    const bytes = () => boxOf(openByHand(keys.bob, doc, alice.give(keys.bob.name)));
    const before = bytes();
    let at = null, first, name;
    for (let k = 0; k < 200; k++) (name = alice.type(note, at, 'bead')), (first ??= name), (at = item(name, 3));
    const single = bytes(), told = factsIn(keys.dana, doc, alice.give(keys.dana.name)).facts;
    assert(!told.some((x) => x.startsWith('{"first"')), 'the seed of a sitting goes out before the sitting is over');
    // A second device of Alice's ends the sitting, and the first one does not know that. Dana may read until now. Then Alice types one more letter in the same
    // sitting. Dana sees that there is one, and nothing tells her which.
    const second = fresh('alice');
    second.take(alice.pack());
    for (const name of second.rest()) told.push(...factsIn(keys.dana, doc, second.message(name)).facts);
    assert(told.some((x) => x.startsWith('{"word"')));
    alice.shut(keys.dana.name, 'plan');
    const secret = alice.type(note, at, 'g');
    assert.equal(findOut([...told, ...factsIn(keys.dana, doc, alice.give(keys.dana.name)).facts, ...factsIn(keys.dana, doc, alice.message(secret)).facts], secret, 1).size, 0, 'somebody who may not read any more finds out what is typed');
    const [word] = alice.rest(), joined = bytes(), each = (x) => (x - before) / 201;
    assert.equal(alice.rest().length, 0, 'a sitting ends twice');
    assert.equal(findOut([...told, ...factsIn(keys.dana, doc, alice.give(keys.dana.name)).facts, ...factsIn(keys.dana, doc, alice.message(word)).facts], secret, 1).size, 0, 'a later word tells what was typed to somebody who may not read');
    assert(each(joined) < 17 && each(single) > each(joined) + 15 && each(single) < 33, `four letters with one signature for all: ${each(single)} bytes for each edit before the later word, ${each(joined)} after`);
    // Whoever has the single edits and hears the later word can drop their seeds and their signatures.
    const bob = on.bob;
    for (const r of alice.records.values()) if (r.kind === 'edit') bob.take(alice.message(r.name));
    const alone = bob.pack().length;
    tell('alice', word, 'bob');
    const packed = rowsByHand(openByHand(keys.bob, doc, bob.pack()).boxes[0].subarray(4), doc).rows.find((r) => r.word);
    assert(packed.seed && packed.edits.length === 202 && bob.pack().length < alone - 2048, `the later word saves nothing: ${alone} and ${bob.pack().length}`);
    assert.equal(text('bob'), `${'bead'.repeat(200)}g`);
    // Something is erased. What stays tells nothing of it, neither here nor there.
    const gone = item(name, 2);
    tell('alice', alice.erase([gone]), 'bob');
    for (const who of ['alice', 'bob']) {
      on[who].tidy();
      const kept = findOut([...factsIn(keys[who], doc, on[who].pack()).facts, ...[...on[who].sittings].map(([first, { seed }]) => JSON.stringify({ first, seed }))], name, 4);
      assert.deepEqual([0, 1, 2, 3].map((i) => kept.get(i)), ['b', 'e', undefined, 'd'], 'what was erased can be found out from the seed of the sitting');
    }
    // A device that breaks down in the middle of a sitting, and begins again from a stored copy, ends that sitting and begins another. The
    // third is the one that ended when Alice tidied up.
    const start = alice.type(note, null, 'ab'), again = fresh('alice');
    alice.type(note, item(start, 1), 'cd'), again.take(alice.pack());
    const next = again.type(note, item(start, 1), 'xy'), words = again.rest().map((x) => again.records.get(x));
    assert.deepEqual([words.length, again.records.get(next).nonce !== null, words.map((w) => again.records.has(w.before)), words.every((w) => w.touches.join() === note)], [3, true, [true, true, true], true], 'a sitting that was cut off');
    assert(size().length < 6);
    // A sitting ends when it is full, and the next one begins, with a seed of its own.
    alice.rest();
    for (let k = 0; k < 300; k++) alice.type(note, null, 'x');
    const ended = alice.rest().map((x) => alice.records.get(x).before), full = size().filter((r) => ended.includes(r.word?.before));
    assert.deepEqual(full.map((r) => [r.edits.length, r.seed !== null]).sort(), [[256, true], [44, true]], 'a sitting has no end');
    console.log(`13. 200 edits of four letters take ${each(single).toFixed(1)} bytes each before the later word and ${each(joined).toFixed(1)} after it, letters included. Nobody finds out more from it than they may read`);
  }

  // 14. Two edits under one number (EDIT-3).
  {
    const { on, note, keys, doc, tell, meetAll, text } = meet(['alice', 'bob', 'carol', 'mallory']), m = keys.mallory, permit = [...on.alice.records.values()].find((r) => r.who === m.name && r.right === 'write');
    const says = ['40', '10'].map((letters) => {
      const tree = plant([...letters], b64(randomBytes(16))), words = say(m, { kind: 'edit', doc, author: m.name, part: 'plan', permits: [permit.name], under: permit.turn, nonce: null, before: null, count: 1, after: null, heard: [], despite: null, makes: 2, lock: readTree(tree, 2).lock, place: null, needs: [note], hides: [], reverses: [], erases: [], undoes: null });
      return { name: sha(JSON.stringify(JSON.parse(words)[0])), words, letters: tree };
    });
    says.forEach(({ name, words, letters }, k) => on[['alice', 'bob'][k]].take(sealed(doc, [{ to: [keys.alice.name, keys.bob.name], facts: [words, JSON.stringify({ edit: name, tree: letters })] }, { to: [], facts: [] }])));
    assert.deepEqual([text('alice'), text('bob')], ['40', '10'], 'each sees what they were given');
    // Carol deletes what she sees, and both are together again. Everybody shows the same, and nothing that Carol did not mean is gone.
    on.carol.take(on.bob.give(keys.carol.name)), tell('carol', on.carol.remove(all(says[1].name, 2)), 'alice', 'bob');
    assert.deepEqual([text('alice'), text('bob')], ['40', ''], 'a deletion hits the other one');
    meetAll();
    for (const who of ['alice', 'bob', 'carol']) assert.equal(text(who), '40', 'two screens differ');
    console.log('14. Mallory gives one number to two edits, and shows them to different people. They have two names, so whatever is done to one does nothing to the other');
  }

  // 15. One note without the rest (APP-5).
  {
    const { on, keys, doc, fresh, text, tell } = meet(['alice', 'bob', 'carol', 'dana']), { alice, bob, carol, dana } = on, notes = [], shows = (device, note) => device.judge.page('plan', note).map((x) => device.letter(x) ?? '|').join('').replace(/\.{400}/, '');
    let behind = null;
    for (let k = 0; k < 12; k++) {
      const made = alice.addNote('plan', behind), note = `${made}/0`, typed = alice.type(note, null, `note ${k}${'.'.repeat(400)}`);
      for (const name of [made, typed, ...alice.rest()]) tell('alice', name, 'bob', 'carol');
      for (const name of [bob.type(note, item(typed, 3), 's'), bob.type(note, null, 'My '), ...bob.rest()]) tell('bob', name, 'alice');
      for (const name of [carol.remove([item(typed, 0)]), ...(k % 3 ? [] : carol.rest())]) tell('carol', name, 'alice');
      notes.push((behind = note));
    }
    for (const name of carol.rest()) tell('carol', name, 'alice');
    dana.take(alice.give(keys.dana.name));
    const one = notes[7], whole = alice.give(keys.dana.name), some = alice.give(keys.dana.name, one), opened = fresh('dana');
    opened.take(some);
    assert.equal(shows(opened, one), 'My otes 7'), assert.equal(shows(opened, one), shows(dana, one));
    assert.deepEqual([...opened.judge.lacking('plan', one)], [], 'something seems to be lacking');
    assert(boxesOf(some, keys.dana, doc) < 0.5 * boxesOf(whole, keys.dana, doc), `one of twelve notes takes ${boxesOf(some, keys.dana, doc)} bytes, and everything ${boxesOf(whole, keys.dana, doc)}`);
    // Every other note is known by its name, and the device says of each that it does not have all of it. So does one that has nothing at all.
    assert.deepEqual([...fresh('dana').judge.lacking('plan', one)], [one.split('/')[0]], 'a note that nobody has heard of seems to be complete');
    for (const note of notes) if (note !== one) assert(opened.judge.lacking('plan', note).size > 0, 'a note that is not here seems to be complete');
    // Dana writes in it, and in the end it is where she put it.
    const typed = opened.type(one, opened.judge.page('plan', one).at(-1), '!'), changed = opened.remove([opened.judge.page('plan', one)[0]]);
    for (const name of [typed, changed]) alice.take(opened.message(name));
    assert.equal(shows(alice, one), 'y otes 7!'), assert.deepEqual([...alice.judge.lacking('plan', one)], []);
    // Bob has typed in it since, and his message is lost. As soon as anything of his comes that names it, the note is not complete any more.
    const lost = bob.type(one, null, 'lost '), later = bob.addNote('plan');
    opened.take(bob.message(later));
    assert.deepEqual([...opened.judge.lacking('plan', one)], [lost], 'what was lost is not missed');
    assert.equal(opened.judge.cell(item(lost, 0)), 'unknown');
    opened.take(bob.message(lost)), assert.equal(opened.judge.lacking('plan', one).size, 0);
    // His word that this sitting did not touch another note is believed. A word by Carol about what Bob did is not, nor one by somebody who is out.
    for (const name of bob.rest()) opened.take(bob.message(name));
    const quiet = bob.type(notes[2], null, 'q'), after = bob.type(notes[2], null, 'r'), [w] = bob.rest();
    opened.take(bob.message(w)), assert.equal(opened.judge.lacking('plan', one).size, 0, 'the later word is not believed');
    const more = bob.type(one, null, 'more '), last = bob.addNote('plan'), { words } = bob.records.get(w);
    const lie = (who, right) => say(keys[who], { ...JSON.parse(words)[0], author: keys[who].name, permits: [right], before: more, from: null, touches: [] }), rightOf = (who) => [...alice.records.values()].find((r) => r.who === keys[who].name && r.right === 'write').name;
    opened.take(bob.message(last)), opened.take(sealed(doc, [{ to: [keys.dana.name], facts: [lie('carol', rightOf('carol'))] }, { to: [], facts: [] }]));
    assert.deepEqual([...opened.judge.lacking('plan', one)], [more], 'somebody can speak for somebody else');
    for (const name of [lost, later, quiet, after, more, last]) alice.take(bob.message(name));
    opened.take(alice.message(alice.dismiss(keys.bob.name, 'plan')));
    opened.take(sealed(doc, [{ to: [keys.dana.name], facts: [lie('bob', rightOf('bob'))] }, { to: [], facts: [] }]));
    assert.equal(opened.judge.lacking('plan', one).size, 0, 'the last word of somebody who was honoured counts');
    // Bob goes on after he is out, and denies it. What he denies was never honoured, so his word for it does not count, and nothing of it either.
    const late = bob.type(one, null, 'late'), wrong = say(keys.bob, { ...JSON.parse(words)[0], before: late, from: null, touches: [] });
    opened.take(sealed(doc, [{ to: [keys.dana.name], facts: [wrong] }, { to: [], facts: [] }]));
    assert(!opened.judge.stands(opened.records.get(sha(JSON.stringify(JSON.parse(wrong)[0])))), 'a word by somebody who is out counts');
    assert(text('alice').length > 0), tell('alice', alice.addNote('plan'), 'dana');
    console.log('15. One of twelve notes, with less than half of the bytes: it shows what everything would show, says what is not here, and can be written in');
  }

  // 16. What is lacking, where everybody is honest and one message got lost, and where somebody lies.
  {
    /** Four people with two notes. What Alice did so far is in sittings of its own. */
    const start = () => {
      const all = meet(['alice', 'bob', 'dana', 'mallory']), { on, note, keys, doc, tell } = all, { alice } = on, rest = (who, ...to) => { for (const word of on[who].rest()) tell(who, word, ...to); };
      const typed = alice.type(note, null, 'I agree'), other = (alice.rest(), `${alice.addNote('plan', note)}/0`), there = (alice.rest(), alice.type(other, null, 'elsewhere'));
      alice.rest(), all.meetAll();
      const post = (who, ...facts) => on[who].take(sealed(doc, [{ to: [keys[who].name], facts }, { to: [], facts: [] }])), lacking = (who, x = note) => [...on[who].judge.lacking('plan', x)];
      assert.deepEqual([note, other].flatMap((x) => lacking('dana', x)), []);
      return { ...all, ...on, typed, other, there, rest, post, lacking, said: (who, name) => JSON.parse(on[who].records.get(name).words)[0] };
    };
    {
      // Alice's "do not" never gets to Dana. Bob corrects a letter in it. That tells Dana that there is something, also before he pauses.
      const { alice, bob, note, other, typed, tell, rest, lacking, text } = start(), lost = alice.type(note, item(typed, 1), 'do nott ');
      tell('alice', lost, 'bob'), tell('bob', bob.remove([item(lost, 6)]), 'dana');
      assert.deepEqual([text('bob'), text('dana')], ['I do not agreeelsewhere', 'I agreeelsewhere']);
      assert.deepEqual([lacking('dana'), lacking('dana', other)], [[lost], [lost]], 'nobody notices that "do not" got lost');
      rest('bob', 'dana'), assert.deepEqual([lacking('dana'), lacking('dana', other)], [[lost], []], 'the later word does not say where to look');
    }
    {
      // Bob's only edit gets lost, and all that Dana hears of it is that Alice honours it.
      const { alice, bob, keys, note, tell, lacking, dana } = start(), lost = bob.type(note, null, 'not ');
      tell('bob', lost, 'alice'), tell('alice', alice.dismiss(keys.bob.name, 'plan'), 'dana');
      assert.deepEqual(lacking('dana'), [lost], 'nobody notices what only a rule names'), assert(dana.judge.missing().has(item(lost, 0)));
    }
    {
      // Bob is out and let in again, and Dana hears nothing of either. What he writes then waits with her, and she can tell for what.
      const { alice, bob, keys, note, tell, lacking } = start();
      tell('alice', alice.dismiss(keys.bob.name, 'plan'), 'bob');
      const again = alice.letIn(keys.bob.name, 'plan', 'write');
      tell('alice', again, 'bob'), tell('bob', bob.type(note, null, 'x'), 'dana'), assert.deepEqual(lacking('dana'), [again], 'nobody notices that a permission got lost');
    }
    {
      // Bob has not paused yet when Dana asks for one note. What he did in the other one comes along, so his next edit names nothing that she does not have.
      const { alice, bob, keys, note, other, fresh, tell } = start(), dana = fresh('dana');
      tell('bob', bob.type(other, null, 'x'), 'alice'), dana.take(alice.give(keys.dana.name, note)), dana.take(bob.message(bob.type(note, null, 'y')));
      assert.deepEqual([...dana.judge.lacking('plan', note)], [], 'something seems to be lacking that did nothing in this note');
    }
    {
      // Bob goes on from an older copy, which ends in the middle of a sitting. Dana asks for the other note, and nothing seems to be lacking there.
      const { bob, alice, keys, note, other, fresh, meetAll } = start(), again = fresh('bob');
      bob.type(note, null, 'a'), again.take(bob.pack()), bob.type(note, null, 'b'), bob.rest();
      again.take(bob.give(keys.bob.name)), again.type(note, null, 'c'), again.rest(), alice.take(again.give(keys.alice.name)), meetAll();
      const dana = fresh('dana');
      dana.take(alice.give(keys.dana.name, other)), assert.deepEqual([...dana.judge.lacking('plan', other)], [], 'something seems to be lacking that the other one has');
    }
    {
      // Bob deletes a letter, and his phone is gone. On his new one he has only the other note. He cannot say in which note that letter stands, so there he
      // does not sign for it. Nor can Alice end a right on such a phone and honour everything, because she does not have everything.
      const { alice, bob, keys, note, other, there, fresh, tell, rest, text } = start();
      tell('bob', bob.remove([item(there, 0)]), 'alice');
      const phone = fresh('bob');
      phone.take(alice.give(keys.bob.name, note)), assert.equal(phone.rest().length, 0, 'somebody signs for what they do not know');
      phone.take(alice.give(keys.bob.name)), assert.deepEqual(phone.rest().map((w) => phone.records.get(w).touches), [[other]], 'nobody signs for it later');
      const work = bob.type(other, null, 'a year of work'), [second, third, dana] = ['alice', 'alice', 'dana'].map(fresh);
      rest('bob', 'alice'), alice.take(bob.give(keys.alice.name));
      const before = text('alice');
      for (const device of [second, third]) device.take(alice.give(keys.alice.name, note));
      for (const end of ['dismiss', 'shut']) assert.throws(() => second[end](keys.bob.name, 'plan'), /not all/, 'a right ends, and work that nobody here knows of goes with it');
      for (const end of ['shut', 'discard']) third[end](keys.bob.name, 'plan', []), assert(!third.judge.may(keys.bob.name, 'plan', end === 'shut' ? 'read' : 'write'), 'a right that nobody can end');
      second.take(alice.give(keys.alice.name)), alice.take(second.message(second.dismiss(keys.bob.name, 'plan'))), assert.equal(text('alice'), before);
      dana.take(alice.give(keys.dana.name, note)), assert(!dana.records.has(work), 'all that somebody did who is out comes along with each note');
    }
    {
      // Mallory is out, and what she did is honoured. Afterwards she signs that something came before it.
      const { alice, mallory, keys, note, rest, meetAll, post, said, lacking, dana } = start();
      mallory.type(note, null, 'x');
      const [word] = mallory.rest();
      meetAll(), alice.dismiss(keys.mallory.name, 'plan'), meetAll(), post('dana', say(keys.mallory, { ...said('mallory', word), from: sha('nothing') }));
      assert.deepEqual([lacking('dana'), dana.judge.missing().size], [[], 0], 'somebody who is out can make everything look incomplete');
    }
    {
      // Mallory denies in a later word what she did. Whoever has her edit passes it on all the same. Whoever has not, and hears both words, goes by the one
      // that says more.
      const { alice, dana, mallory, keys, doc, note, fresh, tell, post, said } = start(), typed = mallory.type(note, null, 'x'), [word] = mallory.rest(), { words } = mallory.records.get(word), denial = say(keys.mallory, { ...said('mallory', word), touches: [] }), some = fresh('dana');
      tell('mallory', typed, 'alice'), post('alice', denial), some.take(alice.give(keys.dana.name, note)), assert(some.records.has(typed), 'a denial hides what is here');
      for (const facts of [[words, denial], [denial, words]]) {
        const other = fresh('dana');
        other.take(dana.pack()), other.take(sealed(doc, [{ to: [keys.dana.name], facts }, { to: [], facts: [] }])), assert.deepEqual([...other.judge.lacking('plan', note)], [typed], 'of two later words the last one counts');
      }
    }
    {
      // Alice's "do not" is lost once more. Mallory deletes a letter of it and one that Dana has, and denies it. Her deletion is here, so nobody asks her.
      const { alice, mallory, keys, note, typed, tell, post, said, lacking } = start(), lost = alice.type(note, item(typed, 1), 'do not ');
      tell('alice', lost, 'mallory'), tell('mallory', mallory.remove([item(lost, 0), item(typed, 0)]), 'dana');
      post('dana', say(keys.mallory, { ...said('mallory', mallory.rest()[0]), touches: [] })), assert.deepEqual(lacking('dana'), [lost], 'a denial is believed although the change is here');
    }
    {
      // A stranger's letter claims to delete something in another part. That is false, so it is refused, also where only this note is here.
      const { alice, keys, note, typed, fresh, post, said } = start(), stranger = keysOf(randomBytes(32));
      alice.letIn(keys.dana.name, 'budget', 'read');
      const claim = say(stranger, { ...said('alice', typed), author: stranger.name, before: null, hides: [`${alice.addNote('budget')}/0`] }), letter = item(sha(JSON.stringify(JSON.parse(claim)[0])), 0);
      alice.rest(), post('alice', claim);
      const cells = [undefined, note].map((about) => { const dana = fresh('dana'); dana.take(alice.give(keys.dana.name, about)); return dana.judge.cell(letter); });
      assert.deepEqual(cells, ['excluded', 'excluded'], 'something looks different where only one note is here');
    }
    {
      // Letters by Mallory stand in seventy thousand notes at once, and Bob deletes them. That is more than a later word can hold.
      const { bob, mallory, keys, note, post, said } = start(), plain = said('mallory', mallory.remove([note])), makes = 4096, more = (x) => say(keys.mallory, { ...plain, before: null, nonce: b64(randomBytes(16)), hides: [], makes, ...x }), nameIn = (words) => sha(JSON.stringify(JSON.parse(words)[0]));
      const notes = Array.from({ length: 17 }, () => more({})), letters = notes.map((words) => more({ makes: 1, needs: all(nameIn(words), makes) }));
      post('bob', ...notes, ...letters), bob.remove(letters.map((words) => item(nameIn(words), 0)));
      assert.equal(bob.rest().length, 0), bob.type(note, null, 'x'), assert.equal(bob.rest().length, 1, 'Bob cannot end a sitting any more');
    }
    {
      // She makes sixty large sittings, each of which goes on from the middle of the one before, and denies it. And for one of them she signs 1,500 words.
      const { alice, dana, mallory, keys, note, other, fresh, post, said } = start(), word = said('mallory', (mallory.type(other, null, 'x'), mallory.rest()[0])), plain = said('mallory', mallory.remove([other]));
      const deny = (before, touches = []) => say(keys.mallory, { ...word, before, from: null, touches }), nameOf = (x) => sha(JSON.stringify(x)), facts = [];
      for (let k = 0, middle = null; k < 60; k++) {
        const row = [];
        for (let i = 0; i < 256; i++) row.push({ ...plain, nonce: i ? null : `${k}`, before: i ? nameOf(row[i - 1]) : middle, count: i });
        facts.push(rowOfAll(row, JSON.parse(say(keys.mallory, row[255]))[1]), ...(k < 59 ? [deny(nameOf(row[255]))] : [])), (middle = nameOf(row[100]));
        if (k === 30) facts.push(...Array.from({ length: 1500 }, (_, n) => deny(nameOf(row[255]), [item(sha('x'), n)])));
      }
      post('alice', ...facts);
      const some = fresh('dana'), whole = took(() => alice.give(keys.dana.name)), part = took(() => some.take(alice.give(keys.dana.name, note))), look = took(() => some.judge.lacking('plan', note));
      assert([...some.judge.lacking('plan', note)].every((x) => !alice.records.has(x)), 'a cheat makes something seem to be lacking that the other one has');
      assert(part < 6 * whole && look < 4 * whole, `a cheat keeps a device busy: ${whole}, ${part} and ${look} ms`);
    }
    console.log('16. A message got lost, or somebody went on from an old copy, or has only one note, or lies: each time what is lacking is named, and nothing else');
  }
}

if (process.argv[2] !== 'careless') await checks(import.meta.dirname);
else {
  const { log } = console;
  const [first, many] = [process.argv[3] ?? 0, process.argv[4] ?? BYTES.length].map(Number);
  for (const version of BYTES.slice(first, first + many)) {
    console.log = () => {};
    const error = await withCareless(version, (folder) => checks(folder).then(() => null, (e) => e));
    console.log = log;
    console.log(`${error ? 'noticed    ' : 'NOT NOTICED'}  ${version[0]}${error ? `: ${error.message.split('\n')[0].slice(0, 110)}` : ''}`);
    if (!error) process.exitCode = 1;
  }
}
