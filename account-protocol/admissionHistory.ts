import { proofWork, type ProofCheckpoint } from './proofWork.ts';
/** Verified admission/certification history. No storage, installation or send authority. */
import { parseRecoverySuccessor } from './recoveryTransition.ts';
import { verifySuccessor, type SuccessorBase, type AuthorityAnchor } from './successor.ts';
import { verifyCertificationSuccessor, parseCertificationSuccessor } from './contentDelivery.ts';
import {
  captureAuthority,
  captureSubject,
  decodePositionResponse,
  verifyPositionResponse,
  acceptanceLink,
  ZERO_REFUSAL,
  type Bytes,
  type DecisionAuthority,
  type DecisionEvidence,
  type PositionSubject,
} from './positionDecision.ts';
import {
  decodeNetworkEnvelope,
  verifyNetworkEnvelope,
  ENVELOPE_WIRE_LIMIT,
  type EnvelopeRoute,
} from './envelope.ts';
import { hex, unhex } from './recovery.ts';
import {
  verifyMembershipAnchor,
  verifyEarlyMembership,
  verifyRecoverySuccessor,
  membershipState,
  parseMembershipAdmission,
  parseMembershipCertification,
  parseMembershipCancellation,
  parseMembershipRotation,
  verifyMembershipAdmission,
  verifyMembershipCertification,
  verifyMembershipCancellation,
  verifyMembershipRotation,
  type VerifiedMembership,
} from './membership.ts';

export interface AdmissionHistory {
  readonly first: Readonly<DecisionAuthority>;
  readonly current: Readonly<DecisionAuthority>;
  readonly credential: string;
  readonly principal: string;
  readonly signingKey: string;
  readonly boundary: Readonly<{ position: number; link: string }>;
  readonly authorities: readonly Readonly<DecisionAuthority>[];
  readonly boundaries: readonly Readonly<{ position: number; link: string }>[];
  readonly finalization?: Readonly<{ position: number; link: string; epoch: number }>;
  readonly readers: readonly Readonly<{ id: string; publicKey: string }>[];
}
const verified = new WeakSet<AdmissionHistory>();
const publisherRoots = new WeakMap<AdmissionHistory, AdmissionHistory>();
const rosters = new WeakMap<
  AdmissionHistory,
  readonly Readonly<{ id: string; state: 'certified' | 'pending' }>[]
>();
interface PublisherTimeline {
  signingKey: string;
  authorities: AdmissionHistory['authorities'];
  boundaries: AdmissionHistory['boundaries'];
  finalization?: AdmissionHistory['finalization'];
}
interface ContinuationTimeline {
  membership: VerifiedMembership;
  memberships: ReadonlyMap<number, VerifiedMembership>;
  generations: ReadonlyMap<number, number>;
  minimumGenerations: ReadonlyMap<number, number>;
  readers: ReadonlyMap<number, AdmissionHistory['readers']>;
  publishers: ReadonlyMap<string, PublisherTimeline>;
}
const timelines = new WeakMap<AdmissionHistory, ContinuationTimeline>();
// Indexed by the exact verified transition, including when reached via a later publisher history.
const recoveryCheckpointDigests = new WeakMap<VerifiedMembership, string>();
const requireHistory = (history: AdmissionHistory) => {
  if (!verified.has(history)) throw Error('Unverified admission history');
  return history;
};
/** Captures through the protocol verifier before its first await; all returned fields are immutable. */
export async function verifyAdmissionHistory(
  input: unknown,
  base: SuccessorBase,
  held: AuthorityAnchor,
  checkpoint?: ProofCheckpoint,
): Promise<AdmissionHistory> {
  const capturedBase = structuredClone(base);
  const successor = await proofWork(
    checkpoint,
    verifySuccessor(input, capturedBase, held, checkpoint),
  );
  return verifyEarlyHistory(capturedBase, successor, checkpoint);
}
/** A real first-admission (or pending first enrollment) anchor for recovery. */
export async function verifyEarlyHistory(
  baseInput: SuccessorBase,
  admissionInput: unknown | null = null,
  checkpoint?: ProofCheckpoint,
): Promise<AdmissionHistory> {
  const base = structuredClone(baseInput),
    admission = structuredClone(admissionInput);
  const membership = await proofWork(
      checkpoint,
      verifyEarlyMembership(base, admission, checkpoint),
    ),
    state = membershipState(membership);
  const m = state.certificate.members[0]!;
  const first = captureAuthority({
    workspace: state.workspaceId,
    lineage: state.lineageId,
    tip: 1,
    head: base.receipt.offer.head,
    acceptanceKey: state.acceptancePublicKey,
  });
  const current = captureAuthority({ ...first, tip: state.epoch, head: state.head });
  const boundary = Object.freeze({
    position: state.heads.find((h) => h.credentialId === m.id)!.position,
    link: state.heads.find((h) => h.credentialId === m.id)!.link,
  });
  const authorities = Object.freeze(state.epoch === 1 ? [first] : [first, current]);
  const boundaries = Object.freeze(state.epoch === 1 ? [] : [boundary]);
  const readers = Object.freeze([Object.freeze({ id: m.id, publicKey: m.sPub })]);
  const result = Object.freeze({
    first,
    current,
    credential: m.id,
    principal: state.principalId,
    signingKey: m.sPub,
    boundary,
    authorities,
    boundaries,
    readers,
  });
  verified.add(result);
  rosters.set(
    result,
    Object.freeze(state.roster.map(({ id, state }) => Object.freeze({ id, state }))),
  );
  timelines.set(result, {
    membership,
    memberships: new Map([
      [
        1,
        state.epoch === 1
          ? membership
          : await proofWork(checkpoint, verifyEarlyMembership(base, undefined, checkpoint)),
      ],
      [state.epoch, membership],
    ]),
    generations: new Map(authorities.map((a) => [a.tip, 1])),
    minimumGenerations: new Map(authorities.map((a) => [a.tip, 1])),
    readers: new Map(authorities.map((a) => [a.tip, readers])),
    publishers: new Map([[m.id, { signingKey: m.sPub, authorities, boundaries }]]),
  });
  return result;
}
/** Extend the same publisher history only after verifying the exact two-device certification. */
export async function verifyCertificationHistory(
  input: unknown,
  admissionInput: unknown,
  base: SuccessorBase,
  held: { epoch: 3; head: string },
  checkpoint?: ProofCheckpoint,
): Promise<AdmissionHistory> {
  const captured = parseCertificationSuccessor(input);
  const capturedBase = structuredClone(base);
  if (held.epoch !== 3 || held.head !== captured.head) throw Error('Certification anchor changed');
  const admission = await proofWork(
    checkpoint,
    verifySuccessor(
      admissionInput,
      capturedBase,
      {
        epoch: 2,
        head: captured.epoch.parent,
      },
      checkpoint,
    ),
  );
  const prior = await proofWork(
    checkpoint,
    verifyAdmissionHistory(
      admission,
      capturedBase,
      {
        epoch: 2,
        head: admission.head,
      },
      checkpoint,
    ),
  );
  const certification = await proofWork(
    checkpoint,
    verifyCertificationSuccessor(captured, capturedBase, admission, undefined, checkpoint),
  );
  const current = captureAuthority({ ...prior.first, tip: 3, head: certification.head });
  const head = certification.epoch.heads.find((h) => h.credentialId === prior.credential)!;
  const boundary = Object.freeze({ position: head.position, link: head.link });
  const result = Object.freeze({
    ...prior,
    current,
    boundary,
    authorities: Object.freeze([...prior.authorities, current]),
    boundaries: Object.freeze([...prior.boundaries, boundary]),
    readers: Object.freeze(
      certification.epoch.roster.map((m) => Object.freeze({ id: m.id, publicKey: m.sPub })),
    ),
  });
  const membership = await proofWork(
    checkpoint,
    verifyMembershipAnchor(
      capturedBase,
      admission,
      certification,
      {
        epoch: 3,
        head: certification.head,
      },
      checkpoint,
    ),
  );
  const publishers = new Map<string, PublisherTimeline>();
  for (const m of result.readers)
    publishers.set(
      m.id,
      m.id === result.credential
        ? {
            signingKey: m.publicKey,
            authorities: result.authorities,
            boundaries: result.boundaries,
          }
        : {
            signingKey: m.publicKey,
            authorities: Object.freeze([current]),
            boundaries: Object.freeze([]),
          },
    );
  timelines.set(result, {
    membership,
    memberships: new Map([
      [1, historyMembershipAt(prior, 1)],
      [2, historyMembershipAt(prior, 2)],
      [3, membership],
    ]),
    generations: new Map([
      [1, 1],
      [2, 1],
      [3, 1],
    ]),
    minimumGenerations: new Map([
      [1, 1],
      [2, 1],
      [3, 1],
    ]),
    readers: new Map([
      [1, prior.readers],
      [2, prior.readers],
      [3, result.readers],
    ]),
    publishers,
  });
  verified.add(result);
  rosters.set(
    result,
    Object.freeze(certification.epoch.roster.map(({ id, state }) => Object.freeze({ id, state }))),
  );
  return result;
}
/** Extend exact signed ancestry; all per-publisher entry epochs and accepted cuts are retained. */
export async function extendMembershipHistory(
  input: unknown,
  prior: AdmissionHistory,
  checkpoint?: ProofCheckpoint,
): Promise<AdmissionHistory> {
  const held = requireHistory(prior),
    root = publisherRoots.get(held) ?? held;
  const timeline = timelines.get(root);
  if (!timeline) throw Error('Continuation requires the certified anchor');
  const proof =
    (input as { kind?: unknown } | null)?.kind === 'recovery-successor'
      ? parseRecoverySuccessor(input)
      : (input as { kind?: unknown } | null)?.kind === 'membership-admission'
        ? parseMembershipAdmission(input)
        : (input as { kind?: unknown } | null)?.kind === 'membership-cancellation'
          ? parseMembershipCancellation(input)
          : (input as { kind?: unknown } | null)?.kind === 'membership-rotation'
            ? parseMembershipRotation(input)
            : parseMembershipCertification(input);
  const membership =
    proof.kind === 'recovery-successor'
      ? await proofWork(checkpoint, verifyRecoverySuccessor(proof, timeline.membership, checkpoint))
      : proof.kind === 'membership-admission'
        ? await proofWork(
            checkpoint,
            verifyMembershipAdmission(proof, timeline.membership, checkpoint),
          )
        : proof.kind === 'membership-cancellation'
          ? await proofWork(
              checkpoint,
              verifyMembershipCancellation(proof, timeline.membership, checkpoint),
            )
          : proof.kind === 'membership-rotation'
            ? await proofWork(
                checkpoint,
                verifyMembershipRotation(proof, timeline.membership, checkpoint),
              )
            : await proofWork(
                checkpoint,
                verifyMembershipCertification(proof, timeline.membership, checkpoint),
              );
  const state = membershipState(membership);
  if (proof.kind === 'recovery-successor')
    recoveryCheckpointDigests.set(membership, proof.epoch.intent.checkpointDigest);
  const current = captureAuthority({
    ...root.current,
    tip: state.epoch,
    head: state.head,
    acceptanceKey: state.acceptancePublicKey,
  });
  const publishers = new Map<string, PublisherTimeline>();
  for (const [id, publisher] of timeline.publishers) {
    const finalization = state.finalized.find((h) => h.credential === id);
    const h = state.heads.find((h) => h.credentialId === id) ?? finalization;
    if (!h) throw Error('Missing publisher transition boundary');
    publishers.set(id, {
      signingKey: publisher.signingKey,
      ...(finalization
        ? {
            finalization: Object.freeze({
              position: finalization.position,
              link: finalization.link,
              epoch: finalization.epoch,
            }),
          }
        : {}),
      authorities: Object.freeze([...publisher.authorities, current]),
      boundaries: Object.freeze([
        ...publisher.boundaries,
        Object.freeze({ position: h.position, link: h.link }),
      ]),
    });
  }
  const readers = Object.freeze(
    state.certificate.members.map((m) => Object.freeze({ id: m.id, publicKey: m.sPub })),
  );
  for (const m of readers)
    if (!publishers.has(m.id))
      publishers.set(m.id, {
        signingKey: m.publicKey,
        authorities: Object.freeze([current]),
        boundaries: Object.freeze([]),
      });
  const own = publishers.get(root.credential)!;
  const result = Object.freeze({
    ...root,
    current,
    readers,
    authorities: own.authorities,
    boundaries: own.boundaries,
    boundary: own.boundaries.at(-1)!,
    ...(own.finalization ? { finalization: own.finalization } : {}),
  });
  verified.add(result);
  rosters.set(
    result,
    Object.freeze(state.roster.map(({ id, state }) => Object.freeze({ id, state }))),
  );
  timelines.set(result, {
    membership,
    memberships: new Map([...timeline.memberships, [state.epoch, membership]]),
    generations: new Map([...timeline.generations, [state.epoch, state.generation]]),
    minimumGenerations: new Map([
      ...timeline.minimumGenerations,
      [
        state.epoch,
        proof.kind === 'membership-admission' || proof.kind === 'recovery-successor'
          ? state.generation
          : (timeline.minimumGenerations.get(root.current.tip) ?? 1),
      ],
    ]),
    publishers,
    readers: new Map([...timeline.readers, [state.epoch, readers]]),
  });
  return historyPublisher(result, held.credential);
}
/** The continuation state is the same process-branded state that established this history. */
export function historyMembership(history: AdmissionHistory): VerifiedMembership {
  const h = requireHistory(history),
    state = timelines.get(publisherRoots.get(h) ?? h)?.membership;
  if (!state) throw Error('History has no certified membership anchor');
  return state;
}
/** Historical checkpoint eligibility, retained only from verified transitions. */
export function historyMembershipAt(history: AdmissionHistory, epoch: number): VerifiedMembership {
  const h = requireHistory(history),
    state = timelines.get(publisherRoots.get(h) ?? h)?.memberships.get(epoch);
  if (!state) throw Error('Unknown historical membership');
  return state;
}
export function historyRecoveryCheckpointDigest(history: AdmissionHistory, epoch: number) {
  return recoveryCheckpointDigests.get(historyMembershipAt(history, epoch));
}
/** Read the verified roster, including candidates not yet certified for sync. */
export function historyDevices(history: AdmissionHistory) {
  const checked = requireHistory(history);
  const roster = rosters.get(publisherRoots.get(checked) ?? checked);
  if (!roster) throw Error('Verified device roster is missing');
  return roster;
}
export function historyReader(
  history: AdmissionHistory,
  id: string,
  publicKey: string,
  authority: DecisionAuthority = history.current,
): boolean {
  const h = requireHistory(history),
    at = historyAuthority(h, authority);
  // Certification cannot retroactively authorize a reader in a pending roster.
  const timeline = timelines.get(publisherRoots.get(h) ?? h);
  if (timeline)
    return (
      timeline.readers.get(at.tip)?.some((r) => r.id === id && r.publicKey === publicKey) ?? false
    );
  if (at.tip < 3) return id === h.credential && publicKey === h.signingKey;
  return h.readers.some((r) => r.id === id && r.publicKey === publicKey);
}
/** Derive a publisher route only from already verified certification, never a caller's key hint. */
export function historyPublisher(history: AdmissionHistory, credential: string): AdmissionHistory {
  const checked = requireHistory(history);
  const h = publisherRoots.get(checked) ?? checked;
  if (credential === h.credential) return h;
  const publisher = timelines.get(h)?.publishers.get(credential);
  if (!publisher) throw Error('Uncertified publisher');
  const empty = Object.freeze({ position: 0, link: ZERO_REFUSAL });
  const { finalization: _ownFinalization, ...shared } = h;
  const result = Object.freeze({
    ...shared,
    ...(publisher.finalization ? { finalization: publisher.finalization } : {}),
    first: publisher.authorities[0]!,
    credential,
    signingKey: publisher.signingKey,
    boundary: publisher.boundaries.at(-1) ?? empty,
    authorities: publisher.authorities,
    boundaries: publisher.boundaries,
  });
  verified.add(result);
  publisherRoots.set(result, h);
  return result;
}
/** Both historical and current contexts must name an exact authenticated head, never just a tip. */
export function historyAuthority(
  history: AdmissionHistory,
  input: DecisionAuthority,
): Readonly<DecisionAuthority> {
  const h = requireHistory(history),
    a = captureAuthority(input),
    expected = h.authorities.find((v) => v.tip === a.tip);
  if (
    !expected ||
    a.workspace !== expected.workspace ||
    a.lineage !== expected.lineage ||
    a.tip !== expected.tip ||
    a.head !== expected.head ||
    a.acceptanceKey !== expected.acceptanceKey
  )
    throw Error('Authority is outside verified admission history');
  return expected;
}
/** Generation at an authenticated epoch; a current route cannot silently reuse its predecessor key. */
export function historyGeneration(history: AdmissionHistory, epoch = history.current.tip): number {
  const h = requireHistory(history);
  if (!h.authorities.some((a) => a.tip === epoch)) throw Error('Unknown history generation');
  return timelines.get(publisherRoots.get(h) ?? h)?.generations.get(epoch) ?? 1;
}
/** Admissions fence future uploads below the joining device's key, without rewriting accepted history. */
export function historyMinimumGeneration(
  history: AdmissionHistory,
  epoch = history.current.tip,
): number {
  const h = requireHistory(history);
  if (!h.authorities.some((a) => a.tip === epoch)) throw Error('Unknown history generation floor');
  return timelines.get(publisherRoots.get(h) ?? h)?.minimumGenerations.get(epoch) ?? 1;
}
/** Callers retain their own current route. This only resolves an old payload's compatible route. */
export function historyEnvelopeRoute(
  history: AdmissionHistory,
  input: EnvelopeRoute,
  epoch: number,
): EnvelopeRoute {
  const h = requireHistory(history),
    r = { ...input };
  if (
    r.v !== 2 ||
    r.workspace_id !== h.current.workspace ||
    r.credential_id !== h.credential ||
    r.gen !== historyGeneration(h, r.epoch) ||
    (h.finalization && epoch >= h.finalization.epoch) ||
    !h.authorities.some((a) => a.tip === r.epoch) ||
    !h.authorities.some((a) => a.tip === epoch) ||
    epoch > r.epoch
  )
    throw Error('Envelope is outside verified admission history');
  return { ...r, epoch, gen: historyGeneration(h, epoch) };
}
/** Original proof issuance and current eligibility are separate. Unknown evidence grants nothing. */
export async function verifyHistoryDecision(
  input: Bytes,
  expected: PositionSubject & { parent: string; previous: string },
  authority: DecisionAuthority,
  history: AdmissionHistory,
  subtle = crypto.subtle,
): Promise<DecisionEvidence> {
  const h = requireHistory(history),
    current = historyAuthority(h, authority),
    own = { ...captureSubject(expected), parent: expected.parent, previous: expected.previous };
  if (own.credential !== h.credential) throw Error('Unsupported admission publisher');
  if (
    h.finalization &&
    (own.position > h.finalization.position || own.epoch >= h.finalization.epoch)
  )
    return { kind: 'unknown' };
  if (!h.authorities.some((a) => a.tip === own.epoch)) return { kind: 'unknown' };
  // Parsing captures the wire before crypto; the existing verifier still checks every signature/link.
  let issuance = current;
  try {
    const response = decodePositionResponse(input);
    if (response.kind === 'accepted') {
      const index = h.boundaries.findIndex((b) => response.head.position <= b.position);
      const expected = index < 0 ? h.current : h.authorities[index]!;
      if (
        response.head.epoch > current.tip ||
        response.head.epoch !== expected.tip ||
        h.boundaries.some(
          (b) => response.head.position === b.position && response.head.link !== b.link,
        )
      )
        return { kind: 'unknown' };
      issuance = expected;
    }
  } catch {
    return { kind: 'unknown' };
  }
  return verifyPositionResponse(input, own, issuance, subtle);
}

/** Incremental, constant-retained-memory proof of the exact prefix named by the successor.
 * Each append verifies the creating signature and ciphertext digest. No decryption is needed here;
 * the custody owner must also establish source/content coverage before installing authority.
 */
export function createAdmissionPrefixVerifier(
  history: AdmissionHistory,
  subtle = crypto.subtle,
  /** Private local replay only: a MAC-authenticated prefix, checked under this historical epoch.
   * This is NOT wire evidence or an unchecked caller cursor. Ordinary callers start at zero. */
  retained?: { position: number; link: string; verifiedThroughEpoch: number },
) {
  const h = requireHistory(history);
  const start = retained && { ...retained };
  if (start) {
    unhex(start.link, 32);
    if (
      !Number.isSafeInteger(start.position) ||
      start.position < 0 ||
      start.position > h.boundary.position ||
      (!start.position && start.link !== ZERO_REFUSAL) ||
      !h.authorities.some((a) => a.tip === start.verifiedThroughEpoch) ||
      h.boundaries.some(
        (b, i) =>
          (h.authorities[i + 1]!.tip > start.verifiedThroughEpoch && b.position < start.position) ||
          (b.position === start.position && b.link !== start.link),
      )
    )
      throw Error('Invalid retained admission prefix');
  }
  let position = start?.position ?? 0,
    link = start?.link ?? ZERO_REFUSAL,
    busy = false,
    failed = false,
    finished = false;
  const route: EnvelopeRoute = {
    v: 2,
    workspace_id: h.first.workspace,
    credential_id: h.credential,
    epoch: h.first.tip,
    gen: 1,
  };
  return Object.freeze({
    async append(input: Bytes): Promise<void> {
      if (busy || failed || finished || position >= h.boundary.position) {
        failed = true;
        throw Error('Admission prefix operation is out of order');
      }
      busy = true;
      try {
        if (!(input instanceof Uint8Array) || input.length > ENVELOPE_WIRE_LIMIT)
          throw Error('Admission prefix envelope size');
        // Capture before key import; no caller-owned bytes survive the first await.
        const bytes = input.slice(),
          key = await subtle.importKey('raw', unhex(h.signingKey, 32), 'Ed25519', false, [
            'verify',
          ]),
          decoded = decodeNetworkEnvelope(bytes),
          boundaryIndex = h.boundaries.findIndex((b) => decoded.seq <= b.position),
          maxEpoch = h.authorities[boundaryIndex]?.tip;
        if (maxEpoch === undefined || decoded.epoch > maxEpoch)
          throw Error('Envelope crosses authority boundary');
        const e = await verifyNetworkEnvelope(
          bytes,
          historyEnvelopeRoute(
            h,
            { ...route, epoch: maxEpoch, gen: historyGeneration(h, maxEpoch) },
            decoded.epoch,
          ),
          key,
          subtle,
        );
        if (e.seq !== position + 1 || failed) throw Error('Admission prefix is incomplete');
        const next = await acceptanceLink(
          {
            workspace: e.workspace_id,
            credential: e.credential_id,
            position: e.seq,
            epoch: e.epoch,
            digest: hex(e.digest),
          },
          link,
          subtle,
        );
        if (failed) throw Error('Admission prefix was invalidated');
        link = next;
        position = e.seq;
        if (h.boundaries.some((b) => position === b.position && link !== b.link))
          throw Error('Admission prefix boundary changed');
      } catch (cause) {
        failed = true;
        throw cause;
      } finally {
        busy = false;
      }
    },
    finish(): Readonly<{ position: number; link: string }> {
      if (busy || failed || position !== h.boundary.position || link !== h.boundary.link) {
        failed = true;
        throw Error('Admission requires the complete matching accepted prefix');
      }
      finished = true;
      return Object.freeze({ position, link });
    },
  });
}
