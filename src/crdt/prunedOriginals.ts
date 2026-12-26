/** The last look at accepted uploads before the service removes them (phase 887).
 *
 * A snapshot keeps one of two edits that claim the same identifier. Making and verifying one now
 * refuse that (phase 884), but only for the uploads they read. A replay starts from the latest
 * snapshot and never reads what it covers, so one that an older build made can still hide a
 * contradiction, and so can a verification that was saved before the update. Pruning is the step
 * that cannot be undone. So whatever made the snapshots, the uploads a prune would remove are first
 * compared with each other, with the later ones the latest snapshot covers, and with that snapshot.
 *
 * It throws `CoverageIdentityConflict` and nothing is sent. It keeps nothing. */
import type { AdmissionHistory } from '../../account-protocol/admissionHistory';
import type { HistoryCheckpoint } from '../../account-protocol/historyCheckpoint';
import type { VerifiedMembership } from '../../account-protocol/membership';
import { historyCheckpointHash } from '../../account-protocol/historyCheckpoint';
import { HistoryTransportUnavailable } from '../account/historyHttp';
import { historyReplaySender } from '../account/historyRequestLifetime';
import type { HistoryRequests } from '../account/historyPacing';
import { reportEnrollmentProgress, type HistoryReplayProgress } from '../lib/enrollmentProgress';
import type { InboundLifetime } from './accountInbound';
import type { Bytes } from './custodyCrypto';
import { openHistoryCheckpoint } from './historyCheckpoint';
import { historyStreams } from './historyStream';
import { replayIdentity } from './replayIdentity';
import { Y } from './yjs';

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
  lifetime: InboundLifetime;
  sign(message: Bytes): Promise<string>;
  /** One read. Undefined only when the service says that it no longer has the first upload asked
   * for. Any other failure throws. */
  read(request: Bytes): Promise<Bytes | undefined>;
  request?: HistoryRequests;
  progress?: (progress: HistoryReplayProgress) => void;
}

const NONE = { position: 0, link: '00'.repeat(32) };
const changed = () =>
  new HistoryTransportUnavailable('Accepted writing changed while it was compared', {
    code: 'history-refused',
  });

export async function comparePrunedOriginals(input: PrunedOriginalsInput): Promise<void> {
  const { latest, previous, keys } = input,
    guard = () => input.lifetime.assertCurrent();
  guard();
  const { generation, epoch, epochHead } = latest.manifest,
    key = keys.get(generation),
    kept = key
      ? await openHistoryCheckpoint(latest, key, await input.authorityAt(epoch, epochHead))
      : new Y.Doc({ gc: false });
  let compare: ReturnType<typeof replayIdentity>;
  try {
    guard();
    compare = replayIdentity(kept);
  } finally {
    kept.destroy();
  }
  const streams = historyStreams({
    history: input.history,
    baseline: { kind: 'history-checkpoint', id: await historyCheckpointHash(latest) },
    reader: input.reader,
    keys,
    lifetime: input.lifetime,
    sign: input.sign,
    send: historyReplaySender(input.lifetime, input.request),
  });
  /** Whether the service still has the upload after this position. */
  const has = async (credentialId: string, after: number) => {
    const { request, reply } = await streams.ask(credentialId, after, 1, input.read);
    request.fill(0);
    reply?.fill(0);
    guard();
    return !!reply;
  };
  /** How many uploads of this stream earlier prunes removed. They always remove the oldest ones, but
   * the snapshot that says how far they went is itself gone, so this finds the edge by halving. */
  const removed = async (credentialId: string, end: number) => {
    if (await has(credentialId, 0)) return 0;
    let gone = 0,
      edge = end;
    while (edge - gone > 1) {
      const middle = gone + Math.floor((edge - gone) / 2);
      if (await has(credentialId, middle)) edge = middle;
      else gone = middle;
    }
    // A passing refusal looks the same as a removed upload, and would leave uploads uncompared.
    if (await has(credentialId, gone)) throw changed();
    return edge;
  };
  const parts = [];
  for (const cut of latest.heads) {
    const covered =
      previous.heads.find(({ credentialId }) => credentialId === cut.credentialId) ?? NONE;
    const position = covered.position ? await removed(cut.credentialId, covered.position) : 0;
    const unlinked = position > 0 && position < covered.position;
    const { link } = position === covered.position ? covered : NONE;
    parts.push({ cut, from: { position, link }, unlinked });
  }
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
  progress();
  for (const { cut, from, unlinked } of parts)
    await streams.read(
      cut,
      from,
      async (request) => {
        const page = await input.read(request);
        if (!page) throw changed();
        return page;
      },
      (updates) => updates.forEach(compare),
      (count) => {
        completed += count;
        progress();
      },
      { unlinked },
    );
  guard();
}
