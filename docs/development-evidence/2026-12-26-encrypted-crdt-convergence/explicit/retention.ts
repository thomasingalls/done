// Test-only equality labels. No format, key or service contract. These labels
// never leave this process. The comparison assumes distinct terms get distinct
// labels. The full reference remains independent and uses structural equality.
import { createHash } from 'node:crypto';
import { Y, hasPendingUpdates } from '../../../../src/crdt/yjs';
import { inspect, type Original } from './original';
import { Replica, type Authority, type Receipt } from './replica';

type Link = { role: string; slot: string; label: string; offset: number };
type Packet = Pick<Original, 'scope' | 'publisher' | 'occurrence' | 'bytes'> & { links: Link[] };
type Span = { writer: number; start: number; length: number };
type Entry = { label: string; span: Span | null };
export type Cut = {
  bytes: Uint8Array;
  through: Map<string, number>;
  streams: Map<string, { entries: Entry[]; forgotDelete: boolean }>;
};

function label(packet: Packet) {
  const links = packet.links.map((e) => [e.slot, e.role, e.label, e.offset]);
  return createHash('sha256')
    .update(
      JSON.stringify([
        packet.scope,
        packet.publisher,
        packet.occurrence,
        Buffer.from(packet.bytes).toString('base64'),
        links,
      ]),
    )
    .digest('hex');
}

// Capture uses the author's complete terms. The probe reader only gets this
// packet. It cannot consult those terms or an old row on a miss.
export function packet(source: Original): Packet {
  const memo = new Map<Original, string>();
  function identify(event: Original): string {
    const known = memo.get(event);
    if (known) return known;
    const value = label(encode(event));
    memo.set(event, value);
    return value;
  }
  function encode(s: Original): Packet {
    return {
      scope: s.scope,
      publisher: s.publisher,
      occurrence: s.occurrence,
      bytes: s.bytes.slice(),
      links: s.references.map(({ role, slot, target }) => ({
        role,
        slot,
        label: identify(target.source),
        offset: target.offset,
      })),
    };
  }
  return encode(source);
}

function span(made: Map<string, number>): Span | null {
  let run: Span | null = null;
  for (const [slot, writer] of made) {
    const clock = Number(slot.split(':')[1]);
    run ??= { writer, start: clock, length: 0 };
    if (writer !== run.writer || clock !== run.start + run.length)
      throw Error('outside single run trial');
    run.length++;
  }
  return run;
}

// The starting cut has already been checked, including all of its positions.
// Select the last N rows of each stream by signed position, never by arrival.
export function cut(auth: Authority, rows: Receipt[], keep: number): Cut {
  if (!(keep === Infinity || (Number.isSafeInteger(keep) && keep >= 0))) throw Error('window');
  const owner = new Replica(auth);
  for (const r of rows) owner.deliver(r);
  const state = owner.shared();
  if (state.pending) throw Error('pending cut');
  const result: Cut = { bytes: state.bytes, through: new Map(), streams: new Map() };
  for (const stream of state.streams) {
    const { publisher, through } = stream;
    if (through !== stream.rows.length) throw Error('incomplete cut');
    result.through.set(publisher, through);
    const entries: Entry[] = [];
    let forgotDelete = false;
    for (const { receipt } of stream.rows) {
      const run = span(inspect(receipt.source.bytes).made);
      if (receipt.position <= through - keep) {
        if (!run) forgotDelete = true;
      } else entries.push({ label: label(packet(receipt.source)), span: run });
    }
    result.streams.set(publisher, { entries, forgotDelete });
  }
  return result;
}

function clock(slot: string) {
  const [writer, n] = slot.split(':');
  return { writer: Number(writer), n: Number(n) };
}

function retained(c: Cut, slot: string) {
  const { writer, n } = clock(slot);
  for (const { entries } of c.streams.values())
    for (const entry of entries) {
      const run = entry.span;
      if (run && run.writer === writer && n >= run.start && n < run.start + run.length)
        return { label: entry.label, offset: n - run.start };
    }
  return undefined;
}

// A local copy cannot disappear on the strength of a position or a text match.
export function localStatus(c: Cut, item: Packet) {
  const stream = c.streams.get(item.publisher);
  if (!stream) throw Error('unknown publisher');
  const id = label(item);
  if (stream.entries.some((e) => e.label === id)) return 'shared';
  const { made } = inspect(item.bytes);
  const vector = Y.decodeStateVector(Y.encodeStateVectorFromUpdate(c.bytes));
  if (!made.size && stream.forgotDelete) return 'unresolved';
  for (const slot of made.keys()) {
    const { writer, n } = clock(slot);
    if (n < (vector.get(writer) ?? 0) && !retained(c, slot)) return 'unresolved';
  }
  return 'separate';
}

// Exactly one next proposal. Unknown retired evidence is neither free space
// nor proof of a dispute. A known mismatch still takes precedence.
export function probe(auth: Authority, c: Cut, publisher: string, position: number, item: Packet) {
  const through = c.through.get(publisher);
  if (through === undefined || item.scope !== auth.scope || item.publisher !== publisher)
    return 'disputed';
  if (position !== through + 1) return 'waiting-position';
  const local = localStatus(c, item);
  if (local === 'shared') return 'repeat';
  const { made, required } = inspect(item.bytes);
  if (required.length !== item.links.length) return 'disputed';
  const vector = Y.decodeStateVector(Y.encodeStateVectorFromUpdate(c.bytes));
  const occupied = (slot: string) => {
    const { writer, n } = clock(slot);
    return n < (vector.get(writer) ?? 0);
  };
  let unknown = local === 'unresolved';
  let missing = false;
  for (const [i, edge] of required.entries()) {
    const ref = item.links[i]!;
    if (edge.role !== ref.role || edge.slot !== ref.slot) return 'disputed';
    const target = retained(c, edge.slot);
    if (target) {
      if (target.label !== ref.label || target.offset !== ref.offset) return 'disputed';
    } else if (occupied(edge.slot)) unknown = true;
    else missing = true;
  }
  for (const [slot, writer] of made) {
    if (auth.grants.get(writer) !== publisher || retained(c, slot)) return 'disputed';
    if (occupied(slot)) unknown = true;
  }
  if (unknown) return 'unresolved';
  if (missing) return 'waiting-evidence';
  const doc = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(doc, c.bytes);
    Y.applyUpdate(doc, item.bytes);
    if (hasPendingUpdates(doc)) return 'disputed';
    return Y.encodeStateAsUpdate(doc);
  } finally {
    doc.destroy();
  }
}
