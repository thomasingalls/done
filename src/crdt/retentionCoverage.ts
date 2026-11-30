import { decodeNetworkEnvelope, openNetworkEnvelope } from '../../account-protocol/envelope';
import { decodeInboundPage } from '../../account-protocol/inboundTransport';
import { unhex } from '../../account-protocol/recovery';
import { guardedSubtle, type Bytes } from './custodyCrypto';
import { generationKey } from './generationKeys';
import { verifyHistoryInstall } from './historyInstall';
import { inboundEntryExtent, publisherContext, type inspectInbound } from './inboundLedger';
import type { LocalBaselineContext } from './localBaselineReplay';
import type { LocalBaseline } from './localBaselineRecord';
import type { OpenedRecord } from './contentRecord';
import { decodeSourceCapsule, eraseCapsule } from './sourceCapture';
import { networkRoute } from './spoolRecord';
import type { CpuCheckpoint } from './cpuBudget';
import { LocalBaselineError } from './localBaselineError';
import { compareIdentityCoverage, type IdentityCoverage } from './identityCoverage';

interface Evidence {
  saved: Bytes[];
  originals: Bytes[];
}
export function eraseOriginals(e: Evidence) {
  for (const b of e.originals) b.fill(0);
  e.originals.length = 0;
}
/** Called after protocol replay authenticates this exact census. Enumerate obligations from its
 * records, independently of which signature or coverage checks a resumed preparation reused. */
export async function retentionEvidence(
  records: readonly OpenedRecord[],
  census: ReturnType<typeof inspectInbound>,
  c: LocalBaselineContext,
  step: CpuCheckpoint,
  baseline?: LocalBaseline,
): Promise<Evidence> {
  const originals: Bytes[] = [],
    saved = records.filter((r) => r.kind === 'update' || r.kind === 'state').map((r) => r.bytes);
  if (baseline) saved.unshift(baseline.snapshot);
  const keys = new Map([
    ...(c.inbound.retainedGenerationKeys ?? []),
    [c.inbound.generation, c.inbound.generationKey] as const,
  ]);
  const signers = new Map<string, CryptoKey>(),
    subtle = guardedSubtle(c.assertCurrent);
  const pause = async () => {
    const wait = step();
    if (wait) await wait;
  };
  async function envelope(wire: Bytes, expected: string) {
    await pause();
    const e = decodeNetworkEnvelope(wire),
      base = publisherContext(c.inbound, expected);
    const route = {
      ...c.route,
      credential: expected,
      principal: base.publisher.principal,
      ...(base.history ? { history: base.history } : {}),
    };
    let signer = signers.get(expected);
    if (!signer) {
      signer = await subtle.importKey(
        'raw',
        unhex(base.publisher.publicKey, 32),
        'Ed25519',
        false,
        ['verify'],
      );
      signers.set(expected, signer);
    }
    const body = await openNetworkEnvelope(
      wire,
      networkRoute(route, e.epoch),
      signer,
      generationKey(keys, e.gen),
      subtle,
    );
    originals.push(...body.updates);
  }
  async function installation(wire: Bytes) {
    await pause();
    const checked = await verifyHistoryInstall(c.inbound, wire, undefined, c);
    originals.push(checked.update);
  }
  async function source(wire: Bytes) {
    await pause();
    const capsule = decodeSourceCapsule(wire, c.route);
    try {
      for (const s of capsule.sources) originals.push(s.bytes.slice());
    } finally {
      eraseCapsule(capsule);
    }
  }
  try {
    for (const bytes of census.delivery.spool.sources.values()) await source(bytes);
    for (const p of census.delivery.spool.positions) {
      if (p.wire) await envelope(p.wire, c.route.credential);
      for (const r of p.retries ?? []) await envelope(r.wire, c.route.credential);
    }
    for (const e of census.entries) {
      const page = decodeInboundPage(e.event.page),
        extent = inboundEntryExtent(e);
      for (let i = 0; i < extent.count; i++)
        await envelope(page.entries[extent.first + i]!.envelope, e.event.publisher);
    }
    for (const h of census.installations) await installation(h.record.bytes);
    if (baseline) {
      for (const s of baseline.sources) await source(s.record.bytes);
      if (baseline.own.receipt) await envelope(baseline.own.receipt.envelope, c.route.credential);
      for (const s of baseline.streams)
        if (s.receipt) await envelope(s.receipt.envelope, s.publisher);
      if (baseline.history) await installation(baseline.history.bytes);
    }
    c.assertCurrent();
    return { saved, originals };
  } catch (cause) {
    eraseOriginals({ saved, originals });
    throw cause;
  }
}

export class CoverageIdentityConflict extends Error {
  readonly code = 'coverage-identity-conflict';
  constructor() {
    super('coverage-identity-conflict');
  }
}
export type CoverageFailure = {
  stage: 'source' | 'transfer' | 'candidate';
  verdict: Exclude<IdentityCoverage, 'covered'>;
};
export async function checkSourceCoverage(
  representations: readonly Evidence[],
  step: CpuCheckpoint,
) {
  if (!representations.length) throw new LocalBaselineError('integrity');
  const combined = {
    saved: representations.flatMap((e) => e.saved),
    originals: representations.flatMap((e) => e.originals),
  };
  let failure: CoverageFailure | undefined;
  for (const e of representations.length === 1 ? representations : [combined, ...representations]) {
    const verdict = await compareIdentityCoverage(e.saved, e.originals, step);
    if (verdict === 'coverage-identity-conflict') throw new CoverageIdentityConflict();
    if (verdict === 'missing') throw new LocalBaselineError('integrity');
    if (verdict !== 'covered') failure = { stage: 'source', verdict };
  }
  return failure;
}
export async function checkReplacementCoverage(
  previous: readonly Evidence[],
  candidate: Evidence,
  step: CpuCheckpoint,
): Promise<CoverageFailure | undefined> {
  const observations = previous.flatMap((e) => [...e.saved, ...e.originals]);
  const transfer = await compareIdentityCoverage(
    candidate.saved,
    [...observations, ...candidate.originals],
    step,
  );
  if (transfer !== 'covered') return { stage: 'transfer', verdict: transfer };
  const independent = await compareIdentityCoverage(candidate.saved, candidate.originals, step);
  return independent === 'covered' ? undefined : { stage: 'candidate', verdict: independent };
}
