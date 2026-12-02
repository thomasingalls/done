import { membershipEnabled } from './membershipStore.ts';
import { createHash } from 'node:crypto';
import type { AuthorityPin } from '../account-protocol/authority.ts';
import type { DatabaseSync } from 'node:sqlite';
import { Worker } from 'node:worker_threads';
import {
  snapshot,
  snapshotBytesForPurpose,
  type Snapshot,
  type DeliveryAuthority,
  type DecisionRow,
  type SnapshotPurpose,
} from './delivery.ts';
import { parseWitness } from './deliveryWitness.ts';

export class LedgerIntegrityError extends Error {
  readonly code = 'ledger-integrity';
  constructor() {
    super('Publisher ledger integrity failure');
  }
}
export interface VerifiedPrefix {
  count: number;
  commitment: string;
  through: number;
  previous: string;
}
interface Tip extends VerifiedPrefix {
  context: string;
  witness: string | null;
  workspace: string;
  publisher: string;
  pin: AuthorityPin;
  audited: number;
  extendable: boolean;
}
interface PublisherOwner {
  commit: object;
}
interface ColdWaiter {
  resolve: (release: () => void) => void;
  reject: (cause: Error) => void;
  timer: ReturnType<typeof setTimeout>;
}
interface ColdLane {
  waiters: Set<ColdWaiter>;
}
interface Capture {
  key: string;
  owner: PublisherOwner;
  commit: object;
  context: string;
  revision: number;
  version: number;
  count: number;
  prefix?: VerifiedPrefix;
  after?: number;
  limit?: number;
  served: DecisionRow[];
  fingerprint: string;
  purpose?: SnapshotPurpose;
  terminal: boolean;
}
const MAX_PUBLISHERS = 128,
  MAX_BYTES = 16 * 1024 * 1024,
  AUDIT_ROWS = 256;
const witness = (s: Snapshot) =>
  (s.publisher ? s.publisherWitness : s.promotion.delivery_witness) ?? null;
/** The account and publisher a snapshot's ledger belongs to: the key of its tip and quarantine. */
const ledgerKey = (s: Snapshot) =>
  s.account.id + ':' + (s.publisher ?? JSON.parse(s.promotion.request).candidate.signer);
export const publisherContext = (s: Snapshot) =>
  createHash('sha256')
    .update(
      JSON.stringify({
        ...s,
        rows: undefined,
        publisherWitness: undefined,
        promotion: { ...s.promotion, delivery_witness: undefined },
      }),
    )
    .digest('hex');
function countRows(db: DatabaseSync, s: Snapshot): number {
  const r = s.publisher
    ? db
        .prepare(
          'SELECT count(*) AS n FROM publisher_decisions WHERE account_id=? AND credential_id=?',
        )
        .get(s.account.id, s.publisher)
    : db
        .prepare('SELECT count(*) AS n FROM delivery_decisions WHERE account_id=?')
        .get(s.account.id);
  return Number(r!.n);
}
function servedRows(db: DatabaseSync, s: Snapshot, after: number, limit: number): DecisionRow[] {
  // Include the predecessor to authenticate its signed link, without replaying its ancestry.
  return (s.publisher
    ? db
        .prepare(
          "SELECT account_id,ordinal,position,digest,envelope_epoch,kind,submission,response FROM publisher_decisions WHERE account_id=? AND credential_id=? AND kind='accepted' AND position>=? ORDER BY position LIMIT ?",
        )
        .all(s.account.id, s.publisher, Math.max(1, after), limit + (after ? 1 : 0))
    : db
        .prepare(
          "SELECT * FROM delivery_decisions WHERE account_id=? AND kind='accepted' AND position>=? ORDER BY position LIMIT ?",
        )
        .all(
          s.account.id,
          Math.max(1, after),
          limit + (after ? 1 : 0),
        )) as unknown as DecisionRow[];
}
/** Core-private evidence. Captures are immutable copies owned by one asynchronous operation. */
export function createPublisherTips(db: DatabaseSync, path: string, signal: () => void) {
  const tips = new Map<string, Tip>(),
    poisoned = new Set<string>();
  const captures = new WeakMap<Snapshot, Capture>();
  // Scheduling only: no snapshot, rows, authority or verification result is shared.
  const coldLanes = new Map<string, ColdLane>();
  let coldWaiting = 0;
  const releaseCold = (key: string, lane: ColdLane) => {
    let released = false;
    return () => {
      if (released || coldLanes.get(key) !== lane) return;
      released = true;
      const next = lane.waiters.values().next().value;
      if (!next) coldLanes.delete(key);
      else {
        lane.waiters.delete(next);
        coldWaiting--;
        clearTimeout(next.timer);
        next.resolve(releaseCold(key, lane));
      }
    };
  };
  // Bounded identities, not reusable numeric generations: recreating an evicted key
  // must never revive a capture or audit owned by its previous incarnation.
  const owners = new Map<string, PublisherOwner>();
  let version = Number(db.prepare('PRAGMA data_version').get()!.data_version),
    revision = 0,
    closed = false;
  let verifiedRows = 0,
    servedChecks = 0,
    fullCensuses = 0,
    auditsStarted = 0,
    auditsCompleted = 0;
  let worker: Worker | undefined;
  const queued = new Map<string, Tip>();
  let active: { key: string; tip: Tip; revision: number; owner: PublisherOwner } | undefined;
  const invalidate = () => {
    revision++;
    owners.clear();
    tips.clear();
    queued.clear();
  };
  const invalidatePublisher = (key: string) => {
    owners.delete(key);
    tips.delete(key);
    queued.delete(key);
  };
  // One account's stored decisions changed (a prune, phase 553). Retire every one of its keys:
  // tips, queued audits and capture owners, so its live captures fail their guard and a late
  // audit or census cannot reinstall them. Other accounts, quarantine and cold lanes are untouched.
  const invalidateAccount = (account: string) => {
    const prefix = account + ':';
    for (const key of new Set([...owners.keys(), ...tips.keys(), ...queued.keys()]))
      if (key.startsWith(prefix)) invalidatePublisher(key);
  };
  const captureOwner = (key: string) => {
    let owner = owners.get(key);
    if (owner) owners.delete(key);
    else {
      if (owners.size >= MAX_PUBLISHERS) invalidatePublisher(owners.keys().next().value!);
      owner = { commit: {} };
    }
    owners.set(key, owner);
    return owner;
  };
  const checkVersion = () => {
    const current = Number(db.prepare('PRAGMA data_version').get()!.data_version);
    if (version !== current) {
      version = current;
      invalidate();
    }
    return current;
  };
  const notify = () => {
    try {
      signal();
    } catch {
      /* Diagnostics cannot grant authority. */
    }
  };
  const fail = (key: string): never => {
    if (!poisoned.has(key)) {
      poisoned.add(key);
      tips.delete(key);
      queued.delete(key);
      notify();
    }
    throw new LedgerIntegrityError();
  };
  const check = (key: string) => {
    if (closed) throw Error('Closed publisher verifier');
    // Bound failure bookkeeping too. An exhausted quarantine fails the owner closed.
    if (poisoned.has(key) || poisoned.size >= MAX_PUBLISHERS) throw new LedgerIntegrityError();
  };
  const pump = () => {
    if (closed || active || !queued.size) return;
    const [key, tip] = queued.entries().next().value!;
    queued.delete(key);
    const owner = owners.get(key);
    if (poisoned.has(key) || !owner) {
      pump();
      return;
    }
    active = { key, tip, revision, owner };
    auditsStarted++;
    // Only the service pin and expected snapshot digest cross this boundary.
    // The worker re-establishes branded public authority in its own JavaScript realm.
    worker = new Worker(new URL('./publisherAudit.worker.ts', import.meta.url), {
      workerData: {
        path,
        membership: membershipEnabled(db),
        workspace: tip.workspace,
        publisher: tip.publisher,
        context: tip.context,
        pin: tip.pin,
      },
    });
    const finish = (result: { kind: string; count?: number }) => {
      const job = active;
      worker = undefined;
      active = undefined;
      if (!closed && job && job.revision === revision && owners.get(job.key) === job.owner) {
        const ownsRead = !db.isTransaction;
        try {
          if (ownsRead) db.exec('BEGIN');
          const current = snapshot(
            db,
            job.tip.workspace,
            job.tip.publisher,
            Number.MAX_SAFE_INTEGER,
          );
          // Changed membership or pruning may make a completed snapshot obsolete.
          if (current && publisherContext(current) === job.tip.context) {
            if (result.kind === 'mismatch') {
              try {
                fail(job.key);
              } catch {
                /* quarantine retained */
              }
            } else if (result.kind === 'verified') {
              auditsCompleted++;
              const latest = tips.get(job.key);
              if (latest) latest.audited = Math.max(latest.audited, result.count ?? 0);
            } else {
              invalidate();
              notify();
            }
          }
        } catch {
          // An audit completion cannot crash the serving owner or count unreadable state as good.
          invalidate();
          notify();
        } finally {
          if (ownsRead && db.isTransaction) db.exec('ROLLBACK');
        }
      }
      pump();
    };
    let result = { kind: 'failed' } as { kind: string; count?: number };
    worker.once('message', (value) => {
      result = value;
    });
    worker.once('error', () => {
      result = { kind: 'failed' };
    });
    worker.once('exit', () => finish(result));
  };
  const queue = (key: string, tip: Tip) => {
    if (active?.key !== key) queued.set(key, tip);
    pump();
  };
  const storeTip = (key: string, compact: Tip, replacing = false) => {
    tips.delete(key);
    tips.set(key, compact);
    let bytes = 0;
    for (const v of tips.values()) bytes += 2 * JSON.stringify(v).length;
    while (tips.size > MAX_PUBLISHERS || bytes > MAX_BYTES) {
      const first = tips.keys().next().value!;
      bytes -= 2 * JSON.stringify(tips.get(first)).length;
      tips.delete(first);
      queued.delete(first);
    }
    if (!replacing && tips.has(key) && compact.count - compact.audited >= AUDIT_ROWS)
      queue(key, compact);
  };
  const fingerprint = (
    s: Snapshot,
    count: number,
    served: DecisionRow[],
    purpose?: SnapshotPurpose,
  ) =>
    JSON.stringify([
      snapshotBytesForPurpose(s, purpose),
      count,
      snapshotBytesForPurpose({ ...s, rows: served }, purpose),
    ]);
  return {
    invalidate,
    invalidateAccount,
    close() {
      closed = true;
      for (const lane of coldLanes.values())
        for (const waiter of lane.waiters) {
          clearTimeout(waiter.timer);
          waiter.reject(Error('Closed publisher verifier'));
        }
      coldLanes.clear();
      coldWaiting = 0;
      invalidate();
      void worker?.terminate();
    },
    audit() {
      for (const [key, tip] of tips) queue(key, tip);
    },
    status: () => ({
      publishers: tips.size,
      coldLanes: coldLanes.size,
      coldWaiting,
      captureOwners: owners.size,
      quarantined: poisoned.size,
      auditActive: !!active,
      auditsQueued: queued.size,
      retainedBytes: [...tips.values()].reduce(
        (bytes, tip) => bytes + 2 * JSON.stringify(tip).length,
        0,
      ),
      verifiedRows,
      servedChecks,
      fullCensuses,
      auditsStarted,
      auditsCompleted,
    }),
    /** Cold requests take fresh captures in FIFO order. A warmed group drains before
     * returning to ordinary concurrency, so queued writes cannot starve its reads.
     * Each caller still owns every authorization, expiry, guard and SQL operation. */
    enter(workspace: string, publisher?: string): (() => void) | Promise<() => void> {
      if (closed) throw Error('Closed publisher verifier');
      checkVersion();
      let header: Snapshot | null;
      db.exec('BEGIN');
      try {
        header = snapshot(db, workspace, publisher, Number.MAX_SAFE_INTEGER);
        db.exec('COMMIT');
      } finally {
        if (db.isTransaction) db.exec('ROLLBACK');
      }
      if (!header) return () => {};
      const id = publisher ?? JSON.parse(header.promotion.request).candidate.signer;
      const key = header.account.id + ':' + id;
      check(key);
      let lane = coldLanes.get(key);
      if (!lane) {
        const tip = tips.get(key);
        if (tip?.extendable && tip.context === publisherContext(header)) return () => {};
        if (coldLanes.size >= MAX_PUBLISHERS) throw Error('Cold publisher capacity');
        lane = { waiters: new Set() };
        coldLanes.set(key, lane);
        return releaseCold(key, lane);
      }
      if (coldWaiting >= MAX_PUBLISHERS) throw Error('Cold publisher capacity');
      const owned = lane;
      return new Promise((resolve, reject) => {
        const waiter: ColdWaiter = {
          resolve,
          reject,
          // This never extends the enclosing HTTP deadline or the signed request lifetime.
          timer: setTimeout(() => {
            if (owned.waiters.delete(waiter)) {
              coldWaiting--;
              reject(Error('Cold publisher wait expired'));
            }
          }, 10000),
        };
        waiter.timer.unref();
        owned.waiters.add(waiter);
        coldWaiting++;
      });
    },
    checkedServed() {
      servedChecks++;
    },
    capture(
      workspace: string,
      publisher?: string,
      options?: { after?: number; limit?: number; position?: number; purpose?: SnapshotPurpose },
    ) {
      checkVersion();
      const header = snapshot(db, workspace, publisher, Number.MAX_SAFE_INTEGER);
      if (!header) return null;
      const id = publisher ?? JSON.parse(header.promotion.request).candidate.signer;
      const key = header.account.id + ':' + id;
      check(key);
      const owner = captureOwner(key);
      const context = publisherContext(header),
        count = countRows(db, header);
      let tip = tips.get(key);
      if (tip?.context !== context) {
        tips.delete(key);
        queued.delete(key);
        tip = undefined;
      }
      try {
        const retained = witness(header),
          events = retained === null ? 0 : parseWitness(JSON.parse(retained)).events;
        if (
          events !== count ||
          (tip && (count < tip.count || (count === tip.count && retained !== tip.witness)))
        )
          return fail(key);
      } catch {
        return fail(key);
      }
      // Exact historical retries and refusal ancestry retain the complete reference path.
      if (options?.position !== undefined && tip && options.position <= tip.through)
        tip = undefined;
      const prefix = tip?.extendable
        ? {
            count: tip.count,
            commitment: tip.commitment,
            through: tip.through,
            previous: tip.previous,
          }
        : undefined;
      const s = snapshot(db, workspace, publisher, prefix?.count ?? 0)!;
      const served =
        options?.after === undefined ? [] : servedRows(db, s, options.after, options.limit!);
      captures.set(s, {
        key,
        owner,
        commit: owner.commit,
        context,
        revision,
        version,
        count,
        prefix,
        after: options?.after,
        limit: options?.limit,
        served,
        terminal: s.rows.at(-1)?.kind === 'accepted' || !s.rows.length,
        fingerprint: fingerprint(s, count, served, options?.purpose),
        ...(options?.purpose ? { purpose: options.purpose } : {}),
      });
      return s;
    },
    verificationStamp(s: Snapshot) {
      checkVersion();
      const key = ledgerKey(s);
      check(key);
      return captureOwner(key).commit;
    },
    prefix(s: Snapshot) {
      check(ledgerKey(s));
      return captures.get(s)?.prefix;
    },
    /** Throws LedgerIntegrityError while this snapshot's ledger is quarantined (phase 572). It reads
     * no storage, so a writer can consult it synchronously inside its write transaction. */
    checkQuarantine(s: Snapshot) {
      check(ledgerKey(s));
    },
    served(s: Snapshot) {
      return captures.get(s)?.served;
    },
    guard(s: Snapshot, purpose?: SnapshotPurpose) {
      const c = captures.get(s);
      if (!c) return false;
      // A caller cannot broaden a full capture after verification, or use a discovery
      // capture for an ordinary read/write comparison.
      if (c.purpose !== purpose) return false;
      check(c.key);
      if (
        c.revision !== revision ||
        c.version !== checkVersion() ||
        owners.get(c.key) !== c.owner ||
        c.commit !== c.owner.commit
      )
        return false;
      const current = snapshot(db, s.promotion.workspace_id, s.publisher, c.prefix?.count ?? 0);
      if (!current) return false;
      const selected = c.after === undefined ? [] : servedRows(db, current, c.after, c.limit!);
      const same =
        fingerprint(current, countRows(db, current), selected, purpose) === c.fingerprint;
      // Reject the changed snapshot and discard only its publisher's preliminary evidence.
      // Other publishers still have to pass their own fresh transaction-time comparison.
      if (!same) invalidatePublisher(c.key);
      return same;
    },
    /** Called only after this owner commits a verified proposed decision, never before COMMIT.
     * Reject older captures without discarding their still-authenticated prefix. Audits keep
     * their owner: continuous appends must not suppress an independently detected corruption. */
    committed(s: Snapshot) {
      const c = captures.get(s);
      if (
        !c ||
        closed ||
        db.isTransaction ||
        c.revision !== revision ||
        c.version !== checkVersion() ||
        owners.get(c.key) !== c.owner ||
        c.commit !== c.owner.commit
      )
        return;
      c.owner.commit = {};
    },
    /** The mutation verifier supplies only the prefix whose exact new representation it checked
     * in this write transaction. The caller publishes this handoff synchronously after COMMIT. */
    prepareReplacement(s: Snapshot, auth: DeliveryAuthority, prefix: VerifiedPrefix) {
      if (!db.isTransaction || prefix.count !== s.rows.length) throw Error('Invalid replacement');
      const key = ledgerKey(s);
      check(key);
      const capturedVersion = checkVersion(),
        capturedRevision = revision;
      const owner = captureOwner(key),
        commit = owner.commit;
      let consumed = false;
      const compact: Tip = {
        count: prefix.count,
        commitment: prefix.commitment,
        through: prefix.through,
        previous: prefix.previous,
        context: publisherContext(s),
        witness: witness(s),
        workspace: s.promotion.workspace_id,
        publisher: auth.credential,
        pin: { ...auth.pin },
        audited: Math.min(tips.get(key)?.audited ?? prefix.count, prefix.count),
        extendable: !s.rows.length || s.rows.at(-1)?.kind === 'accepted',
      };
      return () => {
        if (consumed) return;
        consumed = true;
        if (
          closed ||
          db.isTransaction ||
          checkVersion() !== capturedVersion ||
          capturedRevision !== revision ||
          owners.get(key) !== owner ||
          owner.commit !== commit
        )
          return;
        check(key);
        const auditDue = queued.has(key) || active?.key === key;
        invalidatePublisher(key);
        captureOwner(key);
        storeTip(key, compact, true);
        if (tips.has(key) && (auditDue || compact.count - compact.audited >= AUDIT_ROWS)) {
          queued.set(key, compact);
          pump();
        }
      };
    },
    remember(s: Snapshot, auth: DeliveryAuthority, result: VerifiedPrefix) {
      const c = captures.get(s);
      if (
        !c ||
        closed ||
        c.revision !== revision ||
        c.version !== checkVersion() ||
        owners.get(c.key) !== c.owner ||
        c.commit !== c.owner.commit
      )
        return;
      if (result.count !== c.count) return fail(c.key);
      verifiedRows += s.rows.length;
      if (!c.prefix) fullCensuses++;
      if (poisoned.has(c.key)) return;
      const old = tips.get(c.key);
      if (old && old.count > result.count) return;
      const tip = {
        ...result,
        context: c.context,
        witness: witness(s),
        workspace: s.promotion.workspace_id,
        publisher: auth.credential,
        pin: { ...auth.pin },
        audited: old?.audited ?? result.count,
      };
      // Never retain the census maps or historical bytes through result's structural type.
      const compact: Tip = {
        count: tip.count,
        commitment: tip.commitment,
        through: tip.through,
        previous: tip.previous,
        context: tip.context,
        witness: tip.witness,
        workspace: tip.workspace,
        publisher: tip.publisher,
        pin: { ...auth.pin },
        audited: tip.audited,
        extendable: c.terminal,
      };
      storeTip(c.key, compact);
    },
    failure(s: Snapshot): never {
      return fail(captures.get(s)?.key ?? ledgerKey(s));
    },
  };
}
