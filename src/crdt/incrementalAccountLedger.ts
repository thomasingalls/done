/** Private append continuation. A complete physical census is still required on every load. */
import {
  type OpenedRecord,
  type ContentCounter,
  type SpoolWitness,
  sameSpoolWitness,
} from './contentRecord';
import type { ActiveSend, SendRequest } from './accountDelivery';
import { eraseVerified, sameBytes, type createVerifiedRecords } from './verifiedRecords';
import type { ContentSelection } from './contentSelection';
import {
  captureError,
  decodeSourceCapsule,
  eraseCapsule,
  type CaptureRoute,
} from './sourceCapture';
import {
  decodeSpoolEntry,
  extendSpoolWitness,
  verifySpool,
  positionSources,
  MAX_POSITION_BYTES,
  NET_SEAL_LIMIT,
  nextSpoolPosition,
  type SpoolState,
} from './spoolRecord';
import {
  decodeDeliveryEntry,
  verifyDelivery,
  verifyDeliveryWindow,
  type DeliveryWindow,
  publicationState,
  expectedPosition,
  type DeliveryState,
} from './deliveryRecord';
import {
  captureInboundLedgerRecord,
  hasInboundFork,
  inboundEntryExtent,
  type InboundState,
  type inspectInbound,
} from './inboundLedger';
import { ownedByteCapacity, eraseUnretained } from './verificationOwnership';
import {
  ownedInboundReceiptEpoch,
  inspectOwnedInboundRequest,
  type InboundReceiptTurn,
  type InboundContext,
} from './accountInbound';
import { decodeNetworkEnvelope } from '../../account-protocol/envelope';
import {
  acceptanceLink,
  decodePositionResponse,
  refusalId,
  ZERO_REFUSAL,
} from '../../account-protocol/positionDecision';
import { historyMinimumGeneration } from '../../account-protocol/admissionHistory';
import { captureRouteAt } from './sourceCapture';
import { decodeInboundRequest } from '../../account-protocol/inboundTransport';
import { decodeInboundRecord, isInboundRecordTag, inboundReceiptByteWork } from './inboundRecord';
import { isHistoryInstallTag } from './historyInstall';
import { hex, type Bytes } from './custodyCrypto';
import type { VerificationMemo } from './verificationMemo';
import {
  countGraphWalk,
  countLedger,
  ledgerProfiling,
  ledgerWorkStart,
  measureLedgerWork,
} from './accountLedgerMetrics';
import { membershipEventEpoch } from './accountMembership';

type Expected = NonNullable<Awaited<ReturnType<typeof expectedPosition>>> & { next: string };
type SourceIndex = {
  seq: number;
  epoch: number;
  sources: { actor: string; kind: string; length: number }[];
};
export interface AccountLedgerIndexes {
  sources: Map<string, SourceIndex>;
  sourceCount: number;
  used: Set<string>;
  expected: Map<number, Expected>;
  envelopes: Map<number, number>;
  witness: SpoolWitness;
  epoch: number;
}
export interface AccountLedgerView {
  sourceCoverage?: 'covered' | 'unresolved' | 'pending';
  baseline?: Pick<
    import('./localBaselineShadow').AccountBaselineRead,
    'anchor' | 'firstSuffix' | 'records'
  >;
  census: ReturnType<typeof inspectInbound>;
  delivery: DeliveryState;
  inbound: InboundState;
  indexes?: AccountLedgerIndexes;
}
// No history size gates the semantic indexes (phase 567, decisions 2026-11-27). They hold one
// entry per own source capsule, source, consumed source and own position, which the verified
// view already retains, and nothing per received position; each receipt's extent stays bounded
// by its own fixed header (at most READ_COUNT_LIMIT entries in at most INBOUND_RECORD_LIMIT bytes).
export type AccountRecordOwnership = 'shared' | 'cloned';
/** Logical rows of a verified view: physical rows plus each receipt's admitted extent minus one.
 * The observation inputs and every census extent are validated exactly as when this was the
 * index gate (phases 554 to 566). The count is reported only: since phase 567 nothing compares it,
 * the physical rows, the raw record bytes or the indexed sources with a bound. */
export function accountLedgerLogicalRows(
  view: AccountLedgerView,
  records: Pick<readonly OpenedRecord[], 'length'>,
  proofBytes = 0,
  recordOwnership: AccountRecordOwnership = 'shared',
): number {
  if (recordOwnership !== 'shared' && recordOwnership !== 'cloned')
    captureError('Invalid record ownership observation');
  if (!Number.isSafeInteger(proofBytes) || proofBytes < 0)
    captureError('Invalid index byte observation');
  let logicalRows = records.length;
  for (const entry of view.census.entries) logicalRows += inboundEntryExtent(entry).count - 1;
  return logicalRows;
}
/** Retained ownership on request (tests and diagnostics; decisions 2026-11-12): the validation
 * above, then one walk of the retained graph. Retained buffer capacity only. Object/string
 * overhead and transient task copies are not RAM. The caller supplies the separately owned proof
 * memo charge; raw aliases in this graph count once. */
export function accountLedgerIndexUsage(
  view: AccountLedgerView,
  records: readonly OpenedRecord[],
  proofBytes = 0,
  recordOwnership: AccountRecordOwnership = 'shared',
): { logicalRows: number; ownedBytes: number } {
  const logicalRows = accountLedgerLogicalRows(view, records, proofBytes, recordOwnership);
  // The non-owning cache structured-clones the value and independently slice-copies each
  // record. Shared mode adopts this exact graph, including aliases, after exact comparison.
  const at = ledgerWorkStart(),
    walked = (objects: number) => countGraphWalk('indexUsageWalks', objects);
  const ownedBytes =
    (recordOwnership === 'cloned'
      ? ownedByteCapacity(view, walked) + records.reduce((n, row) => n + row.bytes.length, 0)
      : ownedByteCapacity([records, view], walked)) + proofBytes;
  measureLedgerWork('indexUsage', at);
  return { logicalRows, ownedBytes }; // reported, not a gate: decisions 2026-11-11
}
const text = new TextDecoder('utf-8', { fatal: true });
const fields = (r: OpenedRecord): unknown[] => {
  try {
    return JSON.parse(text.decode(r.bytes));
  } catch {
    return captureError('Unreadable incremental carrier');
  }
};
const content = (r: OpenedRecord) => r.kind === 'update' || r.kind === 'state';
export function appendedRecords(before: readonly OpenedRecord[], after: readonly OpenedRecord[]) {
  // Never classify using a counter, event count, or high-water mark alone.
  if (after.length < before.length) return undefined;
  for (let i = 0; i < before.length; i++) {
    const a = before[i]!,
      b = after[i]!;
    if (a.seq !== b.seq || a.kind !== b.kind || a.gen !== b.gen || !sameBytes(a.bytes, b.bytes))
      return undefined;
  }
  const added = after.slice(before.length);
  let last = before.at(-1)?.seq ?? 0;
  for (const row of added) {
    if (row.seq <= last) return undefined;
    last = row.seq;
  }
  return added;
}
/** Only deletion of unchanged content rows is eligible for an independently proved replacement. */
export function contentReplacement(
  before: readonly OpenedRecord[],
  after: readonly OpenedRecord[],
) {
  const old = new Map(before.map((r) => [r.seq, r]));
  const added: OpenedRecord[] = [];
  let last = 0;
  for (const row of after) {
    if (row.seq <= last) return;
    last = row.seq;
    const previous = old.get(row.seq);
    if (previous) {
      if (
        previous.gen !== row.gen ||
        previous.kind !== row.kind ||
        !sameBytes(previous.bytes, row.bytes)
      )
        return;
      old.delete(row.seq);
    } else {
      if (row.seq <= (before.at(-1)?.seq ?? 0)) return;
      added.push(row);
    }
  }
  if (!old.size || [...old.values()].some((r) => !content(r))) return;
  return added;
}
function sourceIndex(bytes: Bytes, seq: number, route: CaptureRoute) {
  countLedger('sourceDecodes');
  const c = decodeSourceCapsule(bytes, route);
  try {
    return {
      id: c.id,
      index: {
        seq,
        epoch: c.epoch,
        sources: c.sources.map((s) => ({ actor: s.actor, kind: s.kind, length: s.bytes.length })),
      },
    };
  } finally {
    eraseCapsule(c);
  }
}
export async function indexVerifiedLedger(
  view: AccountLedgerView,
  records: readonly OpenedRecord[],
  route: CaptureRoute,
  counter: ContentCounter,
  subtle: SubtleCrypto,
  proofBytes?: number,
  recordOwnership: AccountRecordOwnership = 'shared',
  syntaxTurn?: InboundReceiptTurn,
): Promise<AccountLedgerIndexes | undefined> {
  // A binary view also needs the owner's separately retained proof-byte observation. Syntax
  // and smaller physical rows alone never establish a complete ownership charge.
  if (view.census.entries.some((entry) => entry.extent) && proofBytes === undefined) return;
  if (counter.v !== 2) return;
  accountLedgerLogicalRows(view, records, proofBytes, recordOwnership); // validation only
  const spool = view.census.delivery.spool;
  const sources = new Map<string, SourceIndex>();
  let sourceCount = 0; // a count, not a gate (phase 567)
  for (const row of spool.sourceRecords)
    if (row.kind === 'outbound') {
      const x = sourceIndex(row.bytes, row.seq, route);
      if (!sources.has(x.id)) {
        sourceCount += x.index.sources.length;
        sources.set(x.id, x.index);
      }
    }
  const expected = new Map<number, Expected>(),
    envelopes = new Map<number, number>();
  for (const row of view.census.delivery.ledger) {
    const f = fields(row);
    if (f[0] === 'done/account-spool/v1') {
      const e = decodeSpoolEntry(row.bytes, route);
      if (e.type === 'envelope') envelopes.set(e.position, row.seq);
      else if (e.type === 'retry') envelopes.delete(e.position);
    }
  }
  let previous = spool.origin?.link ?? ZERO_REFUSAL;
  for (const p of spool.positions) {
    if (!p.wire) break;
    const e = decodeNetworkEnvelope(p.wire),
      closed = p.retries?.at(-1)?.refusal;
    const proof = closed ? decodePositionResponse(closed) : undefined;
    const subject = {
      workspace: e.workspace_id,
      credential: e.credential_id,
      position: e.seq,
      digest: hex(e.digest),
      epoch: e.epoch,
    };
    const parent =
      proof?.kind === 'refused' ? await refusalId(proof.refusal, subtle) : ZERO_REFUSAL;
    const next = await acceptanceLink(subject, previous, subtle);
    expected.set(p.position, { ...subject, previous, parent, next });
    previous = next;
  }
  let epoch = 1;
  for (const row of records)
    if (!content(row)) {
      const capturedEpoch = syntaxTurn && ownedInboundReceiptEpoch(syntaxTurn, row.bytes);
      if (capturedEpoch !== undefined) {
        epoch = capturedEpoch;
        continue;
      }
      if (row.bytes[0] !== 91) {
        // Binary receipts are classified at the one raw-byte tag home. In particular their
        // request epoch must never fall through to the legacy reader-id array field.
        epoch = membershipEventEpoch(row.bytes);
        continue;
      }
      const f = fields(row);
      if (isInboundRecordTag(f[0]))
        epoch = decodeInboundRequest(decodeInboundRecord(row.bytes).request).epoch;
      else if (
        f[0] === 'done/account-spool/v1' ||
        f[0] === 'done/account-delivery/v1' ||
        isHistoryInstallTag(f[0])
      )
        epoch = f[5] as number;
    }
  return {
    sources,
    sourceCount,
    used: new Set([
      ...(spool.origin?.consumed ?? []).map((r) => r.id + ':' + r.index),
      ...spool.positions.flatMap((p) => positionSources(p).map((r) => r.id + ':' + r.index)),
    ]),
    expected,
    envelopes,
    witness: { ...counter.spool },
    epoch,
  };
}

// The caller obtains a new authenticated carrier lease for each operation.
// Only detached inputs leave this callback. No new response may borrow the
// pre-network selection, or use an incomplete state to classify a duplicate.
export function selectActiveSend(
  verified: Pick<ReturnType<typeof createVerifiedRecords<AccountLedgerView>>, 'select'>,
  lease: ContentSelection,
  request: SendRequest,
  counter: ContentCounter | undefined,
): ActiveSend | undefined {
  return verified.select(lease, (view): ActiveSend | undefined => {
    const { position, action } = request;
    const { delivery, indexes } = view;
    const spool = view.census.delivery.spool;
    if (hasInboundFork(view.inbound)) throw Error('Publication halted by inbound conflict');
    if (
      !indexes ||
      view.baseline ||
      spool.origin ||
      counter?.v !== 2 ||
      !Number.isSafeInteger(position) ||
      position < 1 ||
      publicationState(delivery) !== 'ready' ||
      position !== delivery.acceptedThrough + 1 ||
      delivery.responses.has(position)
    )
      return;
    const target = spool.positions[position - 1];
    if (
      !target?.wire ||
      target.position !== position ||
      target.retries?.length ||
      !indexes.envelopes.has(position)
    )
      return;
    if (!sameSpoolWitness(indexes.witness, counter.spool))
      captureError('Spool ledger commitment changed');
    const submission = delivery.submissions.get(position);
    if (action === 'prepare')
      return submission ? undefined : { action, position, envelope: target.wire };
    if (!submission) return;
    // The verified self cursor comes from signed decisions. Reuse the indexed
    // predecessor only when these two views agree at exactly the accepted tip.
    // The current subject is still decoded from its wire, never from the index.
    const prior = position - 1;
    const predecessor = indexes.expected.get(prior);
    const previous = prior === 0 ? ZERO_REFUSAL : predecessor?.next;
    const { prefix } = view.inbound;
    if (
      (prior > 0 && predecessor?.position !== prior) ||
      previous === undefined ||
      prefix.position !== prior ||
      prefix.link !== previous
    )
      return;
    return {
      action,
      position,
      submission,
      chain: {
        origin: { position: prior, link: previous },
        positions: [{ position, wire: target.wire }],
      },
    };
  });
}

type DeliveryProposal = DeliveryWindow & { witness: SpoolWitness };
/** Synchronous selector for the fresh, fully validated carrier lease. Only the next
 * ordinary position is eligible. All other shapes continue through record replay. */
export function selectDeliveryProposal(
  verified: Pick<ReturnType<typeof createVerifiedRecords<AccountLedgerView>>, 'select'>,
  lease: ContentSelection,
  position: number,
  seq: number,
  counter: ContentCounter | undefined,
  proofBytes: number,
): DeliveryProposal | undefined {
  return verified.select(lease, (view, boundary) => {
    const { indexes, delivery, census } = view;
    const spool = census.delivery.spool;
    if (
      !indexes ||
      view.baseline ||
      spool.origin ||
      counter?.v !== 2 ||
      position !== delivery.acceptedThrough + 1 ||
      publicationState(delivery) !== 'ready' ||
      hasInboundFork(view.inbound) ||
      !(seq > boundary.lastSeq)
    )
      return;
    const target = spool.positions[position - 1];
    const envelopeSeq = indexes.envelopes.get(position);
    const previous = position === 1 ? ZERO_REFUSAL : indexes.expected.get(position - 1)?.next;
    if (
      !target?.wire ||
      target.position !== position ||
      target.retries?.length ||
      envelopeSeq === undefined ||
      previous === undefined ||
      delivery.responses.has(position)
    )
      return;
    accountLedgerLogicalRows(view, { length: boundary.length + 1 }, proofBytes);
    if (!sameSpoolWitness(indexes.witness, counter.spool))
      captureError('Spool ledger commitment changed');
    // No refusal or prior response is possible in this window. A duplicate
    // submission must still be rejected. Leave unrelated submission bytes behind.
    const prior = delivery.submissions.get(position);
    return {
      position: target,
      previous,
      envelopeSeq,
      witness: indexes.witness,
      state: {
        ...delivery,
        submissions: prior ? new Map([[position, prior]]) : new Map(),
        responses: new Map(),
      },
    };
  });
}

/** Consume only a detached projection. No candidate is installed or carried
 * across reservations. A conflict still requires the complete reference path. */
export async function verifyDeliveryProposal(
  proposal: DeliveryProposal,
  row: OpenedRecord,
  route: CaptureRoute,
  after: SpoolWitness,
  base: InboundContext,
  signer: CryptoKey,
  subtle: SubtleCrypto,
  reuse: { memo: VerificationMemo; current(): void },
): Promise<boolean> {
  let entry: ReturnType<typeof decodeDeliveryEntry> | undefined;
  try {
    reuse.current();
    inboundReceiptByteWork(row.bytes, base);
    entry = decodeDeliveryEntry(row.bytes, route, base.authority);
    const epoch = fields(row)[5] as number;
    if (route.history && epoch !== route.epoch)
      captureError('Account ledger crosses installed authority');
    if (row.kind !== (entry.type === 'submission' ? 'outbound' : 'heads'))
      captureError('Delivery record misplaced');
    const witness = await extendSpoolWitness(proposal.witness, row.bytes, subtle);
    if (!sameSpoolWitness(witness, after)) captureError('Spool ledger commitment changed');
    await verifyDeliveryWindow(
      proposal,
      { record: row, entry, epoch },
      route,
      base.authority,
      signer,
      subtle,
      reuse,
    );
    reuse.current();
    return !proposal.state.conflict;
  } finally {
    eraseVerified(proposal);
    entry?.wire.fill(0);
  }
}

/** Profiling wrapper only (phase 554); the continuation itself is unchanged below. */
export function extendAccountLedger(
  ...args: Parameters<typeof extendLedgerContinuation>
): ReturnType<typeof extendLedgerContinuation> {
  if (!ledgerProfiling) return extendLedgerContinuation(...args);
  const at = ledgerWorkStart();
  return extendLedgerContinuation(...args).finally(() => measureLedgerWork('extendLedger', at));
}
async function extendLedgerContinuation(
  previous: Readonly<AccountLedgerView>,
  before: readonly OpenedRecord[],
  records: OpenedRecord[],
  route: CaptureRoute,
  counter: ContentCounter,
  base: InboundContext,
  signer: CryptoKey,
  subtle: SubtleCrypto,
  reuse: { memo: VerificationMemo; current(): void; recordOwnership?: AccountRecordOwnership },
  equivalentContent?: () => boolean,
  syntaxTurn?: InboundReceiptTurn,
): Promise<Pick<AccountLedgerView, 'census' | 'delivery' | 'indexes'> | undefined> {
  if (
    previous.census.entries.some((entry) => entry.extent) &&
    typeof reuse.memo.ownedBytes !== 'function'
  )
    return;
  let added = appendedRecords(before, records);
  if (!added) {
    added = contentReplacement(before, records);
    if (!added || !equivalentContent?.()) return;
  }
  const old = previous.indexes;
  if (!old || !added || counter.v !== 2) return;
  // Validation only: the observation inputs and every retained extent, as before phase 567.
  accountLedgerLogicalRows(
    previous,
    records,
    reuse.memo.ownedBytes?.() ?? 0,
    reuse.recordOwnership,
  );
  // Fixed header only, before expanding or decoding any new signed request/page: a malformed or
  // over-limit extent (more than READ_COUNT_LIMIT entries) is refused here. Since phase 567 the
  // counts are not added to a cumulative bound; each row's work stays bounded by its header.
  for (const row of added) if (!content(row)) inboundReceiptByteWork(row.bytes, base);
  const incoming = new Map<
    OpenedRecord,
    NonNullable<ReturnType<typeof captureInboundLedgerRecord>>
  >();
  let transferred = false;
  try {
    // Keep the old unconditional canonical/byte check for every added non-content row.
    // History installations and own-publisher receipts still take the full reference.
    for (const row of added)
      if (!content(row)) {
        const entry = captureInboundLedgerRecord(row, base, syntaxTurn);
        if (entry) {
          incoming.set(row, entry);
          if (entry.extent && typeof reuse.memo.ownedBytes !== 'function') return;
          const request = syntaxTurn
            ? inspectOwnedInboundRequest(syntaxTurn, row, base)
            : decodeInboundRequest(entry.event.request);
          if (!request) return captureError('Missing inbound request');
          if (request.publisher === base.publisher.id) return;
        } else if (
          !['done/source-capture/v1', 'done/account-spool/v1', 'done/account-delivery/v1'].includes(
            fields(row)[0] as string,
          )
        )
          return;
      }
    const indexes: AccountLedgerIndexes = {
      sources: new Map(old.sources),
      sourceCount: old.sourceCount,
      used: new Set(old.used),
      expected: new Map(old.expected),
      envelopes: new Map(old.envelopes),
      witness: { ...old.witness },
      epoch: old.epoch,
    };
    countLedger('incremental');
    const prior = previous.census.delivery;
    const spool: SpoolState = {
      ...prior.spool,
      sources: new Map(prior.spool.sources),
      positions: prior.spool.positions.map((p) => ({
        ...p,
        attempts: [...p.attempts],
        ...(p.retries ? { retries: [...p.retries] } : {}),
      })),
      sourceRecords: [...prior.spool.sourceRecords],
      events: [...prior.spool.events],
    };
    const ledger = [...prior.ledger],
      entries = [...prior.entries],
      newLedger: OpenedRecord[] = [],
      newEntries: typeof entries = [];
    const inbound = [...previous.census.entries];
    const kept = new Set(records.map((r) => r.seq));
    spool.sourceRecords = spool.sourceRecords.filter((r) => kept.has(r.seq));
    const touched = new Set<number>();
    for (const row of added) {
      if (content(row)) {
        spool.sourceRecords.push(row);
        continue;
      }
      const inboundEntry = incoming.get(row),
        f = inboundEntry ? undefined : fields(row),
        tag = f?.[0];
      if (tag === 'done/source-capture/v1') {
        if (row.kind !== 'outbound') captureError('Source record misplaced');
        const x = sourceIndex(row.bytes, row.seq, route),
          found = spool.sources.get(x.id);
        if (found && !sameBytes(found, row.bytes))
          captureError('Conflicting source capsule identity');
        spool.sources.set(x.id, row.bytes);
        spool.sourceRecords.push(row);
        if (!indexes.sources.has(x.id)) {
          indexes.sourceCount += x.index.sources.length;
          indexes.sources.set(x.id, x.index);
        }
        continue;
      }
      const inboundEvent = inboundEntry?.event;
      const epoch = inboundEvent
        ? ((syntaxTurn && ownedInboundReceiptEpoch(syntaxTurn, row.bytes)) ??
          decodeInboundRequest(inboundEvent.request).epoch)
        : (f![5] as number);
      // Adoption takes the full verifier and fixes its event boundary before append reuse.
      // The last retained event can still precede that boundary: monotonicity alone would
      // admit another old-epoch event that the reference rejects at the next audit/open.
      if (route.history && epoch !== route.epoch)
        captureError('Account ledger crosses installed authority');
      indexes.epoch = epoch;
      countLedger('events');
      spool.events.push(row.bytes);
      indexes.witness = await extendSpoolWitness(indexes.witness, row.bytes, subtle);
      if (inboundEvent) {
        if (row.kind !== 'heads') captureError('Inbound record misplaced');
        inbound.push(inboundEntry!);
        continue;
      }
      ledger.push(row);
      newLedger.push(row);
      if (tag === 'done/account-delivery/v1') {
        const entry = decodeDeliveryEntry(row.bytes, route, base.authority);
        if ((entry.type === 'submission') !== (row.kind === 'outbound'))
          captureError('Delivery record misplaced');
        const e = { record: row, entry, epoch };
        entries.push(e);
        newEntries.push(e);
        continue;
      }
      const e = decodeSpoolEntry(row.bytes, route);
      if ((e.type === 'envelope') !== (row.kind === 'outbound'))
        captureError('Spool record misplaced');
      if (e.type === 'position' || e.type === 'position-batch') {
        if (e.position !== nextSpoolPosition(spool) || spool.positions.some((p) => !p.wire))
          captureError('Position sequence or unresolved predecessor');
        const refs = e.type === 'position' ? [e.source] : e.sources;
        let sequence = -1,
          index = -1,
          total = 0,
          actor = '',
          kind = '',
          sourceEpoch = 0;
        for (const ref of refs) {
          const meta = indexes.sources.get(ref.id),
            key = ref.id + ':' + ref.index;
          if (!meta || indexes.used.has(key) || meta.seq >= row.seq)
            return captureError('Missing, repeated or late source');
          if (meta.seq < sequence || (meta.seq === sequence && ref.index <= index))
            captureError('Source batch order changed');
          if (sourceEpoch && meta.epoch !== sourceEpoch)
            captureError('Source batch crosses authority');
          const s = meta.sources[ref.index];
          if (!s) return captureError('Missing source index');
          if (actor && (actor !== s.actor || kind !== s.kind))
            captureError('Source batch actor changed');
          total += s.length;
          if (refs.length > 1 && total > MAX_POSITION_BYTES) captureError('Source batch too large');
          sourceEpoch = meta.epoch;
          actor = s.actor;
          kind = s.kind;
          sequence = meta.seq;
          index = ref.index;
          indexes.used.add(key);
        }
        spool.positions.push({
          position: e.position,
          source: refs[0]!,
          ...(refs.length > 1 ? { additional: refs.slice(1) } : {}),
          attempts: [],
        });
      } else if (e.type === 'retry') {
        const p = spool.positions[e.position - (spool.origin?.position ?? 0) - 1];
        if (!p?.wire || !route.history) return captureError('Retry without retained envelope');
        const envelope = decodeNetworkEnvelope(p.wire),
          proof = decodePositionResponse(e.refusal);
        if (
          proof.kind !== 'refused' ||
          proof.refusal.reason !== 'retired-generation' ||
          proof.refusal.workspace !== route.workspace ||
          proof.refusal.credential !== route.credential ||
          proof.refusal.position !== e.position ||
          proof.refusal.digest !== hex(envelope.digest) ||
          proof.refusal.epoch !== envelope.epoch ||
          envelope.gen >= captureRouteAt(route, epoch).generation ||
          envelope.gen >= historyMinimumGeneration(route.history, epoch)
        )
          captureError('Retry does not close an older generation');
        (p.retries ??= []).push({ wire: p.wire, refusal: e.refusal });
        delete p.wire;
        p.attempts = [];
      } else {
        const p = spool.positions[e.position - (spool.origin?.position ?? 0) - 1];
        if (!p || p.wire || (p !== spool.positions.at(-1) && !p.retries?.length))
          return captureError('Spool transition without open position');
        if (e.type === 'attempt') {
          if (e.attempt !== spool.attempts + 1 || e.attempt >= NET_SEAL_LIMIT)
            captureError('Invocation sequence changed');
          spool.attempts = e.attempt;
          p.attempts.push(e.attempt);
        } else {
          if (!p.attempts.length || e.attempt !== p.attempts.at(-1))
            captureError('Envelope lacks latest invocation grant');
          if (
            p.retries?.length &&
            decodeNetworkEnvelope(e.wire).gen <= decodeNetworkEnvelope(p.retries.at(-1)!.wire).gen
          )
            captureError('Retry generation did not advance');
          p.wire = e.wire;
        }
      }
      touched.add(e.position);
    }
    if (!sameSpoolWitness(indexes.witness, counter.spool))
      captureError('Spool ledger commitment changed');
    await verifySpool(
      { ...spool, positions: spool.positions.filter((p) => touched.has(p.position)) },
      route,
      new Map([...(base.retainedGenerationKeys ?? []), [base.generation, base.generationKey]]),
      signer,
      subtle,
      reuse,
    );
    const state: DeliveryState = {
      ...previous.delivery,
      refusals: new Map(previous.delivery.refusals),
      submissions: new Map(previous.delivery.submissions),
      responses: new Map([...previous.delivery.responses].map(([n, r]) => [n, [...r]])),
    };
    const delivery = await verifyDelivery(
      { spool, entries: newEntries, ledger: newLedger },
      route,
      base.authority,
      signer,
      subtle,
      reuse,
      { state, spool: prior.spool, envelopes: indexes.envelopes, expected: indexes.expected },
    );
    reuse.current();
    // The warm self cursor includes projected outbound acceptances. With contradictory
    // delivery evidence, only full replay can check independently received self evidence
    // before projecting those acceptances. This also covers a conflict in this append.
    if (delivery.conflict) return;
    transferred = true;
    return {
      census: { ...previous.census, entries: inbound, delivery: { spool, entries, ledger } },
      delivery,
      indexes,
    };
  } finally {
    if (!transferred)
      eraseUnretained(
        [...incoming.values()].map((entry) => entry.event),
        records,
      );
  }
}

/** Compare the observable verified result, independently of continuation-only indexes. */
export function sameAccountLedger(a: AccountLedgerView, b: AccountLedgerView): boolean {
  const same = (a: unknown, b: unknown): boolean => {
    if (Object.is(a, b)) return true;
    if (a instanceof Uint8Array && b instanceof Uint8Array) return sameBytes(a, b);
    if (a instanceof Map && b instanceof Map)
      return a.size === b.size && [...a].every(([k, v]) => b.has(k) && same(v, b.get(k)));
    if (!a || !b || typeof a !== 'object' || typeof b !== 'object') return false;
    if (Array.isArray(a) !== Array.isArray(b)) return false;
    const ak = Object.keys(a),
      bk = Object.keys(b);
    return (
      ak.length === bk.length &&
      ak.every(
        (k) =>
          Object.hasOwn(b, k) &&
          same((a as Record<string, unknown>)[k], (b as Record<string, unknown>)[k]),
      )
    );
  };
  return (
    a.sourceCoverage === b.sourceCoverage &&
    same(a.census, b.census) &&
    same(a.delivery, b.delivery) &&
    same(a.inbound, b.inbound)
  );
}
