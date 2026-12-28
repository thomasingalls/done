// The judge. It keeps its own record of which statements reached which device, and decides from that who is in. It uses nothing from
// keys.mjs and looks for the answer from the other end: a statement counts if there is an argument for it that never comes back to itself.
const who = (device) => device.slice(0, device.indexOf('/'));
const NEEDS = { add: 'device places', shut: 'device accepts lost', drop: 'place', admit: 'who level tree place to knew page', place: 'who tree place to knew', remove: 'who accepts', undo: 'what' };
const isComplete = (s) => (NEEDS[s.kind] ?? 'no such kind').split(' ').every((field) => field in s && s[field] !== undefined);

export class Judge {
  constructor(founder) {
    this.founder = founder;
    this.records = new Map();
  }
  reached(device, statement) {
    if (!this.records.has(device)) this.records.set(device, new Set());
    this.records.get(device).add(statement);
  }
  met(a, b, held) {
    const had = [a, b].map((d) => [...(this.records.get(d) ?? [])].filter((s) => !held.has(s.id)));
    for (const s of had[0]) this.reached(b, s);
    for (const s of had[1]) this.reached(a, s);
  }
  /** A device that was put back knows only what it knew then. */
  putBack(device, statements) {
    this.records.set(device, new Set(statements));
  }
  opinion(device) {
    return new Opinion([...(this.records.get(device) ?? [])], this.founder);
  }
}

class Opinion {
  constructor(list, founder) {
    this.record = new Set(list);
    this.signed = new Map(list.map((s) => [s.id, s]));
    this.list = list.filter(isComplete);
    this.named = new Map([['start', { id: 'start', kind: 'admit', who: founder, level: 0, knew: [] }], ...this.list.map((s) => [s.id, s])]);
    this.settled = new Map([['yes start', true]]);
    this.people = new Set([...this.named.values()].filter((a) => a.kind === 'admit' && this.unbroken(a)).map((a) => a.who));
  }
  upTo(statement, lasts = []) {
    return lasts.some((last) => {
      let s = this.signed.get(last);
      while (s && s !== statement) s = this.signed.get(s.before);
      return s === statement;
    });
  }
  permission(s) {
    const p = this.named.get(s.under);
    return p?.kind === 'admit' && p.who === who(s.by) ? p : null;
  }
  height(s) {
    return this.permission(s).level;
  }
  ownAct(s) {
    return s.kind === 'add' || s.kind === 'shut' || s.kind === 'drop';
  }
  goodbye(s) {
    return s.kind === 'remove' && s.who === who(s.by);
  }
  allowed(s) {
    if (this.ownAct(s)) return true;
    const permission = this.permission(s);
    if (!permission) return false;
    return this.goodbye(s) || (s.kind === 'admit' ? permission.level < s.level : permission.level !== Infinity);
  }
  overrides(later, removal) {
    return later.under === removal.under || this.height(later) < this.height(removal);
  }
  breaks(removal, admission) {
    if (removal.kind !== 'remove' || removal.who !== admission.who || !this.allowed(removal)) return false;
    if (!this.goodbye(removal) && this.height(removal) >= admission.level) return false;
    return !admission.knew.includes(removal.id) || !this.allowed(admission) || !this.overrides(admission, removal);
  }
  objections(s) {
    return this.list.filter((t) => {
      if (t === s) return false;
      if (t.kind === 'shut') return t.device === s.by && who(t.by) === who(s.by) && !this.upTo(s, t.accepts);
      if (this.ownAct(s) || this.goodbye(s)) return false;
      if (t.kind === 'undo') return t.what === s.id && s.kind === 'remove' && this.allowed(t) && this.overrides(t, s);
      return this.breaks(t, this.named.get(s.under)) && !this.upTo(s, t.accepts[s.by]);
    });
  }
  /** `sign` is 'yes' to ask whether it can be shown that `s` counts, and 'no' whether it can be shown that it does not. */
  shown(sign, s, path = []) {
    const question = `${sign} ${s.id}`;
    if (this.settled.has(question)) return true;
    if (s.id === 'start' || path.includes(question)) return false;
    const on = [...path, question], yes = sign === 'yes';
    const introductions = this.list.filter((t) => t.kind === 'add' && t.device === s.by && who(t.by) === who(s.by));
    const known = (is) => (s.by.endsWith('/0') ? is === 'yes' : introductions[is === 'yes' ? 'some' : 'every']((t) => this.shown(is, t, on)));
    const answer = yes
      ? this.allowed(s) && known('yes') && (this.ownAct(s) || this.shown('yes', this.named.get(s.under), on)) && this.objections(s).every((t) => this.shown('no', t, on))
      : !this.allowed(s) || known('no') || (!this.ownAct(s) && this.shown('no', this.named.get(s.under), on)) || this.objections(s).some((t) => this.shown('yes', t, on));
    if (answer) this.settled.set(question, true);
    return answer;
  }
  unbroken(admission) {
    return this.shown('yes', admission) && !this.list.some((r) => this.breaks(r, admission) && this.shown('yes', r));
  }
  /** Whether this record holds all that another does. */
  knowsAllOf(other) {
    return [...other.record].every((s) => this.record.has(s));
  }
  /** The admissions of somebody that stand. */
  permissionsOf(p) {
    return [...this.named.values()].filter((a) => a.kind === 'admit' && a.who === p && this.unbroken(a)).map((a) => a.id);
  }
  isShut(device) {
    return this.list.some((t) => t.kind === 'shut' && t.device === device && who(t.by) === who(device) && !this.shown('no', t));
  }
  /** Which of the hard cases this record holds. */
  taken() {
    const removals = this.list.filter((s) => s.kind === 'remove' && this.shown('yes', s));
    const admitter = removals.some((r) => this.list.some((a) => a.kind === 'admit' && a.level !== Infinity && this.breaks(r, a)));
    return { removals, admitter, phone: this.list.some((s) => s.kind === 'shut' && this.isShut(s.device)) };
  }
  devices() {
    const added = this.list.filter((t) => t.kind === 'add' && who(t.by) === who(t.device) && this.shown('yes', t)).map((t) => t.device);
    return new Set([...[...this.people].map((p) => `${p}/0`), ...added].filter((d) => this.people.has(who(d)) && !this.isShut(d)));
  }
  /** Whether a person may read a message, by one of their admissions and by those of everybody who stands behind it. */
  entitled(p, message) {
    return [...this.named.values()].some((admission) => {
      if (admission.kind !== 'admit' || admission.who !== p || !this.unbroken(admission)) return false;
      let a = admission;
      while (a.id !== 'start' && !(a.page ?? []).includes(message)) a = this.named.get(a.under);
      return a.id === 'start';
    });
  }
}
