/** Retained checkpoint attempts. Publication/admission are distinct from installation and pruning. */
import { historyRequestFresh } from './historyRequestLifetime';
import { automaticDiscardEligible } from './automaticHistoryDiscard';
import { closed } from '../../account-protocol/preparation';
import { same } from '../../account-protocol/admission';
import { unhex } from '../../account-protocol/recovery';
import { membershipState, type VerifiedMembership } from '../../account-protocol/membership';
import {
  EMPTY_HISTORY_CHECKPOINT,
  HISTORY_CHECKPOINT_LIMIT,
  HISTORY_ADMISSION_LIMIT,
  HISTORY_INSTALL_LIMIT,
  historyInstallBytes,
  parseHistoryCheckpoint,
  parseHistoryCheckpointAdmission,
  historyCheckpointHash,
  verifyHistoryCheckpoint,
  verifyHistoryCheckpointParent,
  verifyHistoryCheckpointAdmission,
  verifyHistoryHeads,
  type HistoryCheckpoint,
  type HistoryCheckpointAdmission,
} from '../../account-protocol/historyCheckpoint';
import {
  parseHistoryCatalog,
  verifyHistoryCatalog,
  parseHistoryExchange,
  historyExchangeMessage,
  verifyHistoryCheckpointPage,
  HISTORY_EXCHANGE_REQUEST_LIFETIME_MS,
  type HistoryCatalog,
  type HistoryExchange,
  type HistoryCheckpointPage,
} from '../../account-protocol/historyExchange';
import { hex, random, type Bytes } from '../crdt/custodyCrypto';
import {
  HISTORY_REPLAY_EVENTS,
  HistoryReplayLimit,
  historyReplayPositions,
} from './historyReplayBound';
import {
  HistoryAccountMoved,
  HistoryRefusal,
  UnacceptedCheckpointWriting,
  namedHistoryFailure,
} from './historyFailure';

export interface HistoryMaintenanceProgress {
  v: 1;
  kind: 'history-maintenance-progress';
  workspaceId: string;
  lineageId: string;
  credentialId: string;
  catalog: HistoryCatalog | null;
  discard: string | null;
  attempt: {
    checkpoint: HistoryCheckpoint;
    admission: HistoryCheckpointAdmission | null;
  } | null;
}
export const HISTORY_PROGRESS_LIMIT = HISTORY_CHECKPOINT_LIMIT + HISTORY_ADMISSION_LIMIT + 8192;
export function parseHistoryMaintenanceProgress(input: unknown): HistoryMaintenanceProgress {
  if (JSON.stringify(input).length > HISTORY_PROGRESS_LIMIT)
    throw Error('History progress too large');
  const r = closed(input, [
    'v',
    'kind',
    'workspaceId',
    'lineageId',
    'credentialId',
    'catalog',
    'attempt',
    'discard',
  ]);
  if (r['v'] !== 1 || r['kind'] !== 'history-maintenance-progress')
    throw Error('Invalid history progress');
  unhex(r['workspaceId'], 16);
  unhex(r['lineageId'], 32);
  unhex(r['credentialId'], 16);
  if (r['discard'] !== null) unhex(r['discard'], 32);
  let attempt: HistoryMaintenanceProgress['attempt'] = null;
  if (r['attempt'] !== null) {
    const a = closed(r['attempt'], ['checkpoint', 'admission']);
    attempt = {
      checkpoint: parseHistoryCheckpoint(a['checkpoint']),
      admission: a['admission'] === null ? null : parseHistoryCheckpointAdmission(a['admission']),
    };
  }
  return {
    v: 1,
    kind: 'history-maintenance-progress',
    workspaceId: r['workspaceId'] as string,
    lineageId: r['lineageId'] as string,
    credentialId: r['credentialId'] as string,
    discard: r['discard'] as string | null,
    catalog: r['catalog'] === null ? null : parseHistoryCatalog(r['catalog']),
    attempt,
  };
}
export interface HistoryMaintenanceOwner {
  authority: VerifiedMembership;
  credentialId: string;
  /** Resolve only from the actual slot's verified membership chain. */
  authorityAt(epoch: number, head: string): Promise<VerifiedMembership>;
  sign(message: Bytes): Promise<string>;
  /** Native owner cold-replays admitted sources and exact accepted cuts, and adds nothing else: no
   * local original that the service has not accepted (phase 571). */
  prepare(
    previous: HistoryCheckpoint | null,
    heads: HistoryCheckpoint['heads'],
    sources: HistoryCheckpoint['sources'],
  ): Promise<HistoryCheckpoint>;
  /** Independent cold replay; never sign merely because the producer or service signed. The
   * proposal must equal that replay (phase 571). */
  admit(checkpoint: HistoryCheckpoint): Promise<HistoryCheckpointAdmission>;
  /** Called before a prune is sent, for every slice, with the two admitted snapshots and the
   * service's signed boundary: where its surviving uploads begin and how far each stream goes now.
   * Compare them, and throw to send nothing (phases 887 and 889). Returns how many uploads were
   * read that had not been compared before. */
  beforePrune(
    latest: HistoryCheckpoint,
    previous: HistoryCheckpoint,
    boundary: HistoryCheckpointPage,
  ): Promise<number>;
}
export interface HistoryMaintenanceIO {
  /** Keep this owner’s signed admission for the gated automatic prune after a manual Verify. */
  retainAdmissionForPrune?: boolean;
  signal: AbortSignal;
  now?(): number;
  load(): Promise<unknown>;
  /** Authenticated atomic compare-and-replace under the actual slot permit. */
  replace(
    before: HistoryMaintenanceProgress | null,
    next: HistoryMaintenanceProgress,
  ): Promise<void>;
  exchange(request: HistoryExchange): Promise<unknown>;
  /** Optional (phase 578): runs one exchange. `attempt` builds, signs and sends a fresh request each
   * time it is called, so the hook may wait before calling it (pacing) and call it again after a
   * refusal that executed nothing. Without it, `attempt` runs once. */
  request?<T>(attempt: () => Promise<T>): Promise<T>;
}
export type HistoryMaintenanceCommand =
  | 'inspect'
  | 'create'
  | 'resume'
  | 'verify'
  | 'discard'
  | 'prune';
/** Private to one Worker command. Only the checkpoint hash crosses the scheduler/owner boundary.
 * Manual commands and the page status keep their existing shape. */
export interface AutomaticHistoryRequest {
  readonly command: HistoryMaintenanceCommand;
  readonly discardTarget: string | undefined;
  observedOwn(hash: string): void;
  /** Private scheduling hint. The owner independently verifies the pair again before pruning. */
  readonly pruneTarget?: string;
  observedAdmission?(hash: string): void;
}
export type HistoryOwnerCommand = HistoryMaintenanceCommand | AutomaticHistoryRequest;

/** Which snapshot is larger than devices running this build can install (phase 544). */
export type HistorySnapshotRole = 'new' | 'saved' | 'pending' | 'latest';
export interface HistorySnapshotTooLarge {
  snapshot: HistorySnapshotRole;
  /** Bytes a device's installation needs, per `historyInstallBytes`. */
  needed: number;
  /** HISTORY_INSTALL_LIMIT. */
  allowed: number;
}
/** What installing the latest verified snapshot takes while devices running this build can install
 * it (phase 566). Display only: nothing is decided from it. */
export interface HistorySnapshotSize {
  /** Bytes a device's installation needs, per `historyInstallBytes`; at most `allowed`. */
  needed: number;
  /** HISTORY_INSTALL_LIMIT. */
  allowed: number;
}
/** This device's own saved snapshot that no device has admitted, or its unfinished cancellation
 * (phase 547). `sendable`: nothing on the service stands in its way. `waiting`: it is the snapshot
 * waiting for verification. `blocked`: another device's snapshot is waiting for verification, so
 * this one cannot be sent now. `superseded`: the service has admitted another snapshot since it was
 * made, so it can never be sent. `stale`: the account's membership or carried sources changed, so it
 * can never be sent. `cancelling`: it was discarded here and the service has not recorded that yet. */
export type HistorySavedSnapshot =
  | 'sendable'
  | 'waiting'
  | 'blocked'
  | 'superseded'
  | 'stale'
  | 'cancelling';
/** Accepted positions since the latest admitted snapshot (from genesis before the first), and the
 * replay bound they are measured against (phase 547). Reported when history is checked. */
export interface HistoryPositions {
  since: number;
  /** Older bounded owners may still report a hard replay limit. */
  allowed?: number;
}
/** Preparing (`new`) or verifying (`pending`) a snapshot here would read more positions than one
 * replay may. Found before any position was read; nothing was saved, published or admitted. */
export interface HistoryReplayRefused {
  snapshot: 'new' | 'pending';
  needed: number;
  allowed: number;
}
export interface HistoryMaintenanceStatus {
  sequence: number;
  pending: 'none' | 'resume' | 'verify' | 'waiting' | 'stale';
  canDiscard: boolean;
  pruned?: true;
  /** A verified intermediate slice for this device's still-saved exact admission. */
  prunePending?: string;
  /** Private scheduling request after a confirmed automatic prune. Discovery has its own turn. */
  inspectAfterPrune?: true;
  /** Present when a snapshot this command met could not be installed by devices running this
   * build. Because of it, nothing was saved, published, admitted or pruned for that snapshot. */
  tooLarge?: HistorySnapshotTooLarge;
  saved?: HistorySavedSnapshot;
  positions?: HistoryPositions;
  replay?: HistoryReplayRefused;
  /** The catalog moved while creating, or a conditional discard or prune lost its target. */
  raced?: true;
  /** Reported with `positions` when there is a latest verified snapshot that devices running this
   * build can install (phase 566). A snapshot too large to install is reported as `tooLarge`. */
  latestSize?: HistorySnapshotSize;
}
/** Null when every device running this build can install the checkpoint. */
export function historySnapshotTooLarge(
  snapshot: HistorySnapshotRole,
  checkpoint: HistoryCheckpoint,
): HistorySnapshotTooLarge | null {
  const needed = historyInstallBytes(checkpoint);
  return needed > HISTORY_INSTALL_LIMIT
    ? { snapshot, needed, allowed: HISTORY_INSTALL_LIMIT }
    : null;
}
/** Null when the checkpoint is too large for devices running this build: exactly when
 * `historySnapshotTooLarge` is not null (phase 566). */
export function historySnapshotSize(checkpoint: HistoryCheckpoint): HistorySnapshotSize | null {
  const needed = historyInstallBytes(checkpoint);
  return needed > HISTORY_INSTALL_LIMIT ? null : { needed, allowed: HISTORY_INSTALL_LIMIT };
}
/** One serial owner operation. An unavailable/untrusted reply never erases the retained attempt. */
export async function runHistoryMaintenance(
  input: HistoryMaintenanceOwner,
  operation: HistoryOwnerCommand,
  io: HistoryMaintenanceIO,
): Promise<HistoryMaintenanceStatus> {
  const automatic = typeof operation === 'string' ? undefined : operation;
  const command = typeof operation === 'string' ? operation : operation.command;
  const authority = input.authority,
    p = membershipState(authority),
    credentialId = input.credentialId,
    owner = {
      authorityAt: input.authorityAt.bind(input),
      sign: input.sign.bind(input),
      prepare: input.prepare.bind(input),
      admit: input.admit.bind(input),
      beforePrune: input.beforePrune.bind(input),
    },
    guard = () => io.signal.throwIfAborted();
  guard();
  if (!p.certificate.members.some((m) => m.id === credentialId))
    throw Error('History maintenance requires a certified owner');
  const read = async () => {
    guard();
    const raw = await io.load();
    guard();
    return raw === null ? null : parseHistoryMaintenanceProgress(raw);
  };
  let retained = await read();
  const scope = { workspaceId: p.workspaceId, lineageId: p.lineageId, credentialId };
  if (retained && Object.entries(scope).some(([k, v]) => retained![k as keyof typeof scope] !== v))
    throw Error('History progress belongs to another owner');
  const current = () =>
    retained ?? {
      v: 1 as const,
      kind: 'history-maintenance-progress' as const,
      ...scope,
      catalog: null,
      attempt: null,
      discard: null,
    };
  const durable = async () => {
    if (!same(await read(), retained))
      throw new HistoryRefusal('history-local-progress', 'History progress changed');
    guard();
  };
  const save = async (next: HistoryMaintenanceProgress) => {
    const captured = parseHistoryMaintenanceProgress(next);
    await durable();
    await io.replace(structuredClone(retained), structuredClone(captured));
    const cold = await read();
    if (!same(cold, captured))
      throw new HistoryRefusal('history-local-progress', 'History progress did not persist');
    retained = cold;
  };
  const verify = async (
    checkpoint: HistoryCheckpoint,
    admission: HistoryCheckpointAdmission | null,
  ) => {
    const at = await owner.authorityAt(checkpoint.manifest.epoch, checkpoint.manifest.epochHead);
    const c = await verifyHistoryCheckpoint(checkpoint, at);
    if (c.manifest.workspaceId !== p.workspaceId || c.manifest.lineageId !== p.lineageId)
      throw new HistoryRefusal('history-reply-unverified', 'History checkpoint account changed');
    if (admission) await verifyHistoryCheckpointAdmission(admission, c, at);
    guard();
  };
  if (retained?.catalog)
    await verifyHistoryCatalog(retained.catalog, p.pin, p.workspaceId, p.lineageId);
  if (retained?.attempt) {
    const a = retained.attempt;
    await verify(a.checkpoint, a.admission);
    if (
      a.admission
        ? a.admission.admittingCredential !== credentialId
        : a.checkpoint.manifest.producer !== credentialId
    )
      throw Error('Retained history attempt belongs to another actor');
  }
  /** A reply that does not verify is named as such, unless a more particular code was given. */
  const unverified = async <T>(check: () => Promise<T>): Promise<T> => {
    try {
      return await check();
    } catch (cause) {
      if (namedHistoryFailure(cause) || io.signal.aborted) throw cause;
      throw new HistoryRefusal(
        'history-reply-unverified',
        cause instanceof Error ? cause.message : 'History reply did not verify',
        { cause },
      );
    }
  };
  const acceptCatalog = async (catalog: HistoryCatalog) => {
    const held = retained?.catalog;
    if (
      held &&
      (catalog.sequence < held.sequence ||
        (catalog.sequence === held.sequence &&
          (catalog.latest !== held.latest || catalog.previous !== held.previous)))
    )
      throw new HistoryRefusal('history-reply-unverified', 'History catalog regressed or forked');
    if (!same(held, catalog)) await save({ ...current(), catalog });
  };
  const send = <T>(attempt: () => Promise<T>): Promise<T> =>
    io.request ? io.request(attempt) : attempt();
  const exchange = async (action: HistoryExchange['action'], payload: unknown) => {
    // Phase 578: built and signed inside the attempt, so a wait for the allowance comes before
    // signing, and a request refused for capacity is signed afresh. Progress is checked before the
    // request's expiry is created, since that check can go through the storage queue, and again
    // once it is signed, for anything saved meanwhile (from memory unless custody changed). If that
    // second check took long enough to eat into the request's lifetime, the request is not sent: it
    // is built and signed afresh.
    const { request, raw } = await send(async () => {
      for (;;) {
        guard();
        await durable();
        const created = io.now?.() ?? Date.now();
        const request = parseHistoryExchange({
          v: 1,
          kind: 'history-checkpoint-request',
          ...scope,
          epoch: p.epoch,
          head: p.head,
          nonce: hex(random(32)),
          expiresAt: created + HISTORY_EXCHANGE_REQUEST_LIFETIME_MS,
          action,
          payload,
          signature: '00'.repeat(64),
        });
        request.signature = await owner.sign(await historyExchangeMessage(request));
        await durable();
        guard();
        if (!historyRequestFresh(created, io.now?.() ?? Date.now())) continue;
        return { request, raw: await io.exchange(structuredClone(request)) };
      }
    });
    guard();
    const page = await unverified(async () => {
      const page = await verifyHistoryCheckpointPage(raw, request, p.pin);
      verifyHistoryHeads(page.heads, authority);
      if (page.checkpoint) await verify(page.checkpoint, page.admission);
      else if (page.admission) {
        const attempt = retained?.attempt;
        if (
          action !== 'admit' ||
          !attempt ||
          (await historyCheckpointHash(attempt.checkpoint)) !== page.admission.checkpointHash
        )
          throw Error('Unexpected history completion receipt');
        await verify(attempt.checkpoint, page.admission);
      }
      return page;
    });
    if (
      action === 'read' &&
      page.checkpoint &&
      ((payload === 'latest' && page.checkpoint.manifest.sequence !== page.catalog.sequence) ||
        (payload === 'previous' &&
          page.checkpoint.manifest.sequence !== page.catalog.sequence - 1) ||
        (payload === 'pending' &&
          (page.checkpoint.manifest.sequence !== page.catalog.sequence + 1 ||
            page.checkpoint.manifest.parent !== page.catalog.latest)))
    )
      throw new HistoryRefusal('history-advanced', 'History catalog sequence changed');
    await acceptCatalog(page.catalog);
    return page;
  };
  /** This device's own saved snapshot that no device has admitted. */
  const own = () => (retained?.attempt && !retained.attempt.admission ? retained.attempt : null);
  /** Where this device's own saved snapshot stands against an authenticated catalog (phase 547). */
  const savedState = (
    page: HistoryCheckpointPage,
    hash: string | undefined,
  ): HistorySavedSnapshot | undefined => {
    const c = page.catalog,
      mine = own();
    if (!mine || !hash) return retained?.discard ? 'cancelling' : undefined;
    if (retained?.discard === hash) return 'cancelling';
    if (hash === c.pending) return 'waiting';
    // Already admitted, its reply lost: resuming reconciles it, and it is never discarded here.
    if (hash === c.latest || hash === c.previous) return undefined;
    const m = mine.checkpoint.manifest;
    if (m.epochHead !== p.head || !same(mine.checkpoint.sources, page.sources)) return 'stale';
    if (m.parent !== c.latest) return 'superseded';
    return c.pending === EMPTY_HISTORY_CHECKPOINT ? 'sendable' : 'blocked';
  };
  /** Another device's snapshot is pending, so the service would refuse a saved cancellation. */
  const deferred = (page: { catalog: HistoryCatalog }) =>
    !!retained?.discard &&
    page.catalog.pending !== EMPTY_HISTORY_CHECKPOINT &&
    page.catalog.pending !== retained.discard;
  const describe = async (
    page: HistoryCheckpointPage,
    latest?: HistoryCheckpoint | null,
    ownHash?: string,
  ): Promise<HistoryMaintenanceStatus> => {
    const cp = page.checkpoint;
    // A latest snapshot with a size is within the limit, so its install bytes are not computed
    // again to refuse it (phase 566).
    const latestSize = latest ? historySnapshotSize(latest) : null;
    const tooLarge =
      (cp && historySnapshotTooLarge('pending', cp)) ||
      (latest && !latestSize && historySnapshotTooLarge('latest', latest));
    const mine = own();
    const hash = ownHash ?? (mine ? await historyCheckpointHash(mine.checkpoint) : undefined);
    if (hash) automatic?.observedOwn(hash);
    const saved = savedState(page, hash);
    // The saved attempt is the proposal this device is cancelling, kept while another device's
    // snapshot waits: it can never be sent, so it does not make the state "resume" (phase 551).
    const moot = !!hash && deferred(page) && hash === retained?.discard;
    return {
      ...(tooLarge ? { tooLarge } : {}),
      ...(saved ? { saved } : {}),
      ...(latest !== undefined
        ? {
            positions: {
              since: historyReplayPositions(page.heads, latest?.heads ?? []),
            },
          }
        : {}),
      ...(latestSize ? { latestSize } : {}),
      sequence: page.catalog.sequence,
      pending: !cp
        ? retained?.attempt || retained?.discard
          ? 'resume'
          : 'none'
        : cp.manifest.epochHead !== p.head || !same(cp.sources, page.sources)
          ? 'stale'
          : retained?.attempt && !moot
            ? 'resume'
            : cp.manifest.producer !== credentialId || p.certificate.members.length === 1
              ? 'verify'
              : 'waiting',
      canDiscard:
        (!!cp && (cp.manifest.epochHead !== p.head || cp.manifest.producer === credentialId)) ||
        (saved !== undefined && saved !== 'cancelling') ||
        (saved === 'cancelling' && !deferred(page)),
    };
  };
  const refused = async (
    page: HistoryCheckpointPage,
    snapshot: HistoryReplayRefused['snapshot'],
    needed: number,
    allowed = HISTORY_REPLAY_EVENTS,
  ): Promise<HistoryMaintenanceStatus> => ({
    ...(await describe(page)),
    replay: { snapshot, needed, allowed },
  });
  // Only this device's still-retained, signed admission can arm automatic pruning.
  // Keep that existing attempt across close/lost replies until the exact prune is confirmed.
  const keepAdmittingAttempt = io.retainAdmissionForPrune || !!automatic?.observedAdmission;
  const pendingPrune = (page: HistoryCheckpointPage) => {
    const saved = retained?.attempt;
    if (!keepAdmittingAttempt || !saved?.admission || !page.admission || page.catalog.sequence < 2)
      return undefined;
    const a = saved.admission;
    if (
      a.admittingCredential !== credentialId ||
      a.checkpointHash !== page.catalog.latest ||
      !same(a, page.admission) ||
      historySnapshotTooLarge('latest', saved.checkpoint)
    )
      return undefined;
    return a.checkpointHash;
  };
  const finish = async (page: HistoryCheckpointPage): Promise<HistoryMaintenanceStatus> => {
    if (page.admission) {
      const target = pendingPrune(page);
      if (target && !retained?.discard) automatic?.observedAdmission?.(target);
      else await save({ ...current(), attempt: null });
      return { sequence: page.catalog.sequence, pending: 'none', canDiscard: false } as const;
    }
    const cp = page.checkpoint!;
    if (cp.manifest.epochHead !== p.head || !same(cp.sources, page.sources))
      return { ...(await describe(page)), pending: 'stale' as const };
    if (cp.manifest.producer === credentialId && p.certificate.members.length > 1)
      return { ...(await describe(page)), pending: 'waiting', canDiscard: true } as const;
    // Admission makes it the snapshot every device installs and pruning relies on.
    if (historySnapshotTooLarge('pending', cp)) return describe(page);
    let admission = retained?.attempt?.admission;
    if (!admission) {
      try {
        admission = await owner.admit(structuredClone(cp));
      } catch (cause) {
        // A transport refusal cannot establish what this account's own replay contained.
        // Persist the exact cancellation intent before dispatch, just like manual discard.
        if (
          automatic &&
          cause instanceof UnacceptedCheckpointWriting &&
          p.certificate.members.length === 1 &&
          cp.manifest.producer === credentialId &&
          !retained?.discard &&
          retained?.attempt &&
          !retained.attempt.admission &&
          page.catalog.pending === cause.checkpointHash &&
          (await historyCheckpointHash(cp)) === cause.checkpointHash &&
          (await historyCheckpointHash(retained.attempt.checkpoint)) === cause.checkpointHash
        )
          return cancel(cause.checkpointHash);
        if (!(cause instanceof HistoryReplayLimit)) throw cause;
        return refused(page, 'pending', cause.needed, cause.allowed);
      }
      await verify(cp, admission);
      if (admission.admittingCredential !== credentialId)
        throw Error('History admitting actor changed');
      await save({ ...current(), attempt: { checkpoint: cp, admission } });
    }
    const admitted = await exchange('admit', admission);
    // A cancellation kept while this snapshot was pending named a proposal at or below its
    // sequence. With this snapshot latest, that proposal can never be published (phase 547).
    const hash = await historyCheckpointHash(cp);
    const fenced =
      !!retained?.discard && retained.discard !== hash && admitted.catalog.latest === hash;
    const target = pendingPrune(admitted);
    if (target && (!retained?.discard || fenced)) {
      if (fenced) await save({ ...current(), discard: null });
      automatic?.observedAdmission?.(target);
    } else {
      await save({ ...current(), attempt: null, ...(fenced ? { discard: null } : {}) });
    }
    return { sequence: admitted.catalog.sequence, pending: 'none', canDiscard: false } as const;
  };
  const cancel = async (hash: string) => {
    // A saved admission of another snapshot is kept so that resuming can reconcile it, and a
    // cancellation kept for later is restored once this one is recorded (phase 547).
    const held = retained?.attempt,
      later = retained?.discard && retained.discard !== hash ? retained.discard : null;
    const keep =
      held?.admission && (await historyCheckpointHash(held.checkpoint)) !== hash ? held : null;
    await save({ ...current(), discard: hash });
    const page = await exchange('discard', hash);
    await save({ ...current(), attempt: keep, discard: later });
    return { sequence: page.catalog.sequence, pending: 'none', canDiscard: false } as const;
  };
  // A conditional discard must inspect its own target before it can finish any saved intent.
  const conditionalDiscard = automatic && command === 'discard';
  if (
    retained?.discard &&
    command !== 'inspect' &&
    !conditionalDiscard &&
    !(automatic && command === 'prune')
  ) {
    // The service refuses a cancellation while another device's snapshot is pending, and the
    // saved catalog says when one was. Then confirm on a fresh catalog before keeping it.
    const known = retained.catalog;
    if (!known || !deferred({ catalog: known }) || !deferred(await exchange('read', 'catalog')))
      try {
        return await cancel(retained.discard);
      } catch (cause) {
        // A cancellation recorded while its reply was lost leaves the saved catalog showing the
        // cancelled snapshot pending, and another device may have published since. The refusal
        // is unsigned, so it only prompts a fresh authenticated catalog, which decides (phase 551).
        if (
          namedHistoryFailure(cause) !== 'history-checkpoint-conflict' ||
          !deferred(await exchange('read', 'catalog'))
        )
          throw cause;
      }
    // Kept until that snapshot is admitted or discarded; it never blocks verifying it. A saved
    // attempt of the proposal being cancelled cannot be published meanwhile (phase 547).
    const mine = own();
    if (mine && (await historyCheckpointHash(mine.checkpoint)) === retained.discard)
      await save({ ...current(), attempt: null });
  }
  if (command === 'resume' && retained?.attempt) {
    const { checkpoint, admission } = retained.attempt;
    // An earlier build may have saved it. Admitting someone else's snapshot is checked in finish.
    const tooLarge = admission ? null : historySnapshotTooLarge('saved', checkpoint);
    if (tooLarge) {
      if (automatic) automatic.observedOwn(await historyCheckpointHash(checkpoint));
      return {
        sequence: retained.catalog?.sequence ?? 0,
        pending: 'resume',
        canDiscard: true,
        tooLarge,
      };
    }
    // A signed catalog at or beyond this admission's sequence fixes the winner. It can have
    // advanced by several checkpoints while closed, beyond the two snapshots still retained.
    if (
      keepAdmittingAttempt &&
      admission &&
      (retained.catalog?.sequence ?? 0) >= checkpoint.manifest.sequence
    ) {
      const latest = await exchange('read', 'latest');
      if (!latest.admission)
        throw new HistoryRefusal('history-reply-unverified', 'Missing admitted snapshot');
      return finish(latest);
    }
    // Fresh request identity, exact saved semantic bytes; the service also resolves historical retries.
    return finish(await exchange('publish', checkpoint));
  }
  const latest = await exchange('read', 'latest');
  const pending = await exchange('read', 'pending');
  if (
    pending.catalog.latest !== latest.catalog.latest ||
    pending.catalog.sequence !== latest.catalog.sequence
  )
    throw new HistoryAccountMoved(
      'history-advanced',
      'History advanced while reading; retry against its new baseline',
    );
  if (pending.checkpoint)
    await unverified(() => verifyHistoryCheckpointParent(pending.checkpoint!, latest.checkpoint));
  const target = pendingPrune(latest);
  if (command === 'inspect') {
    const status = await describe(pending, latest.checkpoint);
    if (target && !retained?.discard) {
      automatic?.observedAdmission?.(target);
      return pending.checkpoint ? status : { ...status, pending: 'none' };
    }
    return status;
  }
  if (command === 'prune') {
    if (automatic && (!target || target !== automatic.pruneTarget || retained?.discard))
      return { ...(await describe(pending, latest.checkpoint)), raced: true };
    if ((!automatic && retained?.attempt && !target) || retained?.discard)
      throw new HistoryRefusal(
        'history-finish-saved',
        'Finish saved history maintenance before pruning',
      );
    const latestPair = await exchange('read', 'latest'),
      previous = await exchange('read', 'previous');
    // The catalog moved between the two signed reads: another device admitted a snapshot. With
    // the same catalog, the service keeps both admitted snapshots, so a missing one is not a race.
    if (
      latestPair.catalog.latest !== previous.catalog.latest ||
      latestPair.catalog.previous !== previous.catalog.previous
    )
      throw new HistoryAccountMoved(
        'history-prune-unchanged',
        'Pruning requires two unchanged admitted snapshots',
      );
    if (
      !latestPair.checkpoint ||
      !latestPair.admission ||
      !previous.checkpoint ||
      !previous.admission
    )
      throw new HistoryRefusal(
        'history-prune-unchanged',
        'Pruning requires two unchanged admitted snapshots',
      );
    if (
      target &&
      (latestPair.catalog.latest !== target ||
        latestPair.admission.admittingCredential !== credentialId)
    )
      throw new HistoryAccountMoved(
        'history-prune-unchanged',
        'The admission selected for pruning changed',
      );
    await unverified(() =>
      verifyHistoryCheckpointParent(latestPair.checkpoint!, previous.checkpoint!),
    );
    // A device behind the pruned floor can only continue by installing the latest snapshot.
    const tooLarge = historySnapshotTooLarge('latest', latestPair.checkpoint);
    if (tooLarge)
      return {
        sequence: latestPair.catalog.sequence,
        pending: 'none',
        canDiscard: false,
        tooLarge,
      };
    // Nothing brings an upload back once this is sent, so whoever made these snapshots, and with
    // whatever build, this device compares the uploads itself first (phase 887).
    // Reading can take a while, so what arrived meanwhile is compared once more. Not again after
    // that: with someone writing all the time it would never end, and the next slice looks again.
    const pair = {
      latest: latestPair.catalog.latest,
      previous: latestPair.catalog.previous,
    };
    for (let pass = 0; pass < 2; pass++) {
      const boundary = await exchange('retained', pair);
      const read = await owner.beforePrune(latestPair.checkpoint, previous.checkpoint, boundary);
      guard();
      if (!read) break;
    }
    const page = await exchange(automatic ? 'prune-step' : 'prune', pair);
    if (target && page.remaining !== undefined && page.remaining > 0) {
      // Only a verified reply for this exact pair reaches here. Preserve the admission.
      return {
        sequence: page.catalog.sequence,
        pending: 'none',
        canDiscard: false,
        prunePending: target,
      };
    }
    if (target) {
      if (page.catalog.latest !== target)
        throw new HistoryAccountMoved('history-prune-unchanged', 'The pruned snapshot changed');
      await save({ ...current(), attempt: null });
      if (automatic && page.catalog.pending !== EMPTY_HISTORY_CHECKPOINT)
        return {
          sequence: page.catalog.sequence,
          pending: 'none',
          canDiscard: false,
          pruned: true,
          inspectAfterPrune: true,
        };
    }
    return { sequence: page.catalog.sequence, pending: 'none', canDiscard: false, pruned: true };
  }
  if (command === 'discard') {
    const mine = own();
    const hash = mine ? await historyCheckpointHash(mine.checkpoint) : undefined;
    if (conditionalDiscard) {
      const status = await describe(pending, latest.checkpoint, hash);
      // A normal-size sendable attempt must survive. Resume may previously have refused this
      // exact saved checkpoint for size; recompute its size before deciding to cancel it.
      if (
        !mine ||
        retained?.discard ||
        !status.saved ||
        hash !== automatic.discardTarget ||
        !(
          automaticDiscardEligible(status) ||
          (status.saved === 'sendable' && historySnapshotTooLarge('saved', mine.checkpoint))
        )
      )
        return { ...status, raced: true };
    }
    if (mine && hash) {
      const state = savedState(pending, hash);
      // An admitted snapshot is never discarded here: resending its exact bytes reconciles it.
      if (state === undefined) return finish(await exchange('publish', mine.checkpoint));
      if (state === 'waiting' || pending.catalog.pending === EMPTY_HISTORY_CHECKPOINT)
        return cancel(hash);
      if (state === 'blocked') {
        // The service refuses a cancellation while another device's snapshot is pending. Keep it
        // to send later, and drop the attempt so that snapshot can be verified here (phase 547).
        await save({ ...current(), attempt: null, discard: hash });
      } else {
        // Superseded or stale: the service can never accept it, so there is nothing to cancel.
        await save({ ...current(), attempt: null });
      }
      return describe(pending, latest.checkpoint);
    }
    // This device's discard is already kept for later: nothing else here is its own to discard.
    if (retained?.discard && deferred(pending)) return describe(pending, latest.checkpoint);
    if (pending.checkpoint) {
      const cp = pending.checkpoint;
      if (cp.manifest.epochHead === p.head && cp.manifest.producer !== credentialId)
        throw new HistoryRefusal(
          'history-not-producer',
          'Only the producer can cancel this checkpoint',
        );
      const held = retained?.attempt;
      if (held && (await historyCheckpointHash(held.checkpoint)) !== pending.catalog.pending)
        throw new HistoryRefusal(
          'history-checkpoint-conflict',
          'A different checkpoint is pending; retained progress was not cleared',
        );
      return cancel(pending.catalog.pending);
    } else if (retained?.attempt?.admission) {
      // A lost admission reply could already have committed. Reconcile it instead of forgetting it.
      return finish(await exchange('admit', retained.attempt.admission));
    }
    if (retained?.attempt) return cancel(await historyCheckpointHash(retained.attempt.checkpoint));
    return { sequence: current().catalog!.sequence, pending: 'none', canDiscard: false };
  }
  if (retained?.attempt)
    throw new HistoryRefusal(
      'history-finish-saved',
      'Resume or cancel the retained checkpoint first',
    );
  if (pending.checkpoint) {
    if (command === 'create') return describe(pending);
    return finish(pending);
  }
  if (command !== 'create') return describe(pending);
  // Count this device's replay against the bound before any replay starts (phase 547).
  let checkpoint: HistoryCheckpoint;
  try {
    checkpoint = await owner.prepare(
      structuredClone(latest.checkpoint),
      structuredClone(pending.heads),
      structuredClone(pending.sources),
    );
  } catch (cause) {
    if (!(cause instanceof HistoryReplayLimit)) throw cause;
    return refused(pending, 'new', cause.needed, cause.allowed);
  }
  await verifyHistoryCheckpoint(checkpoint, authority);
  await verifyHistoryCheckpointParent(checkpoint, latest.checkpoint);
  if (
    checkpoint.manifest.producer !== credentialId ||
    !same(checkpoint.heads, pending.heads) ||
    !same(checkpoint.sources, pending.sources)
  )
    throw Error('Prepared history source changed');
  // Refuse before anything is saved or sent: no progress, proposal or fence is left behind.
  const tooLarge = historySnapshotTooLarge('new', checkpoint);
  if (tooLarge) return { ...(await describe(pending)), tooLarge };
  // Another device may have published or admitted a snapshot while this one was prepared. Then
  // this one could only become a proposal nobody can publish: save and send nothing (phase 547).
  const now = await exchange('read', 'pending');
  if (
    now.catalog.sequence !== pending.catalog.sequence ||
    now.catalog.latest !== pending.catalog.latest ||
    now.catalog.pending !== pending.catalog.pending
  )
    return { ...(await describe(now)), raced: true };
  await save({ ...current(), attempt: { checkpoint, admission: null } });
  return finish(await exchange('publish', checkpoint));
}
