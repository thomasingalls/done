// Tiny offline observations, after authenticated decoding. No byte format.
// "local" means a known original transaction, never an arbitrary forwarded delta.
// This probe expands intervals per clock and retains full terms for comparison.
import { isDeepStrictEqual as same } from 'node:util';

export function observer(Y, decodeIdentityFrame) {
  const key = (id) => id.client + ':' + id.clock;
  const coordinate = (client, clock) => ({ client, clock });

  // Include all pre-state dependencies. Any same-frame references resolve only
  // inside this exact transaction. A production validator must still verify replay.
  function inspect(bytes) {
    const { structs, ds } = decodeIdentityFrame(bytes);
    const created = new Map(),
      edges = [];
    function cite(role, id) {
      if (id) edges.push({ role, slot: key(id) });
    }
    for (const s of structs) {
      if (!(s instanceof Y.Item) || s.content instanceof Y.ContentDeleted)
        throw Error('opaque source');
      for (let i = 0; i < s.length; i++) {
        const slot = key(coordinate(s.id.client, s.id.clock + i));
        if (created.has(slot)) throw Error('overlap');
        created.set(slot, created.size);
      }
      if (s.id.clock > 0) cite('prior', coordinate(s.id.client, s.id.clock - 1));
      cite('left', s.origin);
      cite('right', s.rightOrigin);
      if (s.parent instanceof Y.ID) cite('parent', s.parent);
    }
    for (const [client, ranges] of ds.clients)
      for (const { clock, len } of ranges)
        for (let i = 0; i < len; i++) cite('erase', coordinate(client, clock + i));
    return {
      created,
      external: edges.filter((e) => !created.has(e.slot)),
      internal: edges.filter((e) => created.has(e.slot)),
    };
  }
  function capture(index, local) {
    const { created, external } = inspect(local.bytes);
    const dependencies = [];
    for (const edge of external) {
      const birth = index.get(edge.slot);
      if (!birth) return { kind: 'pending' };
      dependencies.push({ ...edge, birth });
    }
    const event = structuredClone({ local, dependencies });
    const next = new Map(index);
    for (const [slot, offset] of created) {
      const prior = index.get(slot);
      const birth = { event, offset };
      if (prior && !same(prior, birth)) return { kind: 'disputed' };
      next.set(slot, birth);
    }
    return { kind: 'ready', event, next };
  }
  // Compare before any Yjs apply. Recompute the footprint from source bytes.
  // Distinguish an unavailable predecessor from a witnessed disagreement.
  function check(index, proposal) {
    const rebuilt = capture(index, proposal.local);
    if (rebuilt.kind !== 'ready') return rebuilt.kind;
    return same(rebuilt.event, proposal) ? 'match' : 'disputed';
  }
  return { capture, check, inspect };
}
