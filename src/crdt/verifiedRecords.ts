import type { CpuCheckpoint } from './cpuBudget';
import {
  countGraphWalk,
  countLedgerWork,
  ledgerWorkStart,
  measureLedgerWork,
} from './accountLedgerMetrics';
import { eraseUnretained } from './verificationOwnership';
import { selectionIdentity, type ContentSelection } from './contentSelection';
/** Owner-local verification reuse. Identity includes every opened record, never only ledger events. */
import type { OpenedRecord } from './contentRecord';
/** Exact bounded span comparison; no retained views or skipped tail bytes. */
const sameByteSpan = (a: Uint8Array, b: Uint8Array, start: number, end: number): boolean => {
  if (a[start] !== b[start]) return false;
  let at = start;
  if (end - start >= 256 && (a.byteOffset + start) % 4 === 0 && (b.byteOffset + start) % 4 === 0) {
    const count = Math.floor((end - start) / 4),
      left = new Uint32Array(a.buffer, a.byteOffset + start, count),
      right = new Uint32Array(b.buffer, b.byteOffset + start, count);
    for (let i = 0; i < count; i++) if (left[i] !== right[i]) return false;
    at += count * 4;
  }
  for (; at < end; at++) if (a[at] !== b[at]) return false;
  return true;
};
export const sameBytes = (a: Uint8Array, b: Uint8Array): boolean => {
  if (a.length !== b.length) return false;
  if (!a.length) {
    // A detached left-hand view must still fail, as the original typed-array every did.
    a.subarray(0, 0);
    return true;
  }
  if (a === b) return true;
  if (a[0] !== b[0]) return false;
  if (a.length >= 256 && a.byteOffset % 4 === 0 && b.byteOffset % 4 === 0)
    return sameByteSpan(a, b, 0, a.length);
  for (let i = 0; i < a.length; i++) if (a[i] !== b[i]) return false;
  return true;
};
export const copyRecords = (rows: readonly OpenedRecord[]): OpenedRecord[] => {
  const at = ledgerWorkStart();
  const result = rows.map((r) => {
    countLedgerWork('recordCopies');
    countLedgerWork('recordCopyBytes', r.bytes.length);
    return { ...r, bytes: r.bytes.slice() };
  });
  measureLedgerWork('copyRecords', at);
  return result;
};
export const sameRecords = (a: readonly OpenedRecord[], b: readonly OpenedRecord[]): boolean =>
  a.length === b.length &&
  a.every((r, i) => {
    const s = b[i]!;
    return r.kind === s.kind && r.gen === s.gen && r.seq === s.seq && sameBytes(r.bytes, s.bytes);
  });
const scanBytes = 65536;
const scanRows = 64;
/** Owner inputs stay private on the serialized queue. Compare every row, polling the
 * CPU budget after at most 64 KiB or 64 rows. Larger rows still yield within a row. */
async function commonPrefixCooperatively(
  a: readonly OpenedRecord[],
  b: readonly OpenedRecord[],
  checkpoint: CpuCheckpoint,
): Promise<number> {
  const limit = Math.min(a.length, b.length);
  let rows = 0,
    bytes = 0;
  for (let i = 0; i < limit; i++) {
    const left = a[i]!,
      right = b[i]!;
    const size = left.bytes.length;
    const large = size > scanBytes / 2;
    if (rows && (large || rows === scanRows || bytes + size > scanBytes)) {
      const pause = checkpoint();
      if (pause) await pause;
      rows = bytes = 0;
    }
    if (
      left.kind !== right.kind ||
      left.seq !== right.seq ||
      left.gen !== right.gen ||
      size !== right.bytes.length
    )
      return i;
    if (!large) {
      if (!sameBytes(left.bytes, right.bytes)) return i;
      rows++;
      bytes += size;
      continue;
    }
    if (left.bytes !== right.bytes) {
      for (let at = 0; at < size; at += scanBytes) {
        const end = Math.min(at + scanBytes, size);
        if (!sameByteSpan(left.bytes, right.bytes, at, end)) return i;
        const pause = checkpoint();
        if (pause) await pause;
      }
    }
    const pause = checkpoint();
    if (pause) await pause;
  }
  if (rows) {
    const pause = checkpoint();
    if (pause) await pause;
  }
  return limit;
}
export async function sameRecordsCooperatively(
  a: readonly OpenedRecord[],
  b: readonly OpenedRecord[],
  checkpoint: CpuCheckpoint,
): Promise<boolean> {
  return a.length === b.length && (await commonPrefixCooperatively(a, b, checkpoint)) === a.length;
}
/** Only detached plain verification data enters here: no keys, tasks or application objects. */
export function eraseVerified(value: unknown): void {
  if (value instanceof Uint8Array) value.fill(0);
  else if (value instanceof Map) for (const v of value.values()) eraseVerified(v);
  else if (value && typeof value === 'object')
    for (const v of Object.values(value)) eraseVerified(v);
}
/** Per-validation scheduling observation. Never grants a lease or exposes records to a later task. */
export interface VerificationFlag<T> {
  select(value: Readonly<T>): boolean;
  read?: () => boolean;
}
export function createVerifiedRecords<T>(
  options: {
    /** Private Account verifiers only: callbacks transfer their result and never mutate prior data. */
    ownResults?: true;
    trackPrefix?: true;
  } = {},
) {
  const ownResults = options.ownResults === true;
  let retained: OpenedRecord[] | undefined,
    value: T | undefined,
    identity: unknown,
    revision = 0,
    verifying = false;
  const clear = () => {
    revision++;
    if (ownResults) eraseUnretained([retained, value]);
    else {
      eraseVerified(retained);
      eraseVerified(value);
    }
    retained = undefined;
    value = undefined;
    identity = undefined;
  };
  const reportFlag = (flag: VerificationFlag<T> | undefined) => {
    if (!flag) return;
    const at = revision;
    const observed = flag.select(value!) === true;
    flag.read = () => observed && !verifying && revision === at;
  };
  return {
    clear,
    /** Only a live carrier lease over the exact completely validated view can select by identity. */
    select<R>(
      lease: ContentSelection,
      project: (value: Readonly<T>, boundary: { length: number; lastSeq: number }) => R,
    ): R {
      if (!retained || identity !== selectionIdentity(lease))
        throw Error('No verified view for this selection');
      const at = ledgerWorkStart();
      const result = structuredClone(
        project(value!, { length: retained.length, lastSeq: retained.at(-1)?.seq ?? 0 }),
      );
      measureLedgerWork('selectProjection', at);
      selectionIdentity(lease);
      return result;
    },
    matches: (records: readonly OpenedRecord[]) => !!retained && sameRecords(retained, records),
    /** A single exact-match pass; the projection is detached before leaving this call. */
    readIfMatches<R>(
      records: readonly OpenedRecord[],
      select: (value: Readonly<T>) => R,
    ): { value: R } | undefined {
      if (!retained || !sameRecords(retained, records)) return;
      const at = ledgerWorkStart();
      const result = { value: structuredClone(select(value!)) };
      measureLedgerWork('readProjection', at);
      return result;
    },
    /** Internal read-only projection; only the selected result is copied to the caller. */
    read<R = T>(
      records: readonly OpenedRecord[],
      select: (value: Readonly<T>) => R = (v) => v as R,
    ): R {
      if (!retained || !sameRecords(retained, records))
        throw Error('No verified view for these records');
      const at = ledgerWorkStart();
      const result = structuredClone(select(value!));
      measureLedgerWork('readProjection', at);
      return result;
    },
    async verify(
      records: readonly OpenedRecord[],
      token: unknown,
      check: (copy: OpenedRecord[], equalPrefix: number) => Promise<T>,
      current: () => void,
      extend?: (
        previous: Readonly<T>,
        before: readonly OpenedRecord[],
        candidate: OpenedRecord[],
        equalPrefix: number,
      ) => Promise<T | undefined>,
      checkpoint?: CpuCheckpoint,
      flag?: VerificationFlag<T>,
    ): Promise<void> {
      if (flag) delete flag.read;
      // The Account storage owner serializes calls. Enforce that borrowing invariant here
      // too: a competing verification must never erase a predecessor another call uses.
      if (verifying) throw Error('Concurrent verification is not allowed');
      verifying = true;
      try {
        try {
          current();
        } catch (e) {
          clear();
          throw e;
        }
        const initialRevision = revision;
        if (retained && identity === token) {
          const compared = ledgerWorkStart();
          const equal = checkpoint
            ? await sameRecordsCooperatively(retained, records, checkpoint)
            : sameRecords(retained, records);
          countLedgerWork('verifyCompares');
          measureLedgerWork('verifyCompare', compared);
          current();
          if (initialRevision !== revision) throw Error('Verification view was invalidated');
          if (equal) return reportFlag(flag);
        }
        const previous = value,
          before = retained;
        // Only byte-equal prefix rows can share internal ownership. Input remains caller-owned.
        // A failed or late candidate never publishes, and reads still return detached projections.
        const at = ++revision;
        let prefix = 0;
        const prefixed = ledgerWorkStart();
        if ((ownResults || options.trackPrefix) && before) {
          if (checkpoint) prefix = await commonPrefixCooperatively(before, records, checkpoint);
          else
            while (prefix < Math.min(before.length, records.length)) {
              const a = before[prefix]!,
                b = records[prefix]!;
              if (
                a.kind !== b.kind ||
                a.gen !== b.gen ||
                a.seq !== b.seq ||
                !sameBytes(a.bytes, b.bytes)
              )
                break;
              prefix++;
            }
        }
        if (ownResults && before) {
          countLedgerWork('verifyPrefixes');
          measureLedgerWork('verifyPrefix', prefixed);
        }
        current();
        if (at !== revision) throw Error('Verification view was invalidated');
        const candidate = ownResults
          ? [...(before?.slice(0, prefix) ?? []), ...copyRecords(records.slice(prefix))]
          : copyRecords(records);
        let result: T | undefined;
        let adopted = false;
        try {
          result =
            previous !== undefined && before && extend
              ? await extend(previous, before, candidate, prefix)
              : undefined;
          result ??= await check(candidate, prefix);
          current();
          if (at !== revision) throw Error('Verification view was invalidated');
          // Results may reference candidate or predecessor buffers. Public projections remain copies.
          const atClone = ledgerWorkStart();
          if (ownResults) {
            eraseUnretained([value, retained], [result, candidate], (kept, dropped) => {
              countGraphWalk('adoptionEraseWalks', kept);
              countGraphWalk('adoptionEraseWalks', dropped);
            });
            value = result;
            retained = candidate;
            adopted = true;
            measureLedgerWork('installOwned', atClone);
          } else {
            const nextValue = structuredClone(result);
            measureLedgerWork('installClone', atClone);
            const nextRecords = copyRecords(candidate);
            eraseVerified(value);
            eraseVerified(retained);
            value = nextValue;
            retained = nextRecords;
          }
          identity = token;
          reportFlag(flag);
        } catch (e) {
          if (at === revision) clear();
          throw e;
        } finally {
          if (!adopted) {
            if (ownResults) eraseUnretained([result, candidate], [value, retained]);
            else {
              eraseVerified(result);
              eraseVerified(candidate);
            }
          }
        }
      } finally {
        verifying = false;
      }
    },
  };
}
