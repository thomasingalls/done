/** Whether an incoming upload contradicts what a reduced store has saved (phase 888).
 *
 * An unreduced store still has every upload it accepted and compares with all of them
 * (ordinaryIdentity.ts). A reduced one gave them up on purpose for a snapshot of the text and the
 * rows saved since. An upload normally makes new identifiers only, and then nothing saved can
 * contradict it. So this remembers just which clocks are saved, and only an upload that touches one
 * is compared, with the saved rows and with every original the store still has (phase 889). The
 * text alone can show less: deleting half an emoji replaces the other half. */
import type { CpuCheckpoint } from './cpuBudget';
import type { Bytes } from './custodyCrypto';
import type { OpenedRecord } from './contentRecord';
import type { BaselineAnchor } from './localBaselineRecord';
import { Ranges } from './ordinaryIdentity';
import { identityClaims } from './replayIdentity';
import { Y } from './yjs';

type Row = Pick<OpenedRecord, 'seq' | 'kind' | 'bytes'>;
/** The rows whose text the workspace shows. The others are receipts for the same text. */
export const isText = (row: Row) => row.kind === 'update' || row.kind === 'state';

function addTo(ranges: Map<number, Ranges>, client: number, start: number, end: number) {
  let known = ranges.get(client);
  if (!known) ranges.set(client, (known = new Ranges()));
  known.add(start, end);
}
function* claims(update: Uint8Array) {
  for (const struct of Y.decodeUpdate(update).structs)
    if (!(struct instanceof Y.Skip))
      yield [struct.id.client, struct.id.clock, struct.id.clock + struct.length] as const;
}

/** Which clocks one reduced store has saved. Follows the store as rows are added to it. */
export function reducedIdentity(anchor: BaselineAnchor) {
  const saved = new Map<number, Ranges>();
  let after = -1,
    originals: Bytes[] | undefined;
  return {
    /** Originals the snapshot was made from and the store still has. Read once, at the first
     * overlap, and only for this snapshot. */
    async originals(read: () => Promise<Bytes[]>) {
      return (originals ??= await read());
    },
    clear() {
      for (const bytes of originals ?? []) bytes.fill(0);
      originals = undefined;
    },
    /** Another reduction replaces the snapshot, and with it everything remembered here. */
    follows: (current: BaselineAnchor) =>
      current.revision === anchor.revision && current.hash === anchor.hash,
    /** All rows in saving order, the snapshot first. Reads only those not seen before. */
    append(rows: readonly Row[]) {
      let from = rows.length;
      while (from && rows[from - 1]!.seq > after) from--;
      for (const row of rows.slice(from)) {
        if (row.kind === 'state')
          // A snapshot is complete, so its state vector says it all without building its text.
          for (const [client, clock] of Y.decodeStateVector(
            Y.encodeStateVectorFromUpdate(row.bytes),
          ))
            addTo(saved, client, 0, clock);
        else if (isText(row))
          for (const [client, start, end] of claims(row.bytes)) addTo(saved, client, start, end);
        after = row.seq;
      }
    },
    /** Whether any of these uploads names a clock that is saved, or that an earlier one of them
     * names. Without that there is nothing to contradict. */
    touches(updates: readonly Uint8Array[]) {
      const page = new Map<number, Ranges>();
      for (const update of updates) {
        const made = [...claims(update)];
        for (const [client, start, end] of made)
          if (saved.get(client)?.meets(start, end) || page.get(client)?.meets(start, end))
            return true;
        for (const [client, start, end] of made) addTo(page, client, start, end);
      }
      return false;
    },
  };
}
/** The comparison itself. Saved frames may already disagree with each other, from before this check
 * existed. That does not count here: the question is whether these uploads disagree with any. */
export async function contradictsSaved(
  saved: readonly Uint8Array[],
  updates: readonly Uint8Array[],
  step: CpuCheckpoint,
) {
  const contradicts = identityClaims();
  for (const frame of saved) {
    const pause = step();
    if (pause) await pause;
    contradicts(frame);
  }
  for (const update of updates) {
    const pause = step();
    if (pause) await pause;
    if (contradicts(update)) return true;
  }
  return false;
}
