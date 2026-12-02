// The containing baseline owner has authenticated the exact previous view, the
// live authority, the allocation and an unchanged prefix. Anything outside this single
// atomic shape takes the full reader. The existing suffix verifier still checks the
// checkpoint signatures, prior installation, cut, writing and returned frontier.
import type { StoredRecord } from './contentRecord';
import { decodeHistoryInstall } from './historyInstall';
import { inspectInbound } from './inboundLedger';
import { extendSpoolWitness } from './spoolRecord';
import { sameSpoolWitness, type ContentCounter, type OpenedRecord } from './contentRecord';
import type { AccountLedgerView } from './incrementalAccountLedger';
import type { LocalBaselineContext } from './localBaselineReplay';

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

// All inputs are read from the physical reread and this owner's previous verification.
export function canReadFoldSuffix(
  reuse: boolean,
  held: { counter: { v: number }; anchor: { hash: string; revision: number } },
  forceFullRead: boolean,
  baselineReuse: { matches(c: LocalBaselineContext): boolean } | undefined,
  prior:
    | { baseline?: { anchor: { hash: string; revision: number } }; baselineChunks?: StoredRecord[] }
    | undefined,
  context: LocalBaselineContext,
  chunks: readonly StoredRecord[],
  equal: (a: StoredRecord, b: StoredRecord) => boolean,
) {
  return (
    !!reuse &&
    held.counter.v === 5 &&
    !forceFullRead &&
    !!baselineReuse?.matches(context) &&
    prior?.baseline?.anchor.hash === held.anchor.hash &&
    prior!.baseline!.anchor.revision === held.anchor.revision &&
    prior.baselineChunks?.length === chunks.length &&
    chunks.every((row, i) => equal(row, prior!.baselineChunks![i]!))
  );
}
