import { initialJoinWait, type InitialJoinTarget } from './initialJoin';
import { CoverageIdentityConflict, LocalBaselineError } from './localBaselineError';
import { ordinaryIdentity } from './ordinaryIdentity';
import { contradictsSaved, isText, reducedIdentity } from './reducedIdentity';
import { replayObservations } from './replayObservations';
import { compareOrdinaryCoverage } from './identityCoverage';
import { receiveOriginalsFit, type ReceiveOriginalsUsage } from './receiveOriginalsBudget';
import { WARM_AUDIT_MS, WARM_AUDIT_ROWS } from './warmContent';
import { WARM_AUDIT_FORCE_POSITIONS } from './warmAuditStart';
import { createWorkerContextQueue, type WorkerContextQueue } from './workerContextQueue';
import { enterRetentionFence, progressSaveTurn, waitForSaveReadiness } from './retentionFence';
import type { ConditionalFoldQueue } from './pageFoldEligibility';
import type { PreparationOwnerTurn } from './contentStore';
import { createSaveBudget, type SaveBudget } from './retentionPreparationStorage';
import { eraseJournalSnapshot } from './journalStore';
import {
  fencedReductionCommit,
  reductionFailureCloses,
  type ReductionInputCut,
} from './reductionInputCut';
import type { AccountMirrorContext } from './accountMirrorMaterial';
import { eraseWorkerMessage } from './workerChannel';
import { pageRuntimePorts } from './runtimePorts';
import { accountWorkerRuntime } from './accountWorkerRuntime';
import { createAcknowledgedReceiveFinish } from './acknowledgedReceive';
import {
  hasBaselineReader,
  hasBaselineVerifier,
  hasBaselineInstaller,
  hasRetentionWriter,
  hasAutomaticLocalRetention,
} from './localBaselineMode';
import {
  createAutomaticLocalRetention,
  localRetentionInterrupted,
  watchLocalRetentionHold,
  type LocalRetentionMeasure,
} from './automaticLocalRetention';
import { createLedgerHints, reducedCoverageKey } from './ledgerHints';
import {
  automaticHistoryUnmet,
  createAutomaticServiceHistory,
  hasAutomaticServiceHistory,
} from '../account/automaticHistoryMaintenance';
import { createPreparedHistoryFold } from './preparedHistoryFold';
import { createRetentionReads } from './retentionReads';
import { RetiredHistoryRequired, type RetiredCut } from './retainedHistory';
import type { PreparedReceiveFinish } from './admissionQueue';
import type { createLocalBaselineShadow, BaselineShadowResult } from './localBaselineShadow';
import { createCpuBudget, cpuCheckpoint, type CpuCheckpoint } from './cpuBudget';
import { createAuthorityAuthentication } from './accountAuthority';
import {
  authenticateJoinedAccountRows,
  acknowledgeJoinedInboundReceiptVersion,
} from './joinedAccount';
import {
  authenticatePromotionRows,
  acknowledgePromotionInboundReceiptVersion,
} from './promotionRecord';
import { slotCustodyRows } from './localGenesisRecord';
import {
  MaintenanceInterrupted,
  addMaintenanceInterruptionConditions,
  isMaintenanceTask,
  reportRetentionProgress,
  type RetentionProgressSink,
} from './contentMaintenance';
import { createReceivePageTransport } from './receivePageTransport';
import { createReceiveRangeTail } from './receiveRangeTail';
import { createReceiveQuietPages } from './receiveQuietPages';
import { RECEIVE_SINGLE_PAGE_BYTES } from './receivePrefetch';
import { INBOUND_BATCH_COUNT } from '../../account-protocol/inboundBatch';
import type { Diagnostic } from '../../account-protocol/diagnostics';
import {
  RECEIVE_GROUP_LIMIT,
  packReceivePages,
  unpackReceivePages,
  receiveGroupFits,
  preparedInboundPageWrites,
} from './receiveGroup';
import {
  createReceiveSelection,
  receiveRangeWriterEnabled,
  hasPeerBacklog,
  unresolvedSelfSubmission,
} from './receiveSelection';
import { markAccountOpen } from './accountLedgerMetrics';
import { MAX_BATCH_BYTES, MAX_BATCH_RECORDS, type OpenedRecord } from './contentRecord';
import { ledgerWorkStart, measureLedgerWork, countLedgerWork } from './accountLedgerMetrics';
import { accountLedgerMode } from './accountLedgerMode';
import { accountBatchPolicy } from './accountBatchPolicy';
import { originalMembershipBoundaries } from './accountSuccessor';
import { createHistoryTransport, HistoryTransportUnavailable } from '../account/historyHttp';
import {
  HistoryAccountMoved,
  HistoryRefusal,
  historyCommandFailure,
} from '../account/historyFailure';
import { createRefusalNote, type DeliveryRefusal } from '../account/syncRefusal';
import {
  historyExchangeMessage,
  HISTORY_EXCHANGE_REQUEST_LIFETIME_MS,
  parseHistoryExchange,
} from '../../account-protocol/historyExchange';
import { EMPTY_HISTORY_CHECKPOINT } from '../../account-protocol/historyCheckpoint';
import {
  HistoryInstallSizeError,
  HistoryInstallOpenerUnavailable,
  checkpointAuthority,
  encodeHistoryInstall,
  decodeHistoryInstall,
  verifyHistoryInstall,
} from './historyInstall';
import { recordEqual, type CustodyRecord } from './custodyRecord';
import { createHistoryCoordination } from './historyBesideSync';
import { createHistoryCommandProgress } from './historyCommandProgress';
import {
  rememberAccountTransition,
  clearAccountTransition,
} from '../account/accountTransitionNotice';
import {
  parseRemovalDiscoveryRequest,
  removalDiscoveryRequestMessage,
  verifyRemovalDiscoveryResponse,
} from '../../account-protocol/removalDiscovery';
import { openActiveRotation, eraseRotationKeys } from './rotationKeys';
import { ScopedTransport } from '../account/scopedTransport';
import { isAccountAccess, type AccountAccess } from '../account/accountHttp';
import {
  readJoinedAccount,
  joinedPayload,
  joinedKeys,
  joinedInitialGeneration,
  writeJoinedMembership,
} from './joinedAccount';
import {
  parseInstalledMembership,
  verifyInstalledMembership,
  type InstalledMembership,
} from './accountMembership';
import {
  parseMembershipChain,
  verifyMembershipChain,
  parseMembershipDiscoveryRequest,
  membershipDiscoveryRequestMessage,
  verifyMembershipDiscoveryResponse,
} from '../../account-protocol/membershipLocator';
import { privateDiscoveryPost } from '../account/privateDiscoveryHttp';
import {
  parseSuccessor,
  parseDiscoveryRequest,
  discoveryRequestMessage,
  verifyDiscoveryResponse,
  type SuccessorBase,
} from '../../account-protocol/successor';
import {
  verifyAdmissionHistory,
  historyDevices,
  historyPublisher,
  historyAuthority,
  historyGeneration,
  type AdmissionHistory,
} from '../../account-protocol/admissionHistory';
import type { DeviceRoster } from '../account/deviceRoster';
import { verifyInstalledSuccessor, type InstalledSuccessor } from './accountSuccessor';
import {
  createVerifiedRecords,
  eraseVerified,
  copyRecords,
  sameBytes,
  type VerificationFlag,
} from './verifiedRecords';
import { createVerificationMemo } from './verificationMemo';
import {
  extendAccountLedger,
  selectDeliveryProposal,
  selectActiveSend,
  verifyDeliveryProposal,
  indexVerifiedLedger,
  accountLedgerLogicalRows,
  sameAccountLedger,
  type AccountLedgerView,
} from './incrementalAccountLedger';
import { countLedger, measureLedger } from './accountLedgerMetrics';
import { createInboundCoverage } from './inboundLedger';
import { createEnvelopePreparation, envelopePreparationState } from './accountEnvelopePreparation';
import { createDeliveryOperations, describeDelivery } from './accountDelivery';
import { publicationState } from './deliveryRecord';
import {
  advanceSelfReceive,
  advanceSelfReceiveCooperatively,
  requireSelfEnvelope,
  verifySyncState,
} from './accountSyncState';
import {
  createSyncScheduler,
  createReceiveSweep,
  driveOutboundStep,
  idleReceiveInterval,
  type ExplainedStep,
  type SyncLane,
  type SyncReceiveStep,
  type SyncStatus,
} from './accountSyncDriver';
import { networkLoginNeedsPasskey } from '../account/networkLogin';
import { startNotifications } from '../account/notifications';
import { createReceiveScheduler, driveReceiveStep } from './accountReceiveDriver';
import { createReceiveRepairPolling } from './receiveRepairPolling';
import type { DriverGate } from './accountDriver';
/** Private receive owners. Authority and original-update promotion stay inside the held lifetime. */
import { openAccountCaptureOwner, type CaptureExtension } from './accountCapture';
import { captureAccountOptions, type AccountStartupOptions } from './accountStartup';
import {
  readPromotion,
  promotionPayload,
  withPromotionRoot,
  signPromotion,
  writePromotion,
} from './promotionRecord';
import { claimScope } from './localGenesisRecord';
import { same } from '../../account-protocol/admission';
import {
  encodeInboundRequest,
  inboundRequestMessage,
  decodeInboundRequest,
  decodeInboundPage,
} from '../../account-protocol/inboundTransport';
import {
  privateDeliveryPost,
  recordPrivateReceiveExpiry,
  recordPrivateTransportDiagnostic,
} from '../account/privateDeliveryHttp';
import { READ_PAGE_LIMIT } from '../../account-protocol/deliveryTransport';
import {
  hex,
  openCredential,
  openEnvelope,
  guardedSubtle,
  random,
  type Bytes,
} from './custodyCrypto';
import {
  createInboundReceiptTurn,
  verifyInboundPage,
  verifySelfReconciliationPage,
  prepareInboundPage,
  InboundError,
  type InboundContext,
} from './accountInbound';
import {
  applyHistoryReceiveCuts,
  historyAdvances,
  heldInboundContext,
  hasInboundFork,
  inspectInbound,
  inspectInboundCooperatively,
  verifyInboundLedger,
  inboundPositionsAfter,
  contextAt,
  publisherContext,
  publisherState,
  inboundReadCursors,
  inboundMemoSlots,
  type InboundReadCursor,
} from './inboundLedger';
import {
  verifySpoolWitness,
  verifySpool,
  extendSpoolWitness,
  positionSources,
} from './spoolRecord';
import { verifyDelivery, emptyDelivery } from './deliveryRecord';
import {
  captureError,
  capturedSourcePresence,
  decodeSourceCapsule,
  eraseCapsule,
  type CaptureRoute,
  type CapturedSourceIdentity,
} from './sourceCapture';
import type { SessionTask } from './writeSession';
import type { prepareAccountCustody } from './custody';
import { AdmissionError, MAX_PENDING_BYTES } from './admissionQueue';
import {
  createPageAccountWorkspace,
  listenToLocalWorkspaceChanges,
  type AccountWorkspacePort,
  type AccountWorkspaceFactory,
} from './accountWorkspacePort';
import type { AccountWorkspaceOptions } from './accountWorkspace';

const ledgerMode = accountLedgerMode(import.meta.env?.['VITE_ACCOUNT_LEDGER']);

class ReceiveAuthorityChanged extends AdmissionError {
  constructor() {
    super('receive-refused', 'Receive authority was superseded');
  }
}
class ReceiveRequestExpired extends AdmissionError {
  constructor() {
    super('receive-refused', 'Receive request expired before commit');
  }
}
async function openAccountReceiveOwner(
  input: AccountStartupOptions,
  principalId?: string,
  canReceive: () => boolean = () => true,
  composed = false,
  joined = false,
  contextQueue?: WorkerContextQueue,
) {
  const options = captureAccountOptions(input);
  const rangeWrites = receiveRangeWriterEnabled(import.meta.env?.['VITE_ACCOUNT_RANGE_RECEIVE']);
  const incremental = ledgerMode === 'incremental';
  const recordOwnership =
    incremental && import.meta.env?.['VITE_ACCOUNT_RECORD_OWNERSHIP'] !== '0' ? 'shared' : 'cloned';
  const verified = createVerifiedRecords<AccountLedgerView>({
    trackPrefix: true,
    ...(recordOwnership === 'shared' ? { ownResults: true as const } : {}),
  });
  let identityProof: ReturnType<typeof ordinaryIdentity> | undefined;
  // Scoped to this unlocked owner. A newly refused envelope is never stored or acknowledged.
  let identityReadOnly = false;
  let retireWritableOwner: (() => void) | undefined;
  const unattributed = () => {
    // The storage-only receiver has no readable workspace to open. Preserve its refusal.
    if (principalId === undefined) throw new CoverageIdentityConflict();
    if (identityReadOnly) return;
    identityReadOnly = true;
    // If an audit discovers this after opening, retire the writable incarnation.
    // The next unlock reconstructs the immutable projection from authenticated rows.
    retireWritableOwner?.();
  };
  const stoppedPublishers = new Set<string>();
  let latestRefusal: Readonly<{ refusedPublisher: string }> | undefined;
  // Narrow a disputed batch until its exact first refusing position is known.
  const singlePositionReads = new Set<string>();
  const forkNetwork = new AbortController();
  const hasSignedFork = () => forkNetwork.signal.aborted;
  const recordFork = (inbound: Parameters<typeof hasInboundFork>[0]) => {
    if (hasSignedFork() || !hasInboundFork(inbound)) return;
    forkNetwork.abort();
    retireIdentityMaintenance?.();
    publishIdentityStatus?.();
  };
  let publishIdentityStatus: (() => void) | undefined;
  let retireIdentityMaintenance: (() => void) | undefined;
  const stopPublisher = (publisher: string, refused = false) => {
    if (stoppedPublishers.has(publisher)) return;
    singlePositionReads.delete(publisher);
    stoppedPublishers.add(publisher);
    if (refused) latestRefusal = Object.freeze({ refusedPublisher: publisher });
    retireIdentityMaintenance?.();
    publishIdentityStatus?.();
  };
  const checkInstallPermission = () => {
    if (identityReadOnly || stoppedPublishers.size || hasSignedFork())
      throw new CoverageIdentityConflict();
  };
  /** Making, verifying and pruning snapshots, and reducing. A device that only knows that two saved
   * edits disagree may still install another device's snapshot (phase 889). Once the others prune,
   * nothing else brings it their later writing. */
  const checkHistoryPermission = () => {
    checkInstallPermission();
    if (savedConflict) throw new CoverageIdentityConflict();
  };
  let initialJoinTarget: InitialJoinTarget | undefined;
  let joinPublished: Promise<void> | undefined;
  let checkedRows = 0;
  let ordinaryStatus: 'pending' | 'unresolved' | undefined;
  const clearOrdinary = () => {
    identityProof?.clear();
    identityProof = undefined;
    checkedRows = 0;
    ordinaryStatus = undefined;
  };
  let baselineReading = false;
  /** Phase 888: the same for a reduced store, which has only its snapshot and later rows. */
  let reducedProof: ReturnType<typeof reducedIdentity> | undefined;
  const dropReduced = () => {
    reducedProof?.clear();
    reducedProof = undefined;
  };
  /** Phase 888: a local reduction proved that two saved edits disagree. No publisher is known to
   * have brought either, so none is stopped. Snapshot work waits, and the notice is shown. */
  let savedConflict = false;
  const noteSavedConflict = () => {
    if (savedConflict) return;
    savedConflict = true;
    retireIdentityMaintenance?.();
    publishIdentityStatus?.();
  };
  let verifiedCounter: import('./contentRecord').ContentCounter | undefined;
  // Scheduling hints from the last adopted view: retention growth and the full-check path.
  const ledgerHints = createLedgerHints();
  // Phase 552: why each lane's last step got no result. Presentation only.
  const laneRefusals = { send: createRefusalNote(), receive: createRefusalNote() };
  let baselineShadow: ReturnType<typeof createLocalBaselineShadow> | undefined;
  let sinceAudit = 0,
    sinceAuditPositions = 0,
    auditedAt = performance.now(),
    auditWake: (() => void) | undefined,
    auditAlive = true,
    auditDue = false,
    auditDeferred = false;
  const resetSemanticAudit = () => {
    sinceAudit = sinceAuditPositions = 0;
    auditedAt = performance.now();
  };
  const semanticAuditDue = () =>
    auditAlive &&
    incremental &&
    !baselineReading &&
    verifiedCounter !== undefined &&
    (auditDue ||
      sinceAudit >= WARM_AUDIT_ROWS ||
      sinceAuditPositions >= WARM_AUDIT_FORCE_POSITIONS ||
      performance.now() < auditedAt ||
      performance.now() - auditedAt >= WARM_AUDIT_MS);
  // Keys are fixed; adoption clears every memo before swapping the durable authority context.
  const memo = createVerificationMemo(),
    coverage = createInboundCoverage({
      incremental,
      direct: import.meta.env?.['VITE_ACCOUNT_DIRECT_COVERAGE'] !== '0',
    });
  const inspectCensus = <R>(
    records: Parameters<typeof inspectInbound>[0],
    route: CaptureRoute,
    select: (census: AccountLedgerView['census']) => R,
  ): R => {
    if (baselineReading) return verified.read(records, (v) => select(v.census));
    if (!incremental)
      return select(
        verified.matches(records)
          ? verified.read(records, (v) => v.census)
          : inspectInbound(records, route, base),
      );
    const projected = verified.readIfMatches(records, (v) => select(v.census));
    return projected ? projected.value : select(inspectInbound(records, route, base));
  };
  let installed: InstalledSuccessor | undefined;
  let membership: InstalledMembership | undefined,
    initialEpoch = 3;
  let base!: InboundContext, signer: CryptoKey | undefined, publicKey!: CryptoKey;
  let inheritedHistoryHash: string | undefined;
  // Captured from authenticated startup; usable only after the complete fresh inventory check.
  let membershipAnchor: SuccessorBase | undefined;
  const membershipWorkEnabled = import.meta.env?.['VITE_ACCOUNT_MEMBERSHIP_WORK'] !== '0';
  const membershipWork = (task: SessionTask, context = base, payload = expectedPayload) =>
    membershipWorkEnabled
      ? createCpuBudget(() =>
          task.step(() => {
            if (handoff || base !== context || expectedPayload !== payload)
              throw new ReceiveAuthorityChanged();
          }),
        )
      : undefined;
  type DiscoveryHandoff = {
    context: InboundContext;
    payload: Bytes;
    history: AdmissionHistory;
    proofs: ReturnType<typeof parseMembershipChain>;
  };

  let handoff = false,
    transition = '';
  let expectedPayload: Bytes = new Uint8Array(),
    expectedRecord: CustodyRecord,
    outstanding: Bytes | undefined;
  let inboundReceiptVersion: 1 | undefined;
  let outstandingGroup: Bytes[] = [];
  let outstandingCursor = 0,
    outstandingAllowance = 1;
  let rangeTail: ReturnType<typeof createReceiveRangeTail> | undefined;
  let quietOriginals: ReturnType<typeof createReceiveQuietPages> | undefined;
  const retentionReads = createRetentionReads(() => new ReceiveAuthorityChanged());
  // Composed owners reuse unchanged quiet proofs within the guarded 750 ms budget.
  // Publication deadline latching preserves the two-receiver 2.5s acceptance gate (phase117).
  const receiveSelection = createReceiveSelection(Date.now, composed);
  const receiveRepair = createReceiveRepairPolling();
  let readScheduling = new WeakMap<
    object,
    { quiet: object | undefined; repair: object | undefined }
  >();
  const invalidateReadScheduling = () => {
    receiveSelection.invalidateQuiet();
    receiveRepair.invalidate();
    quietOriginals?.drop();
    readScheduling = new WeakMap();
  };
  const captureReadScheduling = (publisher: string, cursor: InboundReadCursor) => {
    if (!composed || publisher === base.publisher.id) return undefined;
    const token = {};
    readScheduling.set(token, {
      quiet: receiveSelection.captureQuiet(base.authority, publisher, cursor),
      repair: receiveRepair.capture(
        base.authority,
        publisher,
        cursor.prefix.observedThrough === cursor.prefix.position,
      ),
    });
    return token;
  };
  let outstandingQuiet: object | undefined;
  let pendingPromotions = 0;
  let outstandingStamp: ReturnType<typeof retentionReads.capture> | undefined;
  let skippedHistory: string | undefined;
  // Named until a later installation succeeds or is no longer needed. `history-unverified`: a
  // snapshot this device needs has a cut inside reduced history that could not be checked.
  // `history-waiting`: it was checked, but is held until a reduction can carry it at once.
  let historyStanding: 'history-unverified' | 'history-waiting' | undefined;
  // Set by the composed owner: why a reduction could not follow an installation right now.
  let foldReadiness: (() => string | undefined) | undefined;
  // A needed, checked snapshot held back for that reason (catalog key). Rechecked cheaply.
  let deferredHistory: string | undefined;
  const subtleFor = (task: SessionTask) => guardedSubtle(() => task.step(() => {}));
  const lifetime = (task: SessionTask) => ({ assertCurrent: () => task.step(() => {}) });
  const authority = createAuthorityAuthentication({
    read: async (task) => (await slotCustodyRows(task, options.slotId)) ?? [],
    authenticate: async (task, rows) => {
      if (joined) {
        const current = await authenticateJoinedAccountRows(
          task,
          options.slotId,
          options.code,
          rows,
        );
        if (
          !current.marker ||
          !sameBytes(joinedPayload(current.marker), expectedPayload) ||
          !recordEqual(current.record, expectedRecord)
        )
          captureError('Certified device authority changed');
        return;
      }
      const current = await authenticatePromotionRows(task, options.slotId, options.code, rows);
      if (
        !current.marker ||
        !sameBytes(promotionPayload(current.marker), expectedPayload) ||
        !recordEqual(current.record, expectedRecord)
      )
        captureError('Inbound authority changed before commit');
    },
  });
  const assertCurrent = async (task: SessionTask) => {
    countLedgerWork('authorityChecks');
    task.step(() => {
      if (handoff) throw new ReceiveAuthorityChanged();
    });
    if (import.meta.env?.['VITE_ACCOUNT_AUTHORITY_REUSE'] !== '0') {
      await authority.check(task);
      return;
    }
    countLedgerWork('authorityAuthentications');
    if (joined) {
      const current = await readJoinedAccount(task, options.slotId, options.code);
      if (
        !current.marker ||
        !sameBytes(joinedPayload(current.marker), expectedPayload) ||
        !recordEqual(current.record, expectedRecord)
      )
        captureError('Certified device authority changed');
      return;
    }
    const current = await readPromotion(task, options.slotId, options.code);
    if (
      !current.marker ||
      !sameBytes(promotionPayload(current.marker), expectedPayload) ||
      !recordEqual(current.record, expectedRecord)
    )
      captureError('Inbound authority changed before commit');
    task.step(() => {});
  };
  // Initialization can invalidate before the capture owner has finished constructing.
  let invalidateFinalPermission = () => {};
  let retentionAuthority = {};
  const invalidateCustodyPermissions = (checkedTransition: boolean) => {
    ledgerHints.withdraw();
    retentionAuthority = {};
    if (checkedTransition) baselineShadow?.authorityChanged();
    else baselineShadow?.invalidate();
    invalidateFinalPermission();
    authority.invalidate();
  };
  const invalidateAuthority = (checkedTransition = false) => {
    clearOrdinary();
    dropReduced();
    invalidateCustodyPermissions(checkedTransition);
  };
  const extension: CaptureExtension = {
    version: 9,
    readOnlyAfterReplay: () => identityReadOnly,
    audit: {
      due: semanticAuditDue,
      delay: () =>
        !auditAlive || !incremental || baselineReading || verifiedCounter === undefined
          ? Infinity
          : semanticAuditDue()
            ? 0
            : Math.max(0, auditedAt + WARM_AUDIT_MS - performance.now()),
      pendingRows: () => (auditAlive && !baselineReading ? sinceAudit : 0),
      pendingPositions: () => (auditAlive && !baselineReading ? sinceAuditPositions : 0),
      schedule(wake) {
        auditWake = wake;
        wake();
      },
      async run(task, owner) {
        if (!semanticAuditDue()) return true;
        await assertCurrent(task);
        auditDue = true;
        await owner.carrier.auditReference(task);
        return !auditDue;
      },
    },
    ...(hasBaselineReader() ? { readBaseline: true as const } : {}),
    ...(hasBaselineVerifier()
      ? ({
          baseline: async (task, identity, route) => {
            await assertCurrent(task);
            return {
              identity,
              route,
              inbound: base,
              signer: publicKey,
              installation: joined
                ? { kind: 'joined' as const, initialEpoch, ...(membership ? { membership } : {}) }
                : {
                    kind: 'original' as const,
                    ...(installed ? { successor: installed } : {}),
                    ...(membership ? { membership } : {}),
                  },
              assertCurrent: () => {
                task.step(() => {});
                if (handoff) throw new ReceiveAuthorityChanged();
              },
            };
          },
        } satisfies Partial<CaptureExtension>)
      : {}),
    invalidateAuthority,
    ...(incremental && import.meta.env?.['VITE_ACCOUNT_SELECTIVE_LOADS'] !== '0'
      ? {
          selectiveLoads: true as const,
          selectedSourcePresence: (lease, incoming) =>
            verified.select(lease, (v) =>
              capturedSourcePresence(v.census.delivery.spool.sources, incoming),
            ),
        }
      : {}),
    sourceRecords: (records, route) =>
      inspectCensus(records, route, (c) => c.delivery.spool.sourceRecords),
    ...(incremental
      ? {
          sourcePresence: (
            records: readonly OpenedRecord[],
            route: CaptureRoute,
            incoming: readonly CapturedSourceIdentity[],
          ) =>
            inspectCensus(records, route, (c) =>
              capturedSourcePresence(c.delivery.spool.sources, incoming),
            ),
        }
      : {}),
    async initialize(task, v) {
      invalidateAuthority();
      inboundReceiptVersion = v.marker.inboundReceiptVersion;
      expectedPayload = promotionPayload({ ...v.marker, v: 9, stage: 'account-receiving' });
      expectedRecord = v.record;
      membershipAnchor = v.marker.admission?.receipt
        ? structuredClone({
            pin: options.pin,
            request: v.marker.admission.request,
            receipt: v.marker.admission.receipt,
          })
        : undefined;
      installed = v.marker.successor;
      membership = v.marker.membership;
      await withPromotionRoot(task, v.claim, v.record, options.code, async (root, subtle) => {
        const kg = await openEnvelope(claimScope(v.claim), root, v.record.envelope!, subtle);
        let active: Awaited<ReturnType<typeof openActiveRotation>> = null;
        try {
          active = await openActiveRotation(
            claimScope(v.claim),
            root,
            v.record,
            subtle,
            v.marker.membership?.proofs,
          );
          base = await heldInboundContext(v.marker, active?.key ?? kg, subtle, v.route);
          if (active) base.retainedGenerationKeys = new Map([[1, kg], ...active.previous]);
          signer = await openCredential(
            claimScope(v.claim),
            root,
            v.marker.credentials![1],
            subtle,
          );
          publicKey = await subtle.importKey(
            'raw',
            v.marker.credentials![1].publicKey,
            'Ed25519',
            false,
            ['verify'],
          );
        } catch (e) {
          kg.fill(0);
          eraseRotationKeys(active);
          throw e;
        }
      });
    },
    async initializeJoined(task, v) {
      const marker = v.marker!;
      if (
        marker.v === 1 &&
        marker.reading.prefix.position < marker.reading.prefix.observedThrough
      ) {
        initialJoinTarget = {
          publisher: marker.authority.base.request.certification.members[0].id,
          through: marker.reading.prefix.observedThrough,
        };
      }
      invalidateAuthority();
      inboundReceiptVersion = v.marker!.inboundReceiptVersion;
      expectedPayload = joinedPayload(v.marker!);
      expectedRecord = v.record;
      membershipAnchor = structuredClone(v.marker!.authority.base);
      membership = v.marker!.membership;
      inheritedHistoryHash =
        v.marker!.v === 3
          ? v.marker!.reading.successor.epoch.intent.historyCheckpoint
          : v.marker!.v === 2 && 'history' in v.marker!.reading.checkpoint
            ? v.marker!.reading.checkpoint.history?.checkpoint
            : undefined;
      initialEpoch = v.marker!.v !== 1 ? v.marker!.reading.epoch : 3;
      await joinedKeys(task, v, options.code, async (kg, signing, verifying) => {
        const active = await withPromotionRoot(
          task,
          v.claim,
          v.record,
          options.code,
          (root, subtle) =>
            openActiveRotation(
              claimScope(v.claim),
              root,
              v.record,
              subtle,
              v.marker!.membership?.proofs,
            ),
        );
        base = {
          ...v.base,
          generationKey: active?.key ?? kg.slice(),
          retainedGenerationKeys: new Map(
            active ? [[joinedInitialGeneration(v.marker!), kg.slice()], ...active.previous] : [],
          ),
        };
        signer = signing;
        publicKey = verifying;
      });
    },
    async activate(task, owner) {
      // Full ordinary startup authentication and old-journal recovery have completed before this
      // hook. Commit the floor before a writer can reserve or admit a multi-entry receipt.
      if (rangeWrites && inboundReceiptVersion !== 1) {
        const nextPayload = joined
          ? joinedPayload(
              await acknowledgeJoinedInboundReceiptVersion(
                task,
                options.slotId,
                options.code,
                expectedPayload,
                expectedRecord,
              ),
            )
          : promotionPayload(
              await acknowledgePromotionInboundReceiptVersion(
                task,
                options.slotId,
                options.code,
                expectedPayload,
                expectedRecord,
              ),
            );
        invalidateAuthority(true);
        expectedPayload.fill(0);
        expectedPayload = nextPayload;
        inboundReceiptVersion = 1;
        // The native acknowledgement committed above; only now can this owner read new rows.
        base.inboundReceiptVersion = 1;
      }
      await owner.carrier.enableSpool(task);
    },
    async validate(task, records, route, counter, view, baseline, localRetentionRevision) {
      ledgerHints.begin();
      const authorityAtEntry = retentionAuthority;
      const foldDue: VerificationFlag<AccountLedgerView> | undefined =
        hasAutomaticLocalRetention() || hasAutomaticServiceHistory()
          ? { select: (v) => v.inbound.foldDue === true }
          : undefined;
      const retentionHint = (revision: number) => {
        if (!foldDue || authorityAtEntry !== retentionAuthority) return undefined;
        // The adopted view supplies only a scheduling bit. A superseded view cannot request a fold.
        const fold = foldDue.read?.() === true;
        return {
          revision,
          records: records.length,
          ...(fold ? { fold: true as const } : {}),
          ...(ordinaryStatus ? { sourceCoverage: ordinaryStatus } : {}),
        };
      };
      if (baseline) {
        clearOrdinary();
        // The carrier has either fully replayed the authenticated origin or extended its private
        // reduced view under fresh authority. Never send these physical suffix rows to zero-origin replay.
        try {
          await verified.verify(
            records,
            view ?? {},
            async () => ({
              ...structuredClone(baseline.ledger),
              baseline: structuredClone({
                anchor: baseline.anchor,
                firstSuffix: baseline.firstSuffix,
                records: baseline.records,
              }),
            }),
            () => task.step(() => {}),
            undefined,
            undefined,
            foldDue,
          );
          recordFork(baseline.ledger.inbound);
          if (!reducedProof?.follows(baseline.anchor)) {
            dropReduced();
            reducedProof = reducedIdentity(baseline.anchor);
          }
          reducedProof.append(baseline.records);
          baselineReading = true;
          verifiedCounter = structuredClone(counter);
          // A reduced view never pays the zero-origin reference check on the next change.
          const hint = retentionHint(baseline.anchor.revision);
          ledgerHints.settle(
            hint && baseline.reduced
              ? {
                  ...hint,
                  reducedCoverageKey: reducedCoverageKey(
                    baseline,
                    base.history?.current.head ?? base.authority.head,
                  ),
                }
              : hint,
            false,
          );
          resetSemanticAudit();
          auditDue = auditDeferred = false;
          memo.clear();
          coverage.clear();
          return;
        } catch (cause) {
          ledgerHints.abandon();
          dropReduced();
          baselineReading = false;
          verifiedCounter = undefined;
          verified.clear();
          memo.clear();
          coverage.clear();
          throw cause;
        }
      }
      dropReduced();
      baselineReading = false;
      // Whether the view this call adopts kept its continuation indexes. Undefined: no ledger
      // check ran (byte-equal view), or reference mode, where every check is full by choice.
      let adoptedIndexes: boolean | undefined;
      // The verified-record owner gives us the exact unchanged prefix. Rebuild on replacement,
      // cold ownership or authority invalidation. A rejected extension discards the whole proof.
      const observe = (
        records: import('./contentRecord').OpenedRecord[],
        equalPrefix: number,
        audit = false,
      ) => {
        const old =
          !audit && identityProof && checkedRows > 0 && equalPrefix >= checkedRows
            ? checkedRows
            : 0;
        const expectedAuthority = retentionAuthority;
        const after = records[old - 1]?.seq ?? 0;
        const o = replayObservations();
        return {
          admitted: (updates: readonly Bytes[], seq: number, publisher?: string) => {
            if (seq > after) o.observe(updates, seq, publisher);
          },
          fork: (updates: readonly Bytes[], seq: number, publisher?: string) => {
            if (seq > after) o.observeFork(updates, seq, publisher);
          },
          clear: o.clear,
          async finish(census: AccountLedgerView['census']) {
            const step =
              cpuCheckpoint(task) ??
              (() => {
                task.step(() => {});
              });
            const sources = census.delivery.spool.sourceRecords;
            // Source records are in physical sequence order in both the census and its extension.
            let start = sources.length;
            while (start && sources[start - 1]!.seq > after) start--;
            await o.sources(
              sources.slice(start).filter((r) => r.kind === 'outbound'),
              route,
              step,
            );
            const e = o.evidence(records.slice(old));
            if (audit) {
              const verdict = await compareOrdinaryCoverage(e.saved, e.originals, e.forks, step);
              if (verdict === 'coverage-identity-conflict') {
                // Require independently reconstructed attribution and replay coverage. A
                // previously known dispute cannot excuse a missing row or a new attribution failure.
                const auditProof = ordinaryIdentity(
                  (publisher) => {
                    if (!stoppedPublishers.has(publisher)) throw new CoverageIdentityConflict();
                  },
                  () => {
                    if (!identityReadOnly) throw new CoverageIdentityConflict();
                  },
                );
                try {
                  return await auditProof.append(e, step);
                } finally {
                  auditProof.clear();
                }
              }
              if (verdict === 'missing') throw new LocalBaselineError('integrity');
              return verdict;
            }
            if (expectedAuthority !== retentionAuthority)
              throw Error('Ordinary verification authority changed');
            if (!old) {
              clearOrdinary();
              identityProof = ordinaryIdentity(stopPublisher, unattributed);
            }
            const proof = identityProof!;
            const verdict = await proof.append(e, step);
            if (proof !== identityProof || expectedAuthority !== retentionAuthority) {
              proof.clear();
              throw Error('Ordinary verification lifetime changed');
            }
            task.step(() => {});
            checkedRows = records.length;
            ordinaryStatus = verdict === 'covered' ? undefined : verdict;
            return verdict;
          },
        };
      };
      const checkFull = async (
        records: import('./contentRecord').OpenedRecord[],
        audit = false,
        equalPrefix = 0,
      ): Promise<AccountLedgerView> => {
        const syntaxTurn = createInboundReceiptTurn();
        const observations = observe(records, equalPrefix, audit);
        const began = performance.now();
        countLedger('full');
        const isolated = audit ? createInboundCoverage() : undefined;
        const checking = (isolated ?? coverage).bind(records);
        // Cached crypto checks resolve in microtasks. A real maintenance budget is needed
        // between receipts so input can cancel before the next complete coverage proof.
        const budget = cpuCheckpoint(task);
        const checkpoint =
          audit && isMaintenanceTask(task)
            ? () => task.wait(() => Promise.resolve())
            : budget
              ? async () => {
                  const pause = budget();
                  if (pause) await pause;
                }
              : undefined;
        try {
          const census = checkpoint
              ? await inspectInboundCooperatively(
                  records,
                  route,
                  base,
                  checkpoint,
                  undefined,
                  syntaxTurn,
                )
              : inspectInbound(records, route, base, undefined, syntaxTurn),
            subtle = subtleFor(task),
            reuse = { memo, current: () => task.step(() => {}) };
          await checkpoint?.();
          await verifySpoolWitness(census.delivery.spool, counter, subtle, reuse);
          await checkpoint?.();
          if (!joined)
            await verifyInstalledSuccessor(
              census.delivery.spool,
              route,
              installed,
              subtle,
              reuse,
              membership,
              syntaxTurn,
            );
          else if (membership)
            await verifyInstalledMembership(
              census.delivery.spool,
              route.history!,
              membership,
              initialEpoch,
              subtle,
              reuse,
              syntaxTurn,
            );
          await checkpoint?.();
          await verifySpool(
            census.delivery.spool,
            route,
            new Map([
              ...(base.retainedGenerationKeys ?? []),
              [base.generation, base.generationKey],
            ]),
            publicKey,
            subtle,
            reuse,
          );
          await checkpoint?.();
          const delivery = await verifyDelivery(
            census.delivery,
            route,
            base.authority,
            publicKey,
            subtle,
            reuse,
          );
          await checkpoint?.();
          const inbound = await verifyInboundLedger(
            census,
            records,
            base,
            lifetime(task),
            {
              memo,
              coverage: checking,
              ...(checkpoint ? { checkpoint } : {}),
            },
            undefined,
            syntaxTurn,
            observations.admitted,
            observations.fork,
          );
          if (composed) {
            const check = (updates: readonly Bytes[]) => checking.check(records, updates);
            if (checkpoint)
              await advanceSelfReceiveCooperatively(
                census.delivery,
                delivery,
                inbound,
                route,
                check,
                checkpoint,
              );
            else advanceSelfReceive(census.delivery, delivery, inbound, route, check);
          }
          memo.retain(
            new Set([
              'admission-prefix',
              ...census.delivery.spool.positions.flatMap((p) => [
                'spool:' + p.position,
                'link:' + p.position,
              ]),
              ...census.delivery.spool.events.map((_, i) => 'witness:' + i),
              ...census.delivery.entries.map((e) => 'delivery:' + e.record.seq),
              ...census.entries.flatMap(inboundMemoSlots),
              ...census.installations.map((e) => 'history:' + e.record.seq),
            ]),
          );
          const sourceCoverage = await observations.finish(census);
          recordFork(inbound);
          const result: AccountLedgerView = { delivery, inbound, census, sourceCoverage };
          if (incremental && !audit) {
            const indexes = await indexVerifiedLedger(
              result,
              records,
              route,
              counter,
              subtle,
              memo.ownedBytes(),
              recordOwnership,
              syntaxTurn,
            );
            if (indexes) result.indexes = indexes;
          }
          syntaxTurn.complete(result);
          if (!audit) resetSemanticAudit();
          // A refused index (a structural condition at indexVerifiedLedger, never a size since
          // phase 567) puts every later change on this path.
          if (incremental && !audit) adoptedIndexes = !!result.indexes;
          return result;
        } finally {
          syntaxTurn.dispose();
          observations.clear();
          isolated?.clear();
          measureLedger('full', began);
        }
      };
      let validationComplete = false;
      try {
        // A byte-identical view may outlive its ordinary proof. Rebuild from the saved
        // prefix now, before a disputed arrival could be mistaken for legacy history.
        if (!identityProof) verified.clear();
        await verified.verify(
          records,
          view ?? {},
          (rows, prefix) => checkFull(rows, false, prefix),
          () => task.step(() => {}),
          incremental
            ? async (previous, before, records, prefix) => {
                if (!identityProof || checkedRows !== before.length || prefix !== before.length)
                  return;
                const syntaxTurn = createInboundReceiptTurn();
                const observations = observe(records, prefix);
                const began = performance.now();
                try {
                  const next = await extendAccountLedger(
                    previous,
                    before,
                    records,
                    route,
                    counter,
                    base,
                    publicKey,
                    subtleFor(task),
                    { memo, current: () => task.step(() => {}), recordOwnership },
                    () => coverage.prepare(records) === 'equivalent',
                    syntaxTurn,
                  );
                  if (!next) return;
                  const checking = coverage.bind(records);
                  const inbound = await verifyInboundLedger(
                    next.census,
                    records,
                    base,
                    lifetime(task),
                    {
                      memo,
                      coverage: checking,
                      ...(cpuCheckpoint(task)
                        ? {
                            checkpoint: async () => {
                              const pause = cpuCheckpoint(task)!();
                              if (pause) await pause;
                            },
                          }
                        : {}),
                    },
                    { state: previous.inbound, after: before.at(-1)?.seq ?? 0 },
                    syntaxTurn,
                    observations.admitted,
                    observations.fork,
                  );
                  if (composed)
                    advanceSelfReceive(
                      next.census.delivery,
                      next.delivery,
                      inbound,
                      route,
                      (updates) => checking.check(records, updates),
                      previous.delivery.acceptedThrough,
                    );
                  const sourceCoverage = await observations.finish(next.census);
                  recordFork(inbound);
                  const result = { ...next, inbound, sourceCoverage };
                  // Validate the fresh retained graph's observation inputs and extents after
                  // replay adds originals/proofs. Since phase 567 no size drops the indexes here.
                  accountLedgerLogicalRows(result, records, memo.ownedBytes(), recordOwnership);
                  sinceAudit += records.filter((r) => r.seq > (before.at(-1)?.seq ?? 0)).length;
                  sinceAuditPositions = Math.min(
                    WARM_AUDIT_FORCE_POSITIONS,
                    sinceAuditPositions +
                      inboundPositionsAfter(next.census, before.at(-1)?.seq ?? 0),
                  );
                  auditDue ||=
                    import.meta.env?.['VITE_ACCOUNT_LEDGER_AUDIT'] === 'every' ||
                    semanticAuditDue();
                  syntaxTurn.complete(result);
                  adoptedIndexes = !!result.indexes;
                  return result;
                } finally {
                  syntaxTurn.dispose();
                  observations.clear();
                  measureLedger('incremental', began);
                }
              }
            : undefined,
          cpuCheckpoint(task),
          foldDue,
        );
        validationComplete = true;
        verifiedCounter = structuredClone(counter);
        // Install only the fully authenticated delta before discretionary reference work.
        // A cancelled audit stays due, but must not migrate onto the next foreground edit.
        if (
          auditDue &&
          (!auditDeferred || isMaintenanceTask(task)) &&
          (!auditWake ||
            isMaintenanceTask(task) ||
            import.meta.env?.['VITE_ACCOUNT_LEDGER_AUDIT'] === 'every')
        ) {
          countLedger('audits');
          const auditRows = copyRecords(records),
            result = verified.read(records);
          let oracle;
          try {
            oracle = await checkFull(auditRows, true);
            task.step(() => {});
            if (!sameAccountLedger(result, oracle)) {
              countLedger('mismatches');
              console.error('done/account-ledger-reference-mismatch');
              captureError('Account ledger reference mismatch');
            }
            countLedger('auditCompletions');
            resetSemanticAudit();
            auditDue = auditDeferred = false;
          } catch (e) {
            if (e instanceof MaintenanceInterrupted) {
              auditDeferred = true;
              countLedger('auditInterruptions');
            }
            throw e;
          } finally {
            eraseVerified(oracle);
            eraseVerified(result);
            eraseVerified(auditRows);
          }
        }
      } catch (e) {
        if (validationComplete && e instanceof MaintenanceInterrupted) {
          // The delta view stays adopted; only its discretionary audit yielded.
          ledgerHints.abandon(adoptedIndexes === undefined ? undefined : !adoptedIndexes);
          throw e;
        }
        ledgerHints.abandon();
        clearOrdinary();
        verified.clear();
        verifiedCounter = undefined;
        memo.clear();
        coverage.clear();
        throw e;
      }
      ledgerHints.settle(
        retentionHint(localRetentionRevision ?? 0),
        adoptedIndexes === undefined ? undefined : !adoptedIndexes,
      );
    },
    dispose() {
      clearOrdinary();
      auditAlive = false;
      auditWake = undefined;
      resetSemanticAudit();
      baselineReading = false;
      baselineShadow?.invalidate();
      baselineShadow = undefined;
      retentionReads.close();
      rangeTail?.close();
      quietOriginals?.close();
      invalidateReadScheduling();
      receiveRepair.close();
      outstandingQuiet = undefined;
      authority.dispose();
      membershipAnchor = undefined;
      expectedPayload.fill(0);
      verifiedCounter = undefined;
      ledgerHints.dispose();
      verified.clear();
      memo.clear();
      coverage.clear();
      base?.generationKey.fill(0);
      for (const key of base?.retainedGenerationKeys?.values() ?? []) key.fill(0);
      signer = undefined;
      outstanding?.fill(0);
      outstanding = undefined;
      for (const request of outstandingGroup) request.fill(0);
      outstandingGroup = [];
    },
  };
  // The actor comes from the authenticated marker, not application identity. This read happens under
  // openAccountCaptureOwner's exclusive permit; the source principal is checked by its startup verifier.
  const {
    account,
    carrier,
    runCaptureTask,
    runNetworkTask,
    listCaptures,
    installRoute,
    suspendCapture,
    invalidateFinalApply,
    checkFinalApply,
    runBaselineShadow,
    copyMirrorOpening,
  } = await openAccountCaptureOwner(options, principalId, extension, joined);
  retireWritableOwner = () => {
    void carrier.close().catch(() => {});
  };
  rangeTail = createReceiveRangeTail(carrier.signal);
  if (composed) quietOriginals = createReceiveQuietPages(carrier.signal);
  invalidateFinalPermission = invalidateFinalApply;
  // History owns only its encrypted progress and shared seal reservations. After each history
  // write step, on success or an interrupted reservation, refresh the live custody fence.
  const refreshHistoryCustody = async (task: SessionTask) => {
    try {
      const current = joined
        ? await readJoinedAccount(task, options.slotId, options.code)
        : await readPromotion(task, options.slotId, options.code);
      const record = current.record;
      const expected = {
        ...expectedRecord,
        seal_reserved: record.seal_reserved,
        ...(record.history ? { history: record.history } : {}),
        mac: record.mac,
      };
      const oldPayload = joined
        ? joinedPayload({
            ...(current as Awaited<ReturnType<typeof readJoinedAccount>>).marker!,
            custodyMac: hex(expectedRecord.mac),
          })
        : promotionPayload({
            ...(current as Awaited<ReturnType<typeof readPromotion>>).marker!,
            custodyMac: hex(expectedRecord.mac),
            sealReserved: expectedRecord.seal_reserved,
          });
      if (
        !recordEqual(record, expected) ||
        record.seal_reserved < expectedRecord.seal_reserved ||
        !sameBytes(oldPayload, expectedPayload)
      ) {
        throw Error('Account custody changed during history maintenance');
      }
      // Only this authenticated history-only transition leaves the ordinary content
      // proof intact. The proof still belongs to the same verified rows. Never restore
      // one cleared during the read, or carry any permission across the custody write.
      expectedRecord = record;
      invalidateCustodyPermissions(true);
      expectedPayload = joined
        ? joinedPayload((current as Awaited<ReturnType<typeof readJoinedAccount>>).marker!)
        : promotionPayload((current as Awaited<ReturnType<typeof readPromotion>>).marker!);
    } catch (cause) {
      historyTurns.retire();
      handoff = true;
      void carrier.close().catch(() => {});
      throw cause;
    }
  };
  // Phase 575: a history command runs beside sync. Its steps each queue on their own; each write
  // waits outside both queues for staged receive handoffs to be applied and then runs once.
  const historyTurns = createHistoryCoordination<SessionTask>({
    network: runNetworkTask,
    storage: (work) => runCaptureTask((task) => work(task)),
    enter: async (task) => {
      await assertCurrent(task);
      checkHistoryPermission();
    },
    refresh: refreshHistoryCustody,
    pendingHandoffs: () => pendingPromotions,
    custody: () => expectedRecord,
  });
  // Phase 579: what the running history command has done and measured, in memory, for its progress
  // text only. The page's commands and the automatic scheduler's come through the same entry.
  retireIdentityMaintenance = () => historyTurns.retire();
  const historyProgress = createHistoryCommandProgress(carrier.signal);
  /** Phase 887: what this owner compared for a prune that still has slices to send. */
  const comparedHistory: NonNullable<
    import('./historyCommand').HistoryCommandSteps<SessionTask>['compared']
  > = {};
  const checkLocalBaseline: (() => Promise<BaselineShadowResult>) | undefined =
    composed && import.meta.env?.['VITE_ACCOUNT_BASELINE_SHADOW'] === '1'
      ? async () => {
          try {
            return await runBaselineShadow(async (task, owner, route, checkJournal) => {
              await assertCurrent(task);
              checkJournal();
              const { createLocalBaselineShadow } = await task.wait(
                () => import('./localBaselineShadow'),
              );
              baselineShadow ??= createLocalBaselineShadow();
              return owner.carrier.withBaselineCensus(task, (input, identity, auth) =>
                baselineShadow!.run(
                  input,
                  {
                    identity,
                    route,
                    inbound: base,
                    signer: publicKey,
                    installation: joined
                      ? { kind: 'joined', initialEpoch, ...(membership ? { membership } : {}) }
                      : {
                          kind: 'original',
                          ...(installed ? { successor: installed } : {}),
                          ...(membership ? { membership } : {}),
                        },
                    assertCurrent: () => {
                      task.step(() => {});
                      if (handoff) throw new ReceiveAuthorityChanged();
                    },
                  },
                  auth,
                  async () => {
                    await assertCurrent(task);
                    checkJournal();
                  },
                ),
              );
            });
          } catch (e) {
            baselineShadow?.invalidate();
            if (e instanceof MaintenanceInterrupted)
              return Object.freeze({ kind: 'skipped', reason: 'activity-or-journal' });
            throw e;
          }
        }
      : undefined;
  const retentionReady = async (task: SessionTask) => {
    await assertCurrent(task);
    if (pendingPromotions) return { kind: 'skipped' as const, reason: 'pending-promotion' };
    const { retentionAttemptsSettled } = await task.wait(() => import('./retentionAttempts'));
    if (
      account.detached ||
      !(await retentionAttemptsSettled(
        task,
        joined ? 'joined' : 'promotion',
        options.slotId,
        options.code,
        expectedRecord,
      ))
    )
      return { kind: 'skipped' as const, reason: 'durable-attempt' };
    await assertCurrent(task);
    // Negative permission only. An ordinary inconclusive source stays readable, but it
    // cannot enter preparation or its final exchange while this owner holds that verdict.
    checkHistoryPermission();
    if (ordinaryStatus)
      return {
        kind: 'skipped' as const,
        reason: 'ineligible',
        coverage: { stage: 'source' as const, verdict: ordinaryStatus },
      };
    return undefined;
  };
  const prepareLocalRemoval = async (
    expectedRevision: number,
    pageTurn: ConditionalFoldQueue,
    ready: () => Promise<void>,
    saveBudget: SaveBudget,
    progress?: RetentionProgressSink,
    protectedUntil?: number,
    measure?: LocalRetentionMeasure,
  ) => {
    await carrier.flushJournal();
    const prepared = await runBaselineShadow(
      async (task, owner, _route, checkJournal, checkActivity) => {
        const refused = await retentionReady(task);
        if (refused) return refused;
        const stamp = retentionAuthority;
        const checkRetained = () => {
          checkHistoryPermission();
          const conditions = { handoff: !!handoff, authorityStamp: stamp !== retentionAuthority };
          try {
            checkActivity();
          } catch (cause) {
            if (cause instanceof MaintenanceInterrupted)
              addMaintenanceInterruptionConditions(cause, conditions);
            throw cause;
          }
          if (handoff || stamp !== retentionAuthority)
            throw new MaintenanceInterrupted([conditions]);
        };
        return owner.carrier.prepareHistoryRemoval(
          task,
          () => assertCurrent(task),
          checkJournal,
          expectedRevision,
          checkRetained,
          progress,
          protectedUntil,
          measure,
        );
      },
      true, // Read-only preparation yields to queued storage; final exchange below remains exclusive.
    );
    if (prepared.kind === 'preparation-checkpoint') {
      const stamp = retentionAuthority;
      let refused: Awaited<ReturnType<typeof retentionReady>>;
      const schedule: PreparationOwnerTurn = (phase, operation) => {
        const current = () => {
          if (stamp !== retentionAuthority || handoff) throw new MaintenanceInterrupted();
        };
        // Sealing touches only this owner's immutable input and reserved range. It never
        // inspects a page journal or occupies the storage FIFO. Both effects recheck authority.
        if (phase === 'seal')
          return runNetworkTask(async (task) => {
            task.step(current);
            const result = await operation(task, async () => task.step(current), current);
            task.step(current);
            return result;
          });
        const writing = phase === 'reserve' || phase === 'publish';
        const run = () =>
          runBaselineShadow(async (task, _owner, _route, journal) => {
            const fresh = async () => {
              await assertCurrent(task);
              current();
            };
            if (writing) {
              refused = await retentionReady(task);
              if (refused) throw new MaintenanceInterrupted();
            }
            await fresh();
            journal();
            return operation(task, fresh, journal);
          }, !writing);
        if (writing) return progressSaveTurn(pageTurn, phase, carrier.signal, run, ready);
        // The new head may be durable while a key accepted at publication still awaits
        // its ordinary flush. Recheck outside admission; keep the same expected head.
        return ready().then(run);
      };
      try {
        return await prepared.persistInTurns(schedule, saveBudget);
      } catch (cause) {
        if (cause instanceof MaintenanceInterrupted && refused) return refused;
        throw cause;
      } finally {
        prepared.dispose();
      }
    }
    if (prepared.kind !== 'prepared-removal') return prepared;
    return Object.freeze({
      kind: 'prepared-removal' as const,
      dispose: prepared.dispose,
      // Phase 586: `cut` ends the attempt when input is reported before the era switch.
      commit: (cut?: ReductionInputCut) =>
        runBaselineShadow(async (task, _owner, _route, checkJournal) => {
          cut?.check();
          prepared.check();
          const refused = await retentionReady(task);
          if (refused) return refused;
          cut?.check();
          prepared.check();
          checkJournal();
          historyTurns.retire();
          const release = retentionReads.begin();
          invalidateReadScheduling();
          outstandingQuiet = undefined;
          outstanding?.fill(0);
          outstanding = undefined;
          for (const r of outstandingGroup) r.fill(0);
          outstandingGroup = [];
          outstandingStamp = undefined;
          invalidateFinalApply();
          skippedHistory = undefined;
          let mutating = false;
          try {
            return await prepared.commit(
              task,
              () => assertCurrent(task),
              checkJournal,
              () => {
                mutating = true;
              },
              cut,
            );
          } catch (cause) {
            if (reductionFailureCloses(mutating, cause, cut)) void carrier.close().catch(() => {});
            throw cause;
          } finally {
            release();
          }
        }),
    });
  };
  const installLeasedBaseline =
    composed && hasBaselineInstaller()
      ? async (
          expectedRevision?: number,
          advanceEra = false,
          operation: 'install' | 'dry-run' = 'install',
        ) => {
          await carrier.flushJournal();
          try {
            return await runBaselineShadow(async (task, owner, _route, checkJournal) => {
              await assertCurrent(task);
              checkHistoryPermission();
              if (pendingPromotions)
                return { kind: 'skipped' as const, reason: 'pending-promotion' };
              if (advanceEra || operation !== 'install') {
                const { retentionAttemptsSettled } = await task.wait(
                  () => import('./retentionAttempts'),
                );
                if (
                  account.detached ||
                  !(await retentionAttemptsSettled(
                    task,
                    joined ? 'joined' : 'promotion',
                    options.slotId,
                    options.code,
                    expectedRecord,
                  ))
                )
                  return { kind: 'skipped' as const, reason: 'durable-attempt' };
                await assertCurrent(task);
              }
              historyTurns.retire();
              const release = retentionReads.begin();
              invalidateReadScheduling();
              outstandingQuiet = undefined;
              outstanding?.fill(0);
              outstanding = undefined;
              for (const r of outstandingGroup) r.fill(0);
              outstandingGroup = [];
              outstandingStamp = undefined;
              invalidateFinalApply();
              skippedHistory = undefined;
              try {
                if (operation === 'dry-run')
                  return await owner.carrier.dryRunRetention(
                    task,
                    () => assertCurrent(task),
                    checkJournal,
                  );
                return await owner.carrier.installBaseline(
                  task,
                  () => assertCurrent(task),
                  checkJournal,
                  expectedRevision,
                  advanceEra,
                );
              } catch (cause) {
                // An uncertain transition must never lend a stale synchronous journal writer.
                if (advanceEra && !(cause instanceof MaintenanceInterrupted))
                  void carrier.close().catch(() => {});
                throw cause;
              } finally {
                release();
              }
            });
          } catch (e) {
            if (e instanceof MaintenanceInterrupted)
              return { kind: 'skipped' as const, reason: 'activity-or-journal' };
            throw e;
          }
        }
      : undefined;
  // Phase 575: a local baseline change is exclusive of history commands. The composed owner's
  // entry points wait for that turn outside the admission fence and pass `leased`; another caller
  // already holds a fence a waiting history write may need, so it yields while the turn is held.
  const installLocalBaseline = installLeasedBaseline
    ? async (
        expectedRevision?: number,
        advanceEra = false,
        operation: 'install' | 'dry-run' = 'install',
        leased = false,
      ) => {
        if (leased) return installLeasedBaseline(expectedRevision, advanceEra, operation);
        const release = historyTurns.tryExclusive();
        if (!release) return { kind: 'skipped' as const, reason: 'activity-or-journal' as const };
        try {
          return await installLeasedBaseline(expectedRevision, advanceEra, operation);
        } finally {
          release();
        }
      }
    : undefined;
  const scopedOwner =
    options.networkLogin && !account.detached
      ? new ScopedTransport(options.pin, AbortSignal.any([carrier.signal, forkNetwork.signal]))
      : undefined;
  const access = scopedOwner?.bind({
    login: options.networkLogin!,
    scope: {
      kind: 'workspace',
      workspaceId: base.authority.workspace,
      credentialId: base.reader.id,
    },
    sign: (message) =>
      runNetworkTask(async (task) =>
        hex(
          new Uint8Array(await task.wait(() => subtleFor(task).sign('Ed25519', signer!, message))),
        ),
      ),
  });
  // Phase 578: history commands send through the same session and grant, but take only the part of
  // the service's request allowance that sync leaves, waiting before they sign (requestPacing.ts).
  const historyAccess = scopedOwner?.background({
    login: options.networkLogin!,
    scope: {
      kind: 'workspace',
      workspaceId: base.authority.workspace,
      credentialId: base.reader.id,
    },
    sign: (message) =>
      runNetworkTask(async (task) =>
        hex(
          new Uint8Array(await task.wait(() => subtleFor(task).sign('Ed25519', signer!, message))),
        ),
      ),
  });
  const terminalAccess = scopedOwner?.bind({
    login: options.networkLogin!,
    scope: { kind: 'removal', workspaceId: base.authority.workspace, credentialId: base.reader.id },
    sign: (message) =>
      runNetworkTask(async (task) =>
        hex(
          new Uint8Array(await task.wait(() => subtleFor(task).sign('Ed25519', signer!, message))),
        ),
      ),
  });
  const selectState = async <R>(
    task: SessionTask,
    owner: ReturnType<typeof prepareAccountCustody>,
    select: (view: Readonly<AccountLedgerView>) => R,
  ) => {
    if (owner.carrier.canSelect)
      return owner.carrier.select(task, (lease) => verified.select(lease, select));
    const records = await owner.carrier.load(task);
    try {
      return task.step(() => ({ value: verified.read(records, select) })).value;
    } finally {
      for (const r of records) r.bytes.fill(0);
    }
  };
  const readState = async <R>(
    task: SessionTask,
    owner: ReturnType<typeof prepareAccountCustody>,
    select: (view: Readonly<AccountLedgerView>) => R,
  ) => {
    await assertCurrent(task);
    return selectState(task, owner, select);
  };
  const state = async (
    task: SessionTask,
    owner: ReturnType<typeof prepareAccountCustody>,
    _route: CaptureRoute,
  ) => {
    return await readState(task, owner, (v) => v.inbound);
  };
  const describe = (s: Awaited<ReturnType<typeof state>>) =>
    Object.freeze({
      state: hasInboundFork(s) ? ('conflict' as const) : ('ready' as const),
      receivedThrough:
        s.prefix.position +
        [...(s.peers?.values() ?? [])].reduce((n, p) => n + p.prefix.position, 0),
      link: s.prefix.link,
      observedThrough:
        s.prefix.observedThrough +
        [...(s.peers?.values() ?? [])].reduce((n, p) => n + p.prefix.observedThrough, 0),
    });
  const prepareRead = async (
    task: SessionTask,
    owner: ReturnType<typeof prepareAccountCustody>,
    _route: CaptureRoute,
    after?: number,
    grouped = false,
    cached?: (page: Bytes) => void,
    probesReady?: (probes: { request: Bytes; capture: object }[]) => void,
    probeSignal?: AbortSignal,
  ) => {
    if (account.detached) throw Error('This local copy is detached from sync');
    const stamp = retentionReads.capture();
    // The scheduling hint comes from the same fresh, authenticated load as the prefix.
    // A retained submission without a decision must still get its reconciliation read.
    const { inbound: all, pendingSelf } = await readState(task, owner, (v) => ({
      inbound: inboundReadCursors(v.inbound),
      pendingSelf: unresolvedSelfSubmission(v.delivery),
    }));
    const publishers = (base.history?.readers.map((r) => r.id) ?? [base.publisher.id]).filter(
      (id) => !stoppedPublishers.has(id),
    );
    const publisher =
      after === undefined
        ? receiveSelection.next(
            publishers,
            composed
              ? {
                  publisher: base.publisher.id,
                  pending: pendingSelf,
                  peerBacklog:
                    !all.conflict && hasPeerBacklog(publishers, base.publisher.id, all.peers),
                }
              : undefined,
            composed
              ? {
                  context: base.authority,
                  peers: all.peers,
                  cursor: (id) => publisherState(all, base, id),
                }
              : undefined,
          )
        : base.publisher.id;
    const s = publisherState(all, base, publisher),
      cursor = after ?? s.prefix.position;
    if (hasSignedFork() || s.conflict || stoppedPublishers.has(publisher))
      throw Error('Inbound stream is conflicted');
    if (
      !Number.isSafeInteger(cursor) ||
      cursor < (s.startingPoint?.position ?? 0) ||
      cursor > s.prefix.position
    )
      throw Error('Invalid receive cursor');
    const r = {
      serviceId: base.service.id,
      origin: base.service.origin,
      workspace: base.authority.workspace,
      reader: base.reader.id,
      publisher,
      lineage: base.authority.lineage,
      head: base.authority.head,
      epoch: base.authority.tip,
      after: cursor,
      limit: 1,
      nonce: hex(task.step(() => random(32))),
      expires: Date.now() + 30000,
      signature: '00'.repeat(64),
    };
    const canGroup =
      grouped &&
      !singlePositionReads.has(publisher) &&
      (!composed || publisher !== base.publisher.id);
    let quiet = captureReadScheduling(publisher, s);
    const requests: Bytes[] = [];
    const probes: { request: Bytes; capture: object }[] = [];
    try {
      const quietHit =
        grouped && cached && !singlePositionReads.has(publisher) && publisher !== base.publisher.id
          ? quietOriginals?.take(base.authority, publisher, s)
          : undefined;
      const peerRange =
        rangeWrites && canGroup && composed && receivePages.entryLimit(publisher) > 1;
      const previous =
        !quietHit && peerRange && cached
          ? rangeTail?.take(base.authority, publisher, cursor)
          : undefined;
      const { count, widths } = receiveSelection.planRead(
        publisher,
        s.prefix.observedThrough - cursor,
        {
          grouped: canGroup,
          range: peerRange,
          fresh: !!cached && !quietHit && !previous,
        },
      );
      let offset = 0;
      if (quietHit) {
        rangeTail?.drop(publisher);
        quiet = quietHit.scheduling;
        requests.push(quietHit.request);
        cached!(quietHit.page);
      } else if (previous) {
        requests.push(previous.request);
        cached!(previous.page);
      } else
        for (const width of widths) {
          const next = {
            ...r,
            after: cursor + offset,
            limit: width,
            nonce: hex(task.step(() => random(32))),
          };
          offset += width;
          next.signature = hex(
            new Uint8Array(
              await task.wait(() =>
                subtleFor(task).sign('Ed25519', signer!, inboundRequestMessage(next)),
              ),
            ),
          );
          requests.push(encodeInboundRequest(next));
        }
      if (grouped && cached && probesReady && !quietHit && !previous && quietOriginals) {
        const candidates = receiveSelection.quietCandidates(
          publishers,
          base.publisher.id,
          publisher,
          Math.max(0, INBOUND_BATCH_COUNT - requests.length),
          { context: base.authority, cursor: (id) => publisherState(all, base, id) },
          (id, cursor) => quietOriginals!.wanted(base.authority, id, cursor),
        );
        for (const { publisher: candidate, cursor } of candidates) {
          const scheduling = captureReadScheduling(candidate, cursor)!;
          const capture = quietOriginals.capture({
            context: base.authority,
            publisher: candidate,
            cursor,
            scheduling,
            startedAt: Date.now(),
            signal: probeSignal ? AbortSignal.any([stamp.signal, probeSignal]) : stamp.signal,
          });
          if (!capture) continue;
          const next = {
            ...r,
            publisher: candidate,
            after: cursor.prefix.position,
            limit: 1,
            nonce: hex(task.step(() => random(32))),
          };
          next.signature = hex(
            new Uint8Array(
              await task.wait(() =>
                subtleFor(task).sign('Ed25519', signer!, inboundRequestMessage(next)),
              ),
            ),
          );
          probes.push({ request: encodeInboundRequest(next), capture });
        }
      }
      await assertCurrent(task);
      return task.step(() => {
        outstanding?.fill(0);
        for (const request of outstandingGroup) request.fill(0);
        stamp.check();
        outstandingStamp = stamp;
        outstandingQuiet = quiet;
        outstandingCursor = cursor;
        outstandingAllowance = count;
        outstandingGroup = requests;
        outstanding = requests[0]!;
        probesReady?.(probes);
        return outstanding.slice();
      });
    } catch (cause) {
      for (const request of requests) request.fill(0);
      for (const probe of probes) probe.request.fill(0);
      throw cause;
    }
  };
  const prepareGroupOwned = async (reuse = false, probeSignal?: AbortSignal) => {
    let cachedPage: Bytes | undefined;
    let probes: { request: Bytes; capture: object }[] = [];
    try {
      return await runCaptureTask(async (task, owner, route) => {
        const first = await prepareRead(
          task,
          owner,
          route,
          undefined,
          true,
          reuse
            ? (page) => {
                cachedPage = page;
              }
            : undefined,
          reuse
            ? (prepared) => {
                probes = prepared;
              }
            : undefined,
          probeSignal,
        );
        first.fill(0);
        return {
          requests: outstandingGroup.map((r) => r.slice()),
          quiet: outstandingQuiet,
          cachedPage,
          probes,
        };
      });
    } catch (cause) {
      cachedPage?.fill(0);
      for (const probe of probes) probe.request.fill(0);
      throw cause;
    }
  };
  const prepareGroup = async () => {
    rangeTail?.drop();
    quietOriginals?.drop();
    return (await prepareGroupOwned()).requests;
  };
  const receivePages = createReceivePageTransport();
  // Future cursors are only scheduling predictions through an authenticated observed tip.
  // The exact request set remains owned, and no prefix advances before ordered verification.
  const fetchPage = async (operatorToken: AccountAccess) => {
    const stamp = retentionReads.capture();
    let requests: Bytes[] = [],
      pages: Bytes[] = [];
    let probes: { request: Bytes; capture: object }[] = [];
    try {
      return await runNetworkTask(async (network) => {
        const prepared = await prepareGroupOwned(true, network.signal);
        requests = prepared.requests;
        probes = prepared.probes;
        if (prepared.cachedPage) pages = [prepared.cachedPage];
        stamp.check();
        const signal = AbortSignal.any([network.signal, stamp.signal]);
        const events: Diagnostic[][] = requests.map(() => []);
        // Phase 552: why each read got no result, kept and reported like its diagnostics.
        const explained: (DeliveryRefusal | undefined)[] = requests.map(() => undefined);
        let attempted = 0;
        if (!prepared.cachedPage) {
          const wireRequests = [...requests, ...probes.map((p) => p.request)];
          rangeTail?.beforeFetch(wireRequests.length);
          const requestBytes = wireRequests.reduce((n, r) => n + r.length + 4, 0);
          const wirePositions = wireRequests.reduce(
            (n, request) => n + decodeInboundRequest(request).limit,
            0,
          );
          const reservedWire = {
            bytes: requestBytes + RECEIVE_SINGLE_PAGE_BYTES + 4,
            entries: wireRequests.length,
            positions: wirePositions,
          };
          if (!receiveOriginalsFit(reservedWire)) throw Error('Invalid receive wire reservation');
          if (
            !receiveOriginalsFit(
              reservedWire,
              rangeTail?.reservation ?? { bytes: 0, entries: 0, positions: 0 },
            )
          )
            rangeTail?.drop();
          const tail = rangeTail?.reservation ?? { bytes: 0, entries: 0, positions: 0 };
          const tailBytes = tail.bytes;
          const maxBytes = quietOriginals
            ? quietOriginals.reserve(tailBytes + reservedWire.bytes, {
                entries: tail.entries + reservedWire.entries,
                positions: tail.positions + reservedWire.positions,
              }) -
              tailBytes -
              requestBytes
            : MAX_PENDING_BYTES;
          await network.wait(async () => {
            const collected = await receivePages(
              wireRequests,
              signal,
              {
                read: (request, index, signal, limit) =>
                  canReceive()
                    ? privateDeliveryPost(
                        options.pin,
                        access ?? operatorToken,
                        'read-v2',
                        request,
                        limit,
                        signal,
                        (event) => {
                          events[index]!.push(event);
                        },
                        false,
                        undefined,
                        undefined,
                        (refusal) => {
                          explained[index] ??= refusal;
                        },
                      )
                    : Promise.resolve(null),
                batch: (body, signal, limit, unsupported) =>
                  canReceive()
                    ? privateDeliveryPost(
                        options.pin,
                        access ?? operatorToken,
                        'read-v2-batch',
                        body,
                        limit,
                        signal,
                        (event) => {
                          events[0]!.push(event);
                        },
                        false,
                        unsupported,
                        // Select bounded individual work only after a successful binary response
                        // exceeds aggregation space. Hints cannot trigger this downgrade.
                        () => {
                          // The aggregate's size is a transport choice, not the individual result.
                          // A failed fallback retains its own retry/refusal classification.
                          events[0]!.length = 0;
                          explained[0] = undefined;
                          void unsupported('aggregate-limit');
                        },
                        (refusal) => {
                          explained[0] ??= refusal;
                        },
                      )
                    : Promise.resolve(null),
              },
              (page) => {
                // Unverified hints may shorten collection, never grant progress or authority.
                try {
                  return decodeInboundPage(page).entries.length > 0;
                } catch {
                  return false;
                }
              },
              decodeInboundRequest(requests[0]!).publisher,
              quietOriginals ? { primaryCount: requests.length, maxBytes } : undefined,
            );
            pages = collected.pages;
            attempted = collected.attempted;
            try {
              for (let i = 0; i < (collected.quietPages?.length ?? 0); i++) {
                const probe = probes[i]!;
                const page = collected.quietPages![i]!;
                const wire = {
                  bytes:
                    requestBytes +
                    [...collected.pages, ...collected.quietPages!].reduce(
                      (n, p) => n + p.length + 4,
                      0,
                    ),
                  entries: wireRequests.length,
                  positions: wirePositions,
                };
                const tail = rangeTail?.reservation ?? { bytes: 0, entries: 0, positions: 0 };
                const copy = {
                  bytes: probe.request.length + page.length + 8,
                  entries: 1,
                  positions: 1,
                };
                // Both wire originals and the proposed independent cache copy are still owned.
                if (quietOriginals && receiveOriginalsFit(wire, tail, copy)) {
                  quietOriginals.reserve(wire.bytes + tail.bytes + copy.bytes, {
                    entries: wire.entries + tail.entries + copy.entries,
                    positions: wire.positions + tail.positions + copy.positions,
                  });
                  quietOriginals.remember(probe.request, page, probe.capture);
                }
              }
            } finally {
              for (const page of collected.quietPages ?? []) page.fill(0);
            }
          });
        }
        stamp.check();
        // A speculative tail cannot overwrite the diagnostic for the attempted prefix.
        for (const observations of events.slice(0, attempted))
          for (const event of observations) recordPrivateTransportDiagnostic(event);
        for (const refusal of explained.slice(0, attempted)) laneRefusals.receive.note(refusal);
        return network.step(() => ({
          request: requests[0]!,
          page: pages[0] ?? null,
          requests,
          pages,
          quiet: prepared.quiet,
          oversized:
            !pages.length && events[0]!.some((event) => event.code === 'response-too-large'),
        }));
      });
    } catch (cause) {
      for (const request of requests) request.fill(0);
      for (const page of pages) page.fill(0);
      quietOriginals?.drop();
      stamp.check();
      throw cause;
    } finally {
      for (const probe of probes) probe.request.fill(0);
    }
  };
  // Network waits never hold the local writer tail. The request captures actual slot authority;
  // its evidence re-enters the admission FIFO and checks that authority again before persistence.
  let historyDue = 0;
  // Capability hints select optional work only before this owner has needed history.
  // Authenticated retained history and later epochs cannot be downgraded by that hint.
  let historyRequired = false;
  const fetchHistory = () =>
    runNetworkTask(async (network) => {
      if (
        hasSignedFork() ||
        stoppedPublishers.size ||
        !access ||
        account.detached ||
        !canReceive() ||
        Date.now() < historyDue
      )
        return null;
      const stamp = retentionReads.capture();
      const prepared = await runCaptureTask(async (task, owner, route) => {
        stamp.check();
        const current = await state(task, owner, route);
        if (describe(current).state === 'conflict') throw Error('Inbound stream is conflicted');
        const continuation =
          typeof options.membershipContinuation === 'function'
            ? options.membershipContinuation()
            : options.membershipContinuation;
        historyRequired ||= Boolean(
          continuation ||
          current.installedHistory ||
          (inheritedHistoryHash && inheritedHistoryHash !== EMPTY_HISTORY_CHECKPOINT) ||
          base.authority.tip > 3 ||
          base.generation > 1,
        );
        if (!historyRequired) return null;
        const authority = checkpointAuthority(base);
        const request = parseHistoryExchange({
          v: 1,
          kind: 'history-checkpoint-request',
          workspaceId: base.authority.workspace,
          lineageId: base.authority.lineage,
          epoch: base.authority.tip,
          head: base.authority.head,
          credentialId: base.reader.id,
          nonce: hex(random(32)),
          expiresAt: Date.now() + HISTORY_EXCHANGE_REQUEST_LIFETIME_MS,
          action: 'read',
          payload: 'catalog',
          signature: '00'.repeat(64),
        });
        const sign = async () =>
          hex(
            new Uint8Array(
              await task.wait(async () =>
                subtleFor(task).sign('Ed25519', signer!, await historyExchangeMessage(request)),
              ),
            ),
          );
        request.signature = await sign();
        return {
          authority,
          request,
          baseline: base.baseline.id,
          installed: current.installedHistory,
        };
      });
      if (!prepared) return null;
      const exchange = createHistoryTransport(
        prepared.authority,
        access,
        AbortSignal.any([network.signal, stamp.signal]),
      );
      const catalog = (
        await network.wait(() =>
          exchange(prepared.request).catch((cause) => {
            stamp.check();
            throw cause;
          }),
        )
      ).catalog;
      stamp.check();
      historyDue = Date.now() + 5000;
      if (skippedHistory === base.authority.head + ':' + catalog.latest) return null;
      if (prepared.installed) {
        if (
          catalog.sequence < prepared.installed.sequence ||
          (catalog.sequence === prepared.installed.sequence &&
            catalog.latest !== prepared.installed.hash)
        )
          return captureError('History catalog regressed or forked');
        if (catalog.latest === prepared.installed.hash && prepared.installed.receiveCuts) {
          historyStanding = deferredHistory = undefined;
          return null;
        }
      }
      if (catalog.latest === EMPTY_HISTORY_CHECKPOINT || catalog.latest === inheritedHistoryHash) {
        historyStanding = deferredHistory = undefined;
        return null;
      }
      // A held snapshot is fetched again only once a reduction could follow its installation.
      if (
        deferredHistory === base.authority.head + ':' + catalog.latest &&
        (await runCaptureTask((task, owner, route) => foldBlocked(task, owner, route)))
      )
        return null;
      const request = await runCaptureTask(async (task) => {
        stamp.check();
        await assertCurrent(task);
        if (prepared.request.head !== base.authority.head) throw new ReceiveAuthorityChanged();
        const r = parseHistoryExchange({
          ...prepared.request,
          payload: 'latest',
          nonce: hex(random(32)),
          expiresAt: Date.now() + HISTORY_EXCHANGE_REQUEST_LIFETIME_MS,
        });
        r.signature = hex(
          new Uint8Array(
            await task.wait(async () =>
              subtleFor(task).sign('Ed25519', signer!, await historyExchangeMessage(r)),
            ),
          ),
        );
        return r;
      });
      const page = await network.wait(() =>
        exchange(request).catch((cause) => {
          stamp.check();
          throw cause;
        }),
      );
      stamp.check();
      if (
        !page.checkpoint ||
        !page.admission ||
        page.catalog.sequence < catalog.sequence ||
        (page.catalog.sequence === catalog.sequence && page.catalog.latest !== catalog.latest)
      )
        return captureError('Admitted history changed during reading');
      return {
        check: stamp.check,
        signal: stamp.signal,
        key: base.authority.head + ':' + catalog.latest,
        bytes: encodeHistoryInstall({
          version: 2,
          baseline: prepared.baseline,
          workspace: request.workspaceId,
          lineage: request.lineageId,
          epoch: request.epoch,
          head: request.head,
          reader: request.credentialId,
          checkpoint: page.checkpoint,
          admission: page.admission,
        }),
      };
    });
  // Outside the storage tail, like fetchHistory: read each publisher's accepted chain from the
  // snapshot cut to the retained frontier. A different chain is an integrity refusal; no answer
  // from the service returns undefined (unverifiable); a failed transport retries.
  const verifyRetiredHistory = (
    needs: readonly RetiredCut[],
    { check, signal, key }: { check(): void; signal: AbortSignal; key: string },
  ) =>
    runNetworkTask(async (network) => {
      if (!access || account.detached || !canReceive())
        throw new HistoryTransportUnavailable('History check is not available');
      const { verifyRetiredCuts, RetiredCutUnverifiable } = await network.wait(
        () => import('./retiredCutVerification'),
      );
      const stopped = AbortSignal.any([network.signal, signal]);
      try {
        return await verifyRetiredCuts(
          base,
          needs,
          {
            sign: async (message) =>
              hex(
                new Uint8Array(
                  await network.wait(() => subtleFor(network).sign('Ed25519', signer!, message)),
                ),
              ),
            read: async (request) => {
              check();
              let answer: string | undefined;
              const page = await network.wait(() =>
                privateDeliveryPost(
                  options.pin,
                  access,
                  'read-v2',
                  request,
                  READ_PAGE_LIMIT,
                  stopped,
                  (event) => {
                    if (event.phase === 'response') answer = event.code;
                    recordPrivateTransportDiagnostic(event);
                  },
                  false,
                  undefined,
                  undefined,
                  laneRefusals.receive.note,
                ),
              );
              check();
              if (page) return page;
              if (['unavailable', 'out-of-order', 'ledger-integrity'].includes(answer ?? ''))
                throw new RetiredCutUnverifiable();
              throw new HistoryTransportUnavailable('History check read failed');
            },
          },
          lifetime(network),
        );
      } catch (cause) {
        if (cause instanceof RetiredCutUnverifiable) {
          // Not refetched as a retry; a newer snapshot or authority re-evaluates it.
          skippedHistory = key;
          historyStanding = 'history-unverified';
          return undefined;
        }
        if (cause instanceof InboundError && cause.reason === 'expired')
          throw new HistoryTransportUnavailable('History check read expired', { cause });
        if (cause instanceof InboundError)
          throw new AdmissionError(
            'receive-refused',
            'History snapshot cut differs from retained history',
            {
              cause,
            },
          );
        throw cause;
      }
    });
  /** Why a reduction could not carry an installation right now, if anything (storage task).
   * An installation older builds cannot replay is committed only when one can follow at once. */
  const foldBlocked = async (
    task: SessionTask,
    owner: ReturnType<typeof prepareAccountCustody>,
    route: CaptureRoute,
  ): Promise<string | undefined> => {
    const reason = foldReadiness ? foldReadiness() : 'unavailable';
    if (reason) return reason;
    // The page owner can still have admitted writing in its journal before a flush
    // creates source rows. The worker and page both inspect their actual journal.
    const pending = await owner.journal.readSnapshot(task);
    try {
      if (pending.length) return 'unsent-writing';
    } finally {
      eraseJournalSnapshot(pending);
    }
    // A reduction takes a settled cut: every allocated position of this device accepted. Writing
    // captured but not yet allocated becomes such a position at the next send, so it holds too.
    if (
      await readState(task, owner, (v) => {
        const spool = v.census.delivery.spool;
        if (
          publicationState(v.delivery) !== 'ready' ||
          v.delivery.acceptedThrough !== (spool.origin?.position ?? 0) + spool.positions.length
        )
          return true;
        const used = new Set((spool.origin?.consumed ?? []).map((s) => s.id + ':' + s.index));
        for (const p of spool.positions)
          for (const s of positionSources(p)) used.add(s.id + ':' + s.index);
        for (const [id, bytes] of spool.sources) {
          const capsule = decodeSourceCapsule(bytes, route);
          try {
            if (capsule.sources.some((_, i) => !used.has(id + ':' + i))) return true;
          } finally {
            eraseCapsule(capsule);
          }
        }
        return false;
      })
    )
      return 'unsent-writing';
    const { retentionAttemptsSettled } = await task.wait(() => import('./retentionAttempts'));
    if (
      account.detached ||
      !(await retentionAttemptsSettled(
        task,
        joined ? 'joined' : 'promotion',
        options.slotId,
        options.code,
        expectedRecord,
      ))
    )
      return 'durable-attempt';
    await assertCurrent(task);
    return undefined;
  };
  const needsSnapshot = (
    current: Awaited<ReturnType<typeof state>>,
    heads: Parameters<typeof historyAdvances>[2] | null | undefined,
  ) => !heads || historyAdvances(current, base, heads);
  /** `prepared`: called through the prepared handoff (phase 591), where the page keeps taking input,
   * so an install that would make a reduction due returns before any write, to be redone fenced. */
  const installHistory = (
    input: Bytes,
    promote: (updates: readonly Bytes[]) => void,
    check: () => void = () => {},
    retiredEvidence?: ReadonlyMap<string, RetiredCut>,
    prepared = false,
    fencedFold?: string,
    proof?: ReturnType<typeof createPreparedHistoryFold>,
  ) => {
    const bytes = input.slice();
    invalidateReadScheduling();
    return runCaptureTask(async (task, owner, route) => {
      let result: Awaited<ReturnType<typeof verifyHistoryInstall>> | undefined,
        committed = false;
      const defer = (key: string, reason: string) => {
        deferredHistory = key;
        historyStanding = 'history-waiting';
        promote([]);
        return { kind: 'history-deferred' as const, reason };
      };
      try {
        check();
        checkInstallPermission();
        // Recheck cheap eligibility before parsing and replaying the checkpoint under a hold.
        // The authenticated check at the write boundary still runs on every successful fold.
        if (fencedFold) {
          const reason = await foldBlocked(task, owner, route);
          if (reason) return defer(fencedFold, reason);
        }
        const current = await state(task, owner, route);
        const key = async () => {
          const { historyCheckpointHash } =
            await import('../../account-protocol/historyCheckpoint');
          return (
            base.authority.head +
            ':' +
            (await historyCheckpointHash(decodeHistoryInstall(bytes).checkpoint))
          );
        };
        const foldBefore = current.foldDue === true;
        // Read before the cuts are applied to `current`, which moves its cursors.
        let needed: boolean | undefined;
        try {
          if (describe(current).state === 'conflict') throw Error('Inbound stream is conflicted');
          const previous = current.installedHistory,
            allowDuplicate = hasBaselineVerifier();
          const checkedAuthority = retentionAuthority;
          if (fencedFold && proof) {
            // foldBlocked just freshly authenticated the live owner. This token is replaced on
            // every authority invalidation, including custody transitions within the same epoch.
            result = proof.take(bytes, checkedAuthority, previous, allowDuplicate);
            if (!result) {
              promote([]);
              return { kind: 'prepare-again' as const };
            }
          } else {
            const event = decodeHistoryInstall(bytes);
            if (event.epoch !== base.authority.tip || event.head !== base.authority.head)
              throw new ReceiveAuthorityChanged();
            await task.wait(async () => {
              result = await verifyHistoryInstall(
                base,
                bytes,
                previous,
                lifetime(task),
                allowDuplicate,
              );
            });
          }
          needed = needsSnapshot(current, result!.heads);
          if (result!.duplicate) {
            check();
            historyStanding = deferredHistory = undefined;
            promote([]);
            return { kind: 'already-installed' as const };
          }
          if (result!.heads) {
            const retired = await owner.carrier.checkRetainedCheckpoint(
              task,
              result!.heads,
              () => assertCurrent(task),
              current.checkpointCuts,
              retiredEvidence,
            );
            const rows = await owner.carrier.load(task);
            try {
              const census = inspectCensus(rows, route, (c) => c);
              await applyHistoryReceiveCuts(
                current,
                base,
                census,
                result!.heads,
                Infinity,
                retired,
              );
              verifySyncState(
                census.delivery,
                verified.read(rows, (v) => v.delivery),
                current,
              );
            } finally {
              for (const row of rows) row.bytes.fill(0);
            }
            if (current.foldDue && !foldBefore) {
              // Older builds cannot replay this installation until a reduction carries it.
              // Commit it only when needed, and only when that reduction can follow at once.
              if (!needed) throw new RetiredHistoryRequired();
              // A prepared read can decline early. A clean result grants no authority to install.
              if (prepared) {
                const refusal = await foldBlocked(task, owner, route);
                if (refusal) return defer(await key(), refusal);
                if (proof) {
                  proof.keep(bytes, checkedAuthority, previous, allowDuplicate, result!);
                  result = undefined;
                }
                promote([]);
                return { kind: 'fence-required' as const };
              }
              const blocked = await foldBlocked(task, owner, route);
              if (blocked) return defer(await key(), blocked);
            }
          }
        } catch (cause) {
          if (cause instanceof RetiredHistoryRequired) {
            needed ??= true;
            // A read of the accepted chain may still prove these cuts; it runs outside this tail.
            if (needed && cause.needs.length) {
              promote([]);
              return { kind: 'history-required' as const, needs: cause.needs };
            }
            // Not needed: skip quietly, as before. Needed but not provable: name it.
            skippedHistory = await key();
            historyStanding = needed ? 'history-unverified' : undefined;
            if (!needed) deferredHistory = undefined;
            promote([]);
            return { kind: 'history-required' as const, needs: [] as readonly RetiredCut[] };
          }
          throw new AdmissionError('receive-refused', 'History snapshot could not be installed', {
            cause,
          });
        }
        const before = await owner.carrier.spoolWitness(task),
          after = await task.wait(() => extendSpoolWitness(before, bytes, subtleFor(task)));
        await owner.carrier.appendInbound(
          task,
          [
            { kind: 'update', bytes: result!.update },
            { kind: 'heads', bytes },
          ],
          {
            before,
            after,
            beforeCommit: async () => {
              check();
              await assertCurrent(task);
              const next = await state(task, owner, route);
              if (!same(next.installedHistory ?? null, current.installedHistory ?? null))
                throw Error('History installation changed before commit');
            },
          },
        );
        committed = true;
        if (fencedFold) {
          await assertCurrent(task);
          await owner.carrier.readInstalledFold(task);
        } else await state(task, owner, route);
        return task.step(() => {
          check();
          historyStanding = deferredHistory = undefined;
          promote([result!.update]);
          return { kind: 'installed' as const };
        });
      } catch (cause) {
        if (committed) void carrier.close().catch(() => {});
        throw cause;
      } finally {
        result?.update.fill(0);
      }
    }).finally(() => bytes.fill(0));
  };
  /** What admission compares an incoming original with, and proof that it is still the same. */
  const incomingCheck = <T>(proof: T, current: () => T, conflict: Promise<boolean>) => {
    const authorityAtEntry = retentionAuthority;
    return {
      check: () => {
        if (current() !== proof || retentionAuthority !== authorityAtEntry)
          throw new ReceiveAuthorityChanged();
      },
      conflict,
    };
  };
  type ReducedCarrier = {
    loadAccount(task: SessionTask): Promise<{ records: OpenedRecord[] }>;
    retainedOriginals(
      task: SessionTask,
      assertCurrent: () => Promise<void>,
      step: CpuCheckpoint,
    ): Promise<Bytes[]>;
  };
  /** Phase 888: a reduced owner has its snapshot, the rows saved since and a few originals. */
  const incomingToReduced = (
    task: SessionTask,
    updates: readonly Bytes[],
    carrier: ReducedCarrier,
    step: CpuCheckpoint,
  ) => {
    const reduced = reducedProof;
    if (!reduced) throw new ReceiveAuthorityChanged();
    const compare = async () => {
      if (!reduced.touches(updates)) return false;
      const { records } = await carrier.loadAccount(task);
      try {
        // Rows saved since the reduction are originals already. The snapshot is not.
        const originals = await reduced.originals(() =>
          carrier.retainedOriginals(task, () => assertCurrent(task), step),
        );
        const text = records.filter(isText).map((row) => row.bytes);
        return await contradictsSaved([...text, ...originals], updates, step);
      } finally {
        for (const row of records) row.bytes.fill(0);
      }
    };
    return incomingCheck(reduced, () => reducedProof, compare());
  };
  // Admission needs a live pre-append proof, including after a cooperative yield and up to native
  // commit. An ordinary owner compares with every original it saved.
  const incomingIdentity = (
    task: SessionTask,
    updates: readonly Bytes[],
    owner: { carrier: ReducedCarrier },
  ) => {
    const step = cpuCheckpoint(task) ?? (() => task.step(() => undefined));
    if (baselineReading) return incomingToReduced(task, updates, owner.carrier, step);
    const proof = identityProof;
    if (!proof) throw new ReceiveAuthorityChanged();
    return incomingCheck(proof, () => identityProof, proof.contradicts(updates, step));
  };
  const api = Object.freeze({
    ...account,
    close: () => carrier.close(),
    status: () =>
      runCaptureTask(async (task, owner) =>
        Object.freeze(await readState(task, owner, (v) => describe(v.inbound))),
      ),
    /** A single outstanding owner-signed request; retry old positions only against retained evidence. */
    prepareRead: (after?: number) =>
      runCaptureTask((task, owner, route) => prepareRead(task, owner, route, after)),
    receivePage: (
      input: Bytes,
      promote: (updates: readonly Bytes[]) => void = () => {},
      expectedRequest?: Bytes,
      selfOnly = false,
    ) => {
      if (account.detached) return Promise.reject(Error('This local copy is detached from sync'));
      if (!(input instanceof Uint8Array) || !input.length || input.length > READ_PAGE_LIMIT)
        return Promise.reject(new AdmissionError('receive-refused', 'Invalid receive page'));
      if (outstanding && decodeInboundRequest(outstanding).limit > 1) {
        if (selfOnly)
          return Promise.reject(
            new AdmissionError('receive-refused', 'Self receipt requires the owned publisher'),
          );
        return receiveGroup([input], [expectedRequest ?? outstanding], promote);
      }
      const page = input.slice();
      return runCaptureTask(async (task, owner, route) => {
        const s = await state(task, owner, route);
        if (hasSignedFork() || s.conflict)
          throw new AdmissionError('receive-refused', 'Inbound stream is conflicted');
        if (expectedRequest && decodeInboundRequest(expectedRequest).epoch < base.authority.tip)
          throw new ReceiveAuthorityChanged();
        if (!outstanding || !outstandingStamp) throw new ReceiveAuthorityChanged();
        const stamp = outstandingStamp;
        stamp.check();
        if (expectedRequest && !sameBytes(expectedRequest, outstanding))
          throw new ReceiveAuthorityChanged();
        const request = outstanding.slice();
        let result: Awaited<ReturnType<typeof verifyInboundPage>> | undefined;
        let committed = false;
        try {
          const r = decodeInboundRequest(request);
          if (selfOnly && (!composed || r.publisher !== base.publisher.id))
            throw new AdmissionError(
              'receive-refused',
              'Self receipt requires the owned publisher',
            );
          if (stoppedPublishers.has(r.publisher)) throw new ReceiveAuthorityChanged();
          if (publisherState(s, base, r.publisher).conflict)
            throw new AdmissionError('receive-refused', 'Inbound publisher is conflicted');
          // Own successful plaintext before wait's final lifetime check can reject it.
          try {
            await task.wait(async () => {
              const verify = selfOnly ? verifySelfReconciliationPage : verifyInboundPage;
              result = await verify(
                contextAt(
                  publisherContext(base, r.publisher),
                  publisherState(s, base, r.publisher),
                  r.after,
                ),
                request,
                page,
                lifetime(task),
              );
            });
          } catch (cause) {
            task.step(() => {});
            throw new AdmissionError('receive-refused', String(cause), { cause });
          }
          if (!result) throw Error('Missing inbound verification result');
          if (!('record' in result))
            return task.step(() => {
              promote([]);
              return { kind: result!.kind, recorded: false, status: describe(s) };
            });
          if (composed && r.publisher === base.publisher.id && result.kind === 'received') {
            const rows = await owner.carrier.load(task);
            try {
              const census = inspectCensus(rows, route, (c) => c.delivery);
              const delivery = verified.read(rows, (v) => v.delivery);
              try {
                requireSelfEnvelope(
                  census,
                  result.position,
                  decodeInboundPage(page).entries[0]!.envelope,
                );
                verifySyncState(census, delivery, {
                  ...s,
                  prefix: { ...s.prefix, observedThrough: result.through },
                });
              } catch (cause) {
                // The local census already verified. A contradictory network candidate is refused
                // before persistence, not diagnosed as corruption of the existing Local workspace.
                throw new AdmissionError('receive-refused', 'Self-stream history differs', {
                  cause,
                });
              }
            } finally {
              for (const row of rows) row.bytes.fill(0);
            }
          }
          if (selfOnly) {
            // This body is only a reconciliation read after an unknown submit outcome. Its
            // exact originals are already local; persist the signed decision through delivery,
            // outside this storage task, rather than writing/promoting a second content copy.
            return {
              kind: result.kind,
              recorded: false,
              status: describe(s),
              selfDecision: {
                position: result.position,
                proof: decodeInboundPage(page).entries[0]!.proof.slice(),
              },
            };
          }
          const identity =
            result.kind === 'received' ? incomingIdentity(task, result.updates, owner) : undefined;
          const conflict = identity && (await identity.conflict);
          identity?.check();
          if (conflict) {
            task.step(() => stopPublisher(r.publisher, true));
            promote([]);
            return { kind: 'publisher-stopped' as const, recorded: false, status: describe(s) };
          }
          const evidence = result.record;
          const before = await owner.carrier.spoolWitness(task),
            after = await task.wait(() => extendSpoolWitness(before, evidence, subtleFor(task))),
            updates = result.kind === 'received' ? result.updates : [];
          await owner.carrier.appendInbound(
            task,
            [
              ...updates.map((bytes) => ({ kind: 'update' as const, bytes })),
              { kind: 'heads', bytes: result.record },
            ],
            {
              before,
              after,
              checkCommit: () => {
                stamp.check();
                identity?.check();
                if (r.expires <= Date.now()) throw new ReceiveRequestExpired();
              },
              beforeCommit: async () => {
                stamp.check();
                identity?.check();
                await assertCurrent(task);
                const current = await state(task, owner, route);
                if (JSON.stringify(describe(current)) !== JSON.stringify(describe(s)))
                  captureError('Inbound prefix changed before commit');
              },
            },
          );
          committed = true;
          const saved = await state(task, owner, route);
          return task.step(() => {
            stamp.check();
            // This is the sole content-to-editor handoff: after native commit AND authenticated readback.
            promote(updates);
            return { kind: result!.kind, recorded: true, status: describe(saved) };
          });
        } catch (cause) {
          // If durable receive succeeded but publication/readback did not, only cold replay may resume
          // editing. Never let a discarded pending suffix erase this now-durable dependency.
          if (committed) void carrier.close().catch(() => {});
          throw cause;
        } finally {
          request.fill(0);
          if (result && 'record' in result) result.record.fill(0);
          if (result?.kind === 'received') for (const b of result.updates) b.fill(0);
        }
      }).finally(() => page.fill(0));
    },
    compactContent: () => carrier.compactContent(),
  });
  // Captured only after authenticated durable readback; never lends a task or snapshot.
  const preparedPromotion = (): PreparedReceiveFinish => {
    const stamp = retentionReads.capture();
    pendingPromotions++;
    let pending = true;
    const applied = (apply: () => void) => {
      apply();
      if (pending) {
        pending = false;
        pendingPromotions--;
        // A history write waiting for its turn queues its step now, ahead of the next receive.
        historyTurns.handoffSettled();
      }
    };
    const preparedBase = base,
      preparedPayload = expectedPayload,
      preparedRecord = expectedRecord;
    const assertContext = () => {
      stamp.check();
      if (
        handoff ||
        base !== preparedBase ||
        expectedPayload !== preparedPayload ||
        expectedRecord !== preparedRecord
      )
        throw new ReceiveAuthorityChanged();
    };
    const check = async (task: SessionTask) => {
      await assertCurrent(task);
      task.step(assertContext);
    };
    const finish: PreparedReceiveFinish = (apply) =>
      runCaptureTask(async (task) => {
        await check(task);
        task.step(() => applied(apply));
      });
    if (accountWorkerRuntime(options.slotId)) {
      const acknowledged = createAcknowledgedReceiveFinish<AccountMirrorContext>(
        (work) =>
          runCaptureTask((task, owned, route) =>
            work(task, async () => {
              const { binding, ...material } = await owned.copyMirrorJournalOpening(task);
              return {
                ...material,
                ...(binding ? { binding } : {}),
                route: {
                  workspace: route.workspace,
                  principal: route.principal,
                  credential: route.credential,
                  epoch: route.epoch,
                  generation: route.generation,
                },
              };
            }),
          ),
        check,
        assertContext,
        () => applied(() => {}),
        () => {
          void carrier.close().catch(() => {});
        },
        { dispose: eraseWorkerMessage },
      );
      finish.acknowledged = acknowledged;
      finish.acknowledgedWithContext = acknowledged.withContext;
    }
    if (import.meta.env?.['VITE_ACCOUNT_IMMEDIATE_RECEIVE'] !== '0')
      finish.immediate = (attempt) =>
        checkFinalApply(check, assertContext, (permission) =>
          attempt((apply) => permission(() => applied(apply))),
        );
    return finish;
  };
  const receiveGroup = (
    inputs: readonly Bytes[],
    expected: readonly Bytes[],
    promote: (updates: readonly Bytes[]) => void = () => {},
  ) => {
    if (
      account.detached ||
      inputs.length < 1 ||
      inputs.length > RECEIVE_GROUP_LIMIT ||
      expected.length !== inputs.length ||
      inputs.some((b) => !(b instanceof Uint8Array) || !b.length) ||
      inputs.reduce((n, b) => n + 4 + b.length, 0) > MAX_PENDING_BYTES ||
      expected.some((b) => !(b instanceof Uint8Array) || !b.length || b.length > 4096)
    )
      return Promise.reject(new AdmissionError('receive-refused', 'Invalid receive group'));
    if (inputs.length === 1) {
      try {
        if (decodeInboundRequest(expected[0]!).limit === 1)
          return Promise.reject(new AdmissionError('receive-refused', 'Invalid receive group'));
      } catch {
        return Promise.reject(new AdmissionError('receive-refused', 'Invalid receive group'));
      }
    }
    if (!rangeWrites) {
      try {
        if (expected.some((request) => decodeInboundRequest(request).limit > 1))
          return Promise.reject(new AdmissionError('receive-refused', 'Range writing is disabled'));
      } catch (cause) {
        return Promise.reject(
          new AdmissionError('receive-refused', 'Invalid receive group', { cause }),
        );
      }
    }
    const pages = inputs.map((b) => b.slice()),
      requests = expected.map((b) => b.slice());
    return runCaptureTask(async (task, owner, route) => {
      const s = await state(task, owner, route);
      const first = decodeInboundRequest(requests[0]!);
      const wide = requests.some((request) => decodeInboundRequest(request).limit > 1);
      if (first.epoch < base.authority.tip) throw new ReceiveAuthorityChanged();
      if (composed && first.publisher === base.publisher.id)
        throw new AdmissionError('receive-refused', 'Own reconciliation must remain single-entry');
      const peer = publisherState(s, base, first.publisher);
      if (
        hasSignedFork() ||
        s.conflict ||
        peer.conflict ||
        (!wide && first.after !== peer.prefix.position) ||
        (wide &&
          (first.after > peer.prefix.position || first.after + first.limit <= peer.prefix.position))
      )
        throw new AdmissionError('receive-refused', 'Inbound group prefix changed');
      if (stoppedPublishers.has(first.publisher)) throw new ReceiveAuthorityChanged();
      if (peer.prefix.position !== outstandingCursor) throw new ReceiveAuthorityChanged();
      if (
        !Number.isSafeInteger(outstandingAllowance) ||
        outstandingAllowance < 1 ||
        outstandingAllowance > RECEIVE_GROUP_LIMIT
      )
        throw new AdmissionError('receive-refused', 'Invalid receive position allowance');
      const stamp = outstandingStamp;
      if (!stamp) throw new ReceiveAuthorityChanged();
      let expectedAfter = first.after;
      for (let i = 0; i < requests.length; i++) {
        if (
          !outstandingGroup[i] ||
          !sameBytes(requests[i]!, outstandingGroup[i]!) ||
          !outstandingStamp
        )
          throw new ReceiveAuthorityChanged();
        stamp.check();
        const r = decodeInboundRequest(requests[i]!);
        if (r.publisher !== first.publisher || r.epoch !== first.epoch || r.after !== expectedAfter)
          throw new AdmissionError('receive-refused', 'Receive group is not contiguous');
        expectedAfter += r.limit;
      }
      const context = { ...publisherContext(base, first.publisher), prefix: { ...peer.prefix } };
      const results: Awaited<ReturnType<typeof verifyInboundPage>>[] = [];
      const prepared: Awaited<ReturnType<typeof verifyInboundPage>>[] = [];
      const kinds: string[] = [],
        counts: number[] = [],
        verifiedRequests: Bytes[] = [];
      const writes: import('./contentRecord').ContentInput[] = [];
      const updates: Bytes[] = [];
      let committed = false,
        bytes = 0;
      try {
        pageLoop: for (let i = 0; i < pages.length; i++) {
          if (results.length === outstandingAllowance) break;
          const pageRequest = decodeInboundRequest(requests[i]!);
          const densePage = rangeWrites && pageRequest.limit > 1;
          let pageResults: readonly Awaited<ReturnType<typeof verifyInboundPage>>[] = [];
          try {
            await task.wait(async () => {
              pageResults = densePage
                ? await prepareInboundPage(
                    context,
                    requests[i]!,
                    pages[i]!,
                    lifetime(task),
                    outstandingAllowance - results.length,
                    { bytes: MAX_BATCH_BYTES - bytes, records: MAX_BATCH_RECORDS - writes.length },
                  )
                : [await verifyInboundPage(context, requests[i]!, pages[i]!, lifetime(task))];
              // Retain ownership before the final lifetime check can reject.
              prepared.push(...pageResults);
            });
          } catch (cause) {
            task.step(() => {});
            throw new AdmissionError('receive-refused', String(cause), { cause });
          }
          // An oversized indexed original is a size scheduling refusal, not a committed or
          // verified empty page. Settle preparation normally so the owner can narrow and retry.
          if (!pageResults.length) break;
          verifiedRequests.push(requests[i]!);
          if (densePage && pageResults[0]!.kind === 'received') {
            const framed = preparedInboundPageWrites(pageResults);
            if (!receiveGroupFits(bytes + framed.bytes, writes.length + framed.writes.length))
              throw new AdmissionError(
                'receive-refused',
                'Prepared page exceeds remaining native bounds',
              );
            results.push(...pageResults);
            kinds.push('received');
            counts.push(pageResults.length);
            bytes += framed.bytes;
            writes.push(...framed.writes);
            updates.push(...framed.updates);
            const last = pageResults.at(-1)!;
            if (last.kind !== 'received')
              throw new AdmissionError('receive-refused', 'Invalid prepared page');
            context.prefix = {
              position: last.position,
              link: last.link,
              observedThrough: last.through,
            };
            // A native bound can admit only part of this signed page. Later requests
            // start after the whole requested range, so leave that gap for a fresh turn.
            if (last.position < pageRequest.after + pageRequest.limit) break pageLoop;
            continue;
          }
          for (const [entry, result] of pageResults.entries()) {
            if (result.kind === 'empty') {
              kinds.push(result.kind);
              counts.push(0);
              break pageLoop;
            }
            if (result.kind !== 'received')
              throw new AdmissionError('receive-refused', 'Unexpected grouped receive result');
            const size = result.record.length + result.updates.reduce((n, b) => n + b.length, 0);
            if (!receiveGroupFits(bytes + size, writes.length + result.updates.length + 1)) {
              // The single-receipt verifier has already enforced its individual bounds.
              // Keep only the fitting prefix; this valid tail is fetched again later.
              if (counts[i] === undefined) verifiedRequests.pop();
              for (const unused of pageResults.slice(entry)) {
                if ('record' in unused) unused.record.fill(0);
                if (unused.kind === 'received') for (const update of unused.updates) update.fill(0);
              }
              break pageLoop;
            }
            results.push(result);
            if (counts[i] === undefined) {
              kinds.push(result.kind);
              counts.push(0);
            }
            counts[i] = counts[i]! + 1;
            bytes += size;
            writes.push(...result.updates.map((b) => ({ kind: 'update' as const, bytes: b })), {
              kind: 'heads',
              bytes: result.record,
            });
            updates.push(...result.updates);
            context.prefix = {
              position: result.position,
              link: result.link,
              observedThrough: result.through,
            };
          }
        }
        const identity = updates.length ? incomingIdentity(task, updates, owner) : undefined;
        const conflict = identity && (await identity.conflict);
        identity?.check();
        if (conflict) {
          const isolated = results.length === 1;
          task.step(() => {
            if (isolated) stopPublisher(first.publisher, true);
            else {
              singlePositionReads.add(first.publisher);
              rangeTail?.drop(first.publisher);
              quietOriginals?.drop();
              receiveSelection.invalidateQuiet();
            }
          });
          promote([]);
          return {
            kind: isolated ? ('publisher-stopped' as const) : ('retry-single' as const),
            recorded: false,
            status: describe(s),
            kinds: [],
            counts: [],
            positions: 0,
          };
        }
        if (!writes.length)
          return task.step(() => {
            promote([]);
            return {
              kind: wide && !kinds.length ? ('range-size' as const) : ('empty' as const),
              recorded: false,
              status: describe(s),
              kinds,
              ...(wide ? { counts, positions: 0 } : {}),
            };
          });
        if (results.length > outstandingAllowance)
          throw new AdmissionError(
            'receive-refused',
            'Receive exceeds its native position allowance',
          );
        const before = await owner.carrier.spoolWitness(task);
        let after = before;
        // The completeness witness counts the actual physical heads rows, not logical positions.
        for (const write of writes)
          if (write.kind === 'heads')
            after = await task.wait(() => extendSpoolWitness(after, write.bytes, subtleFor(task)));
        await owner.carrier.appendInbound(task, writes, {
          before,
          after,
          checkCommit: () => {
            stamp.check();
            identity?.check();
            if (verifiedRequests.some((r) => decodeInboundRequest(r).expires <= Date.now()))
              throw new ReceiveRequestExpired();
          },
          beforeCommit: async () => {
            stamp.check();
            identity?.check();
            await assertCurrent(task);
            const current = await state(task, owner, route);
            if (JSON.stringify(describe(current)) !== JSON.stringify(describe(s)))
              captureError('Inbound prefix changed before commit');
          },
        });
        committed = true;
        const saved = await state(task, owner, route);
        return task.step(() => {
          stamp.check();
          promote(updates);
          return {
            kind: 'received' as const,
            recorded: true,
            status: describe(saved),
            kinds,
            ...(wide ? { counts, positions: results.length } : {}),
          };
        });
      } catch (cause) {
        if (committed) void carrier.close().catch(() => {});
        throw cause;
      } finally {
        for (const result of prepared) {
          if ('record' in result) result.record.fill(0);
          if (result.kind === 'received') for (const b of result.updates) b.fill(0);
        }
      }
    }).finally(() => {
      for (const b of [...pages, ...requests]) b.fill(0);
    });
  };
  const adoptSuccessor = (input: unknown, checkCommit?: () => void) => {
    // Closed, bounded copy before enqueueing; no caller-owned data crosses crypto or storage awaits.
    const artifact = parseSuccessor(input);
    if (!composed)
      return Promise.reject(Error('Successor installation requires the composed owner'));
    return runCaptureTask(async (task, owner, route) => {
      await assertCurrent(task);
      const current = await readPromotion(task, options.slotId, options.code),
        marker = current.marker!;
      task.step(() => checkCommit?.());
      if (marker.successor) {
        if (!same(marker.successor.artifact, artifact))
          throw Error('Installed successor cannot be replaced');
        return { epoch: 2 as const, head: artifact.head };
      }
      // A running history command ends before this transition can write (phase 575).
      historyTurns.retire();
      const records = await owner.carrier.load(task);
      let committed = false;
      try {
        const nextHistory = await task.wait(() =>
          verifyAdmissionHistory(
            artifact,
            {
              pin: marker.pin,
              request: marker.admission!.request,
              receipt: marker.admission!.receipt!,
            },
            { epoch: 1, head: base.authority.head },
          ),
        );
        const nextRoute: CaptureRoute = { ...route, epoch: 2, history: nextHistory },
          nextBase: InboundContext = {
            ...base,
            authority: nextHistory.current,
            history: nextHistory,
          },
          before = await owner.carrier.spoolWitness(task),
          successor = { artifact, before };
        const retained = await owner.carrier.verifyBaselineTransition(task, (identity) => ({
          identity,
          route: nextRoute,
          inbound: nextBase,
          signer: publicKey,
          installation: { kind: 'original', successor },
          ...lifetime(task),
        }));
        if (!retained) {
          // The existing view has already authenticated source coverage. Verify the proposed context
          // against the same retained bytes too, including any lost accepted response at the boundary.
          const census = inspectInbound(records, nextRoute, nextBase),
            subtle = subtleFor(task);
          try {
            await verifyInstalledSuccessor(census.delivery.spool, nextRoute, successor, subtle);
            await verifySpool(
              census.delivery.spool,
              nextRoute,
              new Map([
                ...(base.retainedGenerationKeys ?? []),
                [base.generation, base.generationKey],
              ]),
              publicKey,
              subtle,
            );
            const delivery = await verifyDelivery(
              census.delivery,
              nextRoute,
              nextBase.authority,
              publicKey,
              subtle,
            );
            const inbound = await verifyInboundLedger(census, records, nextBase, lifetime(task));
            verifySyncState(census.delivery, delivery, inbound);
          } catch (cause) {
            throw new AdmissionError(
              'receive-refused',
              'Successor does not match retained history',
              {
                cause,
              },
            );
          }
        }
        await withPromotionRoot(
          task,
          current.claim,
          current.record,
          options.code,
          async (root, subtle) => {
            const next = await signPromotion(root, { ...marker, successor }, subtle);
            await writePromotion(
              task,
              current.claim,
              current.record,
              current.record,
              marker,
              next,
              checkCommit,
            );
            committed = true;
            task.step(() => {
              // No await between installing the route and publishing its verification context.
              installRoute(task, nextRoute);
              base = nextBase;
              installed = successor;
              receiveSelection.reset();
              invalidateReadScheduling();
              invalidateAuthority(true);
              expectedPayload = promotionPayload(next);
              verifiedCounter = undefined;
              resetSemanticAudit();
              auditDue = auditDeferred = false;
              verified.clear();
              memo.clear();
              coverage.clear();
              outstanding?.fill(0);
              outstanding = undefined;
            });
          },
        );
        await assertCurrent(task);
        const readback = await owner.carrier.load(task);
        for (const r of readback) r.bytes.fill(0);
        return task.step(() => ({ epoch: 2 as const, head: artifact.head }));
      } catch (cause) {
        if (committed) void carrier.close().catch(() => {});
        throw cause;
      } finally {
        for (const r of records) r.bytes.fill(0);
      }
    });
  };
  // Only discovery can supply this private handoff. The public method below accepts raw proofs.
  const installMembership = (
    input: unknown,
    checkCommit?: () => void,
    prepared?: DiscoveryHandoff,
  ) => {
    const proofs = prepared ? prepared.proofs : parseMembershipChain(input);
    if (!composed)
      return Promise.reject(Error('Membership installation requires the composed owner'));
    return runCaptureTask(async (task, owner, route) => {
      await assertCurrent(task);
      task.step(() => checkCommit?.());
      let current:
        | Awaited<ReturnType<typeof readJoinedAccount>>
        | Awaited<ReturnType<typeof readPromotion>>
        | undefined;
      let checkedHistory: AdmissionHistory;
      if (prepared) {
        task.step(() => {
          if (base !== prepared.context || expectedPayload !== prepared.payload)
            throw new ReceiveAuthorityChanged();
        });
        checkedHistory = prepared.history;
        countLedgerWork('membershipProofTransfers');
      } else {
        current = joined
          ? await readJoinedAccount(task, options.slotId, options.code)
          : await readPromotion(task, options.slotId, options.code);
        const anchor = joined
          ? (current as Awaited<ReturnType<typeof readJoinedAccount>>).marker!.authority.base
          : {
              pin: options.pin,
              request: (current as Awaited<ReturnType<typeof readPromotion>>).marker!.admission!
                .request,
              receipt: (current as Awaited<ReturnType<typeof readPromotion>>).marker!.admission!
                .receipt!,
            };
        checkedHistory = (
          await task.wait(() => verifyMembershipChain(proofs, anchor, membershipWork(task)))
        ).history;
      }
      const history = historyPublisher(checkedHistory, route.credential);
      historyAuthority(history, route.history?.current ?? base.authority);
      task.step(() => checkCommit?.());
      if (history.current.tip === route.epoch)
        return { epoch: route.epoch, head: history.current.head };
      if (historyGeneration(history) !== base.generation) {
        // A fully verified successor stops admission synchronously, before the first custody await.
        // A running history command ends with it (phase 575).
        historyTurns.retire();
        suspendCapture();
        handoff = true;
        try {
          const disposition = await (
            await import('./rotationObservation')
          ).retainObservedRotation(
            task,
            joined ? 'joined' : 'promotion',
            options.slotId,
            options.code,
            proofs,
          );
          transition = rememberAccountTransition(
            account.accountId,
            disposition === 'removed' ? 'removed' : 'changed',
          );
          return { epoch: history.current.tip, head: history.current.head };
        } finally {
          // Do not await release from inside its own storage/network task.
          void carrier.close().catch(() => {});
        }
      }
      if (!route.history || (route.epoch < 3 && base.generation < 2))
        throw Error('Membership needs a certified installation');
      if (history.current.tip < route.epoch) throw Error('Membership cannot regress');
      // A running history command ends before this transition writes its marker (phase 575).
      historyTurns.retire();
      // A real transition still obtains its independently authenticated writable custody state.
      current ??= joined
        ? await readJoinedAccount(task, options.slotId, options.code)
        : await readPromotion(task, options.slotId, options.code);
      const records = await owner.carrier.load(task);
      let committed = false;
      try {
        const before = await owner.carrier.spoolWitness(task),
          nextMembership = parseInstalledMembership({
            v: 1,
            proofs,
            cuts: [
              ...(membership?.cuts ?? []),
              { epoch: history.current.tip, head: history.current.head, before },
            ],
          }),
          nextRoute = { ...route, epoch: history.current.tip, history },
          nextBase = { ...base, history, authority: history.current },
          subtle = subtleFor(task);
        const retained = await owner.carrier.verifyBaselineTransition(task, (identity) => ({
          identity,
          route: nextRoute,
          inbound: nextBase,
          signer: publicKey,
          installation: joined
            ? { kind: 'joined', initialEpoch, membership: nextMembership }
            : {
                kind: 'original',
                ...(installed ? { successor: installed } : {}),
                membership: nextMembership,
              },
          ...lifetime(task),
        }));
        if (!retained) {
          const census = inspectInbound(records, nextRoute, nextBase);
          await verifyInstalledMembership(
            census.delivery.spool,
            history,
            nextMembership,
            joined ? initialEpoch : originalMembershipBoundaries(installed),
            subtle,
          );
          await verifySpool(
            census.delivery.spool,
            nextRoute,
            new Map([
              ...(base.retainedGenerationKeys ?? []),
              [base.generation, base.generationKey],
            ]),
            publicKey,
            subtle,
          );
          const delivery = await verifyDelivery(
              census.delivery,
              nextRoute,
              nextBase.authority,
              publicKey,
              subtle,
            ),
            inbound = await verifyInboundLedger(census, records, nextBase, lifetime(task));
          verifySyncState(census.delivery, delivery, inbound);
        }
        // Persist only the current-membership carrier. The installation, key, checkpoint and index stay bound.
        if (joined) {
          const next = await writeJoinedMembership(
            task,
            current as Awaited<ReturnType<typeof readJoinedAccount>>,
            options.code,
            nextMembership,
            checkCommit,
          );
          committed = true;
          invalidateAuthority(true);
          expectedPayload = joinedPayload(next);
        } else {
          const state = current as Awaited<ReturnType<typeof readPromotion>>;
          await withPromotionRoot(
            task,
            state.claim,
            state.record,
            options.code,
            async (root, subtle) => {
              const next = await signPromotion(
                root,
                { ...state.marker!, membership: nextMembership },
                subtle,
              );
              await writePromotion(
                task,
                state.claim,
                state.record,
                state.record,
                state.marker!,
                next,
                checkCommit,
              );
              committed = true;
              invalidateAuthority(true);
              expectedPayload = promotionPayload(next);
            },
          );
        }
        task.step(() => {
          installRoute(task, nextRoute);
          base = nextBase;
          membership = nextMembership;
          receiveSelection.reset();
          invalidateReadScheduling();
          verifiedCounter = undefined;
          resetSemanticAudit();
          auditDue = auditDeferred = false;
          verified.clear();
          memo.clear();
          coverage.clear();
          outstanding?.fill(0);
          outstanding = undefined;
        });
        await assertCurrent(task);
        const readback = await owner.carrier.load(task);
        for (const r of readback) r.bytes.fill(0);
        return task.step(() => ({ epoch: history.current.tip, head: history.current.head }));
      } catch (cause) {
        if (committed) void carrier.close().catch(() => {});
        throw cause;
      } finally {
        for (const r of records) r.bytes.fill(0);
      }
    });
  };
  // Discovery fetch/proof checking remains outside the Window FIFO. Only an actual route change
  // joins the real final head; native installation keeps its original stamp/expiry/authority checks.
  const applyMembership = (
    input: unknown,
    checkCommit?: () => void,
    prepared?: DiscoveryHandoff,
  ) => {
    if (
      !contextQueue ||
      (prepared &&
        prepared.history.current.tip === base.authority.tip &&
        prepared.history.current.head === base.authority.head)
    )
      return installMembership(input, checkCommit, prepared);
    const captured = prepared ? prepared.proofs : parseMembershipChain(input);
    return contextQueue.run(() => installMembership(captured, checkCommit, prepared));
  };
  const applySuccessor = (input: unknown, checkCommit?: () => void) => {
    if (!contextQueue) return adoptSuccessor(input, checkCommit);
    const captured = parseSuccessor(input);
    return contextQueue.run(() => adoptSuccessor(captured, checkCommit));
  };
  const adoptMembership = (input: unknown, checkCommit?: () => void) =>
    applyMembership(input, checkCommit);
  let discoveryDue = 0,
    discoveryRevision = 0;
  let discoveryFlight:
    | Promise<{ kind: 'adopted' | 'unchanged' | 'unknown' | 'paused' }>
    | undefined;
  const discoverTerminal = async (
    network: SessionTask,
    anchor: Parameters<typeof verifyMembershipChain>[1],
  ) => {
    if (!terminalAccess) return { kind: 'unknown' as const };
    const prepared = await runCaptureTask(async (task) => {
      await assertCurrent(task);
      const r = parseRemovalDiscoveryRequest({
        v: 1,
        kind: 'removal-discovery-request',
        pin: options.pin,
        workspaceId: base.authority.workspace,
        lineageId: base.authority.lineage,
        credentialId: base.reader.id,
        nonce: hex(random(32)),
        expiresAt: Date.now() + 30000,
        signature: '00'.repeat(64),
      });
      r.signature = hex(
        new Uint8Array(
          await task.wait(async () =>
            subtleFor(task).sign('Ed25519', signer!, await removalDiscoveryRequestMessage(r)),
          ),
        ),
      );
      return { request: r, context: base, payload: expectedPayload };
    });
    const request = prepared.request;
    const terminal = await network.wait(() =>
      privateDiscoveryPost(options.pin, terminalAccess, request, network.signal),
    );
    if (terminal) {
      const verified = await network.wait(() =>
        verifyRemovalDiscoveryResponse(
          terminal,
          request,
          anchor,
          Date.now(),
          membershipWork(network, prepared.context, prepared.payload),
        ),
      );
      await applyMembership(
        verified.proofs,
        () => {
          network.step(() => {});
          if (request.expiresAt <= Date.now()) throw new ReceiveRequestExpired();
        },
        membershipWorkEnabled
          ? {
              context: prepared.context,
              payload: prepared.payload,
              history: verified.history,
              proofs: verified.proofs,
            }
          : undefined,
      );
      return { kind: 'adopted' as const };
    }
    return { kind: 'unknown' as const };
  };
  const refreshAuthority = (token: AccountAccess, force = false) => {
    if (discoveryFlight) return discoveryFlight;
    const work = runNetworkTask(async (network) => {
      if (hasSignedFork() || account.detached) return { kind: 'paused' as const };
      if (!composed) throw Error('Discovery requires the composed owner');
      const continuation =
        typeof options.membershipContinuation === 'function'
          ? options.membershipContinuation()
          : options.membershipContinuation;
      if (
        (base.authority.tip === 2 && base.generation === 1) ||
        (base.authority.tip === 3 && !continuation) ||
        (!force && performance.now() < discoveryDue)
      )
        return { kind: 'unchanged' as const };
      if (!canReceive()) return { kind: 'paused' as const };
      const revision = discoveryRevision;
      if (base.authority.tip >= 3 || base.generation > 1) {
        const prepared = await runCaptureTask(async (task) => {
          await assertCurrent(task);
          const anchor =
            membershipWorkEnabled && membershipAnchor
              ? structuredClone(membershipAnchor)
              : joined
                ? (await readJoinedAccount(task, options.slotId, options.code)).marker!.authority
                    .base
                : await readPromotion(task, options.slotId, options.code).then(({ marker }) => ({
                    pin: options.pin,
                    request: marker!.admission!.request,
                    receipt: marker!.admission!.receipt!,
                  }));
          const request = parseMembershipDiscoveryRequest({
            v: 2,
            kind: 'membership-discovery-request',
            pin: options.pin,
            workspaceId: base.authority.workspace,
            lineageId: base.authority.lineage,
            credentialId: base.reader.id,
            epoch: base.authority.tip,
            head: base.authority.head,
            nonce: hex(task.step(() => random(32))),
            expiresAt: Date.now() + 30000,
            signature: '00'.repeat(64),
          });
          request.signature = hex(
            new Uint8Array(
              await task.wait(async () =>
                subtleFor(task).sign(
                  'Ed25519',
                  signer!,
                  await membershipDiscoveryRequestMessage(request),
                ),
              ),
            ),
          );
          await assertCurrent(task);
          return { request, anchor, context: base, payload: expectedPayload };
        });
        if (!canReceive()) return { kind: 'paused' as const };
        const response = await network.wait(() =>
          privateDiscoveryPost(options.pin, access ?? token, prepared.request, network.signal),
        );
        if (!response) {
          return discoverTerminal(network, prepared.anchor);
        }
        try {
          const answer = await network.wait(() =>
            verifyMembershipDiscoveryResponse(
              response,
              prepared.request,
              prepared.anchor,
              Date.now(),
              membershipWork(network, prepared.context, prepared.payload),
            ),
          );
          const result = await applyMembership(
            answer.response.proofs,
            () => {
              network.step(() => {});
              if (prepared.request.expiresAt <= Date.now()) throw new ReceiveRequestExpired();
            },
            membershipWorkEnabled
              ? {
                  context: prepared.context,
                  payload: prepared.payload,
                  history: answer.history,
                  proofs: answer.response.proofs,
                }
              : undefined,
          );
          discoveryDue = revision === discoveryRevision ? performance.now() + 5000 : 0;
          return {
            kind:
              result.head === prepared.request.head ? ('unchanged' as const) : ('adopted' as const),
          };
        } catch {
          network.step(() => {});
          recordPrivateTransportDiagnostic({
            operation: 'discovery',
            phase: 'verify',
            code: 'response-invalid',
          });
          return { kind: 'unknown' as const };
        }
      }
      const prepared = await runCaptureTask(async (task) => {
        await assertCurrent(task);
        const { marker } = await readPromotion(task, options.slotId, options.code);
        const request = parseDiscoveryRequest({
          v: 1,
          kind: 'authority-discovery-request',
          pin: options.pin,
          workspaceId: base.authority.workspace,
          lineageId: base.authority.lineage,
          credentialId: base.reader.id,
          epoch: base.authority.tip,
          head: base.authority.head,
          nonce: hex(task.step(() => random(32))),
          expiresAt: Date.now() + 30000,
          signature: '00'.repeat(64),
        });
        request.signature = hex(
          new Uint8Array(
            await task.wait(async () =>
              subtleFor(task).sign('Ed25519', signer!, await discoveryRequestMessage(request)),
            ),
          ),
        );
        await assertCurrent(task);
        return {
          request,
          first: {
            pin: options.pin,
            request: marker!.admission!.request,
            receipt: marker!.admission!.receipt!,
          },
        };
      });
      if (!canReceive()) return { kind: 'paused' as const };
      const response = await network.wait(() =>
        privateDiscoveryPost(options.pin, access ?? token, prepared.request, network.signal),
      );
      if (!response) return discoverTerminal(network, prepared.first);
      try {
        const answer = await network.wait(() =>
          verifyDiscoveryResponse(response, prepared.request, prepared.first, Date.now()),
        );
        const checkCommit = () => {
          network.step(() => {});
          if (prepared.request.expiresAt <= Date.now())
            throw new AdmissionError(
              'receive-refused',
              'Authority discovery expired before installation',
            );
        };
        if (answer.successor) {
          await applySuccessor(answer.successor, checkCommit);
          return { kind: 'adopted' as const };
        }
        await runCaptureTask(async (task) => {
          await assertCurrent(task);
          task.step(() => {
            checkCommit();
            // Another owned adoption may have won while the HTTP call was in flight. Never regress it.
            if (!base.history && base.authority.head !== prepared.request.head)
              throw Error('Discovery anchor changed');
            discoveryDue = revision === discoveryRevision ? performance.now() + 5000 : 0;
          });
        });
        return { kind: 'unchanged' as const };
      } catch {
        network.step(() => {});
        recordPrivateTransportDiagnostic({
          operation: 'discovery',
          phase: 'verify',
          code: 'response-invalid',
        });
        return { kind: 'unknown' as const };
      }
    });
    discoveryFlight = work;
    const settled = () => {
      if (discoveryFlight === work) discoveryFlight = undefined;
    };
    void work.then(settled, settled);
    return work;
  };
  const createOutbound = (whenDurable: () => Promise<unknown>) => {
    if (account.detached) throw Error('This local copy is detached from sync');
    if (!composed) throw Error('Outbound composition was not opened');
    const inspect: NonNullable<Parameters<typeof createDeliveryOperations>[0]['inspect']> = (
      records,
      route,
    ) => inspectCensus(records, route, (c) => c.delivery);
    const checkPublication = async (
      task: SessionTask,
      owner: ReturnType<typeof prepareAccountCustody>,
      _route: CaptureRoute,
      currentRecords?: readonly import('./contentRecord').OpenedRecord[],
    ) => {
      if (!currentRecords && owner.carrier.canSelect) {
        const halted = await readState(
          task,
          owner,
          ({ inbound, delivery }) =>
            hasInboundFork(inbound) || publicationState(delivery) !== 'ready',
        );
        if (halted) throw Error('Publication is halted by retained evidence');
        return;
      }
      await assertCurrent(task);
      const records = currentRecords ?? (await owner.carrier.load(task));
      try {
        const halted = verified.read(
          records,
          ({ inbound, delivery }) =>
            hasInboundFork(inbound) || publicationState(delivery) !== 'ready',
        );
        if (halted) throw Error('Publication is halted by retained evidence');
      } finally {
        if (!currentRecords) for (const r of records) r.bytes.fill(0);
      }
    };
    const delivery = createDeliveryOperations({
      ...(access ? { access } : {}),
      explain: laneRefusals.send.note,
      authority: () => base.authority,
      pin: () => options.pin,
      signer: () => signer!,
      publicKey: () => publicKey,
      assertCurrent,
      inspect,
      verified: (records) =>
        verified.read(records, ({ inbound, delivery }) => {
          if (hasInboundFork(inbound)) throw Error('Publication halted by inbound conflict');
          return delivery;
        }),
      ...(incremental
        ? {
            verifySelectedProposal: async (task, owner, route, row, position, after) => {
              if (baselineReading) return false;
              const proposal = await owner.carrier.select(task, (lease) =>
                selectDeliveryProposal(
                  verified,
                  lease,
                  position,
                  row.seq,
                  verifiedCounter,
                  memo.ownedBytes(),
                ),
              );
              if (!proposal) return false;
              return verifyDeliveryProposal(
                proposal,
                row,
                route,
                after,
                base,
                publicKey,
                subtleFor(task),
                { memo, current: () => task.step(() => {}) },
              );
            },
            loadState: (task, owner, request) =>
              owner.carrier.select(task, (lease) => {
                if (request && !baselineReading) {
                  const input = selectActiveSend(verified, lease, request, verifiedCounter);
                  if (input) return input;
                }
                return {
                  // Separate detached copies preserve the old census/state ownership boundary.
                  census: verified.select(lease, (v) => v.census.delivery),
                  state: verified.select(lease, ({ inbound, delivery }) => {
                    if (hasInboundFork(inbound))
                      throw Error('Publication halted by inbound conflict');
                    return delivery;
                  }),
                };
              }),
            loadSelection: (task, owner, select) =>
              selectState(task, owner, ({ inbound, delivery }) => {
                if (hasInboundFork(inbound)) throw Error('Publication halted by inbound conflict');
                return select(delivery);
              }),
            selectVerified: (records, select) =>
              verified.read(records, ({ inbound, delivery }) => {
                if (hasInboundFork(inbound)) throw Error('Publication halted by inbound conflict');
                return select(delivery);
              }),
          }
        : {}),
      verifyProposed: async (
        rows: readonly import('./contentRecord').OpenedRecord[],
        proposed: import('./contentRecord').OpenedRecord[],
        route: CaptureRoute,
        task: SessionTask,
        after: import('./contentRecord').SpoolWitness,
      ) => {
        if (!verifiedCounter || (!incremental && !baselineReading)) return false;
        const prior = verified.read(rows);
        if (prior.baseline) {
          // Proposal is never installed. Retained prefix evidence comes from the just-loaded
          // authenticated view; new suffix bytes still traverse the delivery verifier.
          const logical = [
            ...prior.baseline.records.filter((r) => r.seq < prior.baseline!.firstSuffix),
            ...proposed.filter((r) => r.seq >= prior.baseline!.firstSuffix),
          ];
          try {
            const census = inspectInbound(logical, route, base, prior.census.delivery.spool.origin);
            const origin = census.delivery.spool.origin!;
            const state = emptyDelivery();
            state.acceptedThrough = origin.position;
            if (origin.receipt) state.responses.set(origin.position, [origin.receipt.proof]);
            const checked = await verifyDelivery(
              census.delivery,
              route,
              base.authority,
              publicKey,
              subtleFor(task),
              undefined,
              {
                state,
                spool: { ...census.delivery.spool, positions: [] },
                envelopes: new Map(),
                expected: new Map(),
              },
            );
            eraseVerified(checked);
            task.step(() => {});
            return true;
          } finally {
            eraseVerified(prior);
          }
        }
        if (!incremental) {
          eraseVerified(prior);
          return false;
        }
        let candidate;
        const existing = new Set(rows),
          added = proposed
            .filter((r) => !existing.has(r))
            .map((r) => ({ ...r, bytes: r.bytes.slice() }));
        const owned = proposed.map((r) => (existing.has(r) ? r : added.shift()!));
        try {
          candidate = await extendAccountLedger(
            prior,
            rows,
            owned,
            route,
            { ...verifiedCounter, v: 2, spool: after },
            base,
            publicKey,
            subtleFor(task),
            { memo, current: () => task.step(() => {}) },
          );
          return !!candidate;
        } finally {
          eraseVerified(prior);
          eraseVerified(candidate);
          // Erase copied proposals even when extension throws before returning a candidate.
          for (const row of owned) if (!existing.has(row)) row.bytes.fill(0);
        }
      },
      reuse: (task) => ({ memo, current: () => task.step(() => {}) }),
      network: runNetworkTask,
      canSubmit: canReceive,
      // withState validates the complete view (including inbound conflict) and current authority
      // before each operation. Network replies re-enter withState and obtain a fresh load.
      run: runCaptureTask,
    });
    return {
      ...delivery,
      deliveryStatus: () =>
        runCaptureTask((task, owner) =>
          selectState(task, owner, ({ inbound, delivery }) => ({
            ...describeDelivery(delivery),
            receivedThrough: describe(inbound).receivedThrough,
            state: hasInboundFork(inbound) ? ('conflict' as const) : publicationState(delivery),
          })),
        ),
      ...createEnvelopePreparation({
        batchSources: true,
        key: () => base.generationKey,
        signer: () => signer!,
        whenDurable,
        checkPublication,
        inspect: (records, route) => inspectCensus(records, route, (c) => c.delivery.spool),
        ...(incremental
          ? {
              loadSelection: (task, owner) =>
                selectState(task, owner, (v) => envelopePreparationState(v.census.delivery.spool)),
            }
          : {}),
        run: runCaptureTask,
      }),
      spoolStatus: () =>
        runCaptureTask(async (task, owner, route) => {
          if (owner.carrier.canSelect)
            return selectState(
              task,
              owner,
              ({
                census: {
                  delivery: { spool },
                },
              }) => ({
                attempts: spool.attempts,
                positions: spool.positions.map((p) => ({
                  position: p.position,
                  source: p.source,
                  ...(p.additional ? { additional: p.additional } : {}),
                  attempts: p.attempts,
                  persisted: !!p.wire,
                })),
              }),
            );
          const records = await owner.carrier.load(task);
          try {
            return inspectCensus(records, route, ({ delivery: { spool } }) => ({
              attempts: spool.attempts,
              positions: spool.positions.map((p) => ({
                position: p.position,
                source: p.source,
                ...(p.additional ? { additional: p.additional } : {}),
                attempts: p.attempts,
                persisted: !!p.wire,
              })),
            }));
          } finally {
            for (const r of records) r.bytes.fill(0);
          }
        }),
    };
  };
  return {
    access,
    laneRefusals,
    deviceId: base.reader.id,
    devices: Object.freeze({
      detached: account.detached,
      get transition() {
        return transition;
      },
      ...(access && historyAccess && !account.detached
        ? {
            // Phase 575: the command runs beside sync, in a network task, and enters the storage
            // queue only for its short steps (historyBesideSync.ts). One command at a time.
            // Phase 578: through background access, so its requests are paced.
            history: (command: import('../account/historyMaintenance').HistoryOwnerCommand) =>
              historyTurns.command(async (steps) => {
                const { runNativeHistoryMaintenance } = await import('./historyOwner');
                // Phase 579: the command tells its progress text what it does; nothing else reads it.
                steps = {
                  ...steps,
                  compared: comparedHistory,
                  observe: historyProgress.observer(
                    typeof command === 'string' ? command : command.command,
                  ),
                };
                return runNativeHistoryMaintenance(
                  steps,
                  {
                    kind: joined ? 'joined' : 'promotion',
                    slotId: options.slotId,
                    code: options.code,
                  },
                  command,
                  typeof command === 'string' ? historyAccess.forManualCommand() : historyAccess,
                );
              }),
            remove: (target: string) =>
              runCaptureTask(async (task) => {
                await assertCurrent(task);
                if (hasSignedFork()) throw Error('Account networking halted by signed fork');
                if (
                  !base.history ||
                  target === base.reader.id ||
                  !historyDevices(base.history).some((d) => d.id === target)
                )
                  throw Error('Choose another saved device');
                historyTurns.retire();
                suspendCapture();
                handoff = true;
                transition = rememberAccountTransition(account.accountId, 'removal-incomplete');
                try {
                  const { withRotationCustody } = await import('./rotationObservation');
                  const { openDeviceRemovalVault } = await import('../account/deviceRemovalVault');
                  const outcome = await withRotationCustody(
                    task,
                    joined ? 'joined' : 'promotion',
                    options.slotId,
                    options.code,
                    async ({ vault, source }) => {
                      const native = await openDeviceRemovalVault(
                        {
                          source,
                          participant: vault.participant,
                          rotation: vault,
                        },
                        target,
                        task.signal,
                      );
                      return native.advance(access);
                    },
                  );
                  transition = rememberAccountTransition(
                    account.accountId,
                    outcome === 'applying' ? 'removal-committed' : 'removal-pending',
                  );
                  return outcome;
                } finally {
                  void carrier.close().catch(() => {});
                }
              }),
            historyAvailability: historyAccess.availability,
            historyCommand: historyProgress.view,
          }
        : {}),
      read: () =>
        runCaptureTask(async (task) => {
          await assertCurrent(task);
          return task.step(() =>
            Object.freeze({
              epoch: base.authority.tip,
              generation: base.generation,
              detached: account.detached,
              currentDevice: base.reader.id,
              devices: base.history
                ? historyDevices(base.history)
                : Object.freeze([
                    Object.freeze({ id: base.reader.id, state: 'certified' as const }),
                  ]),
            }),
          );
        }),
    }) satisfies DeviceRoster,
    initialJoin: initialJoinTarget
      ? async () => {
          const wait = await runCaptureTask(async (task, owner) => {
            const target = initialJoinTarget;
            if (!target) return null;
            const wait = await readState(task, owner, (view) => initialJoinWait(view, target));
            if (!wait) {
              // This proof can observe a durable receipt/checkpoint before its Window apply.
              // Capture that handoff here, in the same serialized storage turn as the proof.
              joinPublished = historyTurns.whenHandoffsSettled(carrier.signal);
              // A close can also refuse the storage task before its caller reaches this await.
              void joinPublished.catch(() => {});
              initialJoinTarget = undefined;
            }
            return wait;
          });
          if (!wait) await joinPublished;
          return wait;
        }
      : undefined,
    publisherCount: () =>
      base.history
        ? base.history.readers.filter((r) => !stoppedPublishers.has(r.id)).length
        : Number(!stoppedPublishers.has(base.publisher.id)),
    sweepContext: (): object => base.authority,
    isSelfRequest: (request: Bytes) =>
      composed && decodeInboundRequest(request).publisher === base.publisher.id,
    api,
    account,
    carrier,
    copyMirrorOpening,
    listCaptures,
    fetchPage,
    checkLocalBaseline,
    installLocalBaseline,
    prepareLocalRemoval,
    historyExclusive: historyTurns.exclusive,
    localRetentionHint: ledgerHints.hint,
    ledgerFullCheck: ledgerHints.fullCheck,
    onLedgerHint: ledgerHints.subscribe,
    prepareGroup,
    receiveGroup,
    preparedPromotion,
    invalidateQuietReads: invalidateReadScheduling,
    receiveContentHint: () => {
      receiveSelection.contentHint();
      receiveRepair.contentHint();
      quietOriginals?.drop();
    },
    repairReceiveInterval: (idle: number) => receiveRepair.interval(idle),
    completedRead: (
      request: Bytes,
      kind: string,
      quiet?: object,
      positions?: number,
      page?: Bytes,
      wireUsage?: ReceiveOriginalsUsage,
    ) => {
      const read = decodeInboundRequest(request),
        publisher = read.publisher;
      if (kind === 'received' && read.limit > 1 && positions === undefined)
        throw Error('Missing verified range position count');
      if (positions !== undefined && positions > read.limit)
        throw Error('Receive credit exceeds the owned request');
      receiveSelection.completed(
        base.history?.readers.map((r) => r.id) ?? [base.publisher.id],
        publisher,
        kind === 'received',
        composed && publisher === base.publisher.id && (kind === 'received' || kind === 'empty'),
        positions ?? 1,
      );
      const scheduling = quiet && readScheduling.get(quiet);
      if (quiet) readScheduling.delete(quiet);
      receiveSelection.completedQuiet(scheduling?.quiet, kind);
      receiveRepair.completed(scheduling?.repair, kind);
      if (
        kind === 'received' &&
        read.limit > 1 &&
        positions &&
        page &&
        outstandingStamp &&
        outstandingCursor + positions < read.after + read.limit
      ) {
        rangeTail?.drop();
        const wire = wireUsage ?? {
          bytes: request.length + page.length + 8,
          entries: 1,
          positions: read.limit,
        };
        const copy = { bytes: request.length + page.length + 8, entries: 1, positions: read.limit };
        // A tail is optional raw transport work; inability to copy it cannot undo accepted writing.
        if (receiveOriginalsFit(wire, copy)) {
          quietOriginals?.reserve(wire.bytes + copy.bytes, {
            entries: wire.entries + copy.entries,
            positions: wire.positions + copy.positions,
          });
          rangeTail?.remember(request, page, {
            context: base.authority,
            signal: outstandingStamp.signal,
            after: outstandingCursor + positions,
          });
        }
      }
    },
    narrowRead: (request: Bytes) => {
      const r = decodeInboundRequest(request);
      if (!composed || r.publisher === base.publisher.id || r.limit === 1) return false;
      rangeTail?.drop(r.publisher);
      receivePages.narrow(r.publisher);
      return true;
    },
    fetchHistory,
    installHistory,
    verifyRetiredHistory,
    async preflightFold(key: string, check: () => void) {
      return runCaptureTask(async (task, owner, route) => {
        check();
        const reason = await foldBlocked(task, owner, route);
        check();
        if (reason) {
          deferredHistory = key;
          historyStanding = 'history-waiting';
        }
        return reason;
      });
    },
    deferPageFold(key: string) {
      deferredHistory = key;
      historyStanding = 'history-waiting';
    },
    historyStanding: () => historyStanding,
    retryHistoryRead: () => {
      // A manual retry requests a fresh catalog and proof. Keep the warning and every
      // cursor until the checked read itself determines the outcome.
      if (historyStanding === 'history-unverified') skippedHistory = undefined;
      historyDue = 0;
    },
    hasSignedFork,
    isIdentityReadOnly: () => identityReadOnly,
    noteSavedConflict,
    identityConflict: (): import('./accountSyncDriver').IdentityConflictStatus | undefined =>
      hasSignedFork()
        ? 'signed-fork'
        : (latestRefusal ?? (stoppedPublishers.size || savedConflict ? true : undefined)),
    onIdentityStatus(listener: () => void) {
      publishIdentityStatus = listener;
      return () => {
        publishIdentityStatus = undefined;
      };
    },
    /** The composed owner says why a reduction could not run now (undefined: it could). */
    setFoldReadiness: (readiness: () => string | undefined) => {
      foldReadiness = readiness;
    },
    createOutbound,
    adoptSuccessor: applySuccessor,
    adoptMembership,
    refreshAuthority,
    resetDiscovery: () => {
      discoveryRevision++;
      discoveryDue = 0;
      historyDue = 0;
    },
  };
}

/** Internal worker factory; ordinary compatibility/factor/passkey and native checks still run. */
export function openAccountWorkerStore(
  input: AccountStartupOptions,
  principalId: string,
  joined = false,
) {
  if (!accountWorkerRuntime(input.slotId)) throw Error('Dedicated worker owner required');
  return openAccountReceiveOwner(input, principalId, () => true, true, joined);
}

/** Internal worker composition. Its workspace adapter retains the real Window queue; no UI caller
 * can use this factory outside an installed, authenticated native worker lifetime. */
export function openAccountWorkerReceivingWorkspace<W extends AccountWorkspacePort>(
  input: AccountWorkspaceOptions,
  factory: AccountWorkspaceFactory<W>,
  joined = false,
) {
  const runtime = accountWorkerRuntime(input.slotId);
  if (!runtime) throw Error('Dedicated worker owner required');
  if (!input.networkLogin) throw Error('Composed Worker requires its own account session');
  // Same refusing legacy adapter as the session host. Only the authenticated scoped access below
  // can drive network work; no private development bearer is available in this runtime.
  const refusePrivateAccess: AccountAccess = async () => {
    throw Error('Private transport is disabled for this account service.');
  };
  return composeReceivingWorkspace(
    input,
    factory,
    refusePrivateAccess,
    true,
    joined,
    createWorkerContextQueue(runtime.signal),
  );
}

/** Storage-only surface retained for independent conformance and preparation. */
export async function openOwnedAccountReceiveStore(input: AccountStartupOptions) {
  const { api, prepareGroup, receiveGroup } = await openAccountReceiveOwner(input);
  return Object.freeze({
    ...api,
    prepareGroup,
    receiveGroup: (pages: readonly Bytes[], requests: readonly Bytes[]) =>
      receiveGroup(pages, requests),
    receivePage: (bytes: Bytes) => api.receivePage(bytes),
  });
}

async function composeReceivingWorkspace<W extends AccountWorkspacePort>(
  input: AccountWorkspaceOptions,
  createWorkspace: AccountWorkspaceFactory<W>,
  operatorToken?: AccountAccess,
  composed = false,
  joined = false,
  contextQueue?: WorkerContextQueue,
) {
  const driven = operatorToken !== undefined;
  if (driven && !isAccountAccess(operatorToken)) throw Error('Invalid private operator token');
  let gate: () => DriverGate = () => 'closed';
  const options = {
    ...captureAccountOptions(input),
    identity: structuredClone(input.identity),
    today: input.today,
  };
  const nativeOwner = await openAccountReceiveOwner(
    options,
    options.identity.id,
    () => !driven || gate() === 'ready',
    composed,
    joined,
    contextQueue,
  );
  const {
    access,
    laneRefusals,
    devices,
    deviceId,
    publisherCount,
    sweepContext,
    invalidateQuietReads,
    receiveContentHint,
    repairReceiveInterval,
    completedRead,
    narrowRead,
    isSelfRequest,
    api,
    account,
    carrier,
    listCaptures,
    fetchPage,
    receiveGroup,
    preparedPromotion,
    fetchHistory,
    installHistory,
    verifyRetiredHistory,
    historyStanding,
    retryHistoryRead,
    hasSignedFork,
    identityConflict,
    onIdentityStatus,
    setFoldReadiness,
    createOutbound,
    adoptSuccessor,
    adoptMembership,
    refreshAuthority,
    resetDiscovery,
    checkLocalBaseline,
    installLocalBaseline,
    prepareLocalRemoval,
    historyExclusive,
    localRetentionHint,
    ledgerFullCheck,
    onLedgerHint,
  } = nativeOwner;
  markAccountOpen('owner');
  operatorToken = access ?? operatorToken;
  const saveBudget = createSaveBudget();
  let removingLocalHistory = false;
  let automaticRetention: ReturnType<typeof createAutomaticLocalRetention> | undefined;
  let automaticHistory: ReturnType<typeof createAutomaticServiceHistory> | undefined;
  let historyFlights = 0;
  const preparedRemote = import.meta.env?.['VITE_ACCOUNT_PREPARED_RECEIVE'] !== '0';
  const batching = accountBatchPolicy(import.meta.env?.['VITE_ACCOUNT_BATCH']);
  try {
    const { workspace, enqueue, prepare, tryFold } = await createWorkspace(
      carrier,
      deviceId,
      options,
      nativeOwner,
    );
    contextQueue?.bind(enqueue);
    if (options.signal?.aborted || workspace.status.state !== 'active') {
      await workspace.close();
      throw Error('Account opening was cancelled');
    }
    markAccountOpen('editor');
    if (nativeOwner.isIdentityReadOnly()) {
      // Expose a readable roster. No scheduler, ledger mutation, or maintenance capability
      // accompanies this projection. In particular, skip automatic retention registration.
      const refuse = async (): Promise<never> => {
        throw new CoverageIdentityConflict();
      };
      return Object.freeze({
        ...account,
        kind: 'ready' as const,
        workspace,
        initialJoin: nativeOwner.initialJoin,
        receiveStatus: api.status,
        listCaptures: refuse,
        dryRunLocalRetention: refuse,
        devices: Object.freeze({ read: devices.read }) as DeviceRoster,
        prepareRead: refuse,
        receivePage: refuse,
        receiveNext: refuse,
        compactContent: refuse,
        checkLocalBaseline: refuse,
        installLocalBaseline: refuse,
        replaceLocalBaseline: refuse,
        advanceLocalRetention: refuse,
        removeLocalHistory: refuse,
        sync: undefined,
        outbound: undefined,
        receiver: undefined,
      });
    }
    gate = () => {
      if (
        carrier.signal.aborted ||
        carrier.state !== 'active' ||
        !['active', 'blocked'].includes(workspace.status.state)
      )
        return 'closed';
      if (workspace.status.state !== 'active' || workspace.status.pressure !== null)
        return 'local-storage';
      return !pageRuntimePorts.activity.online() ? 'offline' : 'ready';
    };
    const receiveHistory = async () => {
      let bytes: Bytes | null = null;
      const proof = createPreparedHistoryFold(carrier.signal);
      try {
        const fetched = await fetchHistory();
        if (!fetched) return false;
        bytes = fetched.bytes;
        fetched.check();
        let verified: ReadonlyMap<string, RetiredCut> | undefined;
        // Phase 591: through the prepared handoff, as receipts are received, the page keeps taking
        // input while the snapshot is checked, committed and read back in one storage task, and
        // shows it in a short final job. An install that would make a reduction due is redone on
        // the fenced path, which rechecks every mutable input and consumes the exact verified bytes.
        // A fold needs a preflight even in the reference receive configuration.
        let fenced = !preparedRemote && !hasAutomaticLocalRetention();
        let foldKey: string | undefined;
        for (;;) {
          const installFenced = (evidence: Bytes, promote: (updates: readonly Bytes[]) => void) =>
            installHistory(evidence, promote, fetched.check, verified, false, foldKey, proof);
          const result = fenced
            ? await (foldKey
                ? tryFold(bytes, installFenced, (reason) => {
                    fetched.check();
                    nativeOwner.deferPageFold(fetched.key);
                    return { kind: 'history-deferred' as const, reason };
                  })
                : enqueue(bytes, installFenced))
            : await prepare(bytes, (evidence, stage) =>
                installHistory(
                  evidence,
                  (updates) => stage(updates, preparedPromotion()),
                  fetched.check,
                  verified,
                  true,
                  undefined,
                  proof,
                ),
              );
          if (result.kind === 'prepare-again') {
            // Discarded on lock, changed authority, changed prior installation or changed bytes.
            // Restart at a freshly signed catalog on the next receive turn, outside the page fence.
            return false;
          }
          if (result.kind === 'fence-required') {
            // The Window can have input which the storage owner has never seen. Use
            // its existing FIFO durability barrier, then inspect the resulting real sources.
            await workspace.whenDurable();
            if (await nativeOwner.preflightFold(fetched.key, fetched.check)) return false;
            foldKey = fetched.key;
            fenced = true;
            continue;
          }
          if (result.kind !== 'history-required') return result.kind === 'installed';
          // A second refusal after a verified read is a moved frontier: the next pass rechecks.
          if (!result.needs.length || verified) return false;
          verified = await verifyRetiredHistory(result.needs, fetched);
          if (!verified) return false;
        }
      } finally {
        proof.clear();
        bytes?.fill(0);
      }
    };
    const receivePage = (bytes: Bytes, request?: Bytes) => {
      type Result = Awaited<ReturnType<typeof api.receivePage>>;
      try {
        return preparedRemote
          ? prepare<Result>(bytes, (page, stage) =>
              api.receivePage(page, (updates) => stage(updates, preparedPromotion()), request),
            )
          : enqueue<Result>(bytes, (page, promote) => api.receivePage(page, promote, request));
      } catch (cause) {
        return Promise.reject(cause);
      }
    };
    const outbound =
      composed && !account.detached ? createOutbound(() => workspace.whenDurable()) : undefined;
    let synchronizationQuiet = !outbound;
    let flight: Promise<unknown> | undefined;
    carrier.beforeRelease?.(async () => {
      await flight?.catch(() => {});
    });
    const receiveNext = (operatorToken: AccountAccess) => {
      if (carrier.signal.aborted)
        return Promise.reject(new AdmissionError('inactive-session', 'Receive owner is closed'));
      if (flight) return Promise.resolve({ kind: 'busy' as const });
      const work = (async () => {
        const { request, page, requests, pages, oversized, quiet } = await fetchPage(operatorToken);
        try {
          if (carrier.signal.aborted)
            throw new AdmissionError('inactive-session', 'Receive owner is closed');
          if (oversized && narrowRead(request))
            return { kind: 'unknown' as const, recorded: false };
          if (oversized)
            return {
              kind: 'rejected' as const,
              reason: 'response-too-large' as const,
              recorded: false,
            };
          if (!page) return { kind: 'unknown' as const, recorded: false };
          // Only the ordered owner may verify, persist and publish this exact request's page.
          try {
            if (outbound && isSelfRequest(request)) {
              // No remote dependency is introduced by our own stream. Even an empty self
              // check must not occupy the editor admission FIFO while verifying its reply.
              const received = await api.receivePage(page, undefined, request, true);
              if ('selfDecision' in received && received.selfDecision) {
                const { position, proof } = received.selfDecision;
                try {
                  const decision = await outbound.recordResponse(position, proof);
                  // A verified page does not prove the delivery owner retained its decision.
                  // Duplicates may be unrecorded but accepted; a declined decision must stop
                  // this receive attempt rather than become an unexplained network backoff.
                  if (decision.kind === 'unknown' || decision.kind === 'blocked')
                    return {
                      kind: 'rejected' as const,
                      reason: 'self-decision-refused' as const,
                      recorded: false,
                    };
                } finally {
                  proof.fill(0);
                }
              }
              completedRead(request, received.kind, quiet);
              return { kind: received.kind, recorded: false };
            }
            if (pages.length > 1) {
              const packed = packReceivePages(pages);
              try {
                const received = preparedRemote
                  ? await prepare(packed, (input, stage) =>
                      receiveGroup(
                        unpackReceivePages(input),
                        requests.slice(0, pages.length),
                        (updates) => stage(updates, preparedPromotion()),
                      ),
                    )
                  : await enqueue(packed, (input, promote) =>
                      receiveGroup(
                        unpackReceivePages(input),
                        requests.slice(0, pages.length),
                        promote,
                      ),
                    );
                if (received.kind === 'range-size' && narrowRead(request))
                  return { kind: 'unknown' as const, recorded: false };
                for (let i = 0; i < received.kinds.length; i++)
                  completedRead(requests[i]!, received.kinds[i]!, quiet, received.counts?.[i]);
                return received;
              } finally {
                packed.fill(0);
              }
            }
            const received = await receivePage(page, request);
            if (received.kind === 'range-size' && narrowRead(request))
              return { kind: 'unknown' as const, recorded: false };
            completedRead(
              request,
              received.kind,
              quiet,
              'positions' in received && typeof received.positions === 'number'
                ? received.positions
                : undefined,
              page,
              {
                bytes:
                  requests.reduce((n, r) => n + r.length + 4, 0) +
                  pages.reduce((n, p) => n + p.length + 4, 0),
                entries: requests.length,
                positions: requests.reduce((n, r) => n + decodeInboundRequest(r).limit, 0),
              },
            );
            return received;
          } catch (cause) {
            if (cause instanceof ReceiveAuthorityChanged)
              return { kind: 'unknown' as const, recorded: false };
            // An expiry is transient too. Invalid signatures, scope, prefix, or owner
            // still reject and preserve the scheduler's diagnostic halt.
            if (
              cause instanceof ReceiveRequestExpired ||
              (cause instanceof AdmissionError &&
                cause.cause instanceof InboundError &&
                cause.cause.reason === 'expired')
            ) {
              recordPrivateReceiveExpiry(
                cause instanceof ReceiveRequestExpired ? 'commit' : 'verify',
              );
              return { kind: 'expired' as const, recorded: false };
            }
            if (
              cause instanceof AdmissionError &&
              cause.cause instanceof InboundError &&
              cause.cause.reason === 'size'
            ) {
              recordPrivateTransportDiagnostic({
                operation: 'read-v2',
                phase: 'verify',
                code: 'inbound-size',
              });
              if (narrowRead(request)) return { kind: 'unknown' as const, recorded: false };
              return {
                kind: 'rejected' as const,
                reason: 'inbound-size' as const,
                recorded: false,
              };
            }
            throw cause;
          }
        } finally {
          for (const r of requests) r.fill(0);
          for (const p of pages) p.fill(0);
        }
      })().catch((cause) => {
        if (cause instanceof ReceiveAuthorityChanged)
          return { kind: 'unknown' as const, recorded: false };
        throw cause;
      });
      flight = work;
      const settled = () => {
        if (flight === work) flight = undefined;
      };
      void work.then(settled, settled);
      return work;
    };
    const runHistory = async (
      command: import('../account/historyMaintenance').HistoryOwnerCommand,
    ) => {
      historyFlights++;
      try {
        // Phase 575: never run again as a whole. A write that meets a staged receive handoff waits
        // for its own turn inside the command; nothing here retries it.
        await workspace.whenDurable();
        return await devices.history!(command);
      } finally {
        historyFlights--;
        automaticRetention?.refresh();
        if (typeof command !== 'string') automaticHistory?.refresh();
        else automaticHistory?.hint();
      }
    };
    const result = Object.freeze({
      ...account,
      kind: 'ready' as const,
      devices: Object.freeze({
        ...devices,
        get localHistory() {
          return automaticRetention;
        },
        get automaticHistory() {
          return automaticHistory;
        },
        get transition() {
          return devices.transition;
        },
        ...(devices.history
          ? {
              // The page's own commands end with a coded failure that chooses its sentence
              // (phase 551); automatic maintenance calls runHistory and keeps the original error.
              history: (
                command: import('../account/historyMaintenance').HistoryMaintenanceCommand,
              ) =>
                runHistory(command).catch((cause: unknown) => {
                  throw historyCommandFailure(cause);
                }),
            }
          : {}),
      }),
      workspace,
      initialJoin: nativeOwner.initialJoin
        ? async () => {
            const wait = await nativeOwner.initialJoin!();
            // The native check waits for the proven writing's publication. The Window still
            // owns its admission barrier. A subsequent network read belongs to the sync lane.
            if (!wait) await workspace.whenDurable();
            return wait;
          }
        : undefined,
      receiveStatus: api.status,
      prepareRead: api.prepareRead,
      receivePage: (bytes: Bytes) => receivePage(bytes),
      receiveNext,
      compactContent: async () => {
        await workspace.whenDurable();
        return carrier.compactContent();
      },
      listCaptures,
      ...(checkLocalBaseline ? { checkLocalBaseline } : {}),
      ...(installLocalBaseline
        ? {
            ...(hasBaselineReader()
              ? {
                  ...(hasRetentionWriter()
                    ? {
                        removeLocalHistory: async (
                          expectedRevision: number,
                          progress?: RetentionProgressSink,
                          protectedUntil?: number,
                          measure?: LocalRetentionMeasure,
                        ) => {
                          if (removingLocalHistory)
                            return { kind: 'skipped' as const, reason: 'already-preparing' };
                          removingLocalHistory = true;
                          try {
                            reportRetentionProgress(progress, { stage: 'durability' });
                            await workspace.whenDurable();
                            // Settle the preparation storage task BEFORE joining admission. Input
                            // may journal/apply during preparation and invalidates its private guard.
                            const preparing = ledgerWorkStart();
                            const prepared = await prepareLocalRemoval(
                              expectedRevision,
                              tryFold,
                              () => waitForSaveReadiness(workspace, carrier.signal),
                              saveBudget,
                              progress,
                              protectedUntil,
                              measure,
                            ).finally(() => measureLedgerWork('retentionPreparation', preparing));
                            if (prepared.kind !== 'prepared-removal') return prepared;
                            try {
                              // A busy slot refuses before the commit starts: yield and retry.
                              // Phase 575: the commit waits for any history command first,
                              // outside the admission fence. Phase 586: input reported while
                              // the fence is held ends the attempt before its era switch.
                              return await historyExclusive(carrier.signal, () =>
                                enterRetentionFence(() =>
                                  fencedReductionCommit(enqueue, pageRuntimePorts.activity, (cut) =>
                                    prepared.commit(cut),
                                  ),
                                ),
                              );
                            } finally {
                              prepared.dispose();
                            }
                          } catch (cause) {
                            // Retiring an old read can reject the initial durability barrier
                            // before it has any durable handoff. This private maintenance request
                            // yields; an uncertain mutation has already closed the carrier.
                            if (
                              !carrier.signal.aborted &&
                              (cause instanceof MaintenanceInterrupted ||
                                cause instanceof ReceiveAuthorityChanged)
                            )
                              return cause instanceof MaintenanceInterrupted
                                ? localRetentionInterrupted(cause)
                                : { kind: 'skipped' as const, reason: 'activity-or-journal' };
                            if (cause instanceof CoverageIdentityConflict)
                              nativeOwner.noteSavedConflict();
                            throw cause;
                          } finally {
                            removingLocalHistory = false;
                            // Phase 580: the event that lets automatic history start after it.
                            automaticHistory?.refresh();
                          }
                        },
                      }
                    : {}),
                  dryRunLocalRetention: async () => {
                    await workspace.whenDurable();
                    return historyExclusive(carrier.signal, () =>
                      enqueue(new Uint8Array([1]), async (_input, promote) => {
                        const result = await installLocalBaseline(
                          undefined,
                          false,
                          'dry-run',
                          true,
                        );
                        promote([]);
                        return result;
                      }),
                    );
                  },
                }
              : {}),
            // Phase 575: each waits for any history command first, outside the admission fence.
            advanceLocalRetention: async (expectedRevision: number) => {
              await workspace.whenDurable();
              return historyExclusive(carrier.signal, () =>
                enqueue(new Uint8Array([1]), async (_input, promote) => {
                  const result = await installLocalBaseline(
                    expectedRevision,
                    true,
                    'install',
                    true,
                  );
                  promote([]);
                  return result;
                }),
              );
            },
            replaceLocalBaseline: (expectedRevision: number) =>
              historyExclusive(carrier.signal, () =>
                enqueue(new Uint8Array([1]), async (_input, promote) => {
                  const result = await installLocalBaseline(
                    expectedRevision,
                    false,
                    'install',
                    true,
                  );
                  promote([]);
                  return result;
                }),
              ),
            installLocalBaseline: () =>
              historyExclusive(carrier.signal, () =>
                enqueue(new Uint8Array([1]), async (_input, promote) => {
                  const result = await installLocalBaseline(undefined, false, 'install', true);
                  // Empty promotion settles the fence without touching the live document or UndoManager.
                  promote([]);
                  return result;
                }),
              ),
          }
        : {}),
    });
    // Private activation only. Growth comes from already authenticated owner loads: no census,
    // decryption, dry run, network call or writing bytes are needed to decide when to try.
    if (hasAutomaticLocalRetention() && result.removeLocalHistory && !account.detached) {
      if (!carrier.beforeRelease) throw Error('Missing automatic retention cleanup ownership');
      const visible = () => pageRuntimePorts.activity.visibilityState() !== 'hidden';
      // Stable conditions only: typing and the in-flight check must not toggle a hold.
      const stable = () =>
        carrier.state === 'active' &&
        workspace.status.state === 'active' &&
        workspace.status.pressure === null &&
        visible();
      const maintenance = createAutomaticLocalRetention({
        signal: carrier.signal,
        observe: () => ({
          ready:
            historyFlights === 0 &&
            automaticHistory?.status.phase !== 'running' &&
            carrier.state === 'active' &&
            workspace.status.state === 'active' &&
            workspace.status.durable &&
            workspace.status.pendingItems === 0 &&
            workspace.status.pressure === null &&
            visible(),
          synchronized: synchronizationQuiet,
          // In the full-check path every ledger change costs a reference check; reduction is
          // the way out, so a due attempt may park routine sync (bounded by the retention owner).
          hold: ledgerFullCheck() && stable(),
          // Any device: a running attempt may skip routine idle receive polls, whose first
          // storage job would cancel it. Hints still receive at once (bounded by the owner).
          deferPolls: stable(),
          // The sync lanes run only through a ready gate. Offline, signed out or under storage
          // pressure no routine job can cut a slice, so none is planned to end early (phase 564).
          routineSync:
            gate() === 'ready' && !networkLoginNeedsPasskey(options.networkLogin?.getSnapshot()),
          hint: localRetentionHint(),
        }),
        remove: result.removeLocalHistory,
        saveBudget,
      });
      automaticRetention = maintenance;
      // A checked installation older builds cannot replay is committed only when its reduction
      // can follow at once. Saved account steps are read from storage at that moment.
      let lastTyping = -Infinity;
      const typing = () => {
        lastTyping = performance.now();
      };
      const stopTyping = listenToLocalWorkspaceChanges(workspace, typing);
      const quietMs = batching.publication?.quietMs ?? 300;
      setFoldReadiness(() =>
        maintenance.status.phase === 'halted' || maintenance.status.phase === 'closed'
          ? 'halted'
          : maintenance.status.reason === 'capacity'
            ? 'capacity'
            : !visible()
              ? 'hidden'
              : performance.now() - lastTyping < quietMs
                ? 'typing'
                : undefined,
      );
      // A validation withdraws the hint while it runs; nothing else announced its return.
      const ledgerChanged = onLedgerHint(maintenance.refresh);
      const changed = workspace.subscribe(maintenance.wake);
      // A durability barrier also publishes status. It is readiness, not new writing;
      // otherwise each saved slice would reset its own ten-second quiet window.
      const statusChanged = workspace.onStatus(maintenance.refresh);
      // Input/selection can precede its durable publication. Defer the quiet window immediately;
      // the existing owner guard still interrupts preparation if activity races the attempt.
      const activity = maintenance.wake;
      const stopActivity = [
        pageRuntimePorts.activity.onDocument('keydown', activity, true),
        pageRuntimePorts.activity.onDocument('beforeinput', activity, true),
        pageRuntimePorts.activity.onDocument('pointerdown', activity, true),
        pageRuntimePorts.activity.onDocument('visibilitychange', activity),
      ];
      carrier.beforeRelease(() => {
        maintenance.dispose();
        ledgerChanged();
        stopTyping();
        changed();
        statusChanged();
        for (const stop of stopActivity) stop();
      });
      maintenance.wake();
    }
    // Separate default-off experiment. Since phase 575 the command runs beside sync; do not
    // activate it until its reads are paced and the remaining activation blockers are met.
    if (
      hasAutomaticServiceHistory() &&
      outbound &&
      access &&
      devices.history &&
      !account.detached
    ) {
      if (!carrier.beforeRelease)
        throw Error('Missing automatic service history cleanup ownership');
      const maintenance = createAutomaticServiceHistory({
        signal: carrier.signal,
        // Phase 580: the same conditions, named, so that the scheduler can waive sync quiet once
        // the bounded wait is over (automaticHistoryMaintenance.ts).
        observe: () => ({
          unmet: automaticHistoryUnmet({
            synchronizationQuiet,
            historyFlights,
            removingLocalHistory,
            retention: automaticRetention?.status.phase,
            gate: gate(),
            passkeyNeeded: networkLoginNeedsPasskey(options.networkLogin?.getSnapshot()),
            workspace: workspace.status,
            visibility: pageRuntimePorts.activity.visibilityState(),
          }),
        }),
        run: runHistory,
        // Since phase 575 no history command refuses for a pending receive: its write waits.
        retryable: (cause) => cause instanceof HistoryTransportUnavailable,
        raced: (cause) => cause instanceof HistoryAccountMoved,
        refused: (cause) =>
          cause instanceof HistoryRefusal && cause.code === 'history-unaccepted-writing',
      });
      automaticHistory = maintenance;
      const changed = workspace.subscribe(maintenance.activity);
      const statusChanged = workspace.onStatus(maintenance.refresh);
      const localChanged = automaticRetention?.onStatus(maintenance.refresh);
      const serviceChanged = maintenance.onStatus(() => automaticRetention?.refresh());
      const activity = maintenance.activity;
      const stopActivity = [
        pageRuntimePorts.activity.onDocument('keydown', activity, true),
        pageRuntimePorts.activity.onDocument('beforeinput', activity, true),
        pageRuntimePorts.activity.onDocument('pointerdown', activity, true),
        pageRuntimePorts.activity.onDocument('visibilitychange', activity),
      ];
      carrier.beforeRelease(() => {
        maintenance.dispose();
        changed();
        statusChanged();
        localChanged?.();
        serviceChanged();
        for (const stop of stopActivity) stop();
      });
      maintenance.refresh();
    }
    if (outbound) {
      const receiveSweep = createReceiveSweep();
      let notifications: ReturnType<typeof startNotifications> | undefined;
      let notificationHealthy = false;
      let unsubscribe: (() => void) | undefined, unsubscribeLocal: (() => void) | undefined;
      let unsubscribeLogin: (() => void) | undefined;
      const stopActivity: (() => void)[] = [];
      const flushOnHide = () => {
        if (carrier.signal.aborted) return;
        scheduler.wake('flush');
        // Best effort only. Suspension/lock can cancel all async work; admitted source
        // frames already have synchronous journal custody and resume on reopening.
        void workspace.whenDurable().then(
          // Input already queued when hiding can be admitted during the barrier. Close
          // its window too; lock still cancels the owner without waiting for this work.
          () => scheduler.wake('flush'),
          () => {},
        );
      };
      const visibility = () => {
        if (pageRuntimePorts.activity.visibilityState() === 'hidden') flushOnHide();
      };
      const online = () => {
          automaticHistory?.hint();
          invalidateQuietReads();
          resetDiscovery();
          scheduler.wake('online');
        },
        offline = () => {
          invalidateQuietReads();
          scheduler.wake('gate');
        };
      // Phase 552: the lane's own requests say why an `unknown` step got no result. Attached to the
      // step for the notice only; the scheduler decides exactly as it did without it.
      const explained = async <T extends { kind: string }>(
        lane: SyncLane,
        step: () => Promise<T>,
      ): Promise<T & ExplainedStep> => {
        laneRefusals[lane].reset();
        const result = await step();
        const refusal = laneRefusals[lane].take();
        return result.kind === 'unknown' && refusal ? { ...result, refusal } : result;
      };
      const scheduler = createSyncScheduler({
        signal: carrier.signal,
        gate: () => {
          const state = gate();
          return state === 'ready' && networkLoginNeedsPasskey(options.networkLogin?.getSnapshot())
            ? 'sign-in-required'
            : state;
        },
        receiveInterval: () => repairReceiveInterval(idleReceiveInterval(notificationHealthy)),
        standing: historyStanding,
        identityConflict,
        onIdentityStatus: (listener) =>
          onIdentityStatus(() => {
            if (hasSignedFork()) notifications?.dispose();
            listener();
          }),
        ...(batching.publication ? { publicationBatch: batching.publication } : {}),
        ...(automaticRetention ? { hold: () => automaticRetention?.hold } : {}),
        send: (beforeNewEnvelope, holdNewEnvelope) =>
          explained('send', () =>
            driveOutboundStep(
              outbound,
              operatorToken ?? '',
              gate,
              beforeNewEnvelope,
              holdNewEnvelope,
            ),
          ),
        receive: (sendDue) => explained('receive', () => receiveStep(sendDue)),
        detach() {
          notifications?.close();
          operatorToken = undefined;
          unsubscribe?.();
          unsubscribeLocal?.();
          unsubscribeLogin?.();
          for (const stop of stopActivity.splice(0)) stop();
        },
      });
      async function receiveStep(sendDue: () => boolean): Promise<SyncReceiveStep> {
        if (hasSignedFork())
          return {
            kind: 'blocked',
            reason: 'conflict',
            receivedThrough: (await api.status()).receivedThrough,
          };
        if (publisherCount() === 0)
          return { kind: 'idle', receivedThrough: (await api.status()).receivedThrough };
        const authority = await refreshAuthority(operatorToken ?? '').catch((cause) => {
          receiveSweep.reset();
          throw cause;
        });
        if (authority.kind === 'adopted') {
          receiveSweep.reset();
          scheduler.wake('authority');
        }
        if (authority.kind === 'unknown' || authority.kind === 'paused') {
          receiveSweep.reset();
          const state = await api.status();
          return { kind: authority.kind, receivedThrough: state.receivedThrough };
        }
        try {
          if (await receiveHistory()) {
            receiveSweep.reset();
            const state = await api.status();
            return { kind: 'progress', receivedThrough: state.receivedThrough };
          }
        } catch (cause) {
          receiveSweep.reset();
          if (
            cause instanceof HistoryInstallOpenerUnavailable ||
            (cause instanceof AdmissionError &&
              cause.cause instanceof HistoryInstallOpenerUnavailable)
          ) {
            return {
              kind: 'blocked',
              reason: 'history-key-unavailable',
              receivedThrough: (await api.status()).receivedThrough,
            };
          }
          if (
            cause instanceof HistoryInstallSizeError ||
            (cause instanceof AdmissionError && cause.cause instanceof HistoryInstallSizeError)
          ) {
            const size = (
              cause instanceof HistoryInstallSizeError ? cause : cause.cause
            ) as HistoryInstallSizeError;
            const state = await api.status();
            return {
              kind: 'blocked',
              reason: 'inbound-size',
              receivedThrough: state.receivedThrough,
              // Named beside the unchanged reason; sizes only, never snapshot content.
              detail: { cause: 'history-snapshot', needed: size.needed, allowed: size.allowed },
            };
          }
          if (
            cause instanceof HistoryTransportUnavailable ||
            cause instanceof ReceiveAuthorityChanged ||
            (cause instanceof AdmissionError && cause.cause instanceof ReceiveAuthorityChanged)
          ) {
            // Named with its phase 551 code; a read's own answer, noted first, outranks it.
            if (cause instanceof HistoryTransportUnavailable) laneRefusals.receive.note(cause.code);
            const state = await api.status();
            return { kind: 'unknown', receivedThrough: state.receivedThrough };
          }
          throw cause;
        }
        // One hint concerns the workspace, not a particular publisher. Sweep every
        // eligible stream before choosing the slow idle repair interval.
        return receiveSweep.run(
          sweepContext(),
          publisherCount(),
          () => driveReceiveStep(result, operatorToken ?? '', gate),
          sendDue,
        );
      }
      if (automaticRetention || automaticHistory) {
        const changed = (status: SyncStatus) => {
          const quiet = [status.send.phase, status.receive.phase].every(
            (phase) =>
              phase === 'idle' || phase === 'offline' || phase === 'blocked' || phase === 'closed',
          );
          if (quiet === synchronizationQuiet) return;
          synchronizationQuiet = quiet;
          automaticRetention?.refresh();
          automaticHistory?.refresh();
        };
        carrier.beforeRelease!(scheduler.runtime.onStatus(changed));
        changed(scheduler.runtime.status);
      }
      // The scheduler reads the hold live; this only re-arms lanes when its tier changes.
      if (automaticRetention)
        carrier.beforeRelease!(
          watchLocalRetentionHold(automaticRetention, () => scheduler.wake('hold')),
        );
      try {
        let previousGate = gate();
        unsubscribeLogin = options.networkLogin?.subscribe(() => {
          automaticHistory?.hint();
          invalidateQuietReads();
          // A completed login resumes work without requiring a subscription handshake or
          // clearing another lane's integrity halt. Login itself never prompts on this path.
          scheduler.wake(options.networkLogin?.getSnapshot() === 'remembered' ? 'online' : 'gate');
        });
        unsubscribeLocal = listenToLocalWorkspaceChanges(workspace, () => {
          scheduler.wake('local');
        });
        if (batching.publication) {
          stopActivity.push(
            pageRuntimePorts.activity.onDocument('visibilitychange', visibility),
            pageRuntimePorts.activity.onGlobal('pagehide', flushOnHide, true),
          );
        }
        unsubscribe = workspace.onStatus(() => {
          const current = gate();
          if (current !== previousGate) {
            invalidateQuietReads();
            previousGate = current;
            scheduler.wake('gate');
          }
        });
        stopActivity.push(
          pageRuntimePorts.activity.onGlobal('online', online),
          pageRuntimePorts.activity.onGlobal('offline', offline),
        );
        if (!carrier.beforeRelease) throw Error('Missing composed driver cleanup ownership');
        carrier.beforeRelease(scheduler.dispose);
        if (access && !hasSignedFork()) {
          notifications = startNotifications({
            signal: carrier.signal,
            open: (signal) => access.openNotifications(signal),
            wake: (event) => {
              if (event !== 'content') automaticHistory?.hint();
              if (event === 'content') receiveContentHint();
              else {
                invalidateQuietReads();
                resetDiscovery();
              }
              // A fresh subscription handshake proves renewed reachability. Content
              // hints alone never override a failed operation's retry clock.
              scheduler.wake(event === 'ready' ? 'online' : 'remote');
            },
            health: (healthy) => {
              notificationHealthy = healthy;
              if (!healthy) {
                invalidateQuietReads();
                scheduler.wake('remote');
              }
            },
          });
          carrier.beforeRelease(notifications.dispose);
        }
        scheduler.wake('start');
      } catch (cause) {
        await scheduler.dispose();
        throw cause;
      }
      return Object.freeze({
        ...result,
        outbound,
        sync: Object.freeze({
          get status() {
            return scheduler.runtime.status;
          },
          retry: (lane: Parameters<typeof scheduler.runtime.retry>[0]) => {
            if (lane === 'receive') {
              invalidateQuietReads();
              retryHistoryRead();
            }
            scheduler.runtime.retry(lane);
          },
          onStatus: scheduler.runtime.onStatus,
        }),
        receiver: undefined,
        refreshAuthority: async () => {
          const result = await refreshAuthority(operatorToken ?? '', true);
          if (result.kind === 'adopted') scheduler.wake('authority');
          return result;
        },
        adoptSuccessor: async (input: unknown) => {
          const result = await adoptSuccessor(input);
          scheduler.runtime.retry('send');
          scheduler.runtime.retry('receive');
          return result;
        },
        adoptMembership: async (input: unknown) => {
          const result = await adoptMembership(input);
          scheduler.runtime.retry('send');
          scheduler.runtime.retry('receive');
          return result;
        },
      });
    }
    if (!driven || account.detached)
      return Object.freeze({
        ...result,
        receiver: undefined,
        sync: undefined,
        outbound: undefined,
      });
    let unsubscribe: (() => void) | undefined;
    const stopActivity: (() => void)[] = [];
    const online = () => scheduler.wake('online'),
      offline = () => scheduler.wake('gate');
    const scheduler = createReceiveScheduler({
      signal: carrier.signal,
      gate,
      step: () => driveReceiveStep(result, operatorToken ?? '', gate),
      detach() {
        operatorToken = undefined;
        unsubscribe?.();
        for (const stop of stopActivity.splice(0)) stop();
      },
    });
    try {
      let previousGate = gate();
      unsubscribe = workspace.onStatus(() => {
        const current = gate();
        if (current !== previousGate) {
          previousGate = current;
          scheduler.wake('gate');
        }
      });
      stopActivity.push(
        pageRuntimePorts.activity.onGlobal('online', online),
        pageRuntimePorts.activity.onGlobal('offline', offline),
      );
      if (!carrier.beforeRelease) throw Error('Missing receive driver cleanup ownership');
      carrier.beforeRelease(scheduler.dispose);
      scheduler.wake('start');
    } catch (cause) {
      await scheduler.dispose();
      throw cause;
    }
    return {
      ...result,
      sync: undefined,
      outbound: undefined,
      receiver: Object.freeze({
        get status() {
          return scheduler.status();
        },
        retry: () => scheduler.wake('retry'),
        onStatus: scheduler.onStatus,
      }),
    };
  } catch (cause) {
    await carrier.close();
    throw cause;
  }
}

/** Private manual v9 editor/receive surface, without automatic network work. */
function openReceivingWorkspace(
  input: AccountWorkspaceOptions,
  operatorToken?: AccountAccess,
  composed = false,
  joined = false,
) {
  return composeReceivingWorkspace(
    input,
    createPageAccountWorkspace,
    operatorToken,
    composed,
    joined,
  );
}

export const openOwnedReceivingAccountWorkspace = (input: AccountWorkspaceOptions) =>
  openReceivingWorkspace(input);
/** Private polling receiver. Raw request/page operations remain internal to this composition. */
export async function openOwnedPollingAccountWorkspace(
  input: AccountWorkspaceOptions,
  operatorToken: AccountAccess,
) {
  if (!isAccountAccess(operatorToken)) throw Error('Private operator token required');
  const result = await openReceivingWorkspace(input, operatorToken);
  if (!result.receiver) throw Error('Missing receive polling ownership');
  const { prepareRead: _prepare, receivePage: _receive, receiveNext: _next, ...owned } = result;
  return Object.freeze({ ...owned, receiver: result.receiver });
}

/** One durable owner for this certified publisher and all eligible inbound streams. */
export async function openOwnedSyncingAccountWorkspace(
  input: AccountWorkspaceOptions,
  operatorToken: AccountAccess,
  joined = false,
) {
  if (!isAccountAccess(operatorToken)) throw Error('Private operator token required');
  const result = await openReceivingWorkspace(input, operatorToken, true, joined);
  if ((!result.sync || !result.outbound) && !result.detached && !result.workspace.identityReadOnly)
    throw Error('Missing outbound composition');
  clearAccountTransition(result.accountId);
  const {
    prepareRead: _prepare,
    receivePage: _receive,
    receiveNext: _next,
    outbound,
    receiver: _receiver,
    ...owned
  } = result;
  return Object.freeze({
    ...owned,
    adoptMembership: (input: unknown) => {
      if (!('adoptMembership' in result))
        return Promise.reject(Error('Detached copy cannot adopt membership'));
      return result.adoptMembership(input);
    },
    deliveryStatus: () => {
      if (!outbound) throw Error('Detached copy has no delivery driver');
      return outbound.deliveryStatus();
    },
    spoolStatus: () => {
      if (!outbound) throw Error('Detached copy has no outbound spool');
      return outbound.spoolStatus();
    },
  });
}
