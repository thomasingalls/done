/** Witnessed additive snapshot installation. It grants no cursor advance or deletion permission. */
import { historyMembershipAt } from '../../account-protocol/admissionHistory';
import { membershipState } from '../../account-protocol/membership';
import {
  parseHistoryCheckpoint,
  parseHistoryCheckpointAdmission,
  verifyHistoryCheckpointAdmission,
  historyCheckpointHash,
  type HistoryCheckpoint,
  type HistoryCheckpointAdmission,
} from '../../account-protocol/historyCheckpoint';
import {
  inboundHex,
  inboundInteger,
  parseInboundArray,
} from '../../account-protocol/inboundTransport';
import { openHistoryCheckpoint } from './historyCheckpoint';
import { generationKey } from './generationKeys';
import { MAX_BATCH_BYTES } from './contentRecord';
import { Y } from './yjs';
import type { InboundContext, InboundLifetime } from './accountInbound';
import type { Bytes } from './custodyCrypto';

export class HistoryInstallOpenerUnavailable extends Error {
  constructor() {
    super('No retained opener for the admitted snapshot generation');
  }
}
export class HistoryInstallSizeError extends Error {
  readonly allowed = MAX_BATCH_BYTES;
  constructor(readonly needed = 0) {
    super('History installation exceeds supported size');
  }
}

export const HISTORY_INSTALL_TAG = 'done/history-install/v1';
export const HISTORY_CUT_INSTALL_TAG = 'done/history-install/v2';
export const isHistoryInstallTag = (tag: unknown) =>
  tag === HISTORY_INSTALL_TAG || tag === HISTORY_CUT_INSTALL_TAG;
export interface HistoryInstall {
  /** Version one is additive; version two also installs authenticated receive cuts. */
  version?: 1 | 2;
  baseline: string;
  workspace: string;
  lineage: string;
  epoch: number;
  head: string;
  reader: string;
  checkpoint: HistoryCheckpoint;
  admission: HistoryCheckpointAdmission;
}
export interface InstalledHistory {
  sequence: number;
  hash: string;
  receiveCuts?: true;
}
export function encodeHistoryInstall(e: HistoryInstall): Bytes {
  if (e.version !== undefined && e.version !== 1 && e.version !== 2)
    throw Error('Unknown history installation version');
  const bytes = new TextEncoder().encode(
    JSON.stringify([
      e.version === 2 ? HISTORY_CUT_INSTALL_TAG : HISTORY_INSTALL_TAG,
      e.version ?? 1,
      inboundHex(e.baseline, 32),
      inboundHex(e.workspace, 16),
      inboundHex(e.lineage, 32),
      // Position 5 is the installation authority used by the membership witness boundary verifier.
      inboundInteger(e.epoch, 1),
      inboundHex(e.head, 32),
      inboundHex(e.reader, 16),
      parseHistoryCheckpoint(e.checkpoint),
      parseHistoryCheckpointAdmission(e.admission),
    ]),
  );
  // Sized as the installer would: this event plus the plaintext it derives the update from.
  if (bytes.length > MAX_BATCH_BYTES)
    throw new HistoryInstallSizeError(bytes.length + e.checkpoint.ct.length / 2 - 16);
  return bytes;
}
export function decodeHistoryInstall(bytes: Bytes): HistoryInstall {
  const v = parseInboundArray(bytes, MAX_BATCH_BYTES);
  if (
    v.length !== 10 ||
    !(
      (v[0] === HISTORY_INSTALL_TAG && v[1] === 1) ||
      (v[0] === HISTORY_CUT_INSTALL_TAG && v[1] === 2)
    )
  )
    throw Error('Invalid history installation');
  return {
    version: v[1] as 1 | 2,
    baseline: inboundHex(v[2], 32),
    workspace: inboundHex(v[3], 16),
    lineage: inboundHex(v[4], 32),
    epoch: inboundInteger(v[5], 1),
    head: inboundHex(v[6], 32),
    reader: inboundHex(v[7], 16),
    checkpoint: parseHistoryCheckpoint(v[8]),
    admission: parseHistoryCheckpointAdmission(v[9]),
  };
}
export function checkpointAuthority(base: InboundContext, epoch = base.authority.tip) {
  const authority = base.history ? historyMembershipAt(base.history, epoch) : base.checkpointAnchor;
  if (!authority || membershipState(authority).epoch !== epoch)
    throw Error('Unknown history installation authority');
  return authority;
}
/** Authenticate historical eligibility and actual decrypted coverage on every cold replay. */
export async function verifyHistoryInstall(
  base: InboundContext,
  input: Bytes,
  previous: InstalledHistory | undefined,
  lifetime: InboundLifetime,
  allowDuplicate = false,
) {
  previous = previous ? { ...previous } : undefined;
  const event = decodeHistoryInstall(input),
    installed = membershipState(checkpointAuthority(base, event.epoch)),
    cp = event.checkpoint,
    authority = checkpointAuthority(base, cp.manifest.epoch);
  lifetime.assertCurrent();
  if (
    event.baseline !== base.baseline.id ||
    event.workspace !== base.authority.workspace ||
    event.lineage !== base.authority.lineage ||
    event.reader !== base.reader.id ||
    event.head !== installed.head ||
    event.epoch > base.authority.tip ||
    cp.manifest.epoch > event.epoch ||
    !installed.certificate.members.some(
      (m) => m.id === event.reader && m.sPub === base.reader.publicKey,
    )
  )
    throw Error('History installation scope changed');
  const keys = new Map([
    ...(base.retainedGenerationKeys ?? []),
    [base.generation, base.generationKey],
  ]);
  const key = keys.has(cp.manifest.generation)
    ? generationKey(keys, cp.manifest.generation).slice()
    : undefined;
  let doc: Awaited<ReturnType<typeof openHistoryCheckpoint>> | undefined;
  let update: Bytes | undefined;
  try {
    await verifyHistoryCheckpointAdmission(event.admission, cp, authority);
    const hash = await historyCheckpointHash(cp),
      sequence = cp.manifest.sequence;
    const duplicate =
      !!previous &&
      sequence === previous.sequence &&
      hash === previous.hash &&
      event.version === 2 &&
      previous.receiveCuts === true;
    if (
      previous &&
      (sequence < previous.sequence ||
        (sequence === previous.sequence &&
          !(event.version === 2 && !previous.receiveCuts && hash === previous.hash) &&
          !(allowDuplicate && duplicate)) ||
        (sequence === previous.sequence + 1 && cp.manifest.parent !== previous.hash))
    )
      throw Error('History installation regressed or forked');
    lifetime.assertCurrent();
    if (!key) throw new HistoryInstallOpenerUnavailable();
    doc = await openHistoryCheckpoint(cp, key, authority);
    update = new Uint8Array(Y.encodeStateAsUpdate(doc));
    // Keep the existing native admission bound. A larger snapshot is refused before any write.
    if (update.length + input.length > MAX_BATCH_BYTES)
      throw new HistoryInstallSizeError(update.length + input.length);
    lifetime.assertCurrent();
    return {
      update,
      duplicate,
      installed: { hash, sequence, ...(event.version === 2 ? { receiveCuts: true as const } : {}) },
      heads: event.version === 2 ? cp.heads : null,
    };
  } catch (cause) {
    update?.fill(0);
    throw cause;
  } finally {
    doc?.destroy();
    key?.fill(0);
  }
}
