import type { HistorySharingRequest } from './historyLedgerSharing.ts';
import type { DeliveryVerification } from './deliveryVerification.ts';
import { sameDecisionRows } from './historyMutationPrefix.ts';
import { LedgerIntegrityError } from './publisherTips.ts';
import {
  isPrunedCheckpoint,
  verifyPrunedCheckpoint,
  preparePrunedCheckpoint,
} from './prunedCheckpoint.ts';
import { preparePrunedDecision, isPrunedDecision, verifyPrunedDecision } from './prunedDecision.ts';
import { historySources } from './historySources.ts';
/** Durable proposal/admission and explicit covered-ciphertext pruning; decision ledgers remain complete. */
import type { DatabaseSync } from 'node:sqlite';
import { same } from '../account-protocol/admission.ts';
import {
  EMPTY_HISTORY_CHECKPOINT,
  HISTORY_CHECKPOINT_LIMIT,
  HISTORY_ADMISSION_LIMIT,
  HISTORY_HEAD_LIMIT,
  HISTORY_INSTALL_LIMIT,
  historyInstallBytes,
  historyCheckpointHash,
  verifyHistoryCheckpoint,
  verifyHistoryCheckpointParent,
  verifyHistoryCheckpointAdmission,
  type HistoryCheckpoint,
  type HistoryCheckpointAdmission,
} from '../account-protocol/historyCheckpoint.ts';
import {
  parseHistoryExchange,
  verifyHistoryExchange,
  historyExchangeHash,
  checkHistoryExchangeLifetime,
  parseHistoryCatalog,
  verifyHistoryCatalog,
  type HistoryExchange,
  type HistoryCatalog,
  type HistoryCheckpointPage,
} from '../account-protocol/historyExchange.ts';
import { membershipState } from '../account-protocol/membership.ts';
import {
  type AdmissionHistory,
  historyMembershipAt,
} from '../account-protocol/admissionHistory.ts';
import { decodePositionResponse } from '../account-protocol/positionDecision.ts';
import {
  read,
  unchanged,
  verifiedCensus,
  verifiedHistoryReadCensus,
  createHistoryMutationCensus,
  verifyServed,
  snapshot,
  snapshotBytes,
  selectPublisher,
  census,
  verifyCurrentWorkspaceAuthorityWithHistory,
  reuseWorkspaceAuthorityHistory,
  type DeliveryIssuer,
  type DeliveryHook,
  type Snapshot,
  type DeliveryAuthority,
  type DecisionRow,
  type LedgerCensus,
  type CompleteLedgerCensus,
} from './delivery.ts';
import { membershipEnabled } from './membershipStore.ts';
import { rethrowAuthorization } from './authorization.ts';

export const HISTORY_CHECKPOINT_SCHEMA = `
 CREATE TABLE history_checkpoint_records (
  workspace_id TEXT NOT NULL, hash TEXT NOT NULL, sequence INTEGER NOT NULL CHECK(sequence>0),
  checkpoint TEXT NOT NULL, admission TEXT,
  PRIMARY KEY(workspace_id,hash), UNIQUE(workspace_id,sequence));
 CREATE UNIQUE INDEX history_checkpoint_pending ON history_checkpoint_records(workspace_id) WHERE admission IS NULL;
 CREATE TABLE history_checkpoint_catalog (workspace_id TEXT PRIMARY KEY, value TEXT NOT NULL);
 CREATE TABLE history_checkpoint_discards (
  workspace_id TEXT NOT NULL, hash TEXT NOT NULL, credential_id TEXT NOT NULL, request TEXT NOT NULL,
  PRIMARY KEY(workspace_id,hash,credential_id));`;
export interface HistoryCheckpointIssuer extends DeliveryIssuer {
  pruneSign(bytes: Uint8Array): Promise<string>;
  catalog(value: HistoryCatalog): Promise<HistoryCatalog>;
  historyPage(value: HistoryCheckpointPage): Promise<HistoryCheckpointPage>;
}
interface RecordRow {
  workspace_id: string;
  hash: string;
  sequence: number;
  checkpoint: string;
  admission: string | null;
}
const no = (refusal: string) => ({ ok: false as const, refusal });
// The service cannot open a snapshot, but its ciphertext length bounds what a device must install.
// Devices refuse an installation past HISTORY_INSTALL_LIMIT, so such a snapshot must never become
// pending, admitted, or the latest one a prune relies on (phase 544).
const uninstallable = (c: HistoryCheckpoint) => historyInstallBytes(c) > HISTORY_INSTALL_LIMIT;
const zero = EMPTY_HISTORY_CHECKPOINT;
// A later read can observe a legitimate append while the initial snapshot is being verified.
// Discard that attempt and reverify a fresh snapshot within the existing bounded retry loop.
class HistorySnapshotChanged extends Error {}
// Publish, admit, discard and prune commit across uploads that landed after their capture only by
// proving them (phase 570, `appendView` below). One attempt proves at most this many times, and
// after its last proof it compares once more, so it opens its write transaction at most one time
// more than this (phase 572). Each proof covers only what landed while the last one ran.
const APPEND_PROOFS = 8;
// A legal first record always makes progress, even when it alone exceeds the input budget.
const PRUNE_SLICE_MAX_ROWS = 2048;
const PRUNE_SLICE_MAX_BYTES = 4 * 1024 * 1024;
const PRUNE_SLICE_PREPARE_MS = 3500;

const historyMutationCensus = createHistoryMutationCensus();
const witnessOf = (s: Snapshot) =>
  (s.publisher ? s.publisherWitness : s.promotion.delivery_witness) ?? null;
/** Everything a stream's capture holds except its rows and the two live ledger witnesses. */
const headerBytes = (s: Snapshot) =>
  snapshotBytes({
    ...s,
    rows: [],
    publisherWitness: null,
    promotion: { ...s.promotion, delivery_witness: null },
  });
const byPublisher = (a: Snapshot, b: Snapshot) =>
  a.publisher! < b.publisher! ? -1 : a.publisher! > b.publisher! ? 1 : 0;
/** Resolve historical eligibility from the same verified chain, never a producer-supplied key. */
function memberships(auth: DeliveryAuthority, history: AdmissionHistory) {
  if (history.current.tip !== auth.a.tip || history.current.head !== auth.a.head)
    throw Error('History checkpoint membership changed');
  // Lookup accepts only the protocol's private verified identity; no request or commit authority.
  return new Map(history.authorities.map((a) => [a.tip, historyMembershipAt(history, a.tip)]));
}
function record(db: DatabaseSync, workspace: string, hash: string): RecordRow | null {
  if (hash === zero) return null;
  const n = db
    .prepare(
      'SELECT length(CAST(checkpoint AS BLOB))+coalesce(length(CAST(admission AS BLOB)),0) AS n FROM history_checkpoint_records WHERE workspace_id=? AND hash=?',
    )
    .get(workspace, hash);
  if (n && Number(n.n) > HISTORY_CHECKPOINT_LIMIT + HISTORY_ADMISSION_LIMIT)
    throw Error('Retained history checkpoint too large');
  return (
    (db
      .prepare('SELECT * FROM history_checkpoint_records WHERE workspace_id=? AND hash=?')
      .get(workspace, hash) as unknown as RecordRow) ?? null
  );
}
export async function exchangeHistoryCheckpoint(
  db: DatabaseSync,
  input: unknown,
  issuer: HistoryCheckpointIssuer,
  now: () => number,
  hook: DeliveryHook,
  reuse?: DeliveryVerification,
) {
  if (!membershipEnabled(db)) return no('unavailable');
  let r;
  try {
    r = parseHistoryExchange(input);
  } catch {
    return no('malformed');
  }
  const role =
    r.action === 'prune-step'
      ? 'prune-step'
      : r.action === 'read' && r.payload === 'latest'
        ? 'latest'
        : undefined;
  if (!role || !reuse?.tips || reuse.historySharing.closed)
    return exchangeParsed(db, r, issuer, now, hook, reuse);
  if (!(await reuse.historySharing.enter(r.workspaceId, role, r.expiresAt - now())))
    return no('unavailable');
  try {
    if (r.expiresAt <= now()) return no('unavailable');
    return await exchangeParsed(db, r, issuer, now, hook, reuse, {
      role,
      remaining: () => r.expiresAt - now(),
    });
  } finally {
    reuse.historySharing.leave(r.workspaceId, role);
  }
}

async function exchangeParsed(
  db: DatabaseSync,
  r: HistoryExchange,
  issuer: HistoryCheckpointIssuer,
  now: () => number,
  hook: DeliveryHook,
  reuse?: DeliveryVerification,
  sharing?: HistorySharingRequest,
) {
  const requestedHash =
    r.action === 'publish'
      ? await historyCheckpointHash(r.payload)
      : r.action === 'admit'
        ? (r.payload as HistoryCheckpointAdmission).checkpointHash
        : r.action === 'discard'
          ? (r.payload as string)
          : null;
  const fast =
    r.action === 'read' || r.action === 'source' || r.action === 'retained' ? reuse : undefined;
  // Only these four may commit across a proved append (phase 570). Reads keep the exact comparison.
  const mutation =
    r.action === 'publish' ||
    r.action === 'admit' ||
    r.action === 'discard' ||
    r.action === 'prune' ||
    r.action === 'prune-step';
  // Publish, admit and discard write only history tables, which no verified tip or authority proof
  // reads, so they retire nothing. A prune replaces old wire bytes of the account it prunes under
  // the same authority. Retire the account's tips unless an owned slice proves its exact rewrite.
  let pruning: string | undefined;
  const catalogRead = r.action === 'read' && r.payload === 'catalog';
  const capture = (authorityOnly = false) => {
    // Catalog authorization owns no publisher-history evidence yet. Capture and verify
    // those live histories only after the expensive immutable authority verification.
    const original = authorityOnly
      ? snapshot(db, r.workspaceId, undefined, Number.MAX_SAFE_INTEGER)
      : fast?.tips
        ? fast.tips.capture(r.workspaceId)
        : snapshot(db, r.workspaceId);
    if (!original) return null;
    const publishers = db
      .prepare(
        'SELECT credential_id FROM publisher_witnesses WHERE account_id=? UNION SELECT credential_id FROM publisher_decisions WHERE account_id=? LIMIT ?',
      )
      .all(original.account.id, original.account.id, HISTORY_HEAD_LIMIT + 1);
    if (publishers.length > HISTORY_HEAD_LIMIT) throw Error('Too many history publishers');
    const streams = (authorityOnly ? [] : publishers).map(
      (v) =>
        (fast?.tips
          ? fast.tips.capture(r.workspaceId, String(v.credential_id))
          : snapshot(db, r.workspaceId, String(v.credential_id)))!,
    );
    const raw = db
      .prepare('SELECT value FROM history_checkpoint_catalog WHERE workspace_id=?')
      .get(r.workspaceId)?.value;
    const catalog = raw ? parseHistoryCatalog(JSON.parse(String(raw))) : null;
    if (
      !catalog &&
      db
        .prepare('SELECT 1 FROM history_checkpoint_records WHERE workspace_id=? LIMIT 1')
        .get(r.workspaceId)
    )
      throw Error('Missing history catalog');
    const hashes = [
      ...new Set(
        [
          catalog?.latest,
          catalog?.previous,
          catalog?.pending,
          requestedHash,
          ...((r.action === 'prune' || r.action === 'prune-step') && catalog
            ? db
                .prepare(
                  'SELECT hash FROM history_checkpoint_records WHERE workspace_id=? AND sequence<? AND admission IS NOT NULL',
                )
                .all(r.workspaceId, catalog.sequence - 1)
                .map((row) => String(row.hash))
            : []),
        ].filter((v): v is string => Boolean(v) && v !== zero),
      ),
    ];
    // Phase 889. A prune replaces a stream's oldest uploads, in order. The first one still whole
    // therefore says how far it went. Read in the same transaction as everything else, and compared
    // again before the answer is signed.
    const whole = (table: string, publisher: string[]) =>
      db
        .prepare(
          `SELECT position AS n FROM ${table} WHERE account_id=?` +
            (publisher.length ? ' AND credential_id=?' : '') +
            " AND kind='accepted' AND substr(submission,1,1)<>X'7B' ORDER BY position LIMIT 1",
        )
        .get(original.account.id, ...publisher)?.n;
    return {
      original,
      streams,
      ...(r.action === 'retained'
        ? {
            whole: Object.fromEntries([
              ['', whole('delivery_decisions', []) ?? null],
              ...publishers.map(({ credential_id: id }) => [
                String(id),
                whole('publisher_decisions', [String(id)]) ?? null,
              ]),
            ]) as Record<string, number | null>,
          }
        : {}),
      handoffs: historySources(
        db,
        r.workspaceId,
        original,
        r.action === 'source' ? (r.payload as string) : undefined,
      ),
      catalog,
      discard: requestedHash
        ? (db
            .prepare(
              'SELECT * FROM history_checkpoint_discards WHERE workspace_id=? AND hash=? AND credential_id=?',
            )
            .get(r.workspaceId, requestedHash, r.credentialId) ?? null)
        : null,
      records: hashes.map((hash) => ({ hash, row: record(db, r.workspaceId, hash) })),
    };
  };
  const captureBytes = (c: ReturnType<typeof capture>) =>
    c
      ? JSON.stringify({
          ...c,
          original: snapshotBytes(fast?.tips ? { ...c.original, rows: [] } : c.original),
          streams: c.streams.map((s) => snapshotBytes(fast?.tips ? { ...s, rows: [] } : s)),
        })
      : 'null';
  type Capture = NonNullable<ReturnType<typeof capture>>;
  /**
   * Phase 570, publish, admit, discard and prune only. These were decided on `before`. A delivery
   * decision committed since then appends rows to one publisher's ledger and moves that ledger's
   * witness, in one transaction (`decideSubmission`), and nothing the work was decided on. So an
   * attempt may commit across such an append, but only a proved one (the loop that uses this view
   * is in the attempt, after `after-verify`):
   *
   * - Each ledger it verified completely, from its first row to its end (`ledgers`), may have grown.
   *   The rows past that end are checked by continuing that complete census
   *   (`verifiedCensus(..., from)`, which accepts nothing else) under the same publisher authority
   *   object, through their last row, against the witness read with them. This runs outside the
   *   write transaction. A failure is thrown, as the next attempt's full census would throw it.
   * - Inside the write transaction, the complete capture must then be exactly `before` plus the
   *   proved rows and their witnesses: the authority header, the publishers by identity, every
   *   earlier row in order, every unchanged witness, the catalog, retained records, the discard row
   *   and the source inventory. Streams are compared by publisher, never by query position.
   * - Rows that land while a suffix is being proved are proved in a further round, at most
   *   APPEND_PROOFS proofs in all, then compared once more. Anything else (a new publisher stream, a
   *   changed header, earlier row or witness, growth of a ledger it did not verify, rows found after
   *   the last proof) rolls back and starts over.
   *
   * It returns null if two captured streams would share a key. No capture can produce that (the
   * publishers are distinct, and `snapshot` returns the original device's ledger, with no
   * `publisher`, for its credential); the caller then uses the exact comparison (phase 572).
   */
  const appendView = (
    before: Capture,
    ledgers: ReadonlyMap<string, LedgerCensus>,
    authorities: ReadonlyMap<string, DeliveryAuthority>,
    original: string,
  ) => {
    const streams = new Map<string, Snapshot>([
      [original, before.original],
      ...before.streams.map((s) => [s.publisher!, s] as const),
    ]);
    if (streams.size !== before.streams.length + 1) return null;
    const joined = JSON.stringify(before.streams.map((s) => s.publisher!).sort());
    const proved = new Map<
      string,
      {
        authority: DeliveryAuthority;
        ledger: CompleteLedgerCensus;
        rows: DecisionRow[];
        witness: string | null;
      }
    >();
    for (const [id, s] of streams) {
      const ledger = ledgers.get(id)?.complete,
        authority = authorities.get(id);
      if (ledger && authority && ledger.count === s.rows.length)
        proved.set(id, { authority, ledger, rows: [], witness: witnessOf(s) });
    }
    return {
      /** In the write transaction: each stream past what is proved, or null if anything but an
       * append to a proved ledger changed. The complete comparison follows when nothing was added. */
      look() {
        const publishers = db
          .prepare(
            'SELECT credential_id FROM publisher_witnesses WHERE account_id=? UNION SELECT credential_id FROM publisher_decisions WHERE account_id=? LIMIT ?',
          )
          .all(before.original.account.id, before.original.account.id, HISTORY_HEAD_LIMIT + 1)
          .map((v) => String(v.credential_id))
          .sort();
        if (JSON.stringify(publishers) !== joined) return null;
        const seen = new Map<string, Snapshot>();
        for (const [id, s] of streams) {
          const p = proved.get(id);
          const now = snapshot(
            db,
            r.workspaceId,
            id === original ? undefined : id,
            p ? p.ledger.count : s.rows.length,
          );
          if (!now || headerBytes(now) !== headerBytes(s)) return null;
          if (now.rows.length ? !p : witnessOf(now) !== (p ? p.witness : witnessOf(s))) return null;
          seen.set(id, now);
        }
        return seen;
      },
      /** `before` with every proved suffix and witness, streams in publisher order. */
      expected() {
        const witness = proved.has(original)
          ? proved.get(original)!.witness
          : before.original.promotion.delivery_witness;
        const grown = (s: Snapshot, id: string): Snapshot => {
          const p = proved.get(id);
          return {
            ...s,
            promotion: { ...s.promotion, delivery_witness: witness },
            ...(s.publisher ? { publisherWitness: p ? p.witness : s.publisherWitness } : {}),
            rows: p ? [...s.rows, ...p.rows] : s.rows,
          };
        };
        return captureBytes({
          ...before,
          original: grown(before.original, original),
          streams: before.streams.map((s) => grown(s, s.publisher!)).sort(byPublisher),
        });
      },
      /** In the write transaction: the complete capture, streams in publisher order. */
      current() {
        const now = capture();
        return now ? captureBytes({ ...now, streams: [...now.streams].sort(byPublisher) }) : null;
      },
      /** Outside any transaction: prove each stream's new rows from what is already proved. */
      async prove(seen: ReadonlyMap<string, Snapshot>) {
        for (const [id, s] of seen) {
          if (!s.rows.length) continue;
          const p = proved.get(id)!;
          const ledger = (await verifiedCensus(s, p.authority, reuse, p.ledger)).complete;
          proved.set(id, { ...p, ledger, rows: [...p.rows, ...s.rows], witness: witnessOf(s) });
        }
      },
    };
  };
  for (let retry = 0; retry < 4; retry++) {
    try {
      db.exec('BEGIN');
      let before = capture(catalogRead);
      db.exec('ROLLBACK');
      if (!before) return no('unavailable');
      if (r.action === 'prune' || r.action === 'prune-step') pruning = before.original.account.id;
      const { authority: auth, history } = catalogRead
        ? await reuseWorkspaceAuthorityHistory(before.original, issuer, reuse)
        : await verifyCurrentWorkspaceAuthorityWithHistory(before.original, issuer);
      const authorities = memberships(auth, history);
      const membership = authorities.get(auth.a.tip)!,
        p = membershipState(membership);
      await verifyHistoryExchange(r, membership, now());
      if (catalogRead) {
        db.exec('BEGIN');
        const current = capture();
        db.exec('ROLLBACK');
        const authorityBytes = (s: Snapshot) =>
          snapshotBytes({
            ...s,
            rows: [],
            promotion: { ...s.promotion, delivery_witness: null },
          });
        // Only the live witness is outside authority verification. The fresh census
        // below verifies that witness and its complete ledger; all other header inputs
        // must still be exactly those whose authority was just verified.
        if (!current || authorityBytes(current.original) !== authorityBytes(before.original))
          continue;
        before = current;
      }
      if (before.discard) {
        const old = parseHistoryExchange(JSON.parse(String(before.discard.request))),
          at = authorities.get(old.epoch);
        if (
          !at ||
          old.action !== 'discard' ||
          old.payload !== requestedHash ||
          old.workspaceId !== r.workspaceId ||
          old.credentialId !== r.credentialId ||
          before.discard.workspace_id !== old.workspaceId ||
          before.discard.hash !== old.payload ||
          before.discard.credential_id !== old.credentialId
        )
          throw Error('Invalid retained checkpoint cancellation');
        // The signed intent remains evidence after its network lifetime has elapsed.
        await verifyHistoryExchange(old, at, old.expiresAt - 1);
      }
      const rawCatalog = before.catalog;
      const catalog = rawCatalog
        ? await verifyHistoryCatalog(rawCatalog, issuer.pin, p.workspaceId, p.lineageId)
        : {
            v: 1 as const,
            kind: 'history-checkpoint-catalog' as const,
            workspaceId: p.workspaceId,
            lineageId: p.lineageId,
            sequence: 0,
            latest: zero,
            previous: zero,
            pending: zero,
            signature: '00'.repeat(64),
          };
      const rows = new Map(before.records.map((v) => [v.hash, v.row]));
      const retired = new Map<string, Awaited<ReturnType<typeof verifyPrunedCheckpoint>>>();
      const verified = new Map<
        string,
        { checkpoint: HistoryCheckpoint; admission: HistoryCheckpointAdmission | null }
      >();
      const get = async (hash: string, required = true) => {
        if (hash === zero) return null;
        if (verified.has(hash)) return verified.get(hash)!;
        const row = rows.get(hash);
        if (!row) {
          if (required) throw Error('Missing retained history checkpoint');
          return null;
        }
        const raw = JSON.parse(row.checkpoint);
        if (isPrunedCheckpoint(raw)) {
          const receipt = await verifyPrunedCheckpoint(raw, issuer.pin, {
            workspace: p.workspaceId,
            lineage: p.lineageId,
            hash,
            sequence: row.sequence,
            admission: row.admission ? JSON.parse(row.admission) : null,
          });
          if (
            row.workspace_id !== p.workspaceId ||
            row.hash !== hash ||
            receipt.sequence >= catalog.sequence - 1
          )
            throw Error('Required checkpoint was pruned');
          retired.set(hash, receipt);
          if (r.action === 'publish' && requestedHash === hash) {
            const cp = r.payload as HistoryCheckpoint,
              at = authorities.get(cp.manifest.epoch);
            if (
              !at ||
              cp.manifest.sequence !== receipt.sequence ||
              cp.manifest.parent !== receipt.parent ||
              (await historyCheckpointHash(cp)) !== hash
            )
              throw Error('Retried checkpoint changed');
            await verifyHistoryCheckpointAdmission(receipt.admission, cp, at);
            const value = { checkpoint: cp, admission: receipt.admission };
            verified.set(hash, value);
            return value;
          }
          if (required) throw Error('Required checkpoint ciphertext was pruned');
          return null;
        }
        const history = authorities.get(raw.manifest?.epoch);
        if (!history) throw Error('Unknown checkpoint epoch');
        const at = history,
          checkpoint = await verifyHistoryCheckpoint(raw, at);
        if (
          row.workspace_id !== p.workspaceId ||
          row.hash !== hash ||
          row.sequence !== checkpoint.manifest.sequence ||
          hash !== (await historyCheckpointHash(checkpoint))
        )
          throw Error('Retained checkpoint identity changed');
        const admission = row.admission
          ? await verifyHistoryCheckpointAdmission(JSON.parse(row.admission), checkpoint, at)
          : null;
        const value = { checkpoint, admission };
        verified.set(hash, value);
        return value;
      };
      const latest = await get(catalog.latest),
        previous = await get(catalog.previous),
        pending = await get(catalog.pending);
      if (
        (latest &&
          (!latest.admission || latest.checkpoint.manifest.sequence !== catalog.sequence)) ||
        (previous && !previous.admission) ||
        (pending && pending.admission)
      )
        throw Error('History catalog admission changed');
      if (latest && catalog.sequence <= 2)
        await verifyHistoryCheckpointParent(latest.checkpoint, previous?.checkpoint ?? null);
      else if (latest && previous)
        await verifyHistoryCheckpointParent(latest.checkpoint, previous.checkpoint);
      if (pending)
        await verifyHistoryCheckpointParent(pending.checkpoint, latest?.checkpoint ?? null);
      const eligible = [
        ...p.heads,
        ...p.finalized.map((h) => ({
          credentialId: h.credential,
          position: h.position,
          link: h.link,
        })),
      ].sort((a, b) => (a.credentialId < b.credentialId ? -1 : 1));
      if (
        eligible.length > HISTORY_HEAD_LIMIT ||
        before.streams.some((s) => !eligible.some((h) => h.credentialId === s.publisher))
      )
        throw Error('Unknown retained publisher');
      const cutSnapshots: Snapshot[] = [];
      const publisherSnapshots = new Map<string, Snapshot>();
      const ledgers = new Map<string, Awaited<ReturnType<typeof census>>>();
      const ledgerAuthorities = new Map<string, DeliveryAuthority>();
      const currentHeads = [];
      for (const head of eligible) {
        if (p.roster.some((m) => m.id === head.credentialId && m.state === 'pending')) {
          if (before.streams.some((s) => s.publisher === head.credentialId))
            throw Error('Pending publisher has delivery state');
          currentHeads.push({ ...head });
          continue;
        }
        let s =
          head.credentialId === auth.request.candidate.signer
            ? before.original
            : before.streams.find((s) => s.publisher === head.credentialId);
        if (!s && fast?.tips) {
          // A certified device may never have published. Give that empty stream a real count,
          // witness and transaction capture; a fabricated Snapshot has no reusable evidence.
          const empty = read(db, r.workspaceId, head.credentialId, fast);
          const authorityBytes = (value: Snapshot) =>
            snapshotBytes({
              ...value,
              rows: [],
              publisher: undefined,
              publisherWitness: undefined,
            });
          if (!empty || authorityBytes(empty) !== authorityBytes(before.original))
            throw new HistorySnapshotChanged();
          s = empty;
        }
        s ??= {
          ...before.original,
          publisher: head.credentialId,
          publisherWitness: null,
          rows: [],
        };
        publisherSnapshots.set(head.credentialId, s);
        const publisherAuthority = selectPublisher(auth, head.credentialId);
        const ledger =
          r.action === 'publish' ||
          r.action === 'admit' ||
          r.action === 'prune' ||
          r.action === 'prune-step' ||
          sharing
            ? await historyMutationCensus(s, publisherAuthority, reuse, sharing)
            : r.action === 'read'
              ? await verifiedHistoryReadCensus(s, publisherAuthority, reuse)
              : await verifiedCensus(s, publisherAuthority, reuse);
        ledgers.set(head.credentialId, ledger);
        ledgerAuthorities.set(head.credentialId, publisherAuthority);
        currentHeads.push({
          credentialId: head.credentialId,
          position: ledger.through,
          link: ledger.previous,
        });
      }
      const linkAt = async (credentialId: string, position: number) => {
        let accepted = ledgers.get(credentialId)?.accepted.get(position);
        if (fast?.tips) {
          const source = publisherSnapshots.get(credentialId)!;
          const cut = read(db, r.workspaceId, credentialId, fast, {
            after: position - 1,
            limit: 1,
          });
          if (
            !cut ||
            snapshotBytes({ ...cut, rows: [] }) !== snapshotBytes({ ...source, rows: [] })
          )
            throw new HistorySnapshotChanged();
          cutSnapshots.push(cut);
          const rows = await verifyServed(
            cut,
            selectPublisher(auth, credentialId),
            position - 1,
            fast,
          );
          accepted = rows[0] ? new Uint8Array(rows[0].response) : undefined;
        }
        const proof = accepted ? decodePositionResponse(accepted) : null;
        return proof?.kind === 'accepted' ? proof.head.link : undefined;
      };
      const verifyCuts = async (c: HistoryCheckpoint) => {
        for (const h of c.heads)
          if (h.position !== 0 && (await linkAt(h.credentialId, h.position)) !== h.link)
            throw Error('Checkpoint cut is not an accepted prefix');
      };
      // Snapshot claims must pass the ledger fence and fresh cut checks, including compact evidence.
      // Unread old rows in a warm prefix follow the asynchronous audit policy.
      for (const item of verified.values()) await verifyCuts(item.checkpoint);
      if (r.action === 'source' && !before.handoffs.source) return no('source-unavailable');
      let removed: HistoryCheckpointPage['removed'];
      if (r.action === 'retained') {
        if (!same(r.payload, { latest: catalog.latest, previous: catalog.previous }))
          return no('retention-boundary-changed');
        removed = [];
        for (const head of currentHeads) {
          const { credentialId } = head,
            first = credentialId === auth.request.candidate.signer ? '' : credentialId;
          const position = Math.max(0, (before.whole![first] ?? head.position + 1) - 1);
          const link = position ? await linkAt(credentialId, position) : zero;
          if (!link) throw Error('Pruned prefix has no accepted end');
          removed.push({ credentialId, position, link });
        }
      }
      let selected =
        r.action === 'read' && r.payload !== 'catalog'
          ? await get(catalog[r.payload as 'latest' | 'previous' | 'pending'])
          : null;
      let write: {
        checkpoint: HistoryCheckpoint;
        admission: HistoryCheckpointAdmission | null;
        hash: string;
      } | null = null;
      let completedAdmission: HistoryCheckpointAdmission | null = null;
      let remove: string | null = null,
        changed = !rawCatalog;
      const next = { ...catalog };
      if (r.action === 'publish') {
        const old = await get(requestedHash!, false);
        if (old) selected = old;
        else {
          if (before.discard) return no('checkpoint-cancelled');
          if (pending) return no('checkpoint-busy');
          const checkpoint = await verifyHistoryCheckpoint(r.payload, membership);
          if (checkpoint.manifest.producer !== r.credentialId) return no('invalid-proof');
          if (uninstallable(checkpoint)) return no('checkpoint-too-large');
          await verifyHistoryCheckpointParent(checkpoint, latest?.checkpoint ?? null);
          await verifyCuts(checkpoint);
          if (!same(checkpoint.sources, before.handoffs.sources)) return no('sources-changed');
          write = { checkpoint, admission: null, hash: requestedHash! };
          selected = write;
          next.pending = requestedHash!;
          changed = true;
        }
      } else if (r.action === 'admit') {
        const old = await get(requestedHash!, false);
        if (!old) {
          const receipt = retired.get(requestedHash!);
          if (!receipt) return no('checkpoint-required');
          if (!same(receipt.admission, r.payload)) return no('admission-conflict');
          completedAdmission = receipt.admission;
        } else if (old.admission) {
          if (!same(old.admission, r.payload)) return no('admission-conflict');
          selected = old;
        } else {
          if (next.pending !== requestedHash) return no('checkpoint-conflict');
          if (uninstallable(old.checkpoint)) return no('checkpoint-too-large');
          const admission = await verifyHistoryCheckpointAdmission(
            r.payload,
            old.checkpoint,
            membership,
          );
          if (admission.admittingCredential !== r.credentialId) return no('invalid-proof');
          await verifyCuts(old.checkpoint);
          if (!same(old.checkpoint.sources, before.handoffs.sources)) return no('sources-changed');
          await verifyHistoryCheckpointParent(old.checkpoint, latest?.checkpoint ?? null);
          write = { checkpoint: old.checkpoint, admission, hash: requestedHash! };
          selected = write;
          next.previous = next.latest;
          next.latest = requestedHash!;
          next.pending = zero;
          next.sequence = old.checkpoint.manifest.sequence;
          changed = true;
        }
      } else if (r.action === 'discard') {
        if (pending) {
          if (r.payload !== next.pending) return no('checkpoint-conflict');
          if (
            pending.checkpoint.manifest.epochHead === p.head &&
            pending.checkpoint.manifest.producer !== r.credentialId
          )
            return no('invalid-proof');
          remove = next.pending;
          next.pending = zero;
          changed = true;
        }
      }
      const retiredSnapshots: { hash: string; receipt: string }[] = [];
      const pruned: { publisher: string | undefined; ordinal: number; bytes: Uint8Array }[] = [];
      let remaining = 0,
        inputBytes = 0;
      const sliceStarted = performance.now();
      const take = (size: number) => {
        if (r.action !== 'prune-step') return true;
        const count = retiredSnapshots.length + pruned.length;
        if (
          remaining ||
          (count > 0 &&
            (count >= PRUNE_SLICE_MAX_ROWS ||
              inputBytes + size > PRUNE_SLICE_MAX_BYTES ||
              performance.now() - sliceStarted > PRUNE_SLICE_PREPARE_MS))
        ) {
          remaining++;
          return false;
        }
        inputBytes += size;
        return true;
      };
      if (r.action === 'prune' || r.action === 'prune-step') {
        if (
          !latest?.admission ||
          !previous?.admission ||
          !same(r.payload, { latest: catalog.latest, previous: catalog.previous })
        )
          return no('retention-boundary-changed');
        // A device behind the pruned floor can only continue by installing the latest snapshot.
        if (uninstallable(latest.checkpoint)) return no('checkpoint-too-large');
        for (const item of before.records) {
          if (
            !item.row ||
            item.row.sequence >= previous.checkpoint.manifest.sequence ||
            !item.row.admission
          )
            continue;
          const old = await get(item.hash, false);
          if (!old) continue; // Already compacted receipts were authenticated by get.
          if (!old.admission) throw Error('Unadmitted history cannot be pruned');
          await verifyCuts(old.checkpoint);
          if (r.action === 'prune-step' && !take(Buffer.byteLength(JSON.stringify(old.checkpoint))))
            continue;
          const receipt = await preparePrunedCheckpoint(
            old.checkpoint,
            old.admission,
            issuer.pruneSign,
          );
          await verifyPrunedCheckpoint(JSON.parse(receipt), issuer.pin, {
            workspace: p.workspaceId,
            lineage: p.lineageId,
            hash: item.hash,
            sequence: old.checkpoint.manifest.sequence,
            admission: old.admission,
          });
          retiredSnapshots.push({ hash: item.hash, receipt });
        }
        for (const stream of [before.original, ...before.streams]) {
          const publisher = stream.publisher ?? auth.credential;
          const floor = previous.checkpoint.heads.find((h) => h.credentialId === publisher);
          const newest = latest.checkpoint.heads.find((h) => h.credentialId === publisher);
          if (
            !floor ||
            !newest ||
            newest.position < floor.position ||
            (newest.position === floor.position && newest.link !== floor.link)
          )
            continue;
          for (const row of stream.rows) {
            if (
              row.kind !== 'accepted' ||
              row.position > floor.position ||
              isPrunedDecision(row.submission)
            )
              continue;
            if (!take(row.submission.byteLength + row.response.byteLength)) continue;
            const bytes = await preparePrunedDecision(
              row,
              selectPublisher(auth, publisher),
              { latest: catalog.latest, previous: catalog.previous },
              issuer.pruneSign,
            );
            await verifyPrunedDecision(
              bytes,
              new Uint8Array(row.response),
              selectPublisher(auth, publisher),
              row.ordinal,
              auth.a.tip,
              'prepared',
            );
            pruned.push({ publisher: stream.publisher, ordinal: row.ordinal, bytes });
          }
        }
      }
      const signedCatalog = changed ? await issuer.catalog(next) : catalog;
      await verifyHistoryCatalog(signedCatalog, issuer.pin, p.workspaceId, p.lineageId);
      const page = await issuer.historyPage({
        v: 1,
        kind: 'history-checkpoint-page',
        requestHash: await historyExchangeHash(r),
        ...(r.action === 'prune-step' ? { remaining } : {}),
        ...(removed ? { removed } : {}),
        catalog: signedCatalog,
        checkpoint: selected?.checkpoint ?? null,
        admission: selected?.admission ?? completedAdmission,
        heads: currentHeads,
        sources: before.handoffs.sources,
        source: before.handoffs.source,
        signature: '00'.repeat(64),
      });
      hook('after-verify', 'history-checkpoint');
      if (mutation) {
        // Phase 570. Each round opens the write transaction, looks past what is proved, and either
        // compares the complete capture there (nothing new) or rolls back and proves what landed.
        // A round that holds the transaction goes on to commit with no await in between. After the
        // last allowed proof one more round compares, and can commit (phase 572).
        const view = appendView(before, ledgers, ledgerAuthorities, auth.request.candidate.signer);
        let held = false;
        if (!view) {
          // Phase 572: no append view, so the exact comparison, as before phase 570.
          db.exec('BEGIN IMMEDIATE');
          held = captureBytes(capture()) === captureBytes(before);
          if (!held) db.exec('ROLLBACK');
        } else
          for (let proofs = 0; ; proofs++) {
            const want = view.expected();
            db.exec('BEGIN IMMEDIATE');
            const seen = view.look();
            const added = !!seen && [...seen.values()].some((s) => s.rows.length > 0);
            held = !!seen && !added && view.current() === want;
            if (held) break;
            db.exec('ROLLBACK');
            if (!seen || !added || proofs === APPEND_PROOFS) break;
            await view.prove(seen);
          }
        if (!held) continue;
        // Phase 572. Quarantine lives in the verification owner's memory, not in what the comparison
        // read, and survives restored bytes until the owner restarts. Since phase 570 an attempt can
        // outlive another device's upload, so check again here, synchronously, in the transaction
        // and before any write: the original device's ledger and every publisher this attempt
        // verified, including those that never published. A quarantined one refuses.
        for (const s of [before.original, ...publisherSnapshots.values()])
          reuse?.tips?.checkQuarantine(s);
      } else {
        db.exec('BEGIN IMMEDIATE');
        if (
          (fast?.tips &&
            [...publisherSnapshots.values(), ...cutSnapshots].some(
              (s) => !unchanged(db, s, fast),
            )) ||
          captureBytes(capture()) !== captureBytes(before)
        ) {
          db.exec('ROLLBACK');
          continue;
        }
      }
      issuer.check(auth.seal, before.original.promotion.request_digest, auth.a.acceptanceKey);
      const complete = issuer.authorize?.(db, {
        kind: 'workspace',
        workspaceId: r.workspaceId,
        credentialId: r.credentialId,
        action: 'checkpoint',
      });
      // Capture the exact postimage before changing a row. Any later appends already passed
      // appendView's full comparison. Only the original fully verified prefix seeds delivery.
      const replacements = new Map<string | undefined, Map<number, Uint8Array>>();
      const readbacks: (() => () => void)[] = [];
      if (r.action === 'prune-step' && reuse?.tips) {
        for (const row of pruned) {
          const stream = replacements.get(row.publisher) ?? new Map<number, Uint8Array>();
          stream.set(row.ordinal, row.bytes);
          replacements.set(row.publisher, stream);
        }
        for (const [id, source] of publisherSnapshots) {
          const changes = replacements.get(source.publisher);
          if (!changes) continue;
          const tail = snapshot(db, r.workspaceId, source.publisher, source.rows.length);
          if (!tail) throw new LedgerIntegrityError();
          const rows = source.rows.map((row) => {
            const bytes = changes.get(row.ordinal);
            return bytes ? { ...row, submission: bytes } : row;
          });
          const expected = rows.concat(tail.rows);
          const header = snapshotBytes({ ...tail, rows: [] });
          readbacks.push(() => {
            const stored = snapshot(db, r.workspaceId, source.publisher);
            if (
              !stored ||
              snapshotBytes({ ...stored, rows: [] }) !== header ||
              !sameDecisionRows(stored.rows, expected)
            )
              throw new LedgerIntegrityError();
            return historyMutationCensus.prepareOwnedReplacement(
              { ...source, rows },
              ledgerAuthorities.get(id)!,
              reuse,
              ledgers.get(id)!,
            );
          });
        }
        if (readbacks.length !== replacements.size) throw new LedgerIntegrityError();
      }
      for (const item of retiredSnapshots)
        db.prepare(
          'UPDATE history_checkpoint_records SET checkpoint=? WHERE workspace_id=? AND hash=?',
        ).run(item.receipt, p.workspaceId, item.hash);
      for (const item of pruned) {
        if (item.publisher)
          db.prepare(
            "UPDATE publisher_decisions SET submission=? WHERE account_id=? AND credential_id=? AND ordinal=? AND kind='accepted'",
          ).run(item.bytes, before.original.account.id, item.publisher, item.ordinal);
        else
          db.prepare(
            "UPDATE delivery_decisions SET submission=? WHERE account_id=? AND ordinal=? AND kind='accepted'",
          ).run(item.bytes, before.original.account.id, item.ordinal);
      }
      if (write) {
        if (rows.get(write.hash))
          db.prepare(
            'UPDATE history_checkpoint_records SET admission=? WHERE workspace_id=? AND hash=?',
          ).run(JSON.stringify(write.admission), p.workspaceId, write.hash);
        else
          db.prepare('INSERT INTO history_checkpoint_records VALUES (?,?,?,?,?)').run(
            p.workspaceId,
            write.hash,
            write.checkpoint.manifest.sequence,
            JSON.stringify(write.checkpoint),
            write.admission ? JSON.stringify(write.admission) : null,
          );
      }
      if (remove)
        db.prepare(
          'DELETE FROM history_checkpoint_records WHERE workspace_id=? AND hash=? AND admission IS NULL',
        ).run(p.workspaceId, remove);
      if (r.action === 'discard' && !before.discard)
        db.prepare('INSERT INTO history_checkpoint_discards VALUES (?,?,?,?)').run(
          r.workspaceId,
          r.payload as string,
          r.credentialId,
          JSON.stringify(r),
        );
      if (changed)
        db.prepare(
          'INSERT INTO history_checkpoint_catalog VALUES (?,?) ON CONFLICT(workspace_id) DO UPDATE SET value=excluded.value',
        ).run(p.workspaceId, JSON.stringify(signedCatalog));
      hook('before-commit', 'history-checkpoint');
      const transfers = readbacks.map((read) => read());
      checkHistoryExchangeLifetime(r.expiresAt, now());
      complete?.();
      db.exec('COMMIT');
      for (const install of transfers) install();
      if (r.action === 'prune-step' && reuse?.tips) pruning = undefined;
      hook('after-commit', 'history-checkpoint');
      return { ok: true as const, page };
    } catch (cause) {
      if (db.isTransaction) db.exec('ROLLBACK');
      if (cause instanceof HistorySnapshotChanged) continue;
      if (cause instanceof LedgerIntegrityError) return no('ledger-integrity');
      rethrowAuthorization(cause);
      return no('unavailable');
    } finally {
      // Atomic prune and unsuccessful slice attempts retire the old captures. Authority
      // proofs stay: a prune changes no authority header byte, and they are keyed by those bytes.
      if (pruning) reuse?.tips?.invalidateAccount(pruning);
    }
  }
  return no('state-changed');
}
