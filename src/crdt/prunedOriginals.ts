/** The last look at accepted uploads before the service removes them (phases 887 and 889).
 *
 * A snapshot keeps one of two edits that claim the same identifier. Making and verifying one now
 * refuse that (phase 884), but only for the uploads they read. A replay starts from the latest
 * snapshot and never reads what it covers, so one that an older build made can still hide a
 * contradiction, and so can a verification that was saved before the update. Pruning is the step
 * that cannot be undone. So whatever made the snapshots, every upload the service still has is
 * compared first, with each other and with the latest snapshot, including uploads that came after
 * that snapshot. The service signs where the surviving uploads begin and how far each stream goes.
 *
 * It throws `CoverageIdentityConflict` and nothing is sent. */
import type { AdmissionHistory } from '../../account-protocol/admissionHistory';
import type { HistoryCheckpointPage } from '../../account-protocol/historyExchange';
import type { HistoryCheckpoint, HistoryHead } from '../../account-protocol/historyCheckpoint';
import type { VerifiedMembership } from '../../account-protocol/membership';
import { historyCheckpointHash } from '../../account-protocol/historyCheckpoint';
import { HistoryReplyRefused } from '../account/historyHttp';
import { historyReplaySender } from '../account/historyRequestLifetime';
import type { HistoryRequests } from '../account/historyPacing';
import { reportEnrollmentProgress, type HistoryReplayProgress } from '../lib/enrollmentProgress';
import type { InboundLifetime } from './accountInbound';
import type { Bytes } from './custodyCrypto';
import { openHistoryCheckpoint } from './historyCheckpoint';
import { historyStreams } from './historyStream';
import { CoverageIdentityConflict } from './localBaselineError';
import { identityClaims } from './replayIdentity';
import { Y } from './yjs';

/** What was compared for one pair of snapshots. It holds the compared text, so its owner keeps it
 * only while the slices of one prune go on. */
export interface ComparedOriginals {
  readonly pair: string;
  readonly through: readonly HistoryHead[];
  readonly contradicts: ReturnType<typeof identityClaims>;
}
export interface PrunedOriginalsInput {
  history: AdmissionHistory;
  authorityAt(epoch: number, head: string): Promise<VerifiedMembership>;
  reader: { id: string; publicKey: string };
  /** Openers by generation, borrowed. A device added after a key change never had the earlier ones.
   * It cannot read uploads under them, and cannot compare them either. */
  keys: ReadonlyMap<number, Bytes>;
  /** The two admitted snapshots of the prune, already verified. It removes what `previous` covers. */
  latest: HistoryCheckpoint;
  previous: HistoryCheckpoint;
  /** The service's signed answer for this pair, already verified. */
  boundary: Pick<HistoryCheckpointPage, 'heads' | 'removed'>;
  /** What this owner compared before for the same pair. Then only later uploads are read. */
  known?: ComparedOriginals;
  lifetime: InboundLifetime;
  sign(message: Bytes): Promise<string>;
  read(request: Bytes): Promise<Bytes>;
  request?: HistoryRequests;
  progress?: (progress: HistoryReplayProgress) => void;
}

const NONE = { position: 0, link: '00'.repeat(32) };
export const comparedPair = async (latest: HistoryCheckpoint, previous: HistoryCheckpoint) =>
  (await historyCheckpointHash(latest)) + (await historyCheckpointHash(previous));

/** Returns what is compared now, and how many uploads were read for it. */
export async function comparePrunedOriginals(
  input: PrunedOriginalsInput,
): Promise<{ compared: ComparedOriginals; read: number }> {
  const { latest, previous, keys, boundary } = input,
    guard = () => input.lifetime.assertCurrent();
  guard();
  const { heads, removed = [] } = boundary,
    pair = await comparedPair(latest, previous),
    known = input.known?.pair === pair ? input.known : undefined;
  const at = (cuts: readonly HistoryHead[], id: string) =>
    cuts.find(({ credentialId }) => credentialId === id) ?? NONE;
  // A prune removes only what the older of two snapshots covers, now or in an earlier pair.
  for (const cut of removed) {
    const covered = at(previous.heads, cut.credentialId);
    if (
      cut.position > covered.position ||
      (cut.position === covered.position && cut.link !== covered.link)
    )
      throw new HistoryReplyRefused('integrity', Error('Pruned uploads exceed the older snapshot'));
  }
  if (removed.length !== heads.length)
    throw new HistoryReplyRefused('integrity', Error('Missing retention boundary'));
  let contradicts = known?.contradicts;
  if (!contradicts) {
    const { generation, epoch, epochHead } = latest.manifest,
      key = keys.get(generation),
      kept = key
        ? await openHistoryCheckpoint(latest, key, await input.authorityAt(epoch, epochHead))
        : new Y.Doc({ gc: false });
    try {
      guard();
      contradicts = identityClaims();
      contradicts(Y.encodeStateAsUpdate(kept));
    } finally {
      kept.destroy();
    }
  }
  const compare = contradicts,
    streams = historyStreams({
      history: input.history,
      baseline: { kind: 'history-checkpoint', id: await historyCheckpointHash(latest) },
      reader: input.reader,
      keys,
      lifetime: input.lifetime,
      sign: input.sign,
      send: historyReplaySender(input.lifetime, input.request),
    });
  const parts = heads.map((cut) => ({
    cut,
    from: known
      ? at(known.through, cut.credentialId)
      : removed.find(({ credentialId }) => credentialId === cut.credentialId)!,
  }));
  const total = parts.reduce((sum, { cut, from }) => sum + cut.position - from.position, 0);
  let completed = 0;
  const progress = () => {
    guard();
    reportEnrollmentProgress(input.progress, {
      stage: 'history',
      completed,
      total: Number.isSafeInteger(total) ? total : null,
    });
  };
  if (total) progress();
  for (const { cut, from } of parts)
    await streams.read(
      cut,
      from,
      input.read,
      (updates) => {
        for (const update of updates) if (compare(update)) throw new CoverageIdentityConflict();
      },
      (count) => {
        completed += count;
        progress();
      },
      true,
    );
  guard();
  return {
    compared: { pair, through: structuredClone(heads), contradicts: compare },
    read: completed,
  };
}
