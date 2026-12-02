/** Test-only phase 604 preflight. All layouts are detached. No proposal writer exists here. */
import { compareCoverage } from '../coverage-identity/reference';
import { sameDocState, Y, hasPendingUpdates } from '../../src/crdt/yjs';
import type { OpenedRecord } from '../../src/crdt/contentRecord';

export type Frame = Pick<OpenedRecord, 'seq' | 'kind' | 'bytes'>;
export type Evidence = { complete: boolean; originals: Uint8Array[] };
export const isContent = (r: Frame) => r.kind === 'update' || r.kind === 'state';
const wire = (b: Uint8Array) => Buffer.from(b).toString('base64'); // injective, not a digest
export const sealedBytes = (r: Frame) => r.bytes.length + 12 + 16;
export function protectedRows(rows: Frame[], next: Frame, evidence: Evidence) {
  const represented = new Set([wire(next.bytes), ...evidence.originals.map(wire)]);
  return rows.filter((r) => {
    const k = wire(r.bytes);
    if (represented.has(k)) return false;
    represented.add(k);
    return true;
  });
}
export function exactSurvivors(old: Frame[], survivors: Frame[], evidence: Evidence) {
  if (!evidence.complete) return false;
  const found = new Set([...survivors.map((r) => wire(r.bytes)), ...evidence.originals.map(wire)]);
  return old.every((r) => found.has(wire(r.bytes)));
}
export function sameReplay(old: Frame[], next: Frame[]) {
  const a = new Y.Doc({ gc: false }),
    b = new Y.Doc({ gc: false });
  try {
    for (const r of old) Y.applyUpdate(a, r.bytes);
    for (const r of next) Y.applyUpdate(b, r.bytes);
    return !hasPendingUpdates(a) && !hasPendingUpdates(b) && sameDocState(a, b);
  } finally {
    a.destroy();
    b.destroy();
  }
}
export async function assess(
  old: Frame[],
  merged: Frame,
  evidence: Evidence,
  cold: (frames: Frame[]) => Promise<Evidence>,
  skipReference = false,
  capture?: (stage: string, saved: Uint8Array[], originals: Uint8Array[]) => void,
) {
  if (!evidence.complete) throw Error('incomplete source inventory');
  const kept = protectedRows(old, merged, evidence),
    next = [...kept, merged],
    coexist = [...old, merged];
  const bytes = (rows: Frame[]) => rows.reduce((n, r) => n + sealedBytes(r), 0);
  const rule4 = next.length >= old.length || bytes(next) > bytes(old);
  // Run every stage for diagnosis; a source failure takes priority over later outcomes.
  const fresh = await cold(next),
    interim = await cold(coexist);
  const oldWire = evidence.originals.map(wire).sort();
  for (const e of [fresh, interim]) {
    const keys = e.originals.map(wire).sort();
    if (!e.complete || keys.length !== oldWire.length || keys.some((k, i) => k !== oldWire[i]))
      throw Error('incomplete projected inventory');
  }
  if (!exactSurvivors(old, next, fresh)) throw Error('lost exact observation');
  const saved = (rows: Frame[]) => rows.map((r) => r.bytes);
  const bags = () =>
    ({
      source: [saved(old), evidence.originals],
      transfer: [saved(next), [...saved(old), ...evidence.originals, ...fresh.originals]],
      cold: [saved(next), fresh.originals],
      coexist: [saved(coexist), interim.originals],
    }) satisfies Record<string, [Uint8Array[], Uint8Array[]]>;
  const inputs = !skipReference || capture ? bags() : undefined;
  if (inputs && capture) {
    for (const [stage, [frames, originals]] of Object.entries(inputs))
      capture(stage, frames, originals);
  }
  const verdicts =
    inputs && !skipReference
      ? Object.fromEntries(
          Object.entries(inputs).map(([stage, [frames, originals]]) => [
            stage,
            compareCoverage(frames, originals),
          ]),
        )
      : null;
  const equal = sameReplay(old, next) && sameReplay(old, coexist);
  const admissible = equal && (!verdicts || Object.values(verdicts).every((v) => v === 'covered'));
  return { kept, next, rule4, equal, verdicts, use: admissible && !rule4 };
}
