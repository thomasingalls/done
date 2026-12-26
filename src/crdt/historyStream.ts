/** Reads one publisher's accepted uploads from the service, page by page. Every page is verified
 * before its uploads are lent out, and they are erased as soon as the visitor returns. Shared by the
 * cold replay (historySource.ts) and the comparison before a prune (prunedOriginals.ts). */
import {
  historyMembership,
  historyPublisher,
  type AdmissionHistory,
} from '../../account-protocol/admissionHistory';
import { membershipState } from '../../account-protocol/membership';
import {
  encodeInboundRequest,
  inboundRequestMessage,
} from '../../account-protocol/inboundTransport';
import { READ_COUNT_LIMIT } from '../../account-protocol/deliveryTransport';
import { historyReplayTurns } from '../account/historyReplayBound';
import type { historyReplaySender } from '../account/historyRequestLifetime';
import {
  verifyHistoryPage,
  type InboundContext,
  type InboundLifetime,
  type PartlyPruned,
} from './accountInbound';
import { hex, random, type Bytes } from './custodyCrypto';

type Cut = { credentialId: string; position: number; link: string };

export function historyStreams(input: {
  history: AdmissionHistory;
  baseline: InboundContext['baseline'];
  reader: { id: string; publicKey: string };
  /** Openers by generation, borrowed. The current generation's is required. */
  keys: ReadonlyMap<number, Bytes>;
  lifetime: InboundLifetime;
  sign(message: Bytes): Promise<string>;
  send: ReturnType<typeof historyReplaySender>;
}) {
  const { history, keys, lifetime, sign, send } = input,
    p = membershipState(historyMembership(history)),
    guard = () => lifetime.assertCurrent(),
    turns = historyReplayTurns(guard);
  /** Builds, signs and sends one read. `dispatch` borrows the request, which is erased here. */
  const ask = async <T>(
    credentialId: string,
    after: number,
    limit: number,
    dispatch: (request: Bytes) => Promise<T>,
  ) => {
    // Phase 578: built and signed inside the attempt, so a wait for the allowance comes before
    // signing, and a request refused for capacity is signed afresh.
    return send(
      async (expires) => {
        const body = {
          serviceId: p.pin.serviceId,
          origin: p.pin.origin,
          workspace: p.workspaceId,
          reader: input.reader.id,
          publisher: credentialId,
          lineage: p.lineageId,
          head: p.head,
          epoch: p.epoch,
          after,
          limit,
          nonce: hex(random(32)),
          expires,
          signature: '00'.repeat(64),
        };
        body.signature = await sign(inboundRequestMessage(body));
        return body;
      },
      async (body) => {
        const request = encodeInboundRequest(body);
        try {
          guard();
          return { request, reply: await dispatch(request) };
        } catch (cause) {
          request.fill(0);
          throw cause;
        }
      },
    );
  };
  return {
    ask,
    async read(
      cut: Cut,
      before: { position: number; link: string },
      read: (request: Bytes) => Promise<Bytes>,
      visit: (updates: readonly Bytes[]) => void,
      accepted: (count: number) => void,
      pruned?: PartlyPruned,
    ) {
      if (before.position === cut.position) return;
      const publisher = historyPublisher(history, cut.credentialId);
      const context: InboundContext = {
        baseline: input.baseline,
        service: { id: p.pin.serviceId, origin: p.pin.origin },
        authority: publisher.current,
        history: publisher,
        creatingCredential: publisher.credential,
        reader: { ...input.reader, active: true },
        publisher: {
          id: publisher.credential,
          publicKey: publisher.signingKey,
          principal: publisher.principal,
          system: true,
          active: true,
        },
        generation: p.generation,
        generationKey: keys.get(p.generation)!,
        retainedGenerationKeys: new Map([...keys].filter(([g]) => g < p.generation)),
        prefix: { position: before.position, link: before.link, observedThrough: before.position },
      };
      let unlinked = !!pruned?.unlinked;
      while (context.prefix.position < cut.position) {
        guard();
        const after = context.prefix.position,
          limit = Math.min(READ_COUNT_LIMIT, cut.position - after, turns.remaining);
        let request: Bytes | undefined,
          page: Bytes | undefined,
          result: Awaited<ReturnType<typeof verifyHistoryPage>> | undefined;
        try {
          // A byte-limited page can be shorter than its requested entry count. Its verified next
          // position determines the next request; never speculate a fixed stride.
          ({ request, reply: page } = await ask(publisher.credential, after, limit, read));
          guard();
          result = await verifyHistoryPage(
            context,
            request,
            page,
            cut,
            lifetime,
            pruned && { unlinked },
          );
          unlinked = false;
          visit(result.updates);
          context.prefix = {
            position: result.position,
            link: result.link,
            observedThrough: result.through,
          };
          accepted(result.count);
        } finally {
          request?.fill(0);
          page?.fill(0);
          for (const bytes of result?.updates ?? []) bytes.fill(0);
        }
        await turns.accepted(context.prefix.position - after);
      }
    },
  };
}
