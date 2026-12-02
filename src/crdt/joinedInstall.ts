import {
  type ContentInput,
  type SpoolWitness,
  MAX_BATCH_BYTES,
  MAX_BATCH_RECORDS,
  emptySpoolWitness,
} from './contentRecord';
import type { Bytes } from './custodyCrypto';
import { extendSpoolWitness } from './spoolRecord';
import { sameBytes } from './verifiedRecords';

type Event = { record: Bytes; updates: readonly Bytes[] };

/** Rebuild the witness in signed receipt order. Old installations can end at ANY
 * whole event, including inside the groups this version would have written. */
export async function installJoinedEvents(
  rows: readonly { kind: string; bytes: Bytes }[],
  initial: Bytes,
  events: readonly Event[],
  append: (group: ContentInput[], before: SpoolWitness, after: SpoolWitness) => Promise<void>,
) {
  if (!rows.length || rows[0]!.kind !== 'update' || !sameBytes(rows[0]!.bytes, initial))
    throw Error('Installed checkpoint changed');
  let at = 1,
    saved = 0;
  // Prove the entire stored prefix before reserving or appending anything.
  for (; at < rows.length; saved++) {
    const event = events[saved];
    if (!event) throw Error('Unexpected content during device installation');
    if (at + event.updates.length + 1 > rows.length) throw Error('Partial inbound installation');
    for (const update of event.updates) {
      const row = rows[at++]!;
      if (row.kind !== 'update' || !sameBytes(row.bytes, update))
        throw Error('Unexpected content during device installation');
    }
    const row = rows[at++]!;
    if (row.kind !== 'heads' || !sameBytes(row.bytes, event.record))
      throw Error('Unexpected content during device installation');
  }
  let witness = emptySpoolWitness();
  for (let i = 0; i < saved; i++)
    witness = await extendSpoolWitness(witness, events[i]!.record, crypto.subtle);
  let group: ContentInput[] = [],
    bytes = 0,
    before = witness;
  for (const event of events.slice(saved)) {
    const size =
      event.record.length + event.updates.reduce((sum, update) => sum + update.length, 0);
    const count = event.updates.length + 1;
    if (
      group.length &&
      (group.length + count > MAX_BATCH_RECORDS || bytes + size > MAX_BATCH_BYTES)
    ) {
      await append(group, before, witness);
      group = [];
      bytes = 0;
      before = witness;
    }
    // A single event must still fit the carrier's existing batch limits.
    for (const update of event.updates) group.push({ kind: 'update', bytes: update });
    group.push({ kind: 'heads', bytes: event.record });
    bytes += size;
    witness = await extendSpoolWitness(witness, event.record, crypto.subtle);
  }
  if (group.length) await append(group, before, witness);
}
