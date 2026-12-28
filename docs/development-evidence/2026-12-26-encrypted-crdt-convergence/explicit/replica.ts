import { isDeepStrictEqual as same } from 'node:util';
import { Y, hasPendingUpdates } from '../../../../src/crdt/yjs';
import { inspect, remember, type Creation, type Original } from './original';

// Signature checking and membership are premises. A receipt authenticates these
// fields together. The publisher is independent of the claim inside the original.
export type Receipt = { publisher: string; position: number; source: Original };
export type Authority = { scope: string; members: string[]; grants: Map<number, string> };
type Verdict = 'admitted' | 'repeat' | 'disputed' | 'waiting-evidence' | 'waiting-position';
type Entry = { receipt: Receipt; verdict: Verdict };

function resolve(index: Map<string, Creation>, grants: Map<number, string>, event: Original) {
  const { made, required } = inspect(event.bytes);
  if (required.length !== event.references.length) return 'disputed';
  let missing = false;
  for (const [i, edge] of required.entries()) {
    const ref = event.references[i]!;
    if (ref.slot !== edge.slot || ref.role !== edge.role) return 'disputed';
    const target = index.get(edge.slot);
    if (!target) missing = true;
    else if (!same(target, ref.target)) return 'disputed';
  }
  for (const [slot, writer] of made) {
    if (grants.get(writer) !== event.publisher || index.has(slot)) return 'disputed';
  }
  return missing ? 'waiting-evidence' : made;
}

// Deliberately slow. Retain every original, try the whole prefix in a disposable
// document. Nothing enters a visible document or its pending queues on refusal.
export function view(sources: readonly Original[]) {
  const doc = new Y.Doc({ gc: false });
  try {
    for (const event of sources) Y.applyUpdate(doc, event.bytes);
    const text = doc.getText('body').toString();
    return { text, bytes: Y.encodeStateAsUpdate(doc), pending: hasPendingUpdates(doc) };
  } finally {
    doc.destroy();
  }
}

export class Replica {
  #authority: Authority;
  #streams = new Map<string, Map<number, Entry>>();
  #prefix = new Map<string, number>();
  #index = new Map<string, Creation>();
  #applied: Original[] = [];
  #local: Original[];
  #fork = false;

  constructor(authority: Authority, local: readonly Original[] = []) {
    this.#authority = structuredClone(authority);
    this.#local = structuredClone([...local]);
    for (const member of authority.members) {
      this.#streams.set(member, new Map());
      this.#prefix.set(member, 0);
    }
  }

  deliver(input: Receipt) {
    if (this.#fork) throw Error('signed fork');
    const receipt = structuredClone(input);
    const { publisher, position } = receipt;
    const stream = this.#streams.get(publisher);
    if (!stream || !Number.isSafeInteger(position) || position < 1) throw Error('bad receipt');
    const prior = stream.get(position);
    if (prior) {
      if (!same(prior.receipt, receipt)) {
        this.#fork = true;
        throw Error('signed fork');
      }
      return;
    }
    stream.set(position, { receipt, verdict: 'waiting-position' });
    // A grant can be shared by two restored copies. Always respect the
    // authenticated prefix, even if a later position arrived first.
    let advance;
    do {
      advance = false;
      for (const [actor, rows] of this.#streams) {
        const next = this.#prefix.get(actor)! + 1;
        const row = rows.get(next);
        if (!row || row.verdict === 'disputed') continue;
        row.verdict = this.#try(row.receipt);
        if (row.verdict === 'admitted' || row.verdict === 'repeat') {
          this.#prefix.set(actor, next);
          advance = true;
        }
      }
    } while (advance);
  }

  #try({ source, publisher }: Receipt): Verdict {
    if (source.publisher !== publisher || source.scope !== this.#authority.scope) return 'disputed';
    if (this.#applied.some((event) => same(event, source))) return 'repeat';
    let check: ReturnType<typeof resolve>;
    try {
      check = resolve(this.#index, this.#authority.grants, source);
      if (typeof check === 'string') return check;
      if (view([...this.#applied, source]).pending) return 'disputed';
    } catch {
      return 'disputed';
    }
    remember(this.#index, source, check.keys());
    this.#applied.push(source);
    return 'admitted';
  }

  // Include hidden state and the actual target of every admitted dependency.
  // Local writing is a separate observation, excluded from shared equality.
  shared() {
    return structuredClone({
      ...view(this.#applied),
      creations: [...this.#index].sort(([a], [b]) => a.localeCompare(b)),
      streams: [...this.#streams]
        .map(([publisher, rows]) => ({
          publisher,
          through: this.#prefix.get(publisher)!,
          rows: [...rows.values()].sort((a, b) => a.receipt.position - b.receipt.position),
        }))
        .sort((a, b) => a.publisher.localeCompare(b.publisher)),
      effects: this.#applied.length,
    });
  }

  localCopy() {
    return {
      ...view(this.#local),
      originals: structuredClone(this.#local),
      shared: this.#local.map((source) => this.#applied.some((other) => same(source, other))),
    };
  }

  status(publisher: string, position: number) {
    return this.#streams.get(publisher)?.get(position)?.verdict;
  }
}
