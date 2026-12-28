import { make, needs, compatible, type Atom, type Index, render, parents } from './graph';
import { Ledger, type Archive } from './replacement';
import { hash } from '../mailbox/facts';

export type Snapshot = ReturnType<Ledger['replace']>;
type Result = 'accepted' | 'denied' | 'pending';
export type Trial = {
  rows: { id: string; who: string; op: string[]; permit: boolean }[];
  expected: Result[];
};
export type Restart = {
  checked: { pin: Snapshot['pin']; policy: string };
  copy: { bundle: Snapshot['bundle']; denies: string[] };
};
export class Incremental {
  private all: Index = new Map();
  private ok: Index = new Map();
  private status = new Map<string, Result>();
  private children = new Map<string, Set<string>>();
  private denies = new Set<string>();
  private ledger: Ledger;
  checked = 0;
  constructor(
    archive: Archive = new Map(),
    private omit?: 'arrival' | 'withdrawal' | 'deep',
  ) {
    this.ledger = new Ledger(archive);
  }
  private update(root: string, cause: 'arrival' | 'withdrawal') {
    const dirty = new Set([root]);
    if (cause !== this.omit) {
      for (const id of dirty) {
        if (this.omit === 'deep' && id !== root) continue;
        for (const x of this.children.get(id) ?? []) dirty.add(x);
      }
    }
    // Recompute synchronously before publication. A dirty descendant may lose
    // all justification even if its own body and permission stayed the same.
    const queue: string[] = [];
    for (const id of dirty) {
      this.ok.delete(id);
      this.status.delete(id);
      if (this.all.has(id)) queue.push(id);
    }
    for (let at = 0; at < queue.length; at++) {
      const id = queue[at]!;
      if (this.status.has(id)) continue;
      this.checked++;
      const x = this.all.get(id)!,
        refs = needs(x);
      if (this.denies.has(id) || refs.some((r) => this.status.get(r) === 'denied'))
        this.status.set(id, 'denied');
      else if (!refs.every((r) => this.ok.has(r))) continue;
      else if (!compatible(x, this.ok)) this.status.set(id, 'denied');
      else {
        this.status.set(id, 'accepted');
        this.ok.set(id, x);
      }
      for (const c of this.children.get(id) ?? []) if (dirty.has(c)) queue.push(c);
    }
    for (const id of dirty)
      if (this.all.has(id) && !this.status.has(id)) this.status.set(id, 'pending');
  }
  private install(x: Atom) {
    if (this.all.has(x.id)) return;
    this.all.set(x.id, x);
    for (const target of needs(x)) {
      const list = this.children.get(target) ?? new Set();
      list.add(x.id);
      this.children.set(target, list);
    }
    this.update(x.id, 'arrival');
  }
  receive(atom: Atom, pos: number) {
    const item = make(atom.who, atom.stamp, atom.op);
    if (item.id !== atom.id) throw Error('binding');
    const verdict = this.ledger.ingest({ who: item.who, pos, atom: item });
    this.install(item);
    return verdict;
  }
  permission(id: string, allow: boolean) {
    if (this.denies.has(id) === !allow) return;
    if (allow) this.denies.delete(id);
    else this.denies.add(id);
    this.update(id, 'withdrawal');
  }
  replace(): Restart {
    const { pin, bundle } = this.ledger.replace(),
      denies = [...this.denies].sort();
    return { checked: { pin, policy: hash([pin, denies]) }, copy: { bundle, denies } };
  }
  static reopen(archive: Archive, r: Restart) {
    const { checked, copy } = r;
    if (hash([checked.pin, copy.denies]) !== checked.policy) throw Error('stale permission');
    const next = new Incremental(archive);
    next.ledger = Ledger.reopen(checked.pin, copy.bundle, archive);
    next.denies = new Set(copy.denies);
    for (const x of next.ledger.commands()) next.install(x);
    return next;
  }
  observe() {
    const no = new Set<string>(),
      waiting = new Set<string>();
    for (const [id, value] of this.status) {
      if (value === 'denied') no.add(id);
      if (value === 'pending') waiting.add(id);
    }
    return { ok: structuredClone(this.ok), no, waiting };
  }
  trial(): Trial {
    const rows = [...this.all.values()].map(({ id, who, op }) => ({
      id,
      who,
      op: [...op],
      permit: !this.denies.has(id),
    }));
    return { rows, expected: rows.map((r) => this.status.get(r.id)!) };
  }
  display() {
    return { text: render(this.ok), links: parents(this.ok) };
  }
}
