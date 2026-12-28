// What counts. Every answer follows from the acts, the rules and the unreadable records alone, whatever order they came in.
// These are the questions of ../lean/Words.lean, and the answers of ../lean/Model.lean, which is proved to keep 110 requirements.
import { inOrder } from './order.mjs';
import { FULL } from './records.mjs';

const newest = (rules) => rules.reduce((a, b) => (!a || b.turn > a.turn || (b.turn === a.turn && b.name > a.name) ? b : a), undefined);
const lifts = (act) => act.reverses.map(([hiding]) => hiding), returns = (act) => act.reverses.map(([, item]) => item);
const covers = (act) => [...act.hides, ...lifts(act), ...act.erases];
/** The items that an act does something to, and what it stands in. */
const touches = (act) => [...act.needs, ...act.hides, ...returns(act), ...act.erases];
/** All that an act is about. */
const named = (act) => [...touches(act), ...lifts(act)];
/** Each thing after those that `first` gives for it, except where some go round in a circle. A cheat can make a chain of any length, so this does not
    call itself. */
export function inTurn(things, first) {
  const seen = new Set(), done = new Set();
  for (const thing of things)
    for (const todo = [thing]; todo.length; ) {
      const now = todo.pop();
      if (seen.has(now)) done.add(now);
      else seen.add(now), todo.push(now), first(now).forEach((x) => seen.has(x) || todo.push(x));
    }
  return [...done];
}

export class Judge {
  #verdicts = new Map();
  #before = new Map();
  #valid;
  #concern;
  #mentions = new Map();
  /** All that is here about one document. `acts` and `rules` are Maps from their names, `words` are later words, and `newer` the records that this
      release cannot read. */
  constructor({ founder, acts, rules, words, newer }) {
    Object.assign(this, { founder, acts, rules, words, newer });
    // Only whoever began the document can make a rule.
    this.#valid = [...rules.values()].filter((r) => r.author === founder), this.#concern = Map.groupBy(this.#valid, (r) => r.part);
    for (const act of acts.values()) for (const n of new Set(touches(act))) this.#mentions.has(n) ? this.#mentions.get(n).push(act) : this.#mentions.set(n, [act]);
    for (const act of inTurn(acts.values(), (a) => a.needs.map((n) => acts.get(n)).filter(Boolean))) this.#verdicts.set(act.name, this.#judge(act));
  }
  #about(part) { return this.#concern.get(part) ?? []; }
  #naming(item) { return this.#mentions.get(item) ?? []; }

  // Who may do what. `act` is the one it is asked for, or nothing, which asks what they may do from now on.
  #rules(who, part, right) { return this.#about(part).filter((r) => r.who === who && r.right === right); }
  /** The permissions that somebody was given and that cover this act: those it was made under, and those that openly take it in. */
  #given(who, part, right, act) { return this.#rules(who, part, right).filter((r) => r.allow && (!act || act.permits.includes(r.name) || r.known.has(act.name))); }
  #granted(who, part, right, act) { return who === this.founder || this.#given(who, part, right, act).length > 0; }
  /** Those of them that last: every refusal that is no older still honours the act. */
  #lasting(who, part, right, act) {
    const against = this.#rules(who, part, right).filter((r) => !r.allow && !(act && r.known.has(act.name)));
    return this.#given(who, part, right, act).filter((r) => against.every((d) => d.turn < r.turn));
  }
  may(who, part, right, act) { return who === this.founder || this.#lasting(who, part, right, act).length > 0; }
  mayRecall(who, part, act) { return who === this.founder || this.#lasting(who, part, 'read', act).some((r) => r.past); }
  /** Refused by a rule that does not list the act. If it was made under a permission that is not here, that has to be older than the refusal. */
  #barred(act) {
    const { author, part } = act;
    return this.#rules(author, part, 'write').some((d) => !d.allow && !d.known.has(act.name) && (this.#granted(author, part, 'write', act) || act.under <= d.turn));
  }
  /** The rules put an end to it. */
  #ends(act) { return this.#barred(act) && !this.may(act.author, act.part, 'write', act); }
  mayIn(who, part) { return this.may(who, part, 'read') || this.may(who, part, 'write'); }
  /** Everybody with a right in this part. */
  peopleIn(part) { return [...new Set([this.founder, ...this.#about(part).map((r) => r.who)])].filter((who) => this.mayIn(who, part)); }

  // Acts.
  #wellMade(act) { return (act.undoes === null || (act.hides.length === 1 && act.hides[0] === act.undoes)) && (!act.erases.length || act.author === this.founder); }
  /** It reaches into another part, or claims to undo somebody else's work. */
  #crosses(act) {
    const undone = this.acts.get(act.undoes);
    return covers(act).some((n) => (this.acts.get(n)?.part ?? act.part) !== act.part) || (undone !== undefined && undone.author !== act.author);
  }
  /** It brings back what somebody else deleted, and its author may not read what was deleted there. */
  #peeks(act) { return lifts(act).some((n) => (this.acts.get(n)?.author ?? act.author) !== act.author) && !this.mayRecall(act.author, act.part, act); }
  #judge(act) {
    const said = act.needs.map((n) => this.#verdicts.get(n));
    if (!this.#wellMade(act)) return 'refused malformed';
    if (this.#crosses(act)) return 'refused falseClaim';
    if (this.#ends(act)) return 'refused notAllowed';
    if (said.some((v) => v?.startsWith('refused'))) return 'refused restsOnRefused';
    if (!this.#granted(act.author, act.part, 'write', act) || this.#peeks(act)) return 'waiting noPermissionYet';
    return covers(act).every((n) => this.acts.has(n)) && said.every((v) => v === 'accepted') ? 'accepted' : 'waiting missing';
  }
  /** 'accepted', or 'refused' or 'waiting' and why. Nothing for an act that is not here. */
  verdict(name) { return this.#verdicts.get(name); }
  counts(name) { return this.verdict(name) === 'accepted'; }
  refuses(name) { return this.verdict(name)?.startsWith('refused') ?? false; }
  /** No later evidence can change the verdict. */
  final(name) {
    const act = this.acts.get(name);
    if (!act) return false;
    return !this.#wellMade(act) || this.#crosses(act) || (act.author === this.founder && !act.needs.length && covers(act).every((n) => this.acts.has(n)));
  }

  // Items.
  /** What the rules allowed before those with a higher number were made. */
  #upTo(turn) {
    if (!this.#before.has(turn)) {
      const rules = new Map(this.#valid.filter((r) => r.turn <= turn).map((r) => [r.name, r]));
      this.#before.set(turn, new Judge({ founder: this.founder, acts: new Map(), rules, words: [], newer: [] }));
    }
    return this.#before.get(turn);
  }
  /** Something counts now. Did the rules up to a number refuse it, or anything that it rests on? */
  #wasRefused(act, turn) {
    const all = new Set([act]);
    for (const { needs } of all) for (const n of needs) all.add(this.acts.get(n));
    return [...all].some((a) => this.#upTo(turn).#ends(a));
  }
  /** The deletions that hide an item. They count, and nobody has reversed them for it. Nor has anybody typed in it, or brought it back, and gone on past
      them: by the rules up to a number that such an act states, the deletion was refused and the author of the act could read there. */
  hiding(item) {
    const counting = this.#naming(item).filter((a) => this.counts(a.name)), part = this.acts.get(item)?.part;
    const goingOn = counting.filter((a) => a.part === part && a.despite !== null && (a.needs.includes(item) || returns(a).includes(item)));
    const furthest = goingOn.reduce((n, a) => Math.max(n, a.despite), -1);
    // Also the numbers of rules about other parts, because a deletion can rest on something there.
    const turns = goingOn.length ? [...new Set(this.#valid.map((r) => r.turn))].filter((t) => t <= furthest) : [];
    const isPast = (d) => turns.some((t) => this.#wasRefused(d, t) && goingOn.some((a) => t <= a.despite && this.#upTo(t).may(a.author, part, 'read')));
    return counting.filter((d) => d.hides.includes(item) && !counting.some((a) => a.reverses.some(([hiding, back]) => hiding === d.name && back === item)) && !isPast(d));
  }
  #isErased(item) { return this.#naming(item).some((a) => a.erases.includes(item) && this.counts(a.name)); }
  cell(item) {
    if (!this.acts.get(item)?.makes) return 'unknown';
    if (this.refuses(item)) return 'excluded';
    if (!this.counts(item)) return 'waiting';
    return this.#isErased(item) ? 'erased' : this.hiding(item).length ? 'hidden' : 'present';
  }
  /** Who an item is credited to. */
  credit(item) { return this.acts.get(item)?.makes && this.counts(item) ? this.acts.get(item).author : null; }
  /** Every item in a part whose place is known, in order, whatever became of it. Or all that stands in one note, wherever that may stand. */
  outline(part, note) { return inOrder(note ? this.#touching(part, note).items : [...this.acts.values()].filter((a) => a.part === part && a.makes)); }
  /** Those of them that are on view. One that hangs from something that is not here is on view, and comes in once that has arrived. */
  page(part, note) { return this.outline(part, note).map((a) => a.name).filter((n) => this.cell(n) === 'present'); }

  // What is known to be missing or wrong.
  #heeds(act) { return this.may(act.author, act.part, 'write', act) && !this.refuses(act.name); }
  /** Permissions that are not here, cited by somebody who may write there by another one. Anybody else could cite anything. */
  #awaited(records) { return records.filter((x) => x.permits.some((p) => !this.rules.has(p)) && this.may(x.author, x.part, 'write') && !this.refuses(x.name)).flatMap((x) => x.permits); }
  /** The acts and rules that something here mentions, and that have not arrived. Nobody without a right can put anything on this list. */
  missing() {
    const heeded = [...this.acts.values()].filter((a) => this.#heeds(a)), edits = [...heeded.map((a) => a.before), ...this.words.filter((w) => this.stands(w)).flatMap((w) => this.#namedIn(w))];
    const acts = [...edits.map((e) => e && `${e}/0`), ...heeded.flatMap((a) => [a.after, a.place?.[0], ...named(a)]), ...this.#valid.flatMap((r) => [...r.known])].filter((n) => n && !this.acts.has(n));
    const rules = [...heeded.flatMap((a) => [...a.heard, ...a.permits]), ...this.#awaited([...this.acts.values(), ...this.words]), ...this.#valid.flatMap((r) => r.before)].filter((n) => !this.rules.has(n));
    return new Set([...acts, ...rules]);
  }
  /** They made two statements about permission under one number. */
  caught(who) {
    const turns = [...this.rules.values()].filter((r) => r.author === who).map((r) => r.turn);
    return new Set(turns).size < turns.length;
  }
  /** Something in this part was written by a newer release, by somebody who was allowed to, and nothing here refuses it. */
  puzzled(part) {
    return this.newer.some((e) => e.part === part && this.#granted(e.author, part, 'write') && (this.may(e.author, part, 'write', e) || !this.#barred(e)));
  }

  // One note without the rest.
  /** All that stands in a note, and the acts in this part that touch it or any of that. */
  #touching(part, note) {
    const names = new Set([note]), items = [], acts = new Set();
    for (const name of names)
      for (const act of this.#naming(name)) {
        if (act.part !== part) continue;
        acts.add(act);
        if (act.makes && act.needs.includes(name) && !names.has(act.name)) names.add(act.name), items.push(act);
      }
    return { items, acts: [...acts] };
  }
  /** What decides about a note: itself, those acts, and all that any of them rests on. */
  #deciding(part, note) {
    const acts = new Set([this.acts.get(note), ...this.#touching(part, note).acts].filter(Boolean));
    for (const { needs } of acts) for (const n of needs) if (this.acts.has(n)) acts.add(this.acts.get(n));
    return [...acts];
  }
  /** The edits without which nobody can say what a note shows: those that decide, and whatever these cover, because one that says something false about that
      is refused. */
  about(part, note) {
    const acts = this.#deciding(part, note);
    return new Set([...acts, ...acts.flatMap(covers).map((n) => this.acts.get(n)).filter(Boolean)].map((a) => a.edit));
  }
  /** The notes that these acts touch, and whatever those stand in. A note is an item without a lock, or one that something stands in. Nothing if some of
      that is not here, because then nobody can say, or if it is more than a later word can hold. */
  touched(acts) {
    const mayBeItem = (n) => this.acts.get(n)?.makes !== 0, items = new Set(acts.flatMap((a) => [...touches(a), ...(a.makes ? [a.name] : [])]).filter(mayBeItem)), around = new Set(acts.flatMap((a) => a.needs));
    for (const item of items) for (const n of this.acts.get(item)?.needs ?? []) if (mayBeItem(n)) around.add(n), items.add(n);
    const notes = [...items].filter((item) => around.has(item) || !this.acts.get(item)?.lock).sort();
    return [...items].every((item) => this.acts.has(item)) && notes.length <= FULL ? notes : undefined;
  }
  /** May the author of this later word still speak of this edit? If they are out, only of what was honoured. */
  #speaksOf(word, edit) { return this.may(word.author, word.part, 'write', { name: `${edit}/0`, permits: word.permits }); }
  /** A later word counts if its author may still write, or if whoever ended that honours the last edit it stands for. */
  stands(word) { return this.#speaksOf(word, word.before); }
  #namedIn(word) { return [word.before, word.from].filter((edit) => edit && this.#speaksOf(word, edit)); }
  /** The edits in a part that their own author names, by a later edit or a later word, and that are not here: each as [author, edit]. */
  #untold(part) {
    const edits = [...this.acts.values()].filter((a) => a.part === part && a.number === 0 && this.#heeds(a));
    const all = [...edits.map((a) => [a.author, a.before]), ...this.words.filter((w) => w.part === part && this.stands(w)).flatMap((w) => this.#namedIn(w).map((edit) => [w.author, edit]))];
    return all.filter(([, edit]) => edit && !this.acts.has(`${edit}/0`));
  }
  /** Is all here that somebody did in a part, as far as their own records and the rules about them tell? */
  hasAllBy(who, part) { return !this.#untold(part).some(([author]) => author === who) && this.#about(part).every((r) => r.who !== who || [...r.known].every((n) => this.acts.has(n))); }
  /** The edits and rules that are not here and could change what a note shows. Whatever is here names what it changes, what it stands in, and the edit that
      its author wrote before. An edit does not matter if a later word of its author says that nothing in that sitting touched this note. While this is not
      empty, nothing about the note may be called complete. */
  lacking(part, note) {
    const words = this.words.filter((w) => w.part === part && this.stands(w)), here = (edit) => this.acts.get(`${edit}/0`), said = new Map(), key = (author, edit) => `${author} ${edit}`;
    // What a word says holds for each edit of its sitting. Which those are can be seen as far back as they are here. If two words differ, it may have touched it.
    for (const w of words) {
      const touched = w.touches.includes(note);
      for (let edit = w.before, n = 0; edit && edit !== w.from && n < 256; edit = here(edit)?.before, n++) said.set(key(w.author, edit), said.get(key(w.author, edit)) || touched);
    }
    const elsewhere = (author, edit) => said.get(key(author, edit)) === false, heeded = [...this.acts.values()].filter((a) => a.part === part && a.number === 0 && this.#heeds(a));
    const deciding = this.#deciding(part, note).filter((a) => this.#heeds(a)), there = this.#touching(part, note).acts.filter((a) => this.#heeds(a));
    // Somebody deleted a letter that is not here. It may have stood in this note, unless they say that they did nothing there.
    const changes = [...deciding, ...heeded.filter((a) => !elsewhere(a.author, a.edit))].flatMap(named);
    // A rule can name an edit that nothing else here names. If there are sittings of that person that are not here, it may be in one of those, and nobody can tell.
    const away = new Set(words.filter((w) => !here(w.before)).map((w) => w.author)), honoured = this.#about(part).filter((r) => !away.has(r.who)).flatMap((r) => [...r.known]);
    const items = [note, ...there.flatMap((a) => [a.after, a.place?.[0]]), ...changes, ...honoured].filter((n) => n && !this.acts.has(n));
    const parts = new Set([part, ...deciding.map((a) => a.part)]), heard = [...heeded, ...deciding].flatMap((a) => [...a.heard, ...a.permits]);
    const rules = [...heard, ...this.#awaited([...this.acts.values(), ...this.words].filter((x) => x.part === part)), ...[...parts].flatMap((p) => this.#about(p)).flatMap((r) => r.before)].filter((n) => !this.rules.has(n));
    return new Set([...this.#untold(part).filter((x) => !elsewhere(...x)).map(([, edit]) => edit), ...items.map((n) => n.split('/')[0]), ...rules]);
  }

  // What may go, and to whom.
  /** The founder erased it, by an act that rests on nothing. No later evidence undoes that. */
  isGone(item) {
    return this.#naming(item).some((a) => a.erases.includes(item) && !a.needs.length && a.undoes === null && this.counts(a.name));
  }
  /** One's own words, unless one erased them oneself. */
  isOwn(item, who) { return this.acts.get(item)?.author === who && !this.#naming(item).some((a) => a.author === who && a.erases.includes(item)); }
  /** May somebody be told of this record? Whoever has a right in its part, and anybody who is named in a rule. */
  mayKnow(who, record) { return this.mayIn(who, record.part) || record.who === who; }
  /** May they be given the content of this item? */
  mayRead(who, item) {
    const { part } = this.acts.get(item), cell = this.cell(item);
    return this.may(who, part, 'read') && (cell === 'present' || (cell === 'hidden' && this.mayRecall(who, part)));
  }
  /** Everything that the writer of this edit had heard about who is in was heard here too. */
  heardAll(edit) {
    const seen = new Set(edit.heard);
    for (const name of seen) {
      if (!this.rules.has(name)) return false;
      for (const n of this.rules.get(name).before) seen.add(n);
    }
    return true;
  }

  // What a new edit or rule has to say.
  /** The rules about this part that no other one names as before it. */
  lastRules(part) {
    const rules = this.#about(part), older = new Set(rules.flatMap((r) => r.before));
    return rules.map((r) => r.name).filter((n) => !older.has(n)).sort();
  }
  highest(part) { return newest(this.#about(part))?.turn ?? null; }
  /** The highest number of any rule, in whichever part. */
  lastTurn() { return newest(this.#valid)?.turn ?? 0; }
  newestPermit(who, part, right, past = false) { return newest(this.#rules(who, part, right).filter((r) => r.allow && (!past || r.past))); }
  /** An act that touched this note, or one that made a note if there is none. It counts, and no other of them follows its edit. If there are several, any
      will do, but always the same. */
  last(part, note) {
    const some = note ? [this.acts.get(note), ...this.#touching(part, note).acts] : [...this.acts.values()].filter((a) => a.part === part && a.makes && !a.needs.length);
    const all = some.filter((a) => this.counts(a.name)), followed = new Set(all.flatMap((a) => [a.after, ...a.needs, ...covers(a)]).map((n) => n?.split('/')[0]));
    const [end] = [...new Set(all.map((a) => a.edit))].filter((edit) => !followed.has(edit)).sort().slice(-1);
    return end ? `${end}/0` : null;
  }
}
