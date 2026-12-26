// Which received updates can touch writing that two devices disagree about?
// Pure and deliberately exhaustive: one entry per clock. A reference for small
// generated cases, never a proposal for deep history. `lib` supplies the
// application's own decoder and overlap comparison.
const key = (client, clock) => client + ':' + clock;

/** kept: raw frames this device already holds. incoming: [{ publisher, position, updates }],
 * complete up to one service cut. Two marks describe evidence that is compared and never admitted
 * here. `reference`: a device handoff or this device's own stream. `own`: written under this
 * device's credential. hidden: ids in this device's own writing that it has not offered. One found
 * identically in evidence marked `own` was offered after all, by an earlier life of this copy.
 * settled: ids that every honest device had before it could read anything else. A later
 * contradictory claim to one of those cannot change what honest edits mean by it, so only its
 * own stream stops. An admitted snapshot does NOT meet that condition. See settled.mjs.
 * omit: remove one rule, for negative controls only.
 * Returns the disputed ids and, per publisher, the last position that may be admitted. */
export function weigh(lib, kept, incoming, { hidden = new Set(), settled = new Set(), omit } = {}) {
  const { Y, decode, overlap } = lib;
  const claims = new Map();
  const local = new Set();
  const read = (bytes, update) => {
    const frame = decode(bytes);
    for (const struct of frame.structs) {
      if (struct instanceof Y.Skip) continue;
      for (let i = 0; i < struct.length; i++) {
        const id = key(struct.id.client, struct.id.clock + i);
        if (!claims.has(id)) claims.set(id, []);
        claims.get(id).push({ frame, struct, clock: struct.id.clock + i, update });
        if (!update) local.add(id);
      }
    }
    return frame;
  };
  for (const bytes of kept) read(bytes);
  const updates = incoming.flatMap(({ publisher, position, updates, own, reference }) =>
    updates.map((bytes) => {
      const update = { publisher, position, own, reference, held: undefined };
      update.frame = read(bytes, update);
      return update;
    }),
  );
  // 1. Two observations give one clock different meanings. An undecidable pair counts too.
  const disputed = new Set();
  for (const [id, group] of claims)
    for (let i = 0; i < group.length; i++)
      for (let j = i + 1; j < group.length; j++) {
        const a = group[i],
          b = group[j];
        if (a.frame === b.frame) continue;
        if (overlap(a, b, a.clock, a.clock + 1, []) === 'agree') continue;
        if (!settled.has(id)) disputed.add(id);
        else for (const { update } of [a, b]) if (update) update.held = 'contradicts-settled';
      }
  // 2. What each update names. The predecessor inside one run of text is a reference as well.
  const anchors = (struct, clock) => {
    if (!(struct instanceof Y.Item)) return [];
    const refs = [];
    if (clock > struct.id.clock) refs.push(['origin', key(struct.id.client, clock - 1)]);
    else if (struct.origin) refs.push(['origin', key(struct.origin.client, struct.origin.clock)]);
    if (struct.rightOrigin)
      refs.push(['right', key(struct.rightOrigin.client, struct.rightOrigin.clock)]);
    if (struct.parent instanceof Y.ID)
      refs.push(['parent', key(struct.parent.client, struct.parent.clock)]);
    return refs.filter(([kind]) => kind !== omit);
  };
  for (const update of updates) {
    update.made = [];
    update.refs = [];
    for (const struct of update.frame.structs) {
      if (struct instanceof Y.Skip) continue;
      for (let i = 0; i < struct.length; i++) {
        const id = key(struct.id.client, struct.id.clock + i),
          refs = anchors(struct, struct.id.clock + i);
        update.made.push({ id, refs });
        update.refs.push(...refs);
      }
    }
    if (omit !== 'delete')
      for (const [client, ranges] of update.frame.ds.clients)
        for (const { clock, len } of ranges)
          for (let i = 0; i < len; i++) update.refs.push(['delete', key(client, clock + i)]);
  }
  // 3. Nobody else can have seen a hidden id. Another device that names or creates one means
  // something else, even if its creation looks exactly the same.
  if (omit !== 'hidden')
    for (const update of updates) {
      if (update.own) continue;
      for (const id of [...update.made.map((m) => m.id), ...update.refs.map(([, ref]) => ref)])
        if (hidden.has(id) && !claims.get(id)?.some((c) => c.update?.own)) disputed.add(id);
    }
  const supplied = (id) =>
    local.has(id) || claims.get(id)?.some((c) => !c.update.reference && !c.update.held);
  // 4. Follow the consequences to a fixed point. Publisher order is part of the signed protocol:
  // nothing after a held position can be admitted.
  const blocked = new Set(disputed);
  for (let changed = true; changed;) {
    changed = false;
    const block = (id) => {
      if (!blocked.has(id) && !settled.has(id)) {
        blocked.add(id);
        changed = true;
      }
    };
    const hold = (update, reason) => {
      if (!update.held && !update.reference) {
        update.held = reason;
        changed = true;
      }
    };
    for (const update of updates) {
      // A remote continuation of a disputed creation is not our item at the same clock.
      if (omit !== 'continuation')
        for (const { id, refs } of update.made)
          if (refs.some(([, ref]) => blocked.has(ref))) block(id);
      if (update.made.some(({ id }) => blocked.has(id))) hold(update, 'claims');
      const ref = update.refs.find(([, id]) => blocked.has(id));
      if (ref) hold(update, ref[0]);
      // A handoff can show what an update means. Only an admissible update can supply it.
      if (update.refs.some(([, id]) => (omit === 'supply' ? !claims.has(id) : !supplied(id))))
        hold(update, 'unresolved');
      if (
        updates.some(
          (u) => u.publisher === update.publisher && u.position < update.position && u.held,
        )
      )
        hold(update, 'order');
      if (
        updates.some(
          (u) => u.publisher === update.publisher && u.position === update.position && u.held,
        )
      )
        hold(update, 'position');
    }
  }
  const ceilings = {};
  for (const { publisher, position, reference } of incoming)
    if (!reference) ceilings[publisher] = Math.max(ceilings[publisher] ?? 0, position);
  for (const { publisher, position, held } of updates)
    if (held) ceilings[publisher] = Math.min(ceilings[publisher], position - 1);
  return {
    disputed: [...disputed].sort(),
    ceilings,
    held: updates
      .filter((u) => u.held)
      .map(({ publisher, position, held }) => ({ publisher, position, reason: held })),
  };
}
