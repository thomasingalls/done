import { createHash } from 'node:crypto';
import type { Snapshot, DecisionRow, DeliveryAuthority } from './delivery.ts';
import type { DeliveryVerification } from './deliveryVerification.ts';
import { publisherContext, type VerifiedPrefix } from './publisherTips.ts';

interface Evidence extends VerifiedPrefix {
  physicalDigest: string;
}
const MAX_PREFIXES = 64;

// The header length is unambiguous (one JSON array), and it carries both following BLOB lengths.
// Do not coerce damaged SQL values into the same representation as a valid row.
function rowHeader(row: DecisionRow) {
  if (
    typeof row.account_id !== 'string' ||
    typeof row.digest !== 'string' ||
    (row.kind !== 'accepted' && row.kind !== 'refused') ||
    !Number.isSafeInteger(row.ordinal) ||
    !Number.isSafeInteger(row.position) ||
    !Number.isSafeInteger(row.envelope_epoch) ||
    !(row.submission instanceof Uint8Array) ||
    !(row.response instanceof Uint8Array)
  )
    return undefined;
  return JSON.stringify([
    row.account_id,
    row.ordinal,
    row.position,
    row.digest,
    row.envelope_epoch,
    row.kind,
    row.submission.byteLength,
    row.response.byteLength,
  ]);
}

/** Exact same ordered SQLite rows, including both BLOBs and their metadata. */
export function sameDecisionRows(actual: DecisionRow[], expected: DecisionRow[]) {
  return (
    actual.length === expected.length &&
    actual.every((row, i) => {
      const other = expected[i]!,
        header = rowHeader(row);
      return (
        header !== undefined &&
        header === rowHeader(other) &&
        Buffer.compare(row.submission, other.submission) === 0 &&
        Buffer.compare(row.response, other.response) === 0
      );
    })
  );
}

/** Private to one mutation verifier. A service owner's clear or close drops its lifetime key. */
export function createHistoryMutationPrefixes() {
  const owners = new WeakMap<object, Map<string, Evidence>>();
  return (s: Snapshot, auth: DeliveryAuthority, owner: DeliveryVerification) => {
    const lifetime = owner.historyLifetime;
    let entries = owners.get(lifetime);
    if (!entries) {
      entries = new Map();
      owners.set(lifetime, entries);
    }
    // publisherContext binds the entire captured authority input and publisher, except the live
    // ledger witness. The continued verifier authenticates that witness on every invocation.
    const key = createHash('sha256')
      .update(JSON.stringify([publisherContext(s), auth.pin, auth.scope, auth.a, auth.generation]))
      .digest('hex');
    const old = entries.get(key);
    const digest = createHash('sha256');
    let matched: Evidence | undefined;
    for (let i = 0; i < s.rows.length; i++) {
      const row = s.rows[i]!;
      const metadata = rowHeader(row);
      if (metadata === undefined) return undefined;
      digest.update(metadata).update(row.submission).update(row.response);
      if (old && i + 1 === old.count && digest.copy().digest('hex') === old.physicalDigest)
        matched = old;
    }
    const physicalDigest = digest.digest('hex');
    return {
      contextKey: key,
      physicalDigest,
      matched,
      remember({ count, commitment, through, previous }: VerifiedPrefix) {
        if (owner.historyLifetime !== lifetime || count !== s.rows.length) return;
        entries.delete(key);
        if (entries.size >= MAX_PREFIXES) entries.delete(entries.keys().next().value!);
        entries.set(key, { physicalDigest, count, commitment, through, previous });
      },
    };
  };
}
