// Plays groups of three to five people on the library, and asks the proved model of ../lean about the same evidence. The two have to agree. With each
// group come four heaps: records that anybody could have signed, most of them false or odd, all on one device at once.
//   node compare.mjs <folder with lean and leanc> [first group] [how many]       150 groups take a minute, in four parts at a time
//   node compare.mjs <folder with lean and leanc> careless <first> <how many>    the same with careless versions of the library, each of which has to
//                                                                                be noticed
//
// The evidence is translated from this program's own record: what everybody made, in the order in which they made it, and which bytes reached whom.
// It reads those bytes by hand, with by-hand.mjs. Some devices have single edits, some rows with later words, some a mixture, and some began with one note.
// The library differs from the model on purpose in these things, and only in these. Each is held against something else that is worked out here:
//   the page       stands in the order of ../places/places.mjs and of the Lean definition. An item that hangs from something that is not here is on
//                  view, and is left out of the page until that comes;
//   missing        also has what an item hangs from, what is brought back, the edit that its author wrote before, the rules that a record names, a
//                  permission cited by somebody who has another one, what a rule honours, and what a later word names;
//   a right ends   and all that somebody did is honoured only if all of it is here, as far as anybody can tell. Otherwise the library refuses, and the
//                  founder says what she honours. The model honours what is here;
//   after          is an act in the same note that counts and whose edit no other one follows. The model takes the highest name in the part, and names
//                  here have no order in time;
//   later words    are not in the model. It is told of each as of a rule by nobody about nobody, because who may have one goes by its part. What a word
//                  says is worked out here from the edits it stands for;
//   a seed         is as good as its letters to whoever wants to test a guess. So if somebody is given the seed of a sitting, they count as having been
//                  given every letter that it opens, and may only get it if they may have all of those;
//   give           holds back letters whose writer had heard a rule that was not heard here (SECRET-40);
//   false letters  go as soon as the lock is here that they do not fit. The model keeps them and never shows them;
//   a draft        has no name yet. Once the edit that it became is here, it is what opens that edit;
//   what was made for another document is not kept (LOCAL-13). The model keeps it, refuses it, and passes it on. So the model is not told of it;
//   of two permissions with one number, which only a founder who cheats gives out, an act cites the one with the higher name. The model takes the one
//                  that came first;
//   numbers of rules grow by chance, so the model is given their ranks.
import { fork } from 'node:child_process';
import crypto from 'node:crypto';
import { syncBuiltinESMExports } from 'node:module';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { compare as placeOrder, writeOut } from '../places/places.mjs';
import { b64, boxByHand, docOf, factsIn, keysOf, leaves, openByHand, readTree, say, sha } from './by-hand.mjs';
import { DECISIONS, withCareless } from './careless.mjs';
import { oracle } from './oracle/oracle.mjs';

const PARTS = ['plan', 'budget'], RIGHTS = ['write', 'read'], HEAPS = 4;
/** Chance that comes out the same for the same number. */
function chance(seed) {
  let a = seed * 2654435761;
  const next = () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return (t ^ (t >>> 14)) >>> 0;
  };
  const pick = (n) => next() % n;
  pick.bytes = (n) => Buffer.from(Array.from({ length: n }, () => pick(256)));
  pick.from = (list) => list[pick(list.length)];
  pick.some = (list, most) => [...new Set(Array.from({ length: list.length && 1 + pick(most) }, () => pick.from(list)))];
  pick.odds = (percent) => pick(100) < percent;
  return pick;
}
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const sorted = (list) => [...list].sort((a, b) => (a < b ? -1 : a > b ? 1 : 0));
const LETTERS = [...'abcdefgh é漢🙂'];
/** The seed of a sitting. It lets nobody read what they have not got, but it tells whether a guess is right. */
const isSeed = (words) => /^{"(first|word)"/.test(words);
/** Does the second edit go on in the sitting of the first? */
const goesOn = (a, b) => b.before === a.name && b.part === a.part && b.nonce === null;
/** The same bytes, written in another way: the last letter has room to spare. */
const respelled = (words) => words.slice(0, -1) + (words.at(-1) === 'A' ? 'B' : String.fromCharCode(words.at(-1).charCodeAt(0) + 1));

class Group {
  constructor({ Replica, begin, sealed }, seed, count) {
    const pick = chance(seed), people = 3 + pick(3);
    // The library draws its chance from here as well, so that a group comes out the same each time.
    crypto.randomBytes = pick.bytes, syncBuiltinESMExports();
    Object.assign(this, { Replica, sealed, seed, pick, people, count });
    this.keys = Array.from({ length: people }, () => pick.bytes(32)).map((secret) => ({ secret, ...keysOf(secret) }));
    this.names = this.keys.map((k) => k.name);
    this.document = begin(this.names[0]), this.doc = docOf(this.document);
    this.mallory = pick.odds(30) ? 0 : 1 + pick(people - 1);
    // What was made. Numbers are given out in the order in which things were made, so nothing mentions a higher one than its own.
    this.numbers = new Map(), this.next = 1, this.made = new Map(), this.edits = new Map(), this.rules = new Map(), this.locks = new Map(), this.words = new Map(), this.signed = new Map(), this.nonsense = new Set(['x']);
    this.relay = [], this.cases = [];
    this.devices = this.names.map((_, i) => ({ i, facts: new Map(), drafts: new Map(), saved: [], queue: [], now: {}, replica: new Replica(this.keys[i].secret, this.document) }));
  }

  // The record of what was made, in the words of the model.

  number(name) {
    if (!this.numbers.has(name)) this.numbers.set(name, this.next++);
    return this.numbers.get(name);
  }
  part(name) { return PARTS.indexOf(name); }
  /** Salt and content of the letter behind a lock. `letters` is known to whoever made it. */
  knowLock(lock, letters) {
    if (!this.locks.has(lock)) this.locks.set(lock, letters.map((letter, i) => ({ c: letter.codePointAt(0), salt: 1000000 + 100 * this.locks.size + i })));
  }
  /** Writes down a record that somebody signed, whoever it was, and gives its facts. If it is for another document it says nothing here. */
  learn(words) {
    if (this.made.has(words)) return this.made.get(words);
    const [said] = JSON.parse(words), facts = this.meaning(said);
    // In a row most records have no signature of their own. by-hand.mjs makes sure that they are vouched for.
    this.made.set(words, facts), this.made.set(JSON.stringify([said]), facts), this.signed.set(sha(JSON.stringify(said)), words);
    return facts;
  }
  meaning(said) {
    const name = sha(JSON.stringify(said)), n = (x) => this.number(x), all = (list) => list.map(n);
    const author = this.names.indexOf(said.author), part = this.part(said.part), facts = new Map();
    if (said.kind === 'rule') {
      const known = all(said.known), before = all(said.before), number = n(name);
      facts.set(`rule ${number}`, { rule: { name: number, by_: author, turn: said.turn, doc: 7, who: this.names.indexOf(said.who), part, kind: said.right, allow: said.allow, past: said.past, known } });
      this.rules.set(name, { ...said, number, names: before });
    } else if (said.kind === 'word') {
      // The model does not know these. It is told of a rule by nobody and about nobody, because who may have one goes by its part.
      const [number] = [name, ...said.permits, ...[said.before, said.from].filter(Boolean).map((x) => `${x}/0`)].map(n);
      facts.set(`word ${number}`, { rule: { name: number, by_: 99, turn: 0, who: 98, part, allow: true } });
      this.words.set(name, { ...said, number });
    } else {
      const permits = all(said.permits), under = said.under;
      if (said.kind !== 'edit') {
        const number = n(`${name}/0`);
        facts.set(`newer ${number}`, { newer: { name: number, author, part, permits, under } });
      } else {
        const names = [...permits, ...all(said.heard), ...all([said.before && `${said.before}/0`, said.place?.[0], ...said.reverses.map(([, x]) => x)].filter(Boolean))];
        const maybe = (x) => (x === null ? null : n(x)), reverses = said.reverses.map(all);
        const shared = { author, doc: 7, part, permits, under, makes: said.makes > 0, needs: all(said.needs), hides: all(said.hides), reverses, erases: all(said.erases), undoes: maybe(said.undoes), after: maybe(said.after), despite: said.despite };
        const acts = Array.from({ length: Math.max(1, said.makes) }, (_, i) => n(`${name}/${i}`)), locks = this.locks.get(said.lock);
        acts.forEach((number, i) => facts.set(`said ${number}`, { said: { ...shared, name: number, lock: locks?.[i] ? locks[i].c + locks[i].salt : -1000 - number } }));
        this.edits.set(name, { ...said, name, author, acts, names, depth: 1 + Math.max(0, ...said.needs.map((x) => this.edits.get(x.split('/')[0])?.depth ?? 0)) });
      }
    }
    if (said.doc !== this.doc) facts.clear();
    return facts;
  }
  /** What one text says, in the words of the model. */
  translate(words) {
    if (this.made.has(words)) return this.made.get(words);
    if (typeof words !== 'string' || this.nonsense.has(words)) return new Map();
    const { edit, tree, first, word, seed } = JSON.parse(words), about = this.edits.get(edit), facts = new Map();
    if (seed !== undefined) return this.opens(first ?? this.sitting(this.words.get(word))[0]?.name, seed);
    if (!edit) throw new Error(`nobody made this: ${words}`);
    if (!about) return facts;
    const read = readTree(tree, about.makes);
    if (read?.lock !== about.lock) return facts.set(`false ${about.acts[0]} ${sha(words)}`, { content: { n: about.acts[0], c: 1, salt: -this.next++ } });
    read.letters.forEach((letter, i) => {
      if (letter === undefined) return;
      const { c, salt } = this.locks.get(about.lock)[i];
      if (letter.codePointAt(0) !== c) throw new Error('one lock shows two letters');
      facts.set(`content ${about.acts[i]}`, { content: { n: about.acts[i], c, salt } });
    });
    return facts;
  }
  /** The edits that a later word stands for, going by all that was made. */
  sitting(word) {
    const edits = this.back(word);
    return edits[0]?.before === word.from ? edits : [];
  }
  /** The same, also if what it says about its beginning is not true. */
  back({ before, from, author }) {
    const edits = [];
    for (let e = this.edits.get(before); e && this.names[e.author] === author; e = this.edits.get(e.before)) if (edits.unshift(e) && e.before === from) break;
    return edits;
  }
  /** Whoever has the seed of an edit can try letters until they fit. So a seed is as good as the letters. */
  opens(first, seed) {
    const facts = new Map(), own = leaves(seed);
    for (let k = 0, now = [this.edits.get(first)].filter(Boolean); now.length; k++, now = [...this.edits.values()].filter((e) => e.nonce === null && now.some((x) => x.name === e.before && x.author === e.author && x.part === e.part)))
      for (const e of now) if (e.lock && own[k] && this.locks.has(e.lock) && readTree({ seed: own[k], letters: this.locks.get(e.lock).map(({ c }) => c.toString(16).padStart(6, '0')).join('') }, e.makes)?.lock === e.lock) this.contentOf(e).forEach(([key, fact]) => facts.set(key, fact));
    return facts;
  }
  contentOf(edit) {
    return edit.acts.map((n, i) => [`content ${n}`, { content: { n, ...this.locks.get(edit.lock)[i] } }]);
  }
  /** These texts reached a device. Only a stored copy of one's own can hold a draft. */
  reached(d, texts, own) {
    for (const words of texts) {
      if (own && words.startsWith('{"draft"')) d.drafts.set(JSON.parse(words).draft, this.drafts.get(JSON.parse(words).draft));
      else if (!isSeed(words)) for (const [key, fact] of this.translate(words)) d.facts.set(key, fact);
    }
    this.settle(d);
  }
  /** Once the edit that a draft became is here, the draft is what that edit contains. */
  settle(d) {
    for (const [id] of d.drafts) {
      const here = [...this.edits.values()].filter((edit) => edit.lock === id && edit.author === d.i && d.facts.has(`said ${edit.acts[0]}`));
      for (const edit of here) for (const [key, fact] of this.contentOf(edit)) d.facts.set(key, fact);
      if (here.length) d.drafts.delete(id);
    }
  }
  drafts = new Map();
  /** All that is on a device, as facts of the model, each under a name of its own. */
  evidence({ i, facts, drafts }) {
    const all = new Map(facts);
    for (const [id, { acts, part, letters }] of drafts)
      letters.forEach((letter, k) => all.set(`draft ${id} ${k}`, { draft: { e: { name: acts[k], author: i, part, makes: true, lock: acts[k] }, c: letter.codePointAt(0) } }));
    return all;
  }

  // Asking. What the library says is written down now, and compared when the model has answered.

  /** `more` are facts that only the model is told. It tries every number of a rule up to the highest, so it gets their ranks, and its answers are put
      back into numbers. */
  later(d, asked, check, more = []) {
    const all = this.evidence(d), keys = [...all.keys()], facts = [...all.values()], given = [...facts, ...more], numbers = ['turn', 'under', 'despite'];
    const swap = (x, by) => Object.fromEntries(Object.entries(x).map(([k, v]) => [k, v && typeof v === 'object' && !Array.isArray(v) ? swap(v, by) : numbers.includes(k) && v !== null ? by(v) : v]));
    const used = new Set([0]), note = (v) => (used.add(v), v);
    given.concat(asked).forEach((x) => swap(x, note));
    const ranks = [...used].sort((a, b) => a - b), squeeze = (x) => swap(x, (v) => ranks.indexOf(v));
    this.cases.push({ me: d.i, people: this.people, facts: given.map(squeeze), ask: asked.map(squeeze), check: (model) => check({ ...model, written: model.written.map((x) => swap(x, (v) => ranks[v])) }, keys, facts) });
  }
  need(what, library, model) {
    if (!same(library, model)) throw new Error(`group ${this.seed}, ${what}: the library says ${JSON.stringify(library)?.slice(0, 600)}, and it should be ${JSON.stringify(model)?.slice(0, 600)}`);
  }
  /** Was everything that the writer of this edit had heard about who is in heard here too? */
  heard(facts, edit) {
    const all = new Set(edit.heard);
    for (const name of all) {
      if (!this.rules.has(name) || !facts.has(`rule ${this.rules.get(name).number}`)) return false;
      this.rules.get(name).before.forEach((x) => all.add(x));
    }
    return true;
  }
  /** Which edit an act belongs to, and which of its acts it is. */
  find(name) {
    const [edit, i] = name?.split('/') ?? [];
    return { edit: this.edits.get(edit), i: Number(i) };
  }
  /** Puts every question to a device. */
  look(d) {
    const { judge } = d.replica, facts = new Map(d.facts), numbers = [...this.numbers].filter(([name]) => name.includes('/')), byNumber = new Map(numbers.map(([name, n]) => [n, name])), names = new Map([...this.numbers].map(([name, n]) => [n, name]));
    const said = [...facts.values()].map((f) => (f.said ? byNumber.get(f.said.name) : null));
    const num = (list) => sorted([...list].map((name) => this.numbers.get(name)));
    const texts = (who, bytes) => {
      const { facts } = factsIn(this.keys[who], this.doc, bytes);
      this.need('records of another document', facts.filter((words) => words.startsWith('[') && JSON.parse(words)[0].doc !== this.doc), []);
      return facts;
    };
    const reply = (who, w) => {
      const bytes = d.replica.give(who), facts = texts(w, bytes);
      this.need('a reply for one person alone', openByHand(this.keys[w], this.doc, bytes).people, 1);
      const rules = facts.filter((words) => words.startsWith('[{"kind":"rule"'));
      this.need('a reply that does not tell what was heard first', rules, sorted(rules));
      return keysIn(facts);
    };
    const keysIn = (list) => sorted(new Set(list.flatMap((words) => [...this.translate(words).keys()])));
    const says = {
      verdict: said.map((name) => (name ? judge.verdict(name) : null)), final: said.map((name) => (name ? judge.final(name) : null)),
      cell: numbers.map(([name]) => judge.cell(name)), shows: numbers.map(([name]) => d.replica.letter(name)?.codePointAt(0) ?? null), gaps: numbers.map(([name]) => d.replica.letter(name) === null), credit: numbers.map(([name]) => judge.credit(name)),
      page: PARTS.map((part) => judge.page(part).map((name) => this.numbers.get(name))), missing: num(judge.missing()),
      caught: this.names.map((who) => judge.caught(who)), puzzled: PARTS.map((part) => judge.puzzled(part)), sealedTo: PARTS.map((part) => this.names.map((who) => judge.may(who, part, 'read'))),
      give: this.names.map(reply), digest: this.names.map((who) => d.replica.digest(who)),
      mine: sorted([...d.replica.mine()].map(([name, letter]) => `${this.numbers.get(name)} ${letter}`)), drafts: sorted(d.replica.drafts.keys()),
    };
    const notes = [...this.edits.values()].filter((e) => e.makes && !e.lock && facts.has(`said ${e.acts[0]}`)).slice(0, 5).map((e) => {
      const note = `${e.name}/0`, inside = this.inside(note, e.part, facts), items = inside.concat(note);
      return { inside, items, says: this.inNote(judge, items, e.part, note) };
    });
    const kept = texts(d.i, d.replica.pack()), drafts = kept.filter((words) => words.startsWith('{"draft"')), keptKeys = new Set(kept.filter((words) => !drafts.includes(words)).flatMap((words) => [...this.translate(words).keys()]));
    const tidied = d.tidied, unplaced = this.unplaced(facts), myDrafts = [...d.drafts];
    d.tidied = false;
    this.later(d, [], (model, keys) => {
      const at = (list, none) => numbers.map(([, n]) => list[n] ?? none), of = (places) => sorted(places.map((k) => keys[k]));
      this.need('verdicts', says.verdict, model.verdict.slice(0, said.length));
      this.need('what is final', says.final, model.final.slice(0, said.length));
      this.need('cells', says.cell, at(model.cell, 'unknown'));
      const shows = at(model.shows, []).map((list) => list[0] ?? null);
      this.need('letters shown', says.shows, shows);
      this.need('letters that are lacking', says.gaps, numbers.map(([name, n], k) => model.cell[n] === 'present' && this.find(name).edit.lock !== null && shows[k] === null));
      this.need('who made it', says.credit, at(model.credits, []).map((list) => (list.length ? this.names[list[0]] : null)));
      PARTS.forEach((_, p) => this.need(`the page of part ${p}`, says.page[p], this.inOrder((model.page[p] ?? []).filter((n) => !unplaced.has(n)).map((n) => byNumber.get(n)), facts)));
      // SEQ_1 of the Lean file: whatever is typed in something stands below it.
      for (const page of says.page) page.forEach((n, k) => this.need('things stand behind what they need', this.find(byNumber.get(n)).edit.needs.some((x) => page.indexOf(this.numbers.get(x)) > k), false));
      for (const { inside, items, says } of notes) this.needInNote(says, model, items, inside, facts);
      this.needMissing(says.missing, model, said, facts);
      this.need('who contradicted themselves', says.caught, this.names.map((_, w) => model.caught.includes(w)));
      if (this.mallory !== 0) this.need('that an honest founder did not, also on a device that was put back', says.caught[0], false);
      this.need('unreadable records that count', says.puzzled, PARTS.map((_, p) => model.puzzled.includes(p)));
      this.need('who new letters are sealed to', says.sealedTo, PARTS.map((_, p) => this.names.map((_, w) => (model.sealedTo[p] ?? [0]).includes(w))));
      this.names.forEach((_, w) => {
        // Letters by a writer who had heard something that was not heard here do not go on. The model does not know that rule.
        const may = of(model.give[w]).filter((key) => !key.startsWith('content') || this.heard(facts, this.find(byNumber.get(Number(key.split(' ')[1]))).edit));
        if (may.length < model.give[w].length) this.count('letters held back because a rule was not heard');
        this.need(`what ${w} is given`, says.give[w], may);
        const records = new Set(of(model.digest[w]).map((key) => key.split(' ')).map(([kind, n]) => (kind === 'rule' || kind === 'word' ? names.get(Number(n)) : byNumber.get(Number(n)).split('/')[0])));
        this.need(`what ${w} may compare`, says.digest[w], sorted(records));
      });
      const letterOf = new Map(myDrafts.flatMap(([id, { acts }]) => acts.map((n) => [n, id])));
      this.need('my own letters', says.mine, sorted(model.mine.filter(([n]) => !letterOf.has(n)).map(([n, c]) => `${n} ${String.fromCodePoint(c)}`)));
      this.need('my drafts', says.drafts, sorted(new Set(model.mine.filter(([n]) => letterOf.has(n)).map(([n]) => letterOf.get(n)))));
      // Letters that do not fit their lock are thrown away as soon as the lock is here. The model keeps them, and never shows them.
      const useful = (key) => !key.startsWith('draft') && !(key.startsWith('false') && facts.has(`said ${key.split(' ')[1]}`)), left = of(model.forget).filter(useful);
      const missing = left.filter((key) => !keptKeys.has(key)), more = [...keptKeys].filter((key) => (tidied ? !left.includes(key) : !facts.has(key)));
      this.need(`what is ${tidied ? 'left after tidying' : 'in the stored copy'}`, [missing, more, drafts.length], [[], [], myDrafts.length]);
      for (const v of model.verdict) if (v) this.count(v);
      for (const c of model.cell) if (c !== 'unknown') this.count(c);
      for (const [what, list] of Object.entries({ caught: model.caught, 'puzzled by a newer release': model.puzzled, 'something missing': model.gap, unplaced: [...unplaced] })) if (list.length) this.count(what);
      this.count(tidied ? 'looks after tidying' : 'looks');
    });
  }
  /** What the model calls missing, and also what else a record names: rules, the edit before it, and what its first item hangs from. */
  needMissing(says, model, said, facts) {
    const here = new Set([...facts.keys()].map((key) => key.split(' ')).filter(([kind]) => kind === 'said' || kind === 'rule').map(([, n]) => Number(n))), lacking = (names) => names.filter((n) => !here.has(n));
    const from = (test) => lacking(said.flatMap((name, k) => (name && test(model.verdict[k]) ? this.find(name).edit.names : [])));
    const standing = this.standing(facts).flatMap((w) => [w.before, ...(this.mayWrite(facts, w, `${w.from}/0`) ? [w.from] : [])]).filter(Boolean).map((x) => this.number(`${x}/0`));
    // Somebody who may write there by another permission cites one that is not here.
    const waiting = said.filter((name, k) => name && model.verdict[k].startsWith('waiting')), cited = [...waiting.map((name) => this.find(name).edit), ...[...this.words.values()].filter((w) => facts.has(`word ${w.number}`))]
      .filter(({ author, part }) => this.mayWrite(facts, { author: this.names[author] ?? author, part })).flatMap((x) => x.permits.map((p) => this.number(p)));
    const heeded = waiting.filter((name) => this.mayWrite(facts, { ...this.find(name).edit, author: this.names[this.find(name).edit.author] }, name)).flatMap((name) => this.find(name).edit.names);
    const byFounder = [...this.rules.values()].filter((r) => r.author === this.names[0] && facts.has(`rule ${r.number}`)).flatMap((r) => [...r.names, ...r.known.map((x) => this.number(x))]);
    const must = new Set([...model.gap, ...lacking([...byFounder, ...standing, ...cited]), ...from((v) => v === 'accepted' || v === 'waiting missing')]), may = new Set([...must, ...lacking(heeded)]);
    this.need('what is missing', [[...must].filter((n) => !says.includes(n)), says.filter((n) => !may.has(n))], [[], []]);
  }

  /** The later words here that count. */
  standing(facts) { return [...this.words.values()].filter((w) => facts.has(`word ${w.number}`) && this.mayWrite(facts, w, `${w.before}/0`)); }
  /** By the rules here, may somebody write in a part, or do this act under these permissions? If their right has ended, only what was honoured. */
  mayWrite(facts, { author, part, permits }, act) {
    if (author === this.names[0]) return true;
    const rules = [...this.rules].filter(([, r]) => facts.has(`rule ${r.number}`) && r.author === this.names[0] && r.who === author && r.part === part && r.right === 'write');
    return rules.some(([name, r]) => r.allow && (!permits || permits.includes(name) || r.known.includes(act)) && rules.every(([, d]) => d.allow || d.turn < r.turn || d.known.includes(act)));
  }
  /** All that some items stand in, one thing in another, as far as it is here and in one part. */
  around(items, part, facts) {
    const all = new Set(items);
    for (const x of all) {
      const { edit, i } = this.find(x);
      if (edit?.part === part && i < edit.makes && facts.has(`said ${edit.acts[i]}`)) edit.needs.forEach((n) => all.add(n));
    }
    return all;
  }
  /** All that an edit does something to, and what it stands in. */
  does(e) { return [...e.needs, ...e.hides, ...e.erases, ...e.reverses.map(([, x]) => x), ...(e.makes ? [`${e.name}/0`] : [])]; }
  /** Did this edit do anything in a note? */
  touches(e, note, facts) { return this.around(this.does(e), e.part, facts).has(note); }
  /** An edit, and those of these that come before or after it in one row. */
  sittingAround(e, own) {
    const all = new Set([e]);
    for (const x of all) for (const y of own) if (goesOn(x, y) || goesOn(y, x)) all.add(y);
    return [...all];
  }

  // Order, worked out from the record alone.

  /** What an item needs that is an item of the same part, going by these facts. */
  boxes({ edit }, facts) {
    return edit.needs.map((name) => this.find(name)).filter((x) => x.edit && x.i < x.edit.makes && x.edit.part === edit.part && facts.has(`said ${x.edit.acts[x.i]}`));
  }
  /** The items whose place cannot be known from these facts, because what they hang from is not there or stands elsewhere. */
  unplaced(facts) {
    const here = ({ edit, i }) => edit && i < edit.makes && facts.has(`said ${edit.acts[i]}`);
    const placed = (edit) => {
      const from = this.find(edit.place?.[0]);
      return this.boxes({ edit }, facts).every((x) => placed(x.edit)) && (!edit.place || (here(from) && from.edit.part === edit.part && same(from.edit.needs, edit.needs) && placed(from.edit)));
    };
    return new Set([...this.edits.values()].filter((e) => e.makes && facts.has(`said ${e.acts[0]}`) && !placed(e)).flatMap((e) => e.acts));
  }
  inOrder(names, facts) {
    const rank = new Map(sorted(this.edits.keys()).map((name, k) => [name, k + 1])), runs = new Map(), paths = new Map();
    const run = (edit) => {
      if (!runs.has(edit)) {
        const from = edit.place && this.find(edit.place[0]), parent = from ? { run: run(from.edit), count: from.i + 1 } : null;
        runs.set(edit, { name: rank.get(edit.name), side: edit.place?.[1] === 'above' ? -1 : 1, way: 1, parent, depth: parent ? parent.run.depth + 1 : 1 });
      }
      return runs.get(edit);
    };
    // An item follows the last thing that it needs. One that needs nothing in this part comes after those that need nothing at all.
    const path = (x) => {
      const key = x.edit.acts[x.i];
      if (!paths.has(key)) paths.set(key, [...(this.boxes(x, facts).map(path).sort(order).at(-1) ?? [x.edit.needs.join(' ')]), { run: run(x.edit), count: x.i + 1 }]);
      return paths.get(key);
    };
    const order = (a, b) => {
      if (a[0] !== b[0]) return a[0] < b[0] ? -1 : 1;
      for (let k = 1; k < a.length && k < b.length; k++) {
        const c = placeOrder(a[k], b[k]), x = [...writeOut(a[k]), 0], y = [...writeOut(b[k]), 0], at = x.findIndex((v, j) => v !== y[j]);
        if (c !== 0 && Math.sign(c) !== Math.sign(x[at] - y[at])) throw new Error('the two orders of the experiment differ');
        if (c) return c;
      }
      return a.length - b.length;
    };
    return names.map((name) => ({ n: this.numbers.get(name), path: path(this.find(name)) })).sort((a, b) => order(a.path, b.path)).map((x) => x.n);
  }

  // What honest people do.

  /** `asked` is what the model is asked to write, once the numbers of the new record are known. */
  did(d, name, asked, check, more = [], waited = false) {
    const { words } = d.replica.records.get(name), said = JSON.parse(words)[0], before = { ...d, facts: new Map(d.facts), drafts: new Map(d.drafts) };
    const facts = this.learn(words), mine = [...facts.values()].map((f) => f.said ?? f.rule);
    this.later(before, asked(mine.map((x) => x.name)), (model, _, all) => check(mine, model.written.map((w) => w.said ?? w.rule), model, all, before.facts), more);
    for (const [key, fact] of [...facts, ...(said.lock ? this.contentOf(this.edits.get(name)) : [])]) d.facts.set(key, fact);
    this.settle(d);
    this.needLinks(d, before, said, name, waited);
    this.count(said.kind === 'rule' ? 'rules written' : 'edits written');
    if (this.pick.odds(75)) this.send(d, name);
    else d.queue.push(name);
    return this.edits.get(name);
  }
  /** What the model does not have: the edit that its author wrote before it in this part and how many there were, the last rules heard, and a nonce where
      a sitting begins. */
  needLinks(d, { i, facts }, said, name, waited) {
    const rules = [...this.rules].filter(([, r]) => facts.has(`rule ${r.number}`) && r.author === this.names[0] && r.part === said.part), older = new Set(rules.flatMap(([, r]) => r.before));
    this.need('the last rules heard', said.heard ?? said.before, sorted(rules.map(([name]) => name).filter((name) => !older.has(name))));
    if (said.kind === 'rule') return;
    const mine = [...this.edits.values()].filter((e) => e.author === i && e.part === said.part && facts.has(`said ${e.acts[0]}`)), count = Math.max(0, ...mine.map((e) => e.count));
    this.need('the edit before', said.before, sorted(mine.filter((e) => e.count === count).map((e) => e.name)).at(-1) ?? null);
    this.need('how many edits', said.count, count + 1);
    const goesOn = d.now[said.part] !== undefined && d.now[said.part] === said.before;
    this.need('a nonce where a sitting begins, and only there', said.nonce === null, goesOn || waited);
    this.need('a nonce of its own', said.nonce === null || (said.nonce.length === 22 && [...this.edits.values()].filter((e) => e.nonce === said.nonce).length === 1), true);
    d.now[said.part] = goesOn || !waited ? name : undefined;
  }
  /** Compares an act with what the model would have written. Of two permissions with one number, which only a founder who cheats gives out, the model takes
      the one that came first. Here it has to be the one with the higher name, whatever came first. */
  needAct(what, act, model, facts, more = {}) {
    const { lock, after, ...mine } = act, { lock: _, after: __, ...theirs } = { ...model, ...more };
    const rules = [...this.rules], alike = (a, b) => ['turn', 'who', 'part', 'right', 'allow', 'doc', 'author'].every((k) => a[k] === b[k]) && (a.right === 'write' || a.past === b.past);
    const highest = (n) => sorted(rules.filter(([, r]) => facts.has(`rule ${r.number}`) && alike(r, rules.find(([, x]) => x.number === n)[1])).map(([name]) => name)).at(-1);
    const plain = (a) => ({ ...a, reverses: sorted(a.reverses.map(String)) }), keys = Object.keys(theirs).sort();
    const should = { ...plain(theirs), permits: theirs.permits.map((n) => this.numbers.get(highest(n))) };
    this.need(what, keys.map((k) => [k, plain(mine)[k]]), keys.map((k) => [k, should[k]]));
  }
  /** It follows an edit in the same note, or one that made a note, that counted for its author and that no other of those follows. If there are several,
      the one with the highest name.
      And it hangs from something that counted, so nobody can hold up honest writing with something that others never get. */
  needAfter({ name, after, part }, model, facts, before, waited = false) {
    const counted = facts.flatMap((f, k) => (model.verdict[k] === 'accepted' && f.said.part === part ? [f.said] : []));
    const names = new Map([...this.numbers].map(([name, n]) => [n, name])), { place, needs: [note] } = this.find(names.get(name)).edit, edits = new Set(counted.map((x) => this.find(names.get(x.name)).edit));
    const there = [...edits].filter((e) => (note ? e === this.find(note).edit || this.touches(e, note, before) : e.makes && !e.needs.length));
    const followed = new Set(there.flatMap((e) => [e.after, ...e.needs, ...e.hides, ...e.erases, ...e.reverses.map(([h]) => h)]).map((x) => x?.split('/')[0]));
    this.need('what new writing follows', names.get(after) ?? null, sorted(there.filter((e) => !followed.has(e.name)).map((e) => `${e.name}/0`)).at(-1) ?? null);
    // A draft keeps the place that it had when it was begun.
    this.need('new writing hangs from something that counts', waited || place === null || counted.some((x) => names.get(x.name) === place[0]), true);
  }
  onPage(d, part) { return d.replica.judge.page(part).map((name) => ({ name, ...this.find(name) })); }
  addNote(d, part, behind) {
    // The model only writes inside an item. So it is told of one in this part, which nobody has heard of.
    const item = this.next + 1000;
    this.did(d, d.replica.addNote(part, behind), ([n]) => [{ write: { item, new: n } }], ([mine], [theirs], model, facts, before) => {
      this.needAct('a new note', mine, theirs, before, { needs: [] });
      this.needAfter(mine, model, facts, before);
    }, [{ said: { name: item, author: 0, part: this.part(part), makes: true } }]);
  }
  draft(d, note, behind) {
    const letters = this.someLetters(), id = d.replica.draft(note.name, behind, letters.join(''));
    this.drafts.set(id, { letters, acts: letters.map((_, k) => this.number(`draft ${id}/${k}`)), part: this.part(note.edit.part), note: note.name });
    d.drafts.set(id, this.drafts.get(id));
    return id;
  }
  someLetters() { return Array.from({ length: 1 + this.pick(4) }, () => this.pick.from(LETTERS)); }
  type(d, note, behind) {
    // Among the letters of its note it stands where it was put: directly behind the one that it was typed behind, or first.
    const letters = this.someLetters(), name = d.replica.type(note.name, behind, letters.join('')), all = this.typed(d, name, letters, note.name, false);
    const page = [note.name, ...all.filter((x) => same(this.find(x).edit.needs, [note.name]))], at = page.indexOf(`${name}/0`);
    if (at < 0) return;
    this.need('where new letters stand', page.slice(at - 1, at + letters.length), [behind ?? note.name, ...letters.map((_, k) => `${name}/${k}`)]);
    this.count('letters that went where they were typed');
  }
  rest(d) {
    const before = new Map(d.facts), names = d.replica.rest(), own = [...this.edits.values()].filter((e) => e.author === d.i && before.has(`said ${e.acts[0]}`)), covered = new Set();
    for (const name of names) {
      const { words } = d.replica.records.get(name), [said] = JSON.parse(words);
      for (const [key, fact] of this.learn(words)) d.facts.set(key, fact);
      this.needWord(said, own);
      this.count('later words'), this.pick.odds(75) ? this.send(d, name) : d.queue.push(name);
    }
    for (const w of this.words.values()) if (w.author === this.names[d.i] && d.facts.has(`word ${w.number}`)) this.back(w).forEach((e) => covered.add(e.name));
    // On a device that began with one note there can be a sitting that changed something which is not here. Nobody can sign for that. Or it had only the end
    // of a sitting when it signed for that.
    const alone = own.map((e) => this.sittingAround(e, own)).filter((all) => !all.some((e) => covered.has(e.name))), unknown = (all) => [...this.reach(all).all].some((x) => !before.has(`said ${this.numbers.get(x)}`));
    this.need('sittings of one\'s own for which there is no later word', alone.filter((all) => !unknown(all)).map((all) => all[0].name), []);
    if (alone.length) this.count('sittings that nobody can sign for');
    d.now = {};
  }
  /** What a later word says is worked out from what it stands for. */
  needWord(said, own) {
    const edits = this.sitting(said), last = edits.at(-1);
    this.need('a sitting', [edits.length > 0, edits.slice(1).every((e, i) => goesOn(edits[i], e))], [true, true]);
    this.need('a whole sitting, as far as it is here', own.some((e) => goesOn(last, e) || goesOn(e, edits[0])), false);
    const { author, part, permits, under } = last;
    this.need('who made it and by what right', [said.author, said.part, said.permits, said.under, said.doc], [this.names[author], part, permits, under, this.doc]);
    // All of it except letters that nothing stands in.
    const { all, outer } = this.reach(edits), edit = (x) => this.find(x).edit;
    this.need('the notes that a sitting touched', said.touches, sorted([...all].filter((x) => edit(x)?.makes !== 0 && (outer.has(x) || !edit(x)?.lock))));
  }
  /** Each thing that these edits did something to, and all that it stands in, by all that was ever made. `outer` is what something stands in. */
  reach(edits) {
    const all = new Set(edits.flatMap((e) => this.does(e))), outer = new Set(edits.flatMap((e) => e.needs));
    for (const x of all) if (this.find(x).edit?.makes) this.find(x).edit.needs.forEach((n) => (all.add(n), outer.add(n)));
    return { all, outer };
  }
  remove(d, items) { return this.did(d, d.replica.remove(items), ([n]) => items.map((name) => ({ remove: { item: this.number(name), new: n } })), ([mine], theirs, _, __, before) => this.needAct('a deletion', mine, theirs[0], before, { hides: theirs.flatMap((x) => x.hides) })); }
  bringBack(d, items) { return this.did(d, d.replica.bringBack(items), ([n]) => items.map((name) => ({ bringBack: { item: this.number(name), new: n } })), ([mine], theirs, _, __, before) => this.needAct('bringing back', mine, theirs[0], before, { reverses: theirs.flatMap((x) => x.reverses) })); }
  erase(d, items) { return this.did(d, d.replica.erase(items), ([n]) => items.map((name) => ({ erase: { item: this.number(name), new: n } })), ([mine], theirs, _, __, before) => this.needAct('an erasure', mine, theirs[0], before, { erases: theirs.flatMap((x) => x.erases) })); }

  act(d) {
    const { pick } = this, { judge } = d.replica, part = pick.odds(75) ? PARTS[0] : PARTS[1], page = this.onPage(d, part), notes = page.filter((x) => x.edit.lock === null), founder = d.i === 0, kind = pick(100);
    if (founder && kind < 22) return pick.odds(80) ? this.rule(d) : this.throwOutAndTakeIn(d);
    if (!notes.length || kind < 28) return this.addNote(d, part, pick.odds(50) && notes.length ? pick.from(notes).name : null);
    const note = pick.from(notes), inNote = page.filter((x) => same(x.edit.needs, [note.name])), ends = inNote.filter((x) => x.i === x.edit.makes - 1);
    const behind = inNote.length && pick.odds(85) ? (pick.odds(30) ? inNote[0] : pick.from(pick.odds(50) && ends.length ? ends : inNote)).name : null;
    if (kind < 62) return pick.odds(80) ? this.type(d, note, behind) : this.draft(d, note, behind);
    const from = pick(page.length), hidden = judge.outline(part).map((a) => a.name).filter((name) => judge.cell(name) === 'hidden');
    const items = kind < 82 ? page.slice(from, from + 1 + pick(4)).map((x) => x.name).filter((name) => pick.odds(40) || !notes.some((x) => x.name === name)) : kind < 94 ? pick.some(hidden, 3) : pick.some(page.map((x) => x.name), 2);
    if (!items.length) return;
    if (kind < 82) this.remove(d, items);
    else if (kind < 94) this.bringBack(d, items);
    else if (founder || pick.odds(20)) this.erase(d, items);
  }
  /** Bob deletes a note, and Alice throws that out. Somebody writes on in the note. Then she takes his deletion in again. */
  throwOutAndTakeIn(alice) {
    const { pick } = this, bob = this.devices[1 + pick(this.people - 1)], carol = pick.from(this.devices), tell = (from, to) => this.deliver(from.replica.give(this.names[to.i]), to);
    tell(alice, bob);
    const notes = this.onPage(bob, PARTS[0]).filter((x) => x.edit.lock === null);
    if (!notes.length) return;
    const note = pick.from(notes), deletion = this.remove(bob, [note.name]), name = `${deletion.name}/0`, about = { who: bob.i, part: 0 };
    tell(bob, alice);
    // Whoever may not read there does not go on past it.
    if (carol !== alice && pick.odds(40)) this.endRight(alice, carol.i, PARTS[0], 'shut');
    this.didRule(alice, alice.replica.discard(this.names[bob.i], PARTS[0]), { discard: { ...about, keep: [] } });
    tell(alice, carol);
    if (this.onPage(carol, PARTS[0]).some((x) => x.name === note.name)) {
      if (pick.odds(50)) this.type(carol, note, null);
      else if (pick.odds(70)) this.remove(carol, [note.name]), this.bringBack(carol, [note.name]);
    }
    tell(carol, alice);
    this.didRule(alice, alice.replica.letIn(this.names[bob.i], PARTS[0], 'write', false, [name]), { letIn: { ...about, kind: 'write', past: false, take: [this.number(name)] } });
    this.look(alice);
  }
  share(d, id) { return this.typed(d, d.replica.share(id), this.drafts.get(id).letters, this.drafts.get(id).note, true); }
  /** Gives the page after it. */
  typed(d, name, letters, note, waited) {
    // The letters are known here from what was typed. If the lock does not stand for them, nothing that opens it is taken for right.
    this.knowLock(JSON.parse(d.replica.records.get(name).words)[0].lock, letters);
    const edit = this.did(d, name, (numbers) => numbers.map((n) => ({ write: { item: this.number(note), new: n } })), (mine, theirs, model, facts, before) => {
      mine.forEach((act, k) => this.needAct('a letter', act, theirs[k], before));
      this.needAfter(mine[0], model, facts, before, waited);
    }, [], waited);
    return d.replica.judge.page(edit.part);
  }
  rule(d) {
    // Mostly about somebody who has done something there.
    const { pick } = this, { replica } = d, acts = [...d.facts.values()].flatMap((f) => (f.said && f.said.author > 0 && f.said.doc === 7 ? [f.said] : [])), busy = acts.length && pick.odds(60) ? pick.from(acts) : null;
    const who = busy?.author ?? (pick.odds(5) ? 0 : 1 + pick(this.people - 1)), part = busy ? PARTS[busy.part] : pick.from(PARTS), right = pick.odds(60) ? 'write' : 'read', kind = pick(100);
    const theirs = acts.filter((a) => a.author === who && a.part === this.part(part)).map((a) => a.name), some = pick.odds(60) ? pick.some(theirs, 4) : [];
    const names = new Map([...this.numbers].map(([name, n]) => [n, name])), chosen = some.map((n) => names.get(n)), about = { who, part: this.part(part) }, past = pick.odds(50);
    if (kind < 50) this.didRule(d, replica.letIn(this.names[who], part, right, past, chosen), { letIn: { ...about, kind: right, past, take: some } });
    else if (kind >= 75 && kind < 85) this.didRule(d, replica.discard(this.names[who], part, chosen), { discard: { ...about, keep: some } });
    else this.endRight(d, who, part, kind < 75 ? 'dismiss' : 'shut');
  }
  /** Honours all that somebody did. If some of that is known not to be here, the library has to refuse, and the founder says what she means. */
  endRight(d, who, part, verb) {
    const { facts, replica } = d, name = this.names[who], theirs = [...this.edits.values()].filter((e) => e.author === who && e.part === part && facts.has(`said ${e.acts[0]}`)), lost = (x) => x && !facts.has(`said ${this.numbers.get(`${x}/0`)}`);
    const words = this.standing(facts).filter((w) => w.author === name && w.part === part), rules = [...this.rules.values()].filter((r) => r.author === this.names[0] && r.who === name && r.part === part && facts.has(`rule ${r.number}`));
    const must = words.some((w) => lost(w.before)) || rules.some((r) => r.known.some((x) => !facts.has(`said ${this.numbers.get(x)}`))), may = must || words.some((w) => lost(w.from)) || theirs.some((e) => lost(e.before)), size = replica.records.size;
    let made;
    try {
      made = replica[verb](name, part);
    } catch {
      this.need('that a right ends although nothing seems to be lacking', [may, replica.records.size], [true, size]), this.count('rights not ended, because not all is here');
      made = replica[verb === 'dismiss' ? 'discard' : 'shut'](name, part, theirs.flatMap((e) => e.acts.map((_, i) => `${e.name}/${i}`)));
      return this.didRule(d, made, { [verb]: { who, part: this.part(part) } });
    }
    this.need('that no right ends while something of theirs is known to be lacking', must, false);
    this.didRule(d, made, { [verb]: { who, part: this.part(part) } });
  }
  didRule(d, name, asked) {
    const highest = Math.max(0, ...[...d.facts.values()].flatMap((f) => (f.rule?.by_ === 0 && f.rule.doc === 7 ? [f.rule.turn] : [])));
    const [[verb, more]] = Object.entries(asked), [{ turn }] = JSON.parse(d.replica.records.get(name).words);
    this.need('a higher number than any before', turn > highest, true);
    this.did(d, name, ([n]) => [{ [verb]: { ...more, new: n, turn } }], ([mine], [model]) => {
      const plain = (r) => Object.entries({ ...r, known: sorted(r.known) }).sort();
      this.need(`a rule to ${verb}`, plain(mine), plain(model));
    });
  }

  // The relay.

  send(d, name) {
    const { replica } = d, bytes = replica.message(name), { part } = JSON.parse(this.signed.get(name))[0], facts = new Set(d.facts.keys()), texts = this.keys.map((k) => factsIn(k, this.doc, bytes).facts);
    const got = texts.map((list) => sorted(new Set(list.flatMap((x) => [...this.translate(x).keys()]))));
    this.relay.push(bytes);
    // A record that has no signature here brings along those that follow it, up to one that has. Whoever began the document gets all of them.
    const along = texts[0].filter((x) => x.startsWith('[')).map((x) => sha(JSON.stringify(JSON.parse(x)[0]))), edits = along.map((x) => this.edits.get(x)).filter(Boolean);
    this.need('what goes along', [along[0], ...along.slice(1).map((x) => (this.edits.get(x) ?? this.words.get(x))?.before)], [name, ...along.slice(0, -1)]);
    if (along.length > 1) this.count('messages with others along');
    const own = along.flatMap((x) => [...this.made.get(this.signed.get(x)).keys()]);
    this.need('that all of it is here', own.filter((key) => !facts.has(key)), []);
    this.later(d, [], (model, keys) => {
      const onView = (all) => all.filter((e) => this.heard(facts, e)).flatMap((e) => e.acts.filter((n) => model.cell[n] === 'present' && facts.has(`content ${n}`)).map((n) => `content ${n}`));
      // The seed of a sitting goes with its later word, but it must not tell more than the letters on view.
      const letters = onView(edits), seeds = this.words.has(name) ? onView(this.sitting(this.words.get(name))) : [];
      this.names.forEach((_, w) => {
        // Whoever is named in a rule and has no right there is told when they ask, and not by the message to the others. So for a rule, which only the
        // founder sends, it goes by what the two may compare.
        const theirs = new Set((this.rules.has(name) ? model.digest : model.give)[w].map((k) => keys[k])), reads = (model.sealedTo[this.part(part)] ?? [0]).includes(w), here = own.every((key) => theirs.has(key));
        if (here && reads && got[w].some((key) => seeds.includes(key))) this.count('seeds that went with a later word');
        this.need(`what a message says to ${w}`, got[w].filter((key) => !(here && reads && seeds.includes(key))), here ? sorted([...own, ...(reads ? letters : [])]) : []);
      });
    });
  }
  /** What a relay can do to some bytes. */
  damage(bytes) {
    const { pick } = this, copy = Buffer.from(bytes), at = pick(copy.length);
    this.count('messages damaged');
    switch (pick(6)) {
      case 0: return copy.subarray(0, at);
      case 1: return copy.subarray(at);
      case 2: return Buffer.concat([copy, pick.bytes(1 + pick(200))]);
      case 3: return Buffer.concat([copy.subarray(at), copy.subarray(0, at)]);
      default:
        for (let k = 0; k <= pick(3); k++) copy[pick.odds(50) ? pick(Math.min(1500, copy.length)) : pick(copy.length)] ^= 1 << pick(8);
        return copy;
    }
  }
  deliver(bytes, d) {
    const { facts: texts, own, open } = factsIn(this.keys[d.i], this.doc, bytes);
    this.need('whether something could be opened', d.replica.take(this.pick.odds(50) ? bytes : new Uint8Array(bytes)), open);
    this.reached(d, texts, own);
    this.count(texts.length ? 'messages opened' : 'messages that said nothing');
  }

  // One step of a group.

  step() {
    const { pick } = this, d = pick.from(this.devices), kind = pick(100);
    if (kind < 24) {
      if (this.edits.size < 45) this.act(d);
    } else if (kind < 32) {
      if (this.edits.size < 45) this.cheat();
    } else if (kind < 62 && this.relay.length) {
      // Late, twice, in any order, or never.
      const bytes = this.relay[pick.odds(60) ? Math.max(0, this.relay.length - 1 - pick(6)) : pick(this.relay.length)];
      this.deliver(pick.odds(8) ? this.damage(bytes) : bytes, d);
    } else if (kind < 74) {
      const other = pick.from(this.devices), bytes = other.replica.give(this.names[d.i]);
      this.deliver(pick.odds(8) ? this.damage(bytes) : bytes, d);
    } else if (kind < 78) {
      // Something of one's own that has waited, or anything that is here, also by others.
      const all = [...d.replica.records.keys()].filter((name) => !this.rules.has(name));
      if (all.length && pick.odds(50)) this.send(d, pick.from(all));
      else if (d.queue.length) this.send(d, d.queue.splice(pick(d.queue.length), 1)[0]);
      else if (d.drafts.size) this.share(d, pick.from([...d.drafts.keys()]));
    } else if (kind < 82) {
      d.replica.tidy(), (d.tidied = true), (d.now = {}), this.look(d);
    } else if (kind < 86) {
      const bytes = d.replica.pack();
      d.saved.push({ bytes, facts: new Map(d.facts), drafts: new Map(d.drafts) });
      if (pick.odds(30)) this.relay.push(bytes);
    } else if (kind < 88) this.restore(d);
    else if (kind < 90) this.beginAgain(d, pick.from(this.devices));
    else if (kind < 93) this.rest(d);
    else if (kind < 96) this.inPart(d, pick.from(this.devices));
    else this.look(d);
  }
  /** Somebody asks for one note. They have to see of it what everything that the other one could give them would show, and nothing may seem to be lacking
      that the other one has. If one edit that did something there is held back, they have to notice. */
  inPart(from, to) {
    const { pick } = this, notes = [...this.edits.values()].filter((e) => e.makes && !e.lock && from.facts.has(`said ${e.acts[0]}`));
    if (!notes.length) return;
    // Mostly everybody has paused before. Otherwise nearly everything would have to come along.
    if (pick.odds(70)) for (const d of this.devices) this.rest(d), d !== from && this.deliver(d.replica.give(this.names[from.i]), from);
    const { name, part } = pick.from(notes), note = `${name}/0`, me = this.keys[to.i], bytes = from.replica.give(me.name, note), whole = from.replica.give(me.name);
    const fresh = (...all) => { const device = new this.Replica(me.secret, this.document); all.forEach((x) => device.take(x)); return device.judge; };
    const read = (x) => factsIn(me, this.doc, x).facts, factsOf = (texts) => new Map(texts.flatMap((x) => [...this.translate(x)])), all = factsOf(read(whole)), some = factsOf(read(bytes));
    this.need('more than everything', [...some.keys()].filter((key) => !all.has(key)), []);
    const inside = this.inside(note, part, all), items = inside.concat(note), judge = fresh(bytes), says = this.inNote(judge, items, part, note), lacking = judge.lacking(part, note);
    const has = (x) => all.has(`said ${this.numbers.get(`${x}/0`)}`) || all.has(`rule ${this.numbers.get(x)}`);
    this.need('what is called lacking although the other one has it', [...lacking].filter(has), []);
    this.later({ i: to.i, facts: all, drafts: new Map() }, [], (model) => this.needInNote(says, model, items, inside, all));
    this.count('notes opened in part'), this.count(lacking.size ? 'notes in which something is lacking' : 'notes in which nothing is lacking');
    if (some.size < all.size) this.count('notes opened with less than everything');
    // Now somebody holds back one edit that did something there. And then one that did nothing there, which must not worry anybody.
    const there = (x) => x.name === name || this.touches(x, note, all), edits = [...this.edits.values()].filter((x) => all.has(`said ${x.acts[0]}`) && x.part === part);
    for (const [reply, some] of [[bytes, edits.filter(there)], [whole, edits.filter((x) => !there(x))]]) if (some.length) this.holdBack(to, read(reply), pick.from(some), part, note, fresh);
  }
  /** One edit is held back, or also all that its author wrote after it. */
  holdBack(to, texts, e, part, note, fresh) {
    const gone = new Set([e.name]), by = this.names[e.author];
    if (this.pick.odds(50)) for (const n of gone) for (const [k, x] of [...this.edits, ...this.words]) if ((x.before === n || x.from === n) && [e.author, by].includes(x.author)) gone.add(k);
    const left = texts.flatMap((x) => (x.startsWith('[') ? [sha(JSON.stringify(JSON.parse(x)[0]))].filter((n) => !gone.has(n)).map((n) => this.signed.get(n)) : isSeed(x) ? [] : [x]));
    const held = fresh(this.sealed(this.doc, [{ to: [this.names[to.i]], facts: left }, { to: [], facts: [] }])).lacking(part, note).has(e.name), facts = new Map(left.flatMap((x) => [...this.translate(x)])), words = this.standing(facts).filter((w) => w.part === part);
    /** What the later words of its author say of an edit: that its sitting did something in this note, or did not, or nothing. */
    const spoken = (x) => { const about = words.filter((w) => w.author === this.names[x.author] && this.back(w).includes(x)); return about.length ? about.some((w) => w.touches.includes(note)) : null; };
    this.later({ i: to.i, facts, drafts: new Map() }, [], (model, keys) => {
      const its = (x) => x?.split('/')[0] === e.name, rules = [...this.rules.values()].filter((r) => r.author === this.names[0] && r.part === part && facts.has(`rule ${r.number}`)), away = (who) => words.some((w) => w.author === who && !facts.has(`said ${this.numbers.get(`${w.before}/0`)}`));
      // What the note itself follows or hangs from only says where it stands among the others.
      const ways = (verdicts, others) => {
        const here = [...this.edits.values()].filter((x) => x.part === part && verdicts.includes(model.verdict[keys.indexOf(`said ${x.acts[0]}`)]));
        return Object.entries({
          'by whoever asks for it': its(note),
          'by a later word': words.some((w) => (w.author === by ? spoken(e) !== false : others) && (w.before === e.name || (w.from === e.name && this.mayWrite(facts, w, `${w.from}/0`)))),
          'by its author\'s next edit': here.some((x) => (x.author === e.author ? spoken(e) !== false : others) && x.before === e.name),
          'by an edit that follows it or hangs from it': here.some((x) => `${x.name}/0` !== note && this.touches(x, note, facts) && [x.after, x.place?.[0]].some(its)),
          'by an edit that changes it or rests on it': here.some((x) => (spoken(x) !== false || this.touches(x, note, facts)) && [...x.needs, ...x.hides, ...x.erases, ...x.reverses.flat()].some(its)),
          'by a rule': rules.some((r) => !away(r.who) && r.known.some(its)),
        }).filter(([, named]) => named).map(([way]) => way);
      };
      const certain = ways(['accepted', 'waiting missing'], false);
      for (const way of certain) this.need(`that something is held back, which is named ${way}`, held, true), this.count(`edits held back and named ${way}`);
      if (certain.length) this.count('edits held back and noticed');
      if (!ways(['accepted', 'waiting missing', 'waiting noPermissionYet'], true).length) this.need('that nothing is called lacking which nothing here names, or which did nothing here', held, false), this.count('edits held back that nobody can or need notice');
    });
  }
  /** The names of all that stands in a note, directly or in something else there. */
  inside(note, part, facts) {
    return [...this.edits.values()].filter((e) => e.makes && e.part === part && facts.has(`said ${e.acts[0]}`) && `${e.name}/0` !== note && this.around(e.needs, part, facts).has(note)).flatMap((e) => e.acts.map((_, i) => `${e.name}/${i}`));
  }
  inNote(judge, items, part, note) { return { cell: items.map((x) => judge.cell(x)), page: judge.page(part, note) }; }
  needInNote(says, model, items, inside, facts) {
    const n = (x) => this.numbers.get(x), only = new Map(inside.map((x) => [`said ${n(x)}`, true])), unplaced = this.unplaced(only);
    this.need('what became of the things in one note', says.cell, items.map((x) => model.cell[n(x)] ?? 'unknown'));
    this.need('the page of one note', says.page, this.inOrder(inside.filter((x) => model.cell[n(x)] === 'present' && !unplaced.has(n(x))), only).map((k) => inside.find((x) => n(x) === k)));
  }
  /** Somebody goes on with a new device that has only one note. */
  beginAgain(d, from) {
    const notes = [...from.facts.values()].filter((f) => f.said).map((f) => [...this.edits.values()].find((e) => e.acts[0] === f.said.name)).filter((e) => e?.makes && !e.lock);
    if (from === d || !notes.length) return;
    const bytes = from.replica.give(this.names[d.i], `${this.pick.from(notes).name}/0`);
    d.replica = new this.Replica(this.keys[d.i].secret, this.document);
    d.facts = new Map(), d.drafts = new Map(), d.now = {}, d.queue = [];
    this.deliver(bytes, d);
    this.count('devices that began with one note');
  }
  /** A device begins again from a stored copy, new or old. */
  restore(d) {
    const { pick } = this;
    const fresh = { bytes: d.replica.pack(), facts: new Map(d.facts), drafts: new Map(d.drafts) }, from = d.saved.length && pick.odds(60) ? pick.from(d.saved) : fresh;
    d.replica = new this.Replica(this.keys[d.i].secret, this.document), d.replica.take(from.bytes);
    d.facts = new Map(from.facts), d.drafts = new Map(from.drafts), d.now = {}, d.queue = d.queue.filter((name) => d.replica.records.has(name));
    this.settle(d);
    this.count(from === fresh ? 'copies unpacked' : 'devices put back');
    // Whoever began the document goes on giving rights at once, without knowing what she had given before.
    if (d.i === 0 && from !== fresh) this.rule(d);
  }

  // Records that somebody signed, true or not, with letters for them. No honest software would write most of these.

  ghost() { return sha(this.pick.bytes(32)); }
  /** Mostly one that exists. If everything is about a few of them, more happens to each. */
  anyItem() {
    const items = [...this.edits.values()].flatMap((e) => e.acts.map((_, i) => `${e.name}/${i}`)).slice(0, this.few ? 4 : undefined);
    return items.length && !this.pick.odds(6) ? this.pick.from(items) : `${this.ghost()}/${this.pick(2)}`;
  }
  anyHead(me, part = this.pick.odds(70) ? PARTS[0] : PARTS[1]) {
    const { pick } = this, rules = [...this.rules], mine = rules.filter(([, r]) => r.who === me.name && r.part === part && r.right === 'write' && r.allow), permit = mine.length && pick.odds(75) ? pick.from(mine) : pick.odds(50) && rules.length ? pick.from(rules) : null;
    const under = permit && pick.odds(80) ? permit[1].turn : this.anyNumber();
    return { doc: pick.odds(8) ? sha('another document') : this.doc, author: me.name, part, permits: permit ? [permit[0]] : pick.odds(50) ? [this.ghost()] : [], under };
  }
  /** Mostly that of a rule, or beside it. */
  anyNumber() {
    const rules = [...this.rules.values()];
    return rules.length && this.pick.odds(80) ? Math.max(0, this.pick.from(rules).turn + this.pick.from([-1, 0, 0, 1])) : this.pick(25);
  }
  someRules(part) { return [...this.rules].filter(([, r]) => r.part === part).slice(-1).map(([name]) => name); }
  /** Signs it and writes it down. */
  sign(me, said) {
    const words = say(me, said);
    this.learn(words);
    return words;
  }
  anyEdit(me) {
    const { pick } = this, h = this.anyHead(me), edits = [...this.edits.values()], item = () => this.anyItem(), there = (test) => { const all = edits.filter((e) => e.part === h.part && test(e)); return all.length ? pick.from(all) : null; };
    const note = there((e) => e.lock === null && e.makes), n = pick.odds(50) ? 1 + pick(3) : 0, words = Array.from({ length: n }, () => pick.from(LETTERS));
    const tree = { seed: b64(pick.bytes(16)), letters: words.map((x) => x.codePointAt(0).toString(16).padStart(6, '0')).join('') };
    const alike = edits.filter((e) => e.lock && e.makes === n), copied = alike.length && pick.odds(15) && pick.from(alike), shallow = edits.filter((e) => e.depth < 4 && (e.part === h.part || pick.odds(10))).flatMap((e) => e.acts.map((_, i) => `${e.name}/${i}`)).slice(0, this.few ? 4 : undefined);
    const lock = n ? (copied?.lock ?? readTree(tree, n).lock) : null, target = item();
    if (n && !copied) this.knowLock(lock, words);
    const beside = note && there((e) => e.lock && same(e.needs, [`${note.name}/0`])), deletion = there((e) => e.hides.length), founder = me === this.keys[0];
    const said = {
      kind: 'edit', ...h, nonce: pick.odds(15) && edits.length ? pick.from(edits).nonce : b64(pick.bytes(16)), before: pick.odds(50) ? null : this.ghost(), count: pick(9), after: pick.odds(50) ? null : item(),
      heard: pick.odds(70) ? this.someRules(h.part) : pick.odds(50) ? [] : [this.ghost()], despite: pick.odds(50) ? null : this.anyNumber(), makes: n || (pick.odds(15) ? 1 : 0), lock,
      place: beside && pick.odds(80) ? [`${beside.name}/${pick(beside.makes)}`, pick.odds(30) ? 'above' : 'below'] : pick.odds(70) ? null : [item(), pick.from(['above', 'below'])],
      needs: n && note && pick.odds(60) ? [`${note.name}/0`] : pick.odds(60) && shallow.length ? pick.some(shallow, 2) : pick.odds(5) ? [`${this.ghost()}/0`] : [],
      hides: pick.odds(40) ? Array.from({ length: 1 + pick(2) }, item) : [], reverses: pick.odds(25) ? [deletion && pick.odds(80) ? [`${deletion.name}/0`, pick.from(deletion.hides)] : [item(), item()]] : [], erases: pick.odds(8) || (founder && pick.odds(30)) ? [beside && pick.odds(70) ? `${beside.name}/0` : item()] : [], undoes: null,
    };
    if (pick.odds(20)) (said.undoes = target), (said.hides = pick.odds(80) ? [target] : said.hides);
    const facts = [this.sign(me, said)];
    // The same letters at the same place once more, in an edit of its own.
    if (pick.odds(25)) facts.push(this.sign(me, { ...said, nonce: b64(pick.bytes(16)) }));
    return { facts, letters: n && pick.odds(80) ? [JSON.stringify({ edit: sha(JSON.stringify(said)), tree })] : [] };
  }
  anyRule(me) {
    const { pick } = this, { doc, author, part } = this.anyHead(me), rules = [...this.rules.values()], numbers = rules.filter((r) => r.author === me.name).map((r) => r.turn), turn = numbers.length && pick.odds(60) ? pick.from(numbers) : 1 + Math.max(0, ...rules.map((r) => r.turn));
    const rule = () => ({ kind: 'rule', doc, author, turn, who: pick.from(this.names), part, right: pick.from(RIGHTS), allow: pick.odds(60), past: pick.odds(50), known: pick.odds(40) ? Array.from({ length: 2 }, () => this.anyItem()) : [], before: this.someRules(part) }), first = rule();
    // Perhaps another one with the same number, about something else, saying the opposite, or nearly the same.
    return [first, ...(pick.odds(60) ? [pick.from([rule(), rule(), { ...first, allow: !first.allow }, { ...first, known: [this.anyItem()] }])] : [])].map((said) => this.sign(me, said));
  }
  /** A later word for anything, that says anything. */
  anyWord(me) {
    const { pick } = this, { doc, author, part, permits, under } = this.anyHead(me), all = [...this.edits.values()], own = all.filter((e) => this.names[e.author] === author), some = pick.odds(80) && own.length ? own : all;
    const before = some.length && !pick.odds(5) ? pick.from(some) : { name: this.ghost() }, other = pick.odds(40) ? before.before ?? null : pick.odds(50) || !all.length ? null : pick.from(all).name, from = other === before.name ? null : other;
    return this.sign(me, { kind: 'word', doc, author, part: before.part ?? part, permits: pick.odds(70) ? before.permits ?? permits : permits, under, before: before.name, from, touches: pick.odds(50) ? [] : [this.anyItem()] });
  }
  /** Honest people write such records too, as soon as they have the newer release. What one says beyond its head can look like something that this
      release knows, and is something else. */
  anyNewer(me) {
    const { pick } = this, tree = { seed: b64(pick.bytes(16)), letters: '000078' };
    const words = this.sign(me, { kind: 'edit 2', ...this.anyHead(me), ...pick.from([{ more: { any: pick(9) } }, { who: pick.from(this.names) }, { count: 99, nonce: b64(pick.bytes(16)), makes: 1, lock: readTree(tree, 1).lock }]) });
    return { facts: [words], letters: [JSON.stringify({ edit: sha(JSON.stringify(JSON.parse(words)[0])), tree })] };
  }

  // What Mallory does. She signs whatever she likes, and tells different people different things.

  cheat() {
    const { pick, mallory } = this, me = this.keys[mallory], kind = pick(100), facts = [], letters = [];
    const add = (more) => { facts.push(...more.facts), letters.push(...more.letters); };
    this.count('cheats');
    if (kind < (mallory === 0 ? 45 : 60)) add(this.anyEdit(me));
    else if (kind < 68) facts.push(...this.anyRule(me));
    else if (kind < 72) facts.push(this.anyWord(me));
    else if (kind < 80) add(this.anyNewer(pick.odds(50) ? me : pick.from(this.keys)));
    else if (kind < 84) {
      // What honest people did in another document of theirs, where they do other things than here.
      const [said] = JSON.parse(pick.from([...this.made.keys()])), more = said.kind === 'edit' ? { count: 50 + pick(50), nonce: b64(pick.bytes(16)) } : {};
      facts.push(this.sign(this.keys.find((k) => k.name === said.author), { ...said, doc: sha('another document'), ...more }));
    } else if (kind < 90) {
      const locked = [...this.edits.values()].filter((e) => e.lock);
      if (!locked.length) return;
      const e = pick.from(locked), n = pick.odds(80) ? e.makes : 1 + pick(4);
      letters.push(JSON.stringify({ edit: e.name, tree: { seed: b64(pick.bytes(16)), letters: '000078'.repeat(n) } }), JSON.stringify({ edit: this.ghost(), tree: { seed: b64(pick.bytes(16)), letters: '000078' } }));
    } else {
      // Nonsense, in one message with something genuine.
      const real = [...this.signed.values()].filter((words) => words.includes('"kind":"edit"'));
      if (!real.length) return;
      const one = pick.from(real), [said, signature] = JSON.parse(one), victim = this.names[(mallory + 1 + pick(this.people - 1)) % this.people], own = { ...said, author: me.name };
      facts.push(...[
        JSON.stringify([said, signature], null, 1), JSON.stringify([{ ...said, part: 'budget ' }, signature]), JSON.stringify([said, `${signature.slice(0, -1)}${signature.at(-1) === 'B' ? 'C' : 'B'}`]), say(me, { ...own, author: victim }),
        say(me, { ...own, extra: 1 }), say(me, { ...own, author: respelled(me.name) }), say(me, { ...own, count: -1 }), say(me, { ...own, makes: 2 ** 40 }), say(me, { ...own, needs: ['x'] }), say(me, { ...own, permits: null }), say(me, { kind: 'rule' }), say(me, null),
        say(me, { ...own, kind: 'edit 3', permits: null }), say(me, { ...own, kind: 'edit 3', part: 7 }), '[]', 'null', '17', '{"edit":1,"tree":2}', '{"draft":"x"}', '[[[', '['.repeat(5000), '"', '',
      ].filter(() => pick.odds(30)));
      facts.forEach((words) => this.nonsense.add(words));
      facts.splice(pick(facts.length + 1), 0, one);
    }
    // The same people are not always told the same.
    const some = () => this.names.filter(() => pick.odds(65));
    for (const texts of kind < 72 ? facts.map((words) => [words]) : [facts]) this.relay.push(this.sealed(pick.odds(4) ? sha('another document') : this.doc, [{ to: some(), facts: texts }, { to: some(), facts: letters }]));
    if (pick.odds(5)) this.relay.push(boxByHand(pick.from(this.names), this.doc, pick.from([Buffer.alloc(0), Buffer.from([0, 0]), Buffer.from([0, 0, 9, 9, 1, 2]), Buffer.from([255, 255, 255, 255, 1]), Buffer.from([0, 0, 0, 1, 120]), Buffer.from([0, 0, 0, 3, 1, 2, 3])])));
    if (pick.odds(60)) this.deliver(this.relay.at(-1), this.devices[mallory]);
  }

  /** Signs rules by Alice, and edits by anybody under the permission that they have. */
  scribe() {
    const { pick } = this, [alice] = this.keys, texts = [], permits = {};
    const sign = (me, said) => { texts.push(this.sign(me, said)); return sha(JSON.stringify(said)); };
    const rule = (who, where, right, allow, known = []) => sign(alice, { kind: 'rule', doc: this.doc, author: alice.name, turn: texts.length + 1, who: who.name, part: where, right, allow, past: pick.odds(50), known, before: [] });
    const edit = (me, where, more) => `${sign(me, {
      kind: 'edit', doc: this.doc, author: me.name, part: where, permits: me === alice ? [] : [permits[me.name + where]], under: 0, nonce: b64(pick.bytes(16)), before: null, count: 1, after: null, heard: [], despite: null,
      makes: 0, lock: null, place: null, needs: [], hides: [], reverses: [], erases: [], undoes: null, ...more,
    })}/0`;
    return { texts, permits, rule, edit };
  }
  /** Bob deletes a note, is thrown out and taken in again, while Carol goes on in the note. Chance decides each detail, also what is in which part. */
  goingOn() {
    const { pick } = this, [alice, bob, carol] = this.keys, { texts, permits, rule, edit } = this.scribe(), part = () => pick.from(PARTS);
    for (const who of [bob, carol]) for (const where of PARTS) permits[who.name + where] = rule(who, where, 'write', true), who === carol && pick.odds(70) && rule(carol, where, 'read', true);
    const note = edit(alice, PARTS[0], { makes: 1 }), other = edit(bob, part(), { makes: 1 }), gone = edit(bob, PARTS[0], { hides: [note], needs: pick.odds(50) ? [other] : [] });
    for (let k = 1 + pick(3); k > 0; k--) {
      const where = part(), some = (percent) => [other, gone].filter(() => pick.odds(percent));
      rule(bob, where, 'write', false, some(30));
      if (pick.odds(30)) rule(carol, part(), 'read', pick.odds(50));
      if (pick.odds(85)) rule(bob, where, 'write', true, some(90));
    }
    edit(carol, part(), { makes: 1, despite: pick.odds(60) ? texts.length : pick(texts.length), ...(pick.odds(75) ? { needs: [note] } : { reverses: [[pick.odds(50) ? gone : other, note]] }) });
    return texts;
  }
  /** Three people type everywhere in two notes, above and below anything that is there. */
  crowding() {
    const { pick } = this, people = this.keys.slice(0, 3), { texts, permits, rule, edit } = this.scribe(), [where] = PARTS, items = [];
    for (const who of people) permits[who.name + where] = rule(who, where, 'write', true);
    const notes = people.slice(1).map((who) => edit(who, where, { makes: 1 }));
    for (let k = 6 + pick(6); k > 0; k--) {
      const from = items.length && pick.odds(85) ? pick.from(items) : null, needs = from && pick.odds(92) ? from.needs : pick.some(notes, 2), makes = 1 + pick(4);
      const [edited] = edit(pick.from(people), where, { makes, needs, place: from && [from.name, pick.from(['above', 'below'])] }).split('/');
      for (let i = 0; i < makes; i++) items.push({ name: `${edited}/${i}`, needs });
    }
    return texts;
  }
  /** A heap of records by everybody, in any order and with some left out, all on one device. It holds more odd cases than anything that people do. */
  heap() {
    const { pick } = this, d = pick.from(this.devices), kind = pick(100), texts = kind < 35 ? this.goingOn() : kind < 55 ? this.crowding() : [];
    this.few = pick.odds(60), this.mallory = 0; // Whoever began the document cheats here as well.
    for (let k = texts.length ? 0 : 8 + pick(9); k > 0; k--) {
      const me = pick.from(this.keys), { facts, letters } = pick.odds(35) ? { facts: this.anyRule(pick.odds(90) ? this.keys[0] : me), letters: [] } : pick.odds(8) ? { facts: [this.anyWord(me)], letters: [] } : pick.odds(10) ? this.anyNewer(me) : this.anyEdit(me);
      texts.push(...facts, ...letters);
    }
    // Alice erases a letter by an act that rests on another one of hers. Later evidence could still undo that, so the letter stays on the device.
    const typed = [...this.edits.values()].filter((e) => e.lock);
    if (typed.length && pick.odds(50)) {
      const { texts: more, edit } = this.scribe(), [alice] = this.keys, { name, part } = pick.from(typed);
      edit(alice, part, { erases: [`${name}/0`], needs: [edit(alice, part, { makes: 1 })] }), texts.push(...more);
    }
    const mixed = texts.filter(() => pick.odds(97)).map((words) => [pick(1e9), words]).sort(([a], [b]) => a - b).map(([, words]) => words);
    this.deliver(this.sealed(this.doc, [{ to: [this.names[d.i]], facts: mixed }, { to: [], facts: [] }]), d);
    this.look(d);
    for (let k = 0; k < 3; k++) this.act(d);
    this.look(d), d.replica.tidy(), (d.tidied = true), (d.now = {}), this.look(d);
    this.count('heaps');
    return this.cases;
  }

  play() {
    const { pick } = this, [alice] = this.devices;
    for (const part of PARTS) for (let who = 1; who < this.people; who++) for (const right of RIGHTS)
      if (pick.odds(part === PARTS[0] ? 88 : 45)) this.did(alice, alice.replica.letIn(this.names[who], part, right, pick.odds(50)), () => [], () => {});
    for (const d of this.devices) if (d !== alice && pick.odds(90)) this.deliver(alice.replica.give(this.names[d.i]), d);
    for (let steps = 40 + pick(80); steps > 0; steps--) this.step();
    // In the end everybody asks everybody, twice, and looks once more.
    for (let round = 0; round < 2; round++) for (const a of this.devices) for (const b of this.devices) if (a !== b) this.deliver(a.replica.give(this.names[b.i]), b);
    // Then any two of them have the same evidence about what both may see (GO-9), whatever was lost before and whoever cheated.
    for (const a of this.devices) for (const b of this.devices) this.need('that nobody lacks what another one has', a.replica.digest(this.names[b.i]), b.replica.digest(this.names[a.i]));
    for (const d of this.devices) this.look(d), d.replica.tidy(), (d.tidied = true), (d.now = {}), this.look(d);
    return this.cases;
  }
}

/** Plays some groups on a library in a folder. Gives what happened how often, or throws where the two differ. */
export async function play(folder, first, many) {
  const [{ Replica, begin }, { sealed }] = await Promise.all(['replica.mjs', 'sealing.mjs'].map((file) => import(pathToFileURL(join(folder, file)))));
  const happened = {}, count = (what) => (happened[what] = (happened[what] ?? 0) + 1), cases = [];
  for (let seed = first; seed < first + many; seed++) {
    try {
      cases.push(...new Group({ Replica, begin, sealed }, seed, count).play());
      for (let k = 1; k <= HEAPS; k++) cases.push(...new Group({ Replica, begin, sealed }, seed + k * 1000003, count).heap());
    } catch (error) {
      error.message = `group ${seed}: ${error.message}`;
      throw error;
    }
  }
  const answers = await oracle(process.argv[2])(cases.map(({ check, ...rest }) => rest));
  answers.forEach((model, k) => (model.tooDeep ? count('too deep for the model') : (count('questions'), cases[k].check(model))));
  return happened;
}

// Four parts at a time. Each part is a process of its own.
const PARTS_AT_ONCE = 4;
function inParts(jobs, done) {
  const next = async () => {
    for (let job; (job = jobs.shift()); ) await new Promise((over) => fork(import.meta.filename, [process.argv[2]]).on('message', (answer) => done(job, answer)).on('exit', over).send(job));
  };
  return Promise.all(Array.from({ length: PARTS_AT_ONCE }, next));
}
/** Plays more and more groups until a careless version is noticed. */
async function untilNoticed(version, first, many) {
  return withCareless(version, async (folder) => {
    for (let from = first, some = 2; from < first + many; from += some, some = Math.min(2 * some, 40)) {
      const error = await play(folder, from, some).then(() => null, (e) => e);
      if (error) return { after: from + some - first, error: error.message };
    }
    return {};
  });
}
if (process.send) {
  process.on('message', async ({ from, many, version }) => {
    const work = version === undefined ? play(import.meta.dirname, from, many).then((happened) => ({ happened })) : untilNoticed(DECISIONS[version], from, many);
    process.send(await work.catch(({ stack }) => ({ wrong: stack })), () => process.exit());
  });
} else if (process.argv[3] !== 'careless') {
  const [first, many] = [process.argv[3] ?? 1, process.argv[4] ?? 150].map(Number), all = {}, each = Math.ceil(many / PARTS_AT_ONCE);
  await inParts(Array.from({ length: PARTS_AT_ONCE }, (_, k) => ({ from: first + k * each, many: each })), (_, { happened = {}, wrong }) => {
    for (const [what, n] of Object.entries(happened)) all[what] = (all[what] ?? 0) + n;
    if (wrong) console.log(wrong.split('\n').slice(0, 5).join('\n')), (process.exitCode = 1);
  });
  console.log(Object.entries(all).sort().map(([what, n]) => `${String(n).padStart(8)}  ${what}`).join('\n'));
} else {
  const [first, many] = process.argv.slice(4).map(Number);
  await inParts(DECISIONS.slice(first, first + many).map((_, k) => ({ version: first + k, from: 1, many: 400 })), ({ version }, { after, error, wrong }) => {
    console.log(`${after ? `noticed within ${String(after).padStart(3)} groups` : wrong ? 'CANNOT BE MADE' : 'NOT NOTICED'}  ${version} ${DECISIONS[version][0]}${wrong ? wrong.slice(0, 400) : ''}`);
    if (process.env.WHY) console.log(`    ${error?.slice(0, 300)}`);
    if (!after) process.exitCode = 1;
  });
}
