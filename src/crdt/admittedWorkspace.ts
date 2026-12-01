import { createCardPlanner } from './accountCardPreparation';
import { accountTextPreparation } from './accountTextPreparation';
/** One admission owner and one human undo history for every workspace mutation surface. */
import { EditorSelection } from '@codemirror/state';
import {
  Y,
  applyUpdate,
  workspaceUndo,
  forkWorkspaceHistory,
  createSelectionHistory,
  isTextBufferBasis,
  wellFormedText,
  preparePlainTextUpdate,
  type YUndoManager,
} from './yjs';
import {
  openAdmissionSession,
  AdmissionError,
  MAX_PENDING_BYTES,
  type AdmissionOptions,
  type AdmissionSession,
  type AdmissionReceipt,
  type AdmissionStatus,
} from './admission';
import { type CustodyAuthority, MAX_JOURNAL_UPDATE } from './custody';
import { type Bytes } from './custodyCrypto';
import { type WorkspaceActorIdentity, type Origin, listActors } from './actors';
import { readSettings, SCHEMA_VERSION } from './doc';
import { ContentError } from './contentRecord';
import { StorageCompatibilityError } from './storageCompatibility';
import {
  cardAt,
  cardBody,
  cardAuthor,
  cardOrigin,
  cardGoalsContext,
  type GoalsContext,
  cardLocation,
  cardMembershipIssues,
  listDays,
  cardsIn,
  archiveOf,
  dayAt,
  collectionOf,
  type Section,
} from './days';
import { createArchiveProjection } from './archiveProjection';
import { currentDate, plainDate, type ISODate } from '../lib/date';
import { exportArchive, exportEntries } from './export';
import {
  createWorkspaceCommandRunner,
  COMPOSE_WHOLE_BYTES,
  utf8Length,
  planWorkspaceText,
  relativeSelection,
  resolveSelection,
  targetText,
  targetKey,
  editableTarget,
  type WorkspaceCommand,
  type WorkspaceIntent,
  type RelativeSelection,
  type TextTarget,
  type CommandValue,
} from './workspaceCommands';
import {
  ActionTooLarge,
  MAX_ACTION_TEXT_UNITS,
  OVER_TEXT_CEILING_MESSAGE,
  TOO_LARGE_FOR_ONE_ACTION,
} from './actionSize';
import {
  localWorkspacePreparation,
  type PreparationScope,
  type PreparedWorkspaceState,
} from './workspacePreparation';
import type { AdmittedTextSurface, TextAction, TextSelection } from '../editor/admittedText';
import { countLedgerWork } from './accountLedgerMetrics';

export type { WorkspaceCommand, TextTarget } from './workspaceCommands';
export interface WorkspaceTicket {
  /** Present on potentially sliced compose tickets. Reads the last durable slice only. */
  readonly savedCardId?: () => string | undefined;
  readonly id: number;
  readonly accepted: Promise<AdmissionReceipt & { readonly value: CommandValue }>;
}
type ComposeSuffix = Extract<WorkspaceIntent['command'], { kind: 'text' }> & {
  action: { name: 'insert'; text: string };
  target: { kind: 'card'; id: string };
};
export class UnfinishedCard extends Error {
  constructor(
    readonly remainingText: string,
    readonly retry: () => WorkspaceTicket,
  ) {
    super('Part of this card was saved. Retry to save the remaining text.');
  }
}
export interface WorkspaceSnapshot {
  readonly master: string;
  readonly cards: readonly {
    id: string;
    text: string;
    author: string;
    origin: string | null;
    goalsContext?: GoalsContext;
    location: ReturnType<typeof cardLocation>;
  }[];
  readonly days: readonly {
    date: ISODate;
    next: readonly string[];
    scheduled: readonly string[];
    done: readonly string[];
    readonly archived?: Readonly<Record<Section, readonly string[]>>;
  }[];
  readonly actors: ReturnType<typeof listActors>;
  readonly settings: ReturnType<typeof readSettings>;
  readonly deviceName: string;
  readonly deviceId: string;
  readonly deviceLabels: Readonly<Record<string, string>>;
  readonly undo: number;
  readonly redo: number;
}
export function checkWorkspaceSchema(doc: Y.Doc) {
  const version = doc.getMap('meta').get('schemaVersion');
  if (Number.isSafeInteger(version) && (version as number) > SCHEMA_VERSION)
    throw new StorageCompatibilityError('Unsupported persisted workspace schema.');
  if (
    version !== undefined &&
    (!Number.isSafeInteger(version) ||
      (version as number) < 0 ||
      (version as number) > SCHEMA_VERSION)
  )
    throw new ContentError('repair-required', 'Unsupported persisted workspace schema.');
}

export function workspaceSnapshot(
  doc: Y.Doc,
  identity: WorkspaceActorIdentity,
  deviceLabelId: string,
  archiveProjection: ReturnType<typeof createArchiveProjection>,
  undo: number,
  redo: number,
): WorkspaceSnapshot {
  archiveProjection.retain(new Set(listDays(doc).filter((date) => archiveOf(dayAt(doc, date)))));
  return {
    master: doc.getText('master').toString(),
    cards: [...doc.getMap('cards').keys()].sort().map((id) => {
      const c = cardAt(doc, id)!;
      const goalsContext = cardGoalsContext(c);
      return {
        id,
        text: cardBody(c),
        author: cardAuthor(c),
        origin: cardOrigin(c),
        ...(goalsContext ? { goalsContext } : {}),
        location: cardLocation(doc, id),
      };
    }),
    days: listDays(doc).map((date) => ({
      date,
      next: cardsIn(doc, date, 'next').map((c) => c.get('id') as string),
      scheduled: cardsIn(doc, date, 'scheduled').map((c) => c.get('id') as string),
      done: cardsIn(doc, date, 'done').map((c) => c.get('id') as string),
      ...(archiveOf(dayAt(doc, date))
        ? {
            archived: (() => {
              const day = dayAt(doc, date);
              const parsed = archiveProjection.read(date, archiveOf(day)!.toString());
              for (const section of ['next', 'scheduled', 'done'] as const)
                if (collectionOf(day, section)) parsed[section] = [];
              return parsed;
            })(),
          }
        : {}),
    })),
    actors: structuredClone(listActors(doc)),
    settings: readSettings(doc.getMap('meta')),
    deviceName:
      typeof doc.getMap('meta').get(`device-label:${deviceLabelId}`) === 'string'
        ? (doc.getMap('meta').get(`device-label:${deviceLabelId}`) as string)
        : typeof doc.getMap('meta').get(`device-label:${identity.device.id}`) === 'string'
          ? (doc.getMap('meta').get(`device-label:${identity.device.id}`) as string)
          : identity.device.name,
    deviceId: deviceLabelId,
    deviceLabels: Object.fromEntries(
      [...doc.getMap('meta')].flatMap(([key, value]) =>
        key.startsWith('device-label:') && typeof value === 'string'
          ? [[key.slice('device-label:'.length), value]]
          : [],
      ),
    ),
    undo: undo,
    redo: redo,
  };
}

export interface AdmittedWorkspace {
  readonly identityReadOnly?: true;
  readonly status: AdmissionStatus;
  read(): WorkspaceSnapshot;
  command(command: WorkspaceCommand): WorkspaceTicket;
  text(target: TextTarget): AdmittedTextSurface;
  receive(bytes: Bytes): ReturnType<AdmissionSession['receive']>;
  snapshot(): Bytes;
  outgoing(listener: (bytes: Bytes) => void): () => void;
  subscribe(listener: () => void): () => void;
  onStatus: AdmissionSession['onStatus'];
  whenDurable: AdmissionSession['whenDurable'];
  retry: AdmissionSession['retry'];
  discardPending(): void;
  exportEntries(): ReturnType<typeof exportEntries>;
  exportArchive(): Bytes;
  close(): Promise<void>;
}
export interface WorkspaceOptions {
  /** Private Account source capture; preserve each actual transaction's actor and update bytes. */
  readonly captureSources?: boolean;
  /** New Account owners omit truly source-free commands; legacy capture factories retain their format. */
  readonly suppressEmptySources?: boolean;
  readonly identity: WorkspaceActorIdentity;
  /** Verified Account device identifier for display labels; provenance keeps its existing identity. */
  readonly deviceLabelId?: string;
  readonly validateReceive: AdmissionOptions['validateReceive'];
  readonly today?: () => ISODate;
  readonly signal?: AbortSignal;
}
export const openAdmittedWorkspace = (
  authority: CustodyAuthority,
  code: string,
  options: WorkspaceOptions,
) =>
  createAdmittedWorkspace(
    (config) =>
      openAdmissionSession(authority, code, {
        ...config,
        ...(options.signal ? { signal: options.signal } : {}),
      }),
    options,
    'local-snapshots',
  );
type State = {
  history: YUndoManager;
  selections: Map<string, RelativeSelection>;
  group: number;
  value: CommandValue;
};
const encode = (v: unknown): Bytes => new Uint8Array(new TextEncoder().encode(JSON.stringify(v)));
const dispose = (s: State | undefined) => {
  s?.history.destroy();
  s?.history.doc.destroy();
};
/** Internal seam for controlled carriers. Production always enters through the factor-unlocked factory. */
export const createAdmittedWorkspace = async (
  open: (options: AdmissionOptions) => Promise<AdmissionSession>,
  options: WorkspaceOptions,
  preparation:
    | 'reference'
    | 'local-handoff'
    | 'local-snapshots'
    | 'account-snapshots'
    | 'account-text' = 'reference',
): Promise<AdmittedWorkspace> => {
  if (
    ![
      'reference',
      'local-handoff',
      'local-snapshots',
      'account-snapshots',
      'account-text',
    ].includes(preparation)
  )
    throw Error('Unknown workspace preparation');
  const localHandoff = preparation === 'local-handoff' || preparation === 'local-snapshots';
  if (localHandoff && options.captureSources)
    throw Error('Local preparation cannot capture Account sources');
  if (
    (preparation === 'account-snapshots' || preparation === 'account-text') &&
    !options.captureSources
  )
    throw Error('Account selection snapshots require source capture');
  // Account snapshots retain reference preparation; account-text adds a separate bounded
  // text encoder. Neither uses the Local handoff/buffer reuse capability.
  const selectionHistory =
    preparation === 'local-snapshots' ||
    preparation === 'account-snapshots' ||
    preparation === 'account-text'
      ? createSelectionHistory(localHandoff)
      : undefined;
  // Private experiment: one retired predecessor, never more than two workspace histories.
  let spare:
    | { state: State; basis: State; update: Bytes; untouched(): boolean; unwatch(): void }
    | undefined;
  // Only the owning preparation may mutate a retired buffer. Conservative: even an idle
  // no-op transaction invalidates it. Raw private-field writes remain outside this contract.
  const watchRetired = (state: State) => {
    let untouched = true;
    const changed = () => {
      untouched = false;
    };
    state.history.doc.on('beforeTransaction', changed);
    return {
      untouched: () => untouched,
      unwatch: () => state.history.doc.off('beforeTransaction', changed),
    };
  };
  const stable = new WeakMap<YUndoManager, boolean>();
  const transferred = new WeakSet<PreparedWorkspaceState>();
  const transitions = new WeakMap<PreparedWorkspaceState, { update: Bytes; textOnly: boolean }>();
  const resetSpare = () => {
    if (!spare) return;
    const old = spare;
    spare = undefined;
    try {
      old.unwatch();
      old.update.fill(0);
    } finally {
      dispose(old.state);
    }
  };
  const archiveProjection = createArchiveProjection();
  const commands = createWorkspaceCommandRunner();
  const identity = structuredClone(options.identity);
  const deviceLabelId = options.deviceLabelId ?? identity.device.id;
  const human: Origin = Object.freeze({
    actor: identity.id,
    kind: 'human',
    device: identity.device.id,
  });
  const system: Origin = Object.freeze({
    actor: 'system',
    kind: 'system',
    device: identity.device.id,
  });
  const listeners = new Set<() => void>(),
    senders = new Set<(b: Bytes) => void>(),
    outcomes = new Map<number, CommandValue>();
  // A preparation can be discarded. Only promotion advances the ticket's retry point.
  const preparedSuffix = new WeakMap<State, ComposeSuffix>();
  const savedSuffix = new Map<number, ComposeSuffix>();
  const recordOutcome = (state: State) => {
    outcomes.set(state.group, state.value);
    const suffix = preparedSuffix.get(state);
    if (suffix) savedSuffix.set(state.group, suffix);
    preparedSuffix.delete(state);
  };
  let accepted: State | undefined,
    pending: State | undefined,
    nextGroup = 0,
    closed = false,
    failure: unknown;
  const today = () => {
    const date =
      options.today?.() ??
      currentDate(accepted ? readSettings(accepted.history.doc.getMap('meta')).rolloverHour : 0);
    plainDate(date);
    return date;
  };
  let verifiedRevision = -1,
    adoptedRevision = -1;
  const prepareWorkspace = (input: Bytes, writer: number, scope?: PreparationScope) => {
    const allocated: Bytes[] = [];
    const own = (bytes: Bytes) => {
      if (scope) return scope.ownBytes(bytes);
      allocated.push(bytes);
      return bytes;
    };
    if (!accepted) throw Error('Workspace recovery is not complete.');
    const intent = JSON.parse(
      new TextDecoder('utf-8', { fatal: true }).decode(input),
    ) as WorkspaceIntent;
    const basis = accepted;
    const textCommand = intent.command.kind === 'text';
    let reusable = false;
    if (selectionHistory && scope && textCommand) {
      let clean = stable.get(basis.history);
      if (clean === undefined) {
        clean = isTextBufferBasis(basis.history.doc);
        stable.set(basis.history, clean);
      }
      reusable =
        clean &&
        !(
          intent.command.kind === 'text' &&
          intent.command.action.name === 'insert' &&
          /[\uD800-\uDFFF]/.test(intent.command.action.text)
        );
    }
    if (!reusable || spare?.basis !== basis) resetSpare();
    const fork = (): State => {
      const history = selectionHistory
        ? selectionHistory.fork(basis.history, human)
        : forkWorkspaceHistory(basis.history, human);
      return { history, selections: new Map(), group: intent.group, value: false };
    };
    // The scope takes the history once the change is known to fit, so an oversized command
    // can hand it an unchanged fork instead (an oversized command is refused, never sealed).
    let state: State,
      owned = false;
    if (spare) {
      const old = spare;
      spare = undefined;
      state = old.state;
      try {
        if (!old.untouched()) throw Error('Retired text buffer changed while idle');
        old.unwatch();
        selectionHistory!.catchUpText(state.history, basis.history, old.update);
      } catch (error) {
        dispose(state);
        throw error;
      } finally {
        old.unwatch();
        old.update.fill(0);
      }
      state.selections = new Map();
      state.group = intent.group;
      state.value = false;
    } else state = fork();
    const history = state.history,
      doc = history.doc;
    commands.inherit(basis.history, history);
    doc.clientID = writer;
    let textOnly = reusable;
    const changed = (transaction: Y.Transaction) => {
      if (!textOnly) return;
      for (const type of transaction.changed.keys()) {
        const parent = type.parent;
        const id = parent instanceof Y.Map ? parent.get('id') : undefined;
        if (
          !(
            type instanceof Y.Text &&
            ((type as unknown) === doc.share.get('master') ||
              (parent instanceof Y.Map &&
                parent.parent === doc.getMap('cards') &&
                typeof id === 'string' &&
                doc.getMap('cards').get(id) === parent &&
                parent.get('text') === type))
          )
        ) {
          textOnly = false;
          break;
        }
      }
    };
    doc.on('afterTransaction', changed);
    const selections = state.selections;
    const updates: Bytes[] = [],
      sources: import('./sourceCapture').SourceUpdate[] = [];
    const capture = (bytes: Uint8Array, origin: unknown) => {
      const copy = own(new Uint8Array(bytes));
      updates.push(copy);
      if (options.captureSources) {
        const actor = origin === history ? human : (origin as typeof human);
        if (
          !actor ||
          !(
            (actor.actor === identity.id && actor.kind === 'human') ||
            (actor.actor === 'system' && actor.kind === 'system')
          )
        )
          throw Error('Unbound transaction source');
        sources.push({ actor: actor.actor, kind: actor.kind, bytes: copy });
      }
    };
    doc.on('update', capture);
    let humanItem: (typeof history.undoStack)[number] | undefined,
      popped: (typeof history.undoStack)[number] | undefined;
    const captureItem = (e: { origin: unknown; stackItem: (typeof history.undoStack)[number] }) => {
      if (e.origin === human) humanItem = e.stackItem;
    };
    history.on('stack-item-added', captureItem);
    history.on('stack-item-updated', captureItem);
    const capturePopped = (e: { stackItem: (typeof history.undoStack)[number] }) => {
      popped = e.stackItem;
    };
    history.on('stack-item-popped', capturePopped);
    try {
      for (const [key, value] of accepted.selections) selections.set(key, structuredClone(value));
      if (intent.group !== accepted.group) history.stopCapturing();
      const result = commands.run(
        history,
        intent,
        { identity, deviceLabelId, human, system, today: today() },
        selections,
      );
      if (humanItem) {
        if (!humanItem.meta.has('before'))
          humanItem.meta.set(
            'before',
            selectionHistory
              ? selectionHistory.capture(history, accepted.selections)
              : structuredClone(accepted.selections),
          );
        humanItem.meta.set(
          'after',
          selectionHistory
            ? selectionHistory.capture(history, selections)
            : structuredClone(selections),
        );
      }
      if (popped) {
        const undoing = intent.command.kind === 'undo';
        const target = (undoing ? history.redoStack : history.undoStack).at(-1);
        const metadata = selectionHistory
          ? selectionHistory.copyMetadata(history, popped.meta)
          : popped.meta;
        if (target) target.meta = selectionHistory ? metadata : structuredClone(popped.meta);
        const stored = metadata.get(undoing ? 'before' : 'after');
        const restore =
          stored === undefined
            ? undefined
            : selectionHistory
              ? selectionHistory.restore(history, stored)
              : (stored as Map<string, RelativeSelection>);
        if (restore) {
          selections.clear();
          for (const [key, value] of restore)
            selections.set(key, selectionHistory ? value : structuredClone(value));
        }
      }
      // A later slice of a split command reports the business result of its first slice.
      state.value =
        intent.continuation &&
        result.value &&
        intent.command.kind === 'text' &&
        intent.command.target.kind === 'card'
          ? { id: intent.command.target.id }
          : result.value;
      let update = own(new Uint8Array(updates.length ? Y.mergeUpdates(updates) : [0, 0])),
        remaining = result.remaining;
      if (update.length > MAX_JOURNAL_UPDATE) {
        // No slice of this command fits one update, and it cannot be split soundly. Refuse this
        // input alone: an unchanged fork completes as a no-op whose result says why.
        const unchanged = fork();
        for (const [key, value] of basis.selections)
          unchanged.selections.set(key, structuredClone(value));
        commands.inherit(basis.history, unchanged.history);
        unchanged.history.doc.clientID = writer;
        unchanged.value = TOO_LARGE_FOR_ONE_ACTION;
        update.fill(0);
        sources.length = 0;
        remaining = undefined;
        textOnly = false;
        const refused = state;
        state = unchanged;
        dispose(refused);
        update = own(new Uint8Array([0, 0]));
      }
      if (remaining?.continuation && remaining.command.kind === 'text') {
        const { target, action } = remaining.command;
        if (target.kind === 'card' && action.name === 'insert') {
          const selection = selections.get(targetKey(target));
          if (!selection) throw Error('Missing continuation selection');
          preparedSuffix.set(state, { kind: 'text', target, action, selection });
        }
      }
      scope?.ownState(state);
      owned = true;
      if (selectionHistory && scope) {
        transitions.set(state, { update, textOnly });
        // Unknown/structural transitions rescan later. A conservative negative text fact may persist.
        if (textOnly) stable.set(state.history, true);
        else if (textCommand && stable.get(basis.history) === false)
          stable.set(state.history, false);
      }
      return {
        state,
        update,
        ...(remaining ? { remaining: own(encode(remaining)) } : {}),
        ...(options.captureSources
          ? {
              sources: (sources.length || options.suppressEmptySources
                ? sources
                : [{ actor: identity.id, kind: 'human' as const, bytes: new Uint8Array([0, 0]) }]
              ).map((s) => ({ ...s, bytes: own(s.bytes.slice()) })),
            }
          : {}),
      };
    } catch (error) {
      if (!scope || !owned) dispose(state);
      if (!scope) for (const bytes of allocated) bytes.fill(0);
      throw error;
    } finally {
      doc.off('afterTransaction', changed);
      doc.off('update', capture);
      history.off('stack-item-added', captureItem);
      history.off('stack-item-updated', captureItem);
      history.off('stack-item-popped', capturePopped);
      for (const b of updates) b.fill(0);
    }
  };
  const accept = (state: PreparedWorkspaceState, revision: number) => {
    const previous = accepted;
    accepted = state;
    verifiedRevision = adoptedRevision = revision;
    const transition = transitions.get(state);
    transitions.delete(state);
    let retired: PreparedWorkspaceState | undefined;
    if (selectionHistory && previous && transferred.has(previous) && transition?.textOnly) {
      spare = {
        state: previous,
        basis: state as State,
        update: transition.update.slice(),
        ...watchRetired(previous),
      };
      retired = previous;
    } else dispose(previous);
    transferred.add(state);
    recordOutcome(state);
    return retired;
  };
  // Full equality establishes the basis. Text promotion extends it with the same update on
  // both private documents. All other transitions continue to establish full equality anew.
  const cardPlanner =
    preparation === 'account-text' && options.suppressEmptySources
      ? createCardPlanner()
      : undefined;
  let directRevision = -1;
  let projectionTransactions = 0,
    verifiedTransactions = 0;
  let auditProjection: (() => void) | undefined;
  const projectionChanged = () => {
    projectionTransactions++;
  };
  const watchProjection = (history: YUndoManager) =>
    history.doc.on('beforeTransaction', projectionChanged);
  const prepareText: import('./accountTextPreparation').AccountTextPreparation['prepare'] = (
    input,
    head,
  ) => {
    if (!accepted || verifiedRevision !== head.revision || !commands.eligible(accepted.history))
      return undefined;
    if (projectionTransactions !== verifiedTransactions)
      throw Error('Verified text projection changed outside admission');
    const intent = JSON.parse(
      new TextDecoder('utf-8', { fatal: true }).decode(input),
    ) as WorkspaceIntent;
    const command = intent.command;
    if (command.kind !== 'text' && command.kind !== 'compose') return undefined;
    let clean = stable.get(accepted.history);
    if (clean === undefined) {
      clean = isTextBufferBasis(accepted.history.doc, true);
      stable.set(accepted.history, clean);
    }
    if (!clean) return undefined;
    if (
      cardPlanner &&
      command.kind === 'compose' &&
      utf8Length(command.text) <= COMPOSE_WHOLE_BYTES &&
      wellFormedText(command.text)
    ) {
      const basis = accepted,
        transactions = projectionTransactions,
        history = basis.history;
      return cardPlanner.prepare(
        history.doc,
        head.revision,
        head.writer,
        head.clock,
        {
          author: identity.id,
          origin: human,
          systemOrigin: system,
          today: today(),
        },
        command,
        (frames, value, revision) => {
          if (
            accepted !== basis ||
            projectionTransactions !== transactions ||
            verifiedRevision !== head.revision
          )
            throw Error('Verified compose basis changed before promotion');
          history.stopCapturing();
          history.doc.clientID = head.writer;
          for (const frame of frames) {
            const origin = frame.kind === 'human' ? human : system;
            history.doc.transact(() => applyUpdate(history.doc, frame.bytes, origin), origin);
            if (frame.kind === 'human') {
              const item = history.undoStack.at(-1);
              if (!item) throw Error('Compose promotion lost its undo item');
              item.meta.set('before', selectionHistory!.capture(history, basis.selections));
              item.meta.set('after', selectionHistory!.capture(history, basis.selections));
            }
          }
          history.stopCapturing();
          // This transition only adds the validated plain card fields or reconciles existing memberships.

          basis.group = intent.group;
          basis.value = value;
          outcomes.set(intent.group, value);
          directRevision = verifiedRevision = revision;
          verifiedTransactions = projectionTransactions;
        },
      );
    }
    if (command.kind !== 'text') return undefined;
    if (!editableTarget(accepted.history.doc, command.target, today())) return undefined;
    const plan = planWorkspaceText(accepted.history.doc, command, accepted.selections);
    if (!plan.transaction || plan.rest || plan.transaction.changes.empty) return undefined;
    const edits: { from: number; to: number; insert: string }[] = [];
    plan.transaction.changes.iterChanges((from, to, _a, _b, insert) =>
      edits.push({ from, to, insert: insert.toString() }),
    );
    if (edits.length !== 1) return undefined;
    const edit = edits[0]!;
    const update = preparePlainTextUpdate(
      plan.text,
      head.writer,
      head.clock,
      edit.from,
      edit.to,
      edit.insert,
    );
    // A change too large for one update takes the general path, which refuses it.
    if (!update || update.length > MAX_JOURNAL_UPDATE) return undefined;
    countLedgerWork('directTextPreparations');
    const basis = accepted,
      transactions = projectionTransactions;
    const selection = plan.transaction.newSelection.toJSON();
    const expectedText = plan.transaction.newDoc.toString();
    return {
      update,
      sources: [{ actor: identity.id, kind: 'human', bytes: update }],
      accept(bytes: Bytes, revision: number) {
        if (
          closed ||
          accepted !== basis ||
          verifiedRevision !== head.revision ||
          revision !== head.revision + 1 ||
          projectionTransactions !== transactions ||
          bytes.length !== update.length ||
          bytes.some((v, i) => v !== update[i])
        )
          throw Error('Direct text basis changed before promotion');
        const history = basis.history,
          doc = history.doc;
        let item: (typeof history.undoStack)[number] | undefined;
        const capture = (e: { origin: unknown; stackItem: (typeof history.undoStack)[number] }) => {
          if (e.origin === human) item = e.stackItem;
        };
        history.on('stack-item-added', capture);
        history.on('stack-item-updated', capture);
        try {
          if (intent.group !== basis.group) history.stopCapturing();
          doc.clientID = head.writer;
          // Keep the enclosing transaction local: UndoManager tracks human changes and Yjs
          // must not rotate the writer as though it had received a colliding remote update.
          doc.transact(() => applyUpdate(doc, bytes, human), human);
          if (
            doc.store.pendingStructs ||
            doc.store.pendingDs ||
            Y.getState(doc.store, head.writer) !== head.clock + edit.insert.length ||
            plan.text.toString() !== expectedText
          )
            throw Error('Text update did not produce its prepared result');
          const before = basis.selections;
          const selections = new Map(before);
          selections.set(plan.key, relativeSelection(plan.text, selection));
          if (!item) throw Error('Text promotion did not record human undo');
          if (!item.meta.has('before'))
            item.meta.set('before', selectionHistory!.capture(history, before));
          item.meta.set('after', selectionHistory!.capture(history, selections));
          basis.selections = selections;
          basis.group = intent.group;
          // A later slice of a split command reports the business result of its first slice.
          basis.value =
            intent.continuation && command.target.kind === 'card'
              ? { id: command.target.id }
              : true;
          outcomes.set(intent.group, basis.value);
          directRevision = verifiedRevision = revision;
          verifiedTransactions = projectionTransactions;
        } finally {
          history.off('stack-item-added', capture);
          history.off('stack-item-updated', capture);
        }
      },
    };
  };
  let session: AdmissionSession;
  try {
    session = await open({
      validateReceive: options.validateReceive,
      ...(preparation === 'account-text'
        ? { [accountTextPreparation]: { prepare: prepareText } }
        : {}),
      ...(localHandoff
        ? ({
            [localWorkspacePreparation]: {
              verifiedRevision: () => verifiedRevision,
              command: (context, input, scope) => prepareWorkspace(input, context.writer, scope),
              accept,
              fail: (cause) => {
                failure = cause;
              },
            },
          } satisfies Partial<AdmissionOptions>)
        : {}),
      prepare(draft, input) {
        dispose(pending);
        pending = undefined;
        const result = prepareWorkspace(input, draft.clientID);
        try {
          applyUpdate(draft, result.update);
          pending = result.state;
          return result.remaining || options.captureSources
            ? {
                ...(result.remaining ? { remaining: result.remaining } : {}),
                ...(result.sources ? { sources: result.sources } : {}),
              }
            : undefined;
        } catch (error) {
          dispose(result.state);
          result.remaining?.fill(0);
          for (const source of result.sources ?? []) source.bytes.fill(0);
          throw error;
        } finally {
          result.update.fill(0);
        }
      },
    });
  } catch (error) {
    selectionHistory?.close();
    throw error;
  }
  const live = () => {
    if (failure) throw failure;
    if (closed || !['active', 'blocked'].includes(session.status.state))
      throw Error('Workspace admission is closed.');
    if (session.status.pressure?.code === 'repair-required')
      throw Error('Workspace repair is required.');
  };
  const emit = () => {
    for (const listener of [...listeners]) {
      try {
        listener();
      } catch {
        /* observer owned */
      }
    }
  };
  let closing: Promise<void> | undefined,
    repairQueued = false;
  const teardown = () => {
    resetSpare();
    cardPlanner?.clear();
    archiveProjection.clear();
    dispose(pending);
    dispose(accepted);
    pending = accepted = undefined;
    selectionHistory?.close();
    outcomes.clear();
    savedSuffix.clear();
    listeners.clear();
    senders.clear();
  };
  const close = (): Promise<void> => {
    if (closing) return closing;
    let resolve!: () => void, reject!: (e: unknown) => void;
    closing = new Promise<void>((yes, no) => {
      resolve = yes;
      reject = no;
    });
    let auditFailure: unknown;
    if (
      preparation === 'account-text' &&
      !failure &&
      ['active', 'blocked'].includes(session.status.state)
    ) {
      try {
        auditProjection?.();
      } catch (error) {
        auditFailure = failure = error;
      }
    }
    closed = true;
    emit();
    void session.close().then(
      () => {
        teardown();
        if (auditFailure) reject(auditFailure);
        else resolve();
      },
      (e) => {
        teardown();
        reject(e);
      },
    );
    return closing;
  };
  const submit = (
    command: WorkspaceIntent['command'],
    split?: WorkspaceIntent['split'],
    masterMove?: WorkspaceIntent['masterMove'],
    retrySuffix?: ComposeSuffix,
  ): WorkspaceTicket => {
    live();
    if (command.kind === 'compose' && command.text.length > MAX_ACTION_TEXT_UNITS)
      throw new ActionTooLarge(OVER_TEXT_CEILING_MESSAGE);
    const group = ++nextGroup,
      bytes = encode({
        command,
        group,
        ...(retrySuffix ? { continuation: true } : {}),
        ...(split ? { split } : {}),
        ...(masterMove ? { masterMove } : {}),
      });
    try {
      // An input that cannot fit the queue's reservation even when the queue is empty is refused
      // here with its own sentence, rather than as a full queue.
      if (bytes.length * 2 + MAX_JOURNAL_UPDATE > MAX_PENDING_BYTES) throw new ActionTooLarge();
      const ticket = session.submit(bytes);
      const completed = ticket.accepted
        .then((receipt) => {
          const value = outcomes.has(group) ? outcomes.get(group)! : false;
          if (
            (!value || value === TOO_LARGE_FOR_ONE_ACTION) &&
            (savedSuffix.has(group) || retrySuffix)
          )
            throw Error('Compose continuation was refused');
          return { ...receipt, value };
        })
        .catch((cause) => {
          const suffix = savedSuffix.get(group) ?? retrySuffix;
          if (!suffix || closed || failure) throw cause;
          throw new UnfinishedCard(suffix.action.text, () =>
            submit(suffix, undefined, undefined, suffix),
          );
        })
        .finally(() => {
          savedSuffix.delete(group);
          outcomes.delete(group);
        });
      void completed.catch(() => {});
      return Object.freeze({
        id: ticket.id,
        accepted: completed,
        ...(command.kind === 'compose' && command.text.length * 3 > COMPOSE_WHOLE_BYTES
          ? { savedCardId: () => savedSuffix.get(group)?.target.id }
          : {}),
      });
    } finally {
      bytes.fill(0);
    }
  };
  try {
    const doc = session.fork();
    try {
      checkWorkspaceSchema(doc);
      accepted = {
        history: selectionHistory ? selectionHistory.create(doc, human) : workspaceUndo(doc, human),
        selections: new Map(),
        group: 0,
        value: false,
      };
    } catch (error) {
      doc.destroy();
      throw error;
    }
    const verifyProjection = () => {
      countLedgerWork('projectionChecks');
      if (!session.matches(accepted!.history.doc))
        throw new AdmissionError(
          'projection-mismatch',
          'Workspace projection differs from accepted canonical state.',
        );
    };
    auditProjection = verifyProjection;
    watchProjection(accepted.history);
    verifyProjection();
    verifiedTransactions = projectionTransactions;
    verifiedRevision = session.status.revision;
    session.subscribe((event) => {
      try {
        live();
        if (localHandoff && adoptedRevision === event.revision && event.source !== 'local')
          throw new AdmissionError(
            'projection-mismatch',
            'Prepared Local publication has the wrong source.',
          );
        const direct = event.source === 'local' && directRevision === event.revision;
        if (direct) {
          if (verifiedRevision !== event.revision)
            throw Error('Unverified direct text publication');
        } else if (event.source === 'local' && localHandoff) {
          if (adoptedRevision !== event.revision || verifiedRevision !== event.revision)
            throw new AdmissionError(
              'projection-mismatch',
              'Local publication has no matching verified adoption.',
            );
        } else if (event.source === 'local') {
          if (!pending) throw Error('Accepted workspace command has no prepared history.');
          const previous = accepted;
          accepted = pending;
          watchProjection(accepted.history);
          pending = undefined;
          dispose(previous);
          recordOutcome(accepted);
        } else {
          // Invalidate before apply and publication: a subscriber may submit input before
          // the queued membership repair runs, including when dependencies become visible.
          resetSpare();
          stable.delete(accepted!.history);
          commands.invalidate(accepted!.history);
          applyUpdate(accepted!.history.doc, event.update, 'received');
        }
        // The owned page is already durable and its original frames have been authenticated.
        // Apply all of them in order (including pending information), then compare and expose
        // the completed page once. Nothing may expose the intermediate projection here.
        cardPlanner?.advance(event.update, event.revision);
        if (event.publicationComplete === false) {
          if (event.source !== 'remote') throw Error('Only owned receive may defer publication');
          return;
        }
        // Check the complete accepted transition/page, including pending dependencies, before exposure.
        if (!direct && (!localHandoff || event.source === 'remote')) verifyProjection();
        verifiedRevision = event.revision;
        verifiedTransactions = projectionTransactions;
        emit();
        if (
          event.source === 'local' &&
          !(
            options.suppressEmptySources &&
            event.update.length === 2 &&
            event.update[0] === 0 &&
            event.update[1] === 0
          )
        )
          for (const send of [...senders]) {
            try {
              live();
              send(event.update.slice());
            } catch {
              /* sender owns retransmission */
            }
          }
        if (
          event.source === 'remote' &&
          !repairQueued &&
          cardMembershipIssues(accepted!.history.doc).length
        ) {
          repairQueued = true;
          queueMicrotask(() => {
            try {
              if (!closed)
                void submit({ kind: 'repair' })
                  .accepted.finally(() => {
                    repairQueued = false;
                  })
                  .catch(() => {});
            } catch (error) {
              repairQueued = false;
              failure = error;
              void close().catch(() => {});
            }
          });
        }
      } catch (error) {
        failure = error;
        void close().catch(() => {});
      }
    });
    session.beforeRelease?.(teardown);
    session.onStatus((status) => {
      if (
        !['active', 'blocked'].includes(status.state) ||
        status.pressure?.code === 'repair-required'
      )
        emit();
      if (['closed', 'failed'].includes(status.state)) teardown();
    });
    const initialization = submit({ kind: 'initialize' });
    // A blocked initialization rejects this barrier instead of leaving an inaccessible pending ticket.
    await session.whenDurable();
    await initialization.accepted;
    live();
    if (cardPlanner) {
      const clean = isTextBufferBasis(accepted.history.doc, true);
      stable.set(accepted.history, clean);
      if (clean) cardPlanner.seed(accepted.history.doc, verifiedRevision);
    }
  } catch (error) {
    await close();
    // A projection listener can close the session during admitted initialization. Preserve its
    // specific failure instead of reclassifying the subsequent rejected barrier as cancellation.
    throw failure ?? error;
  }
  const read = (): WorkspaceSnapshot => {
    live();
    const history = accepted!.history,
      doc = history.doc;
    return workspaceSnapshot(
      doc,
      identity,
      deviceLabelId,
      archiveProjection,
      history.undoStack.length,
      history.redoStack.length,
    );
  };
  const api: AdmittedWorkspace = {
    get status() {
      return session.status;
    },
    read,
    command(command) {
      live();
      const captured = structuredClone(command);
      if (captured.kind === 'move-from-master') {
        const master = accepted!.history.doc.getText('master');
        const lines = master.toString().split('\n');
        let offset = 0;
        const starts = lines.map((line) => {
          const start = offset;
          offset += line.length + 1;
          return start;
        });
        const selected = [...captured.lines].sort((a, b) => a.line - b.line);
        if (
          selected.length === 0 ||
          new Set(selected.map(({ line }) => line)).size !== selected.length ||
          selected.some(
            ({ line, text }) => !Number.isInteger(line) || line < 0 || lines[line] !== text,
          )
        )
          throw Error('The selected Goals lines changed. Select them again.');
        const anchors = relativeSelection(master, {
          ranges: selected.map(({ line, text }) => ({
            anchor: starts[line]!,
            head: starts[line]! + text.length,
          })),
          main: 0,
        });
        return submit({ ...captured, lines: selected }, undefined, anchors);
      }
      if (captured.kind === 'split') {
        const text = targetText(accepted!.history.doc, { kind: 'card', id: captured.id });
        const range = relativeSelection(
          text,
          EditorSelection.single(captured.at, captured.tailFrom ?? captured.at).toJSON(),
        ).ranges[0]!;
        return submit(captured, { at: range.anchor, tail: range.head });
      }
      return submit(captured);
    },
    receive: (bytes) => {
      live();
      return session.receive(bytes);
    },
    snapshot: () => {
      live();
      return session.snapshot();
    },
    subscribe: (listener) => {
      live();
      listeners.add(listener);
      return () => {
        listeners.delete(listener);
      };
    },
    outgoing: (listener) => {
      live();
      senders.add(listener);
      return () => {
        senders.delete(listener);
      };
    },
    onStatus: session.onStatus,
    whenDurable: session.whenDurable,
    retry: session.retry,
    discardPending: () => {
      session.discardPending();
      dispose(pending);
      pending = undefined;
    },
    exportEntries: () => {
      live();
      const doc = accepted!.history.doc;
      return exportEntries(doc, doc.getText('master').toString());
    },
    exportArchive: () => {
      live();
      const doc = accepted!.history.doc;
      return new Uint8Array(exportArchive(doc, doc.getText('master').toString()));
    },
    close,
    text(target) {
      const captured = structuredClone(target);
      return Object.freeze({
        get status() {
          return session.status;
        },
        read: () => {
          live();
          const doc = accepted!.history.doc,
            text = targetText(doc, captured);
          let selection: TextSelection;
          try {
            selection = resolveSelection(
              doc,
              text,
              accepted!.selections.get(targetKey(captured)),
            ).toJSON();
          } catch {
            selection = EditorSelection.single(0).toJSON();
          }
          return {
            text: text.toString(),
            selection,
            undo: accepted!.history.undoStack.length,
            redo: accepted!.history.redoStack.length,
            editable: editableTarget(doc, captured, today()),
          };
        },
        input(action: TextAction, selection?: TextSelection) {
          live();
          if (action.name === 'undo' || action.name === 'redo')
            return submit({ kind: action.name });
          const doc = accepted!.history.doc;
          if (!editableTarget(doc, captured, today()))
            throw Error('This card is frozen or no longer editable.');
          if (action.name === 'insert' && action.text.length > MAX_ACTION_TEXT_UNITS)
            throw new ActionTooLarge(OVER_TEXT_CEILING_MESSAGE);
          return submit({
            kind: 'text',
            target: captured,
            action: structuredClone(action),
            ...(selection
              ? { selection: relativeSelection(targetText(doc, captured), selection) }
              : {}),
          });
        },
        subscribe: api.subscribe,
        onStatus: api.onStatus,
        retry: api.retry,
        discardPending: api.discardPending,
      });
    },
  };
  return Object.freeze(api);
};
