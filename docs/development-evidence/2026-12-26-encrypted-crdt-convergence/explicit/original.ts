import { Y, hasPendingUpdates } from '../../../../src/crdt/yjs';
import { decodeIdentityFrame } from '../../../../src/crdt/identityCoverage';

type Edge = { role: 'prior' | 'left' | 'right' | 'parent' | 'erase'; slot: string };
export type Creation = { source: Original; offset: number };
export type Original = {
  scope: string;
  publisher: string;
  occurrence: string;
  bytes: Uint8Array;
  references: (Edge & { target: Creation })[];
};

// The experimental unit is one original local transaction. No state updates, opaque
// tombstones or arbitrary forwarded structs are offered as a writer's new work.
export function inspect(bytes: Uint8Array) {
  const { structs, ds } = decodeIdentityFrame(bytes);
  const made = new Map<string, number>();
  const edges: Edge[] = [];
  function cite(role: Edge['role'], id: { client: number; clock: number } | null) {
    if (id) edges.push({ role, slot: id.client + ':' + id.clock });
  }
  for (const s of structs) {
    if (!(s instanceof Y.Item) || s.content instanceof Y.ContentDeleted) throw Error('opaque');
    const { client, clock } = s.id;
    for (let i = 0; i < s.length; i++) {
      const slot = client + ':' + (clock + i);
      if (made.has(slot)) throw Error('overlap');
      made.set(slot, client);
    }
    if (clock) cite('prior', { client, clock: clock - 1 });
    cite('left', s.origin);
    cite('right', s.rightOrigin);
    if (s.parent instanceof Y.ID) cite('parent', s.parent);
  }
  for (const [client, ranges] of ds.clients) {
    for (const { clock, len } of ranges) {
      for (let i = 0; i < len; i++) cite('erase', { client, clock: clock + i });
    }
  }
  // Internal anchors and deletions bind inside these exact bytes.
  return { made, required: edges.filter((e) => !made.has(e.slot)) };
}

export function remember(index: Map<string, Creation>, source: Original, slots: Iterable<string>) {
  let offset = 0;
  for (const slot of slots) index.set(slot, { source, offset: offset++ });
}

// Test authors know exactly which originals they saw. This array is private to
// the author. A reader receives only the submitted original and its references.
export function edit(
  base: readonly Original[],
  publisher: string,
  writer: number,
  occurrence: string,
  command: (doc: Y.Doc) => void,
  scope = 'generated',
): Original {
  const doc = new Y.Doc({ gc: false });
  try {
    const index = new Map<string, Creation>();
    for (const event of base) {
      if (event.scope !== scope) throw Error('mixed workspace');
      const { made } = inspect(event.bytes);
      for (const slot of made.keys()) if (index.has(slot)) throw Error('ambiguous author base');
      remember(index, event, made.keys());
      Y.applyUpdate(doc, event.bytes);
    }
    if (hasPendingUpdates(doc)) throw Error('incomplete author base');
    doc.clientID = writer;
    const frames: Uint8Array[] = [];
    doc.on('update', (bytes) => frames.push(bytes.slice()));
    doc.transact(() => command(doc));
    if (frames.length !== 1) throw Error('expected one original');
    const bytes = frames[0]!;
    const references = inspect(bytes).required.map((edge) => {
      const target = index.get(edge.slot);
      if (!target) throw Error('unobserved dependency');
      return { ...edge, target };
    });
    return structuredClone({ scope, publisher, occurrence, bytes, references });
  } finally {
    doc.destroy();
  }
}
