import { Y, hasPendingUpdates } from '../../../../src/crdt/yjs';
import { decodeIdentityFrame, identityOverlap } from '../../../../src/crdt/identityCoverage';
import { ordinaryIdentity } from '../../../../src/crdt/ordinaryIdentity';
import { weigh } from '../hold/weigh.mjs';
import type { Receipt } from './replica';

// Both arms see only the ordinary frames and publisher positions. Labels used
// to score which original was affected never participate in a decision.
type Raw = { publisher: string; position: number; updates: Uint8Array[] };
function raw(r: Receipt): Raw {
  return { publisher: r.publisher, position: r.position, updates: [r.source.bytes.slice()] };
}

// A single deletion, always 73:0, in these comparisons. Pending deletions
// can take effect only when a later insertion supplies the slot.
function effects(rows: Receipt[]) {
  const d = new Y.Doc({ gc: false });
  try {
    let owner: Receipt | undefined;
    for (const r of rows) {
      if (
        !owner &&
        Y.decodeUpdate(r.source.bytes).structs.some((s) => s.id.client === 73 && s.id.clock === 0)
      )
        owner = r;
      Y.applyUpdate(d, r.source.bytes);
    }
    const deleted = Y.decodeUpdate(Y.encodeStateAsUpdate(d))
      .ds.clients.get(73)
      ?.some((range) => range.clock === 0);
    return {
      text: d.getText('body').toString(),
      target: deleted ? owner?.source : undefined,
      pending: hasPendingUpdates(d),
    };
  } finally {
    d.destroy();
  }
}

// Actual ordinary overlap preflight, one original per page. This models only
// the decision and Yjs effect, without the rest of the product receiver.
export async function ordinary(schedule: Receipt[]) {
  const check = ordinaryIdentity();
  const admitted: Receipt[] = [];
  const through = new Map<string, number>();
  const inbox = new Map<string, Map<number, Receipt>>();
  const step = () => undefined;
  try {
    for (const r of schedule) {
      const byPosition = inbox.get(r.publisher) ?? new Map<number, Receipt>();
      inbox.set(r.publisher, byPosition);
      byPosition.set(r.position, r);
      let next = (through.get(r.publisher) ?? 0) + 1;
      while (byPosition.has(next)) {
        const ready = byPosition.get(next)!;
        const { updates } = raw(ready);
        if (await check.contradicts(updates, step)) break;
        await check.append({ saved: updates, originals: [], forks: [] }, step);
        admitted.push(ready);
        through.set(r.publisher, next++);
      }
    }
    return effects(admitted);
  } finally {
    check.clear();
  }
}

// Give the reading-order experiment its complete cut before admission. All
// originals here are retained, no hidden local sources, no settled IDs.
export function wholeCut(rows: Receipt[]) {
  const lib = { Y, decode: decodeIdentityFrame, overlap: identityOverlap };
  const result = weigh(lib, [], rows.map(raw), {});
  const ceilings: Record<string, number> = result.ceilings;
  return effects(rows.filter((r) => r.position <= (ceilings[r.publisher] ?? 0)));
}
