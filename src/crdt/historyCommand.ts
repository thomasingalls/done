/** One history-maintenance command apart from the storage it needs (phase 569). Its storage work is
 * a few short steps that each open what they need; timeline checks, exchanges, the cold replay,
 * signing and the checkpoint work run between them with only the signal and the liveness check.
 * Storage is injected, so this module imports no browser storage; historyOwner.ts binds it. Since
 * phase 571 no step reads this device's own saved writing: a new snapshot is the accepted replay.
 * Since phase 575 each step is its own queued storage task (historyBesideSync.ts), and a progress
 * load is answered from what the command last read or wrote while the owner's custody is unchanged. */
import { readHistorySource } from './historySource';
import { comparePrunedOriginals } from './prunedOriginals';
import { createHistoryCheckpoint, admitHistoryCheckpoint } from './historyCheckpoint';
import { hasAutomaticServiceHistory } from '../account/automaticHistoryMaintenance';
import { createHistoryTransport, HistoryTransportUnavailable } from '../account/historyHttp';
import {
  privateDeliveryPost,
  recordPrivateTransportDiagnostic,
} from '../account/privateDeliveryHttp';
import { READ_PAGE_LIMIT } from '../../account-protocol/deliveryTransport';
import { verifyCheckpointTimeline } from '../../account-protocol/checkpointTimeline';
import { historyMembership, type AdmissionHistory } from '../../account-protocol/admissionHistory';
import { membershipState, type VerifiedMembership } from '../../account-protocol/membership';
import { same } from '../../account-protocol/admission';
import {
  historyCheckpointHash,
  EMPTY_HISTORY_CHECKPOINT,
  verifyHistoryCheckpointAdmission,
  type HistoryCheckpoint,
} from '../../account-protocol/historyCheckpoint';
import {
  historyExchangeMessage,
  parseHistoryExchange,
} from '../../account-protocol/historyExchange';
import type { parseMembershipChain } from '../../account-protocol/membershipLocator';
import type { SuccessorBase } from '../../account-protocol/successor';
import type { BindingProof } from '../../account-protocol/slot';
import type { ReplacementCheckpointAdmission } from '../../account-protocol/replacementCheckpoint';
import {
  runHistoryMaintenance,
  type HistoryOwnerCommand,
  type HistoryMaintenanceProgress,
  type HistoryMaintenanceStatus,
} from '../account/historyMaintenance';
import { hex, random, type Bytes } from './custodyCrypto';
import type { openReplacementSource } from './replacementSource';
import type { BackgroundAccess, ScopedAccess } from '../account/scopedTransport';
import { historyReplaySender } from '../account/historyRequestLifetime';
import { pacedHistoryRequests, type HistoryRequests } from '../account/historyPacing';
import type { HistoryCommandEvent, HistoryCommandObserver } from './historyCommandProgress';
import {
  HistoryAccountMoved,
  HistoryRefusal,
  type HistoryFailureCode,
} from '../account/historyFailure';
import type { Diagnostic } from '../../account-protocol/diagnostics';

/** How the command reaches storage. A step's task is valid only inside that step. */
export interface HistoryCommandSteps<Task> {
  /** Stops the command's requests and its replay. */
  readonly signal: AbortSignal;
  /** Throws once the command may no longer continue. Called wherever the command checked its
   * storage task before phase 569; a step itself adds no check. */
  guard(): void;
  /** A short step that reads storage. */
  read<T>(work: (task: Task) => Promise<T>): Promise<T>;
  /** A short step that writes this device's history progress. */
  write<T>(work: (task: Task) => Promise<T>): Promise<T>;
  /** Optional (phase 575). Names the custody the owner last verified, by identity: read inside a
   * load step, or once a write step has settled, it names what that step saw or left, and a later
   * call returns the same value only if nothing has changed custody since. With it, a progress load
   * is answered from what the command itself last read or wrote while that holds; without it, every
   * load is a storage step. */
  custody?(): unknown;
  /** Optional (phase 579): told what the command does, for its progress text only
   * (historyCommandProgress.ts). It is called synchronously and never awaited; whatever it throws
   * or returns is dropped. Nothing the command sends, saves or waits for depends on it. */
  observe?: HistoryCommandObserver;
  /** Optional (phase 887): the owner's memory, until it closes, of the pair of snapshots whose
   * uploads it last compared before a prune. What the pair covers never changes, so the slices of
   * one prune are compared once. Without it every slice is compared. */
  compared?: { pair?: string };
}

/** Phase 579: calls the observer for presentation only. A throw is dropped, a returned promise is
 * neither awaited nor left to reject unhandled, and the event is frozen. */
function observing(observe: HistoryCommandObserver) {
  return (event: HistoryCommandEvent) => {
    try {
      const returned: unknown = observe(Object.freeze(event));
      if (returned instanceof Promise) returned.catch(() => {});
    } catch {
      // A presentation failure cannot interrupt the command or change what it does.
    }
  };
}

/** What the opening step copies out of the source. `keys` and `signing` belong to the command
 * from then on, which erases the keys and drops the signing key when it ends. */
export interface HeldHistorySource {
  base: SuccessorBase;
  proofs: ReturnType<typeof parseMembershipChain> | null;
  earlySuccessor: unknown;
  binding: BindingProof;
  /** The source's own current authority, compared with the verified timeline. */
  current: AdmissionHistory['current'];
  producer: string;
  keys: Map<number, Bytes>;
  /** This device's non-extractable signing key. */
  signing: CryptoKey | null;
  snapshot: Parameters<typeof openReplacementSource>[0]['checkpoint'] | null;
  installed?: { admission: ReplacementCheckpointAdmission };
}

/** The fields of an open native source the opening step copies. */
export interface OpenHistorySource {
  base: SuccessorBase;
  proofs: ReturnType<typeof parseMembershipChain> | null;
  earlySuccessor: unknown;
  binding: BindingProof;
  history: { current: AdmissionHistory['current'] };
  producer: string;
  keys: ReadonlyMap<number, Bytes>;
  snapshot: HeldHistorySource['snapshot'];
  installed?: { admission: ReplacementCheckpointAdmission } | undefined;
}

/** The command's own copy of an open source. The keys are copied last, after every clone that
 * could throw, so a copy that fails leaves no key copy behind. */
export function copyHistorySource(
  source: OpenHistorySource,
  signing: CryptoKey,
): HeldHistorySource {
  const held: HeldHistorySource = {
    base: structuredClone(source.base),
    proofs: structuredClone(source.proofs),
    earlySuccessor: structuredClone(source.earlySuccessor),
    binding: structuredClone(source.binding),
    current: structuredClone(source.history.current),
    producer: source.producer,
    keys: new Map(),
    signing,
    snapshot: structuredClone(source.snapshot),
    ...(source.installed
      ? { installed: { admission: structuredClone(source.installed.admission) } }
      : {}),
  };
  for (const [generation, key] of source.keys) held.keys.set(generation, key.slice());
  return held;
}

/** Zeroes every key copy, clears the map and drops the signing key. */
export function eraseHistorySource(held: HeldHistorySource) {
  for (const key of held.keys.values()) key.fill(0);
  held.keys.clear();
  held.signing = null;
}

/** Runs a storage `scope` that passes what it makes (the copied source) to `keep` as soon as it
 * exists, and returns it once the scope has settled. If the scope fails
 * after `keep` was called, for example on a check an enclosing scope makes as it ends, `discard`
 * erases or destroys it before the failure leaves. */
export async function keptFrom<T>(
  scope: (keep: (value: T) => T) => Promise<unknown>,
  discard: (value: T) => void,
): Promise<T> {
  let kept: { value: T } | undefined;
  try {
    await scope((value) => {
      kept = { value };
      return value;
    });
  } catch (cause) {
    if (kept) discard(kept.value);
    throw cause;
  }
  if (!kept) throw Error('History storage step returned nothing');
  return kept.value;
}

/** Who saved history progress belongs to, as a custody step opened it. */
export interface HistoryCustodyOwner {
  authority: VerifiedMembership;
  credentialId: string;
}

/** The storage operations, each run inside one step on that step's task. Every custody
 * operation opens custody afresh and calls `agree` with its owner before it reads or writes. */
export interface HistoryCommandStorage<Task> {
  open(task: Task): Promise<HeldHistorySource>;
  custody(task: Task, agree: (owner: HistoryCustodyOwner) => void): Promise<void>;
  load(
    task: Task,
    agree: (owner: HistoryCustodyOwner) => void,
  ): Promise<HistoryMaintenanceProgress | null>;
  /** Compare-and-replace; returns the progress custody holds once it has saved, read back in the
   * same step (phase 575). */
  replace(
    task: Task,
    agree: (owner: HistoryCustodyOwner) => void,
    before: HistoryMaintenanceProgress | null,
    next: HistoryMaintenanceProgress,
  ): Promise<HistoryMaintenanceProgress | null>;
}

/** Why a read of accepted writing returned nothing, from the transport's own closed diagnostic
 * vocabulary (phase 551). A named service hint is unsigned and only chooses the sentence. */
function readFailure(code: Diagnostic['code'] | undefined): HistoryFailureCode {
  switch (code) {
    case 'timeout':
      return 'history-timeout';
    case 'aborted':
      return 'history-stopped';
    case 'ledger-integrity':
      return 'history-ledger-integrity';
    case 'storage-unavailable':
      return 'history-storage-unavailable';
    case 'invalid-request':
    case 'envelope-size':
      return 'history-malformed';
    case 'unavailable':
    case 'state-changed':
    case 'unsupported-epoch':
    case 'out-of-order':
    case 'parent-required':
    case 'unissued-parent':
    case 'removal-pending':
      return 'history-refused';
    default:
      return 'history-unreachable';
  }
}

/** `access` is background access in the owner (phase 578): then every request the command sends, the
 * replay's reads and every exchange, waits for the session's allowance before it is built and
 * signed, and a refusal for capacity is signed afresh after waiting again. Plain scoped access sends
 * each request at once, as before. */
export async function runHistoryCommand<Task>(
  steps: HistoryCommandSteps<Task>,
  storage: HistoryCommandStorage<Task>,
  command: HistoryOwnerCommand,
  access: ScopedAccess | BackgroundAccess,
): Promise<HistoryMaintenanceStatus> {
  const guard = () => steps.guard();
  // Phase 579: with an observer, the command says what it does (presentation only). Without one,
  // nothing below calls anything more than before.
  const note = steps.observe ? observing(steps.observe) : undefined;
  const paced = 'admit' in access ? pacedHistoryRequests(access, steps.signal) : undefined;
  // With an observer, a paced request also says when it begins waiting for the allowance and when
  // its attempt starts; the attempt is the same one.
  const request: HistoryRequests | undefined =
    paced && note
      ? <T>(attempt: () => Promise<T>) => {
          note({ kind: 'waiting' });
          return paced(async () => {
            note({ kind: 'sending' });
            try {
              return await attempt();
            } catch (cause) {
              note({ kind: 'waiting' });
              throw cause;
            }
          });
        }
      : paced;
  const sendReplay = historyReplaySender({ assertCurrent: guard }, request);
  // Held from the moment the opening step's storage returns it, so that it is erased even if the
  // step itself then fails. Until then the storage operation erases it (`keptFrom`).
  let held: HeldHistorySource | undefined;
  try {
    await steps.read(async (task) => {
      held = await storage.open(task);
    });
    const source = held!,
      timeline = await verifyCheckpointTimeline(source.base, source.proofs, source.earlySuccessor),
      authority = historyMembership(timeline.history),
      p = membershipState(authority);
    if (!same(timeline.history.current, source.current))
      throw new HistoryRefusal('history-authority-changed', 'History source authority changed');
    note?.({ kind: 'begin', devices: p.certificate.members.length });
    const authorityAt = async (epoch: number, head: string) => {
      const state = timeline.states.get(epoch);
      if (!state || state.current.head !== head)
        throw new HistoryRefusal(
          'history-authority-changed',
          'Unknown history checkpoint authority',
        );
      return historyMembership(state);
    };
    // One key signs for the replay, the checkpoints and the exchanges below. Before phase 569 the
    // exchanges were signed by custody's copy of the same stored credential (see decisions.md).
    // The replay's signer checks liveness before and after signing; the exchanges' before only.
    const sign = async (bytes: Bytes) => {
      guard();
      const signature = hex(
        new Uint8Array(await crypto.subtle.sign('Ed25519', source.signing!, bytes)),
      );
      guard();
      return signature;
    };
    const signExchange = async (bytes: Bytes) => {
      guard();
      return hex(new Uint8Array(await crypto.subtle.sign('Ed25519', source.signing!, bytes)));
    };
    const transport = createHistoryTransport(authority, access, steps.signal);
    const exchange: typeof transport = note
      ? async (input) => {
          note({ kind: 'exchange', action: input.action });
          const reply = await transport(input);
          note({ kind: 'answered' });
          return reply;
        }
      : transport;
    const fetchPage = async (request: Uint8Array<ArrayBuffer>, expected?: Diagnostic['code']) => {
      let seen: Diagnostic['code'] | undefined;
      const page = await privateDeliveryPost(
        p.pin,
        access,
        'read-v2',
        request,
        READ_PAGE_LIMIT,
        steps.signal,
        (d) => {
          seen = d.code;
          if (d.code !== expected) recordPrivateTransportDiagnostic(d);
        },
        true,
      );
      guard();
      if (page || (expected && seen === expected)) note?.({ kind: 'answered' });
      return { page, seen };
    };
    const unavailable =
      'Accepted writing is unavailable. Retry history maintenance when connected.';
    const read = async (request: Uint8Array<ArrayBuffer>) => {
      const { page, seen } = await fetchPage(request);
      if (!page) throw new HistoryRefusal(readFailure(seen), unavailable);
      return page;
    };
    // A proposal alone never establishes the baseline: independently retrieve its admission.
    const previous = async (expected: HistoryCheckpoint | string | null) => {
      const hash =
        expected === null
          ? EMPTY_HISTORY_CHECKPOINT
          : typeof expected === 'string'
            ? expected
            : await historyCheckpointHash(expected);
      const page = await sendReplay(async (expiresAt) => {
        const request = parseHistoryExchange({
          v: 1,
          kind: 'history-checkpoint-request',
          workspaceId: p.workspaceId,
          lineageId: p.lineageId,
          epoch: p.epoch,
          head: p.head,
          credentialId: source.producer,
          nonce: hex(random(32)),
          expiresAt,
          action: 'read',
          payload: 'latest',
          signature: '00'.repeat(64),
        });
        request.signature = await sign(await historyExchangeMessage(request));
        return request;
      }, exchange);
      guard();
      // Another device admitted a snapshot since this command read the catalog (phase 568).
      if (page.catalog.latest !== hash)
        throw new HistoryAccountMoved(
          'history-advanced',
          'History advanced during preparation. Retry against its new baseline.',
        );
      if ((page.checkpoint === null) !== (hash === EMPTY_HISTORY_CHECKPOINT))
        throw new HistoryRefusal(
          'history-advanced',
          'History advanced during preparation. Retry against its new baseline.',
        );
      if (!page.checkpoint) return null;
      if (!page.admission)
        throw new HistoryRefusal('history-reply-unverified', 'History baseline has no admission');
      const cp = page.checkpoint;
      await verifyHistoryCheckpointAdmission(
        page.admission,
        cp,
        await authorityAt(cp.manifest.epoch, cp.manifest.epochHead),
      );
      return { checkpoint: cp, admission: page.admission };
    };
    const replay = async (
      prior: Awaited<ReturnType<typeof previous>>,
      heads: HistoryCheckpoint['heads'],
      sources: HistoryCheckpoint['sources'],
    ) =>
      readHistorySource({
        base: source.base,
        proofs: source.proofs,
        earlySuccessor: source.earlySuccessor,
        binding: source.binding,
        producer: source.producer,
        keys: source.keys,
        heads,
        sources,
        previous: prior,
        ...(source.snapshot?.kind === 'recovery-reading' ? { recovery: source.snapshot } : {}),
        ...(source.snapshot?.kind === 'replacement-checkpoint' && source.installed
          ? { replacement: { checkpoint: source.snapshot, admission: source.installed.admission } }
          : {}),
        lifetime: { assertCurrent: guard },
        sign,
        read,
        exchange,
        ...(request ? { request } : {}),
        ...(note ? { progress: (progress) => note({ kind: 'replay', progress }) } : {}),
      });
    // Every custody step reopens custody and confirms it is still this source's.
    const agree = (custody: HistoryCustodyOwner) => {
      if (custody.credentialId !== source.producer || !same(membershipState(custody.authority), p))
        throw new HistoryRefusal('history-authority-changed', 'History custody and source differ');
    };
    await steps.read((task) => storage.custody(task, agree));
    // Phase 575: what this command last read or wrote in a storage step, with the custody that step
    // saw or left. While the owner's custody is still that one, a load is answered from it: only
    // this command writes its progress (the owner runs one history command at a time), and every
    // other change to custody replaces it or ends the command first. Each save still compares with
    // custody and reads it back inside its own step.
    let known: { value: HistoryMaintenanceProgress | null; custody: unknown } | undefined;
    const remember = (value: HistoryMaintenanceProgress | null) => {
      known = steps.custody
        ? { value: structuredClone(value), custody: steps.custody() }
        : undefined;
    };
    const load = async () => {
      if (known && steps.custody && steps.custody() === known.custody) {
        guard();
        return structuredClone(known.value);
      }
      known = undefined;
      return steps.read(async (task) => {
        const value = await storage.load(task, agree);
        remember(value);
        return value;
      });
    };
    const replace = async (
      before: HistoryMaintenanceProgress | null,
      next: HistoryMaintenanceProgress,
    ) => {
      note?.({ kind: 'save' });
      known = undefined;
      remember(await steps.write((task) => storage.replace(task, agree, before, next)));
    };
    const status = await runHistoryMaintenance(
      {
        authority,
        credentialId: source.producer,
        authorityAt,
        sign: signExchange,
        // Exactly the accepted replay (phase 571). This device's own writing that the service has
        // not accepted stays on this device and uploads as usual; a verifying device refuses a
        // snapshot that holds anything its own replay does not.
        // Phase 579: making and verifying a snapshot each say when they start and end.
        prepare: async (prior, heads, sources) => {
          note?.({ kind: 'prepare' });
          const accepted = await replay(await previous(prior), heads, sources);
          try {
            guard();
            return await createHistoryCheckpoint(
              accepted,
              source.keys.get(p.generation)!,
              authority,
              source.producer,
              heads,
              prior,
              sign,
              sources,
            );
          } finally {
            accepted.destroy();
            note?.({ kind: 'prepared' });
          }
        },
        admit: async (checkpoint) => {
          note?.({ kind: 'admit' });
          const accepted = await replay(
            await previous(checkpoint.manifest.parent),
            checkpoint.heads,
            checkpoint.sources,
          );
          try {
            guard();
            return await admitHistoryCheckpoint(
              checkpoint,
              source.keys.get(p.generation)!,
              authority,
              source.producer,
              accepted,
              sign,
            );
          } finally {
            accepted.destroy();
            note?.({ kind: 'admitted' });
          }
        },
        beforePrune: async (latest, before) => {
          const pair =
            (await historyCheckpointHash(latest)) + (await historyCheckpointHash(before));
          if (steps.compared?.pair === pair) return;
          note?.({ kind: 'compare' });
          await comparePrunedOriginals({
            history: timeline.history,
            authorityAt,
            reader: {
              id: source.producer,
              publicKey: p.certificate.members.find((m) => m.id === source.producer)!.sPub,
            },
            keys: source.keys,
            latest,
            previous: before,
            lifetime: { assertCurrent: guard },
            sign,
            // Uploads that earlier prunes removed are expected here. A lost connection is retried
            // like the prune itself, which used to be the only request this command sent.
            read: async (request) => {
              const { page, seen } = await fetchPage(request, 'unavailable');
              if (page) return page;
              if (seen === 'unavailable') return undefined;
              throw new HistoryTransportUnavailable(unavailable, { code: readFailure(seen) });
            },
            ...(request ? { request } : {}),
            ...(note ? { progress: (progress) => note({ kind: 'replay', progress }) } : {}),
          });
          if (steps.compared) steps.compared.pair = pair;
        },
      },
      command,
      {
        signal: steps.signal,
        retainAdmissionForPrune: hasAutomaticServiceHistory(),
        load,
        replace,
        exchange,
        ...(request ? { request } : {}),
      },
    );
    // Before phase 569 this work ran inside the source's and custody's root scopes, each of which
    // checked the task once the work had settled.
    guard();
    return status;
  } finally {
    if (held) eraseHistorySource(held);
    note?.({ kind: 'end' });
  }
}
