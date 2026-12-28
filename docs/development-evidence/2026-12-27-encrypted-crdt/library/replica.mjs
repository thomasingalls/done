// One copy of a document on one person's device. What it holds is a set of records and of letters that were given for them. Whatever is asked of it
// follows from that set, and from nothing else.
import { hash, randomBytes } from 'node:crypto';
import { Judge, inTurn } from './judge.mjs';
import { EDITS, freshSeed, gather, letterAt, lettersOf, merge, plant, prune, root, spread, thin } from './locks.mjs';
import { box, placeBehind } from './order.mjs';
import { FULL, MOST, PLAIN, actsOf, read, vouched, weigh, write } from './records.mjs';
import { ROWS, readRows, writeRows } from './rows.mjs';
import { fromStore, opened, person, sealed, stored } from './sealing.mjs';

const chance = () => randomBytes(16).toString('base64url');
/** Whoever begins a document gives this to everybody they let in, by a path that they trust. */
export const begin = (founder) => ({ founder, nonce: chance() });
export const nameOf = (secret) => person(secret).name;

export class Replica {
  #me;
  #judge;
  records = new Map(); // Edits, later words, rules, and what a newer release wrote, by name.
  letters = new Map(); // For each edit, as much of its tree as is here.
  sittings = new Map(); // Those of which some seed is here, by their first edit: { edits, seed }.
  #now = new Map(); // For each part, the sitting that goes on in it. Never stored: whoever begins again from a stored copy begins a new one.
  #early = new Map(); // Trees for edits that are not here yet. Nobody can tell yet whether they are right.
  drafts = new Map(); // Writing that is not shared, by its lock, which nobody else has heard.

  constructor(secret, { founder, nonce }) {
    this.#me = person(secret);
    this.founder = founder;
    this.doc = hash('sha256', JSON.stringify([founder, nonce]), 'base64url');
  }
  get me() { return this.#me.name; }

  // What arrives.

  /** Takes a message, a reply, or a stored copy of one's own. Whatever is damaged, false or for somebody else changes nothing. Says whether it could be
      opened. If one's stored copy cannot, that is no reason to begin with an empty page. */
  take(bytes) {
    let own, facts;
    try {
      const all = Buffer.from(bytes);
      own = fromStore(this.doc, this.#me, all), facts = own ?? opened(this.doc, this.#me, all);
    } catch {
      // What cannot be read says nothing.
    }
    if (!facts) return false;
    for (const fact of facts) fact[0] === ROWS ? this.#takeRows(fact) : this.#tryToAdd(fact.toString(), own !== undefined);
    this.#changed();
    return true;
  }
  #tryToAdd(words, own) {
    try {
      this.#add(words, own);
    } catch {
      // One bad record does not keep out the others.
    }
  }
  #add(words, own) {
    const fact = JSON.parse(words);
    if (Array.isArray(fact)) this.#keep(read(words));
    else if (fact.draft && own) this.drafts.set(fact.draft, fact);
    else if (fact.word) this.#sow(this.#sitting(this.records.get(fact.word)), fact.seed);
    else if (fact.edit) this.#open(fact, words);
  }
  #takeRows(bytes) {
    try {
      for (const { edits, word, seed, signature } of readRows(bytes, this.doc)) {
        const row = vouched([...edits.map((e) => e.said), ...(word ? [word] : [])], signature).map((record) => this.#keep(record));
        // Each stands for those before it. Of two ways to a signature the shorter one is remembered.
        for (let i = row.length - 2; i >= 0; i--) {
          const way = weigh(row[i]) + (row[i + 1].way ?? 0);
          if (!row[i].signature && !(row[i].way <= way)) Object.assign(row[i], { next: row[i + 1], way });
        }
        edits.forEach(({ tree }, i) => tree && this.#open({ edit: row[i].name, tree }));
        this.#sow(row.slice(0, edits.length), seed);
      }
    } catch {
      // Whatever came before is good.
    }
  }
  /** Gives the record, or what was here of it. */
  #keep(record) {
    // What was made for another document is none of this one's business, whoever brings it here.
    if (record.doc !== this.doc) return record;
    const { name, signature, words } = record, here = this.records.get(name), early = this.#early.get(name) ?? [];
    if (here) return signature ? Object.assign(here, { signature, words }) : here;
    this.records.set(name, record);
    this.#early.delete(name);
    for (const tree of early) this.#tryToAdd(tree);
    return record;
  }
  /** Letters are kept only if they are the ones that the author locked, for this very edit. */
  #open({ edit, tree }, words) {
    const { lock, makes } = this.records.get(edit) ?? {};
    if (makes === undefined) this.#early.set(edit, (this.#early.get(edit) ?? new Set()).add(words));
    else if (typeof tree !== 'string' && root(tree, makes) === lock) this.letters.set(edit, this.letters.has(edit) ? merge(this.letters.get(edit), tree) : tree);
  }
  /** Keeps the seed of a sitting, as far as it gives seeds that are here already. So it is known to be right, and tells nothing new. */
  #sow(edits, seed) {
    const more = edits.length ? this.#thinned(edits, seed) : null, here = this.sittings.get(edits[0]?.name) ?? { edits: [], seed: null };
    if (more) this.sittings.set(edits[0].name, Object.assign(here, { edits: here.edits.length > edits.length ? here.edits : edits, seed: gather(here.seed, more) }));
  }
  /** Something is new. If it is the edit that a draft became, the draft is what opens it. */
  #changed() {
    this.#judge = undefined;
    for (const [lock, { tree }] of this.drafts) {
      const became = this.#all('edit').filter((r) => r.lock === lock && r.author === this.me);
      for (const { name } of became) this.#tryToAdd(JSON.stringify({ edit: name, tree }));
      if (became.length) this.drafts.delete(lock);
    }
  }

  // What can be asked. The judge has the rest: verdict, cell, credit, page, final, missing, lacking, caught, puzzled, may.

  #all(kind) { return [...this.records.values()].filter((r) => r.kind === kind); }
  get judge() { return (this.#judge ??= this.#judging([...this.records.values()])); }
  #judging(records) {
    const of = (kind) => records.filter((r) => r.kind === kind), acts = new Map(of('edit').flatMap(actsOf).map((a) => [a.name, a])), rules = new Map(of('rule').map((r) => [r.name, { ...r, known: new Set(r.known) }]));
    return new Judge({ founder: this.founder, acts, rules, words: of('word'), newer: records.filter((r) => r.newer).map((r) => ({ ...r, name: `${r.name}/0` })) });
  }
  #letter(item) {
    const { edit, number, makes } = this.judge.acts.get(item) ?? {};
    return this.letters.has(edit) ? letterAt(this.letters.get(edit), makes, number) : undefined;
  }
  /** The letter that an item shows. `null` if one is on view and is not here. An application has to leave a gap for it, or somebody could pass on "I do
      not agree" without the "not". `undefined` if there is nothing to show. */
  letter(item) {
    const { judge } = this;
    return judge.cell(item) === 'present' && judge.acts.get(item).lock ? (this.#letter(item) ?? null) : undefined;
  }
  /** One's own letters, whatever others decided about them, until one erases them oneself. Drafts are apart, in `drafts`. */
  mine() {
    const own = [...this.judge.acts.keys()].filter((item) => this.judge.isOwn(item, this.me));
    return new Map(own.map((item) => [item, this.#letter(item)]).filter(([, letter]) => letter !== undefined));
  }
  /** The names of all records about parts in which both hold a right. Two people have the same evidence there if their lists for each other are equal. */
  digest(you) {
    return [...this.records.values()].filter((r) => [this.me, you].every((who) => this.judge.mayIn(who, r.part))).map((r) => r.name).sort();
  }

  // What leaves the device.

  /** What is here of an edit's letters, with only those that `may` stay. Nothing if there are none. */
  #only(edit, may) {
    if (!this.letters.has(edit)) return;
    const tree = this.letters.get(edit), stay = lettersOf(tree, this.records.get(edit).makes).map((letter, i) => letter !== undefined && may(`${edit}/${i}`));
    return stay.some(Boolean) ? prune(tree, stay) : undefined;
  }
  /** May this letter go to those for whom `may` says so? None goes on before all that its writer had heard about who is in was heard here as well. */
  #releases(may) {
    const heard = new Map(), heardAll = (edit) => heard.get(edit) ?? heard.set(edit, this.judge.heardAll(this.records.get(edit))).get(edit);
    return (item) => heardAll(item.split('/')[0]) && may(item);
  }
  /** What is left of the seed of a sitting, if it may only give those of edits that are here in full, and of which every letter `may` stay. */
  #thinned(edits, seed, may = () => true) {
    const stays = (e, own) => e.lock === null || (own !== null && this.letters.get(e.name)?.seed === own && Array.from({ length: e.makes }, (_, i) => `${e.name}/${i}`).every(may));
    return thin(seed, spread(seed).map((own, i) => i < edits.length && stays(edits[i], own)));
  }
  #seedOf(edits, may) {
    const { seed } = this.sittings.get(edits[0]?.name) ?? {};
    return seed ? this.#thinned(edits, seed, may) : null;
  }
  /** The edits that a later word stands for, or none if they are not all here. */
  #sitting({ author, before, from } = {}) {
    const edits = [];
    for (let e = this.records.get(before); e?.author === author && edits.length < EDITS; e = this.records.get(e.before)) if (edits.unshift(e) && e.before === from) return edits;
    return [];
  }
  /** These edits and later words in as few rows as possible, each { edits, word } with a signature under the last. */
  #rows(records) {
    const all = records.toSorted((a, b) => (a.name < b.name ? -1 : 1)), edits = all.filter((r) => r.kind === 'edit'), words = new Map(), goesOn = new Map(), key = (r, name) => `${r.author} ${r.part} ${name}`;
    for (const w of all.filter((r) => r.kind === 'word').toReversed()) words.set(key(w, w.before), w);
    for (const e of edits.toReversed()) if (e.nonce === null && e.before) goesOn.set(key(e, e.before), e);
    // Whatever has no signature here is followed by what vouches for it. A row ends where a new sitting begins, where it is full, or at what is in another one.
    const next = (e) => (e.next?.kind === 'edit' ? e.next : goesOn.get(key(e, e.name))), vouches = (e) => e.signature !== undefined || words.has(key(e, e.name));
    const rows = [], done = new Set(), followed = new Set(edits.map(next));
    for (const first of edits.filter((e) => !followed.has(e)))
      for (let from = first; from && !done.has(from); ) {
        const row = [];
        let end = 0, full = 0;
        for (let e = from; e && (full += weigh(e)) <= FULL && !(end === row.length && done.has(e)); e = next(e)) if (row.push(e) && vouches(e)) end = row.length;
        row.splice(end);
        row.forEach((e) => done.add(e));
        const last = row.at(-1), word = words.get(key(last, last.name));
        rows.push({ edits: row, word }), done.add(word), (from = next(last));
      }
    for (const word of all.filter((r) => r.kind === 'word' && !done.has(r))) rows.push({ edits: [], word });
    // Whatever a row mentions comes before it, if it can. Then a few bytes are enough to say what is meant.
    const at = new Map(rows.flatMap((row) => row.edits.map((e) => [e.name, row]))), mentions = (e) => [e.before, ...[e.after, e.place?.[0], ...e.needs, ...e.hides, ...e.reverses.flat(), ...e.erases].map((n) => n?.split('/')[0])];
    return inTurn(rows, ({ edits, word }) => [...new Set([...edits.flatMap(mentions), word?.from].map((n) => at.get(n)))].filter(Boolean));
  }
  /** Rows as bytes. `open` says which letters of an edit go along, and `seed` which part of the seed of a sitting. */
  #inRows(rows, open, seed) {
    return writeRows(rows.map(({ edits, word }) => {
      const { author, part, signature } = word ?? edits.at(-1);
      return { author, part, edits: edits.map((e) => ({ said: e, name: e.name, tree: open(e.name) })), word, seed: edits.length ? seed(edits, word) : null, signature };
    }), this.doc);
  }
  /** One record for everybody who may have it now, with the letters that are on view. It is sealed when it is sent, not when it is written, so nobody
      who was removed in between can open it. Keep a stored copy before sending it. A device that begins again without what it had shared shares it anew,
      and if it has heard something else since, others see it twice. */
  message(name) {
    const { judge } = this, record = this.records.get(name), people = judge.peopleIn(record.part), onView = this.#releases((item) => judge.cell(item) === 'present'), along = [record];
    // If only the signature under a later one is here, those in between go along.
    while (!along.at(-1).signature) along.push(along.at(-1).next);
    const edits = along.filter((r) => r.kind === 'edit'), word = along.find((r) => r.kind === 'word'), said = edits.length || word ? this.#inRows([{ edits, word }], () => undefined, () => null) : record.words;
    const letters = edits.map((e) => ({ edit: e.name, tree: this.#only(e.name, onView) })).filter((x) => x.tree);
    // The seed goes with the later word. Until then others could guess what comes next.
    const seed = record.kind === 'word' ? this.#seedOf(this.#sitting(record), onView) : null;
    return sealed(this.doc, [{ to: people, facts: [said] }, { to: people.filter((who) => judge.may(who, record.part, 'read')), facts: [...letters, ...(seed ? [{ word: name, seed }] : [])].map((x) => JSON.stringify(x)) }]);
  }
  /** Everything here that this person may have, for them alone. It stands in order of its names, so it does not tell what was heard first here. With a
      `note` only what decides about that. */
  give(you, note) {
    const { judge } = this, known = [...this.records.values()].filter((r) => judge.mayKnow(you, r)), may = this.#releases((item) => judge.mayRead(you, item));
    const all = this.#rows(known.filter((r) => r.kind === 'edit' || r.kind === 'word')), whole = note ? this.#around(note, all, known) : new Set(all), rows = all.map((row) => (whole.has(row) ? row : { edits: [], word: row.word }));
    const texts = known.filter((r) => r.kind === 'rule' || r.newer).map((r) => r.words).sort();
    return sealed(this.doc, [{ to: [you], facts: [this.#inRows(rows, (edit) => this.#only(edit, may), (edits, word) => (word ? this.#seedOf(edits, may) : null)), ...texts] }, { to: [], facts: [] }]);
  }
  /** Those of these rows that go along whole with a note: each in which something touched it or what it rests on, whatever its later word says. Of every
      other sitting that word is enough. Where there is none the edits go along, because nobody could know otherwise that they do not matter. */
  #around(note, rows, known) {
    const { judge } = this, part = this.#partOf([note]), about = judge.about(part, note), others = known.filter((r) => r.kind !== 'edit');
    const whole = new Set(rows.filter(({ edits, word }) => !word || edits.some((e) => about.has(e.name))));
    // These can name edits in the middle of another sitting, or something that they deleted elsewhere. Without that, something would seem to be lacking to
    // whoever gets them. A cheat can name one thing after another, so after the second time everything goes along.
    for (let k = 0; k < 2; k++) {
      const lacking = this.#judging([...others, ...[...whole].flatMap((row) => row.edits)]).lacking(part, note), more = rows.filter((row) => !whole.has(row) && row.edits.some((e) => lacking.has(e.name)));
      if (!more.length) return whole;
      more.forEach((row) => whole.add(row));
    }
    return new Set(rows);
  }
  /** A copy of everything, which opens only for its owner. */
  pack() {
    const rows = this.#rows([...this.#all('edit'), ...this.#all('word')]), texts = [...this.records.values()].filter((r) => r.kind === 'rule' || r.newer).map((r) => r.words);
    const early = [...this.#early.values()].flatMap((all) => [...all]), drafts = [...this.drafts.values()].map((draft) => JSON.stringify(draft));
    return stored(this.doc, this.#me, [this.#inRows(rows, (edit) => this.letters.get(edit), (edits) => this.#seedOf(edits)), ...texts, ...early, ...drafts]);
  }
  /** Throws away the letters that nothing can bring back, except one's own that others erased. */
  tidy() {
    for (const name of this.letters.keys()) {
      const left = this.#only(name, (item) => !this.judge.isGone(item) || this.judge.isOwn(item, this.me));
      left ? this.letters.set(name, left) : this.letters.delete(name);
    }
    // Nor may the seed of a sitting tell what is gone. The one that goes on needs all of its seed, so it goes on no longer.
    this.#now.clear();
    for (const sitting of this.sittings.values()) sitting.seed = this.#thinned(sitting.edits, sitting.seed);
  }

  // What its owner does. Each gives back the name of the record that was written.

  #write(said) {
    const words = write(this.#me, said);
    this.#add(words);
    this.#changed();
    return hash('sha256', JSON.stringify(said), 'base64url');
  }
  /** The last edit that this person made in a part, on any device. */
  #before(part) {
    const mine = this.#all('edit').filter((r) => r.author === this.me && r.part === part);
    return mine.reduce((a, b) => (!a || b.count > a.count || (b.count === a.count && b.name > a.name) ? b : a), undefined);
  }
  /** The sitting that goes on in this part. A new one begins if this is full, or if this person has written on another device since. */
  #goOn(part, weight) {
    const now = this.#now.get(part), before = this.#before(part);
    if (now && (now.edits.at(-1) ?? now.before) === before && now.edits.reduce((n, e) => n + weigh(e), weight) <= FULL) return now;
    return this.#now.set(part, { edits: [], seed: freshSeed(), before }).get(part);
  }
  /** `waited` is for a draft that may be in a stored copy. If it is shared from two of these, both times it has to become the same edit. So chance does not
      come into it, and no sitting begins with it. */
  #edit(part, more, waited = false) {
    const { judge } = this, permit = judge.newestPermit(this.me, part, 'write'), before = this.#before(part), sitting = this.#goOn(part, weigh({ ...PLAIN, ...more })), begins = !sitting.edits.length;
    const name = this.#write({
      ...PLAIN, doc: this.doc, author: this.me, part, permits: permit ? [permit.name] : [], under: permit?.turn ?? 0, nonce: begins && !waited ? chance() : null,
      before: before?.name ?? null, count: (before?.count ?? 0) + 1, heard: judge.lastRules(part), ...more,
    });
    if (begins && waited) this.#now.delete(part);
    else sitting.edits.push(this.records.get(name)), this.sittings.set(sitting.edits[0].name, sitting);
    return name;
  }
  /** Ends every sitting, and signs one later word for each of one's own that has none, also for those that a crash cut off. An application does this when
      its owner pauses, and sends the words. There is none for a sitting that changed something which is not here, as on a device that has only one note. */
  rest() {
    const mine = [...this.#all('edit'), ...this.#all('word')].filter((r) => r.author === this.me), ended = this.#rows(mine).filter(({ word }) => !word).map(({ edits }) => {
      const { part, permits, under, name } = edits.at(-1);
      return { kind: 'word', doc: this.doc, author: this.me, part, permits, under, before: name, from: edits[0].before, touches: this.judge.touched(edits.map((e) => this.judge.acts.get(`${e.name}/0`))) };
    }).filter((said) => said.touches);
    this.#now.clear();
    return ended.map((said) => this.#write(said));
  }
  /** The part that these items are in. */
  #partOf(items) {
    const parts = new Set(items.map((item) => this.judge.acts.get(item)?.part));
    if (parts.size !== 1 || parts.has(undefined)) throw new Error('these are not here, or not in one part');
    return [...parts][0];
  }
  /** Where something new goes: behind an item in a note, or at its start. For a note it is the same among the notes of a part. If the item stands in
      something else that somebody put there, the new one goes behind that. What is typed in one note cannot go behind something in another. */
  #place(part, note, behind) {
    const all = this.judge.outline(part, note).filter((a) => this.judge.counts(a.name)), at = all.findIndex((a) => a.name === behind), inBox = (a) => box(a) === (note ?? '');
    if (behind && at < 0) throw new Error('there is nothing like that here');
    return placeBehind(all.slice(0, at + 1).findLast(inBox), all.filter(inBox), this.judge.acts);
  }
  #new(part, note, more, waited) { return this.#edit(part, { after: this.judge.last(part, note), despite: this.judge.highest(part), ...more }, waited); }
  addNote(part, behind = null) { return this.#new(part, null, { makes: 1, place: this.#place(part, null, behind) }); }
  /** Keeps writing on this device, for a note, until it is shared. */
  draft(note, behind, words, seed = freshSeed()) {
    const letters = [...words], place = this.#place(this.#partOf([note]), note, behind), tree = plant(letters, seed);
    if (letters.length > MOST) throw new Error(`one edit holds ${MOST} letters`);
    const lock = root(tree, letters.length);
    this.drafts.set(lock, { draft: lock, note, place, tree, makes: letters.length });
    return lock;
  }
  share(name, waited = true) {
    const { note, place, makes } = this.drafts.get(name);
    return this.#new(this.#partOf([note]), note, { makes, lock: name, place, needs: [note] }, waited);
  }
  type(note, behind, words) {
    const { seed, edits } = this.#goOn(this.#partOf([note]), weigh({ ...PLAIN, makes: words.length, needs: [note] }));
    return this.share(this.draft(note, behind, words, spread(seed)[edits.length]), false);
  }
  remove(items) { return this.#edit(this.#partOf(items), { hides: items }); }
  /** Reverses every deletion that still hides these items, for these items only. */
  bringBack(items) {
    const part = this.#partOf(items), permit = this.judge.newestPermit(this.me, part, 'write'), look = this.judge.newestPermit(this.me, part, 'read', true);
    const reverses = items.flatMap((item) => this.judge.hiding(item).map((d) => [d.name, item]));
    return this.#edit(part, { permits: [permit, look].filter(Boolean).map((r) => r.name), reverses, despite: this.judge.highest(part) });
  }
  /** For good. This counts only if the founder does it. Whoever else does it only throws away their own words. */
  erase(items) { return this.#edit(this.#partOf(items), { erases: items }); }

  #rule(who, part, right, allow, past, known) {
    if (this.me !== this.founder) throw new Error('only whoever began the document gives and ends rights');
    // The numbers grow by chance. So a founder's device that was put back to an old state does not give out one of them twice and look like a cheat, and
    // nobody can tell from a gap that there are rules about parts that they know nothing of.
    const turn = this.judge.lastTurn() + 1 + randomBytes(3).readUIntBE(0, 3);
    return this.#write({ kind: 'rule', doc: this.doc, author: this.me, turn, who, part, right, allow, past, known, before: this.judge.lastRules(part) });
  }
  /** `past`: whether a right to read includes what was deleted. `take`: earlier acts of theirs that this openly takes in. */
  letIn(who, part, right, past = false, take = []) { return this.#rule(who, part, right, true, past, take); }
  /** Ends a right to change a part, and honours all that this person did. Throws if some of that is known not to be here, as on a device that has only one
      note. What is not honoured is lost, so then the application has to say what to `keep`. */
  dismiss(who, part) { return this.#rule(who, part, 'write', false, false, this.#allBy(who, part)); }
  /** Ends it, and everything they did goes too, except what is in `keep`. */
  discard(who, part, keep = []) { return this.#rule(who, part, 'write', false, false, keep); }
  /** Ends a right to read a part. What they brought back while they had it stays if it is in `keep`. */
  shut(who, part, keep = this.#allBy(who, part)) { return this.#rule(who, part, 'read', false, false, keep); }
  #allBy(who, part) {
    if (!this.judge.hasAllBy(who, part)) throw new Error('not all that they did is here');
    return [...this.judge.acts.values()].filter((a) => a.author === who && a.part === part).map((a) => a.name);
  }
}
