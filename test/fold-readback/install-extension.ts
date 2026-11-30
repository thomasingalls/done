// Test-only. The containing baseline owner has authenticated the exact previous view, the
// live authority, the allocation and an unchanged prefix. Anything outside this single
// atomic shape takes the full reader. The existing suffix verifier still checks the
// checkpoint signatures, prior installation, cut, writing and returned frontier.
import { decodeHistoryInstall } from '../../src/crdt/historyInstall';
import { inspectInbound } from '../../src/crdt/inboundLedger';
import { extendSpoolWitness } from '../../src/crdt/spoolRecord';
import {
  sameSpoolWitness,
  type ContentCounter,
  type OpenedRecord,
} from '../../src/crdt/contentRecord';
import type { AccountLedgerView } from '../../src/crdt/incrementalAccountLedger';
import type { LocalBaselineContext } from '../../src/crdt/localBaselineReplay';

export async function installExtension(
  previous: Readonly<AccountLedgerView>,
  records: OpenedRecord[],
  suffix: OpenedRecord[],
  context: LocalBaselineContext,
  allocation: ContentCounter,
  subtle: SubtleCrypto,
) {
  if (
    !previous.indexes ||
    allocation.v !== 2 ||
    suffix.length !== 2 ||
    (suffix[0]!.kind !== 'update' && suffix[0]!.kind !== 'state') ||
    suffix[1]!.kind !== 'heads'
  )
    return;
  let event;
  try {
    event = decodeHistoryInstall(suffix[1]!.bytes);
  } catch {
    return;
  }
  if (event.epoch !== context.route.epoch || event.epoch < previous.indexes.epoch) return;
  const witness = await extendSpoolWitness(previous.indexes.witness, suffix[1]!.bytes, subtle);
  if (!sameSpoolWitness(witness, allocation.spool)) throw Error('Changed install witness');
  // Rebuild syntax and validate event order with the authenticated baseline origin. Reuse
  // only the delivery result: these two rows contain no submission or position response.
  const census = inspectInbound(
    records,
    context.route,
    context.inbound,
    previous.census.delivery.spool.origin,
  );
  return {
    census,
    delivery: previous.delivery,
    indexes: { ...previous.indexes, witness, epoch: event.epoch },
  };
}
