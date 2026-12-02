// Laboratory entry only for the disposable publisher created by this test. Sign through
// the real factor-held slot; no credential key or generation key leaves this callback.
import { Y } from '../../../src/crdt/yjs';
import { withPromotionSlot } from '../../../src/crdt/writeSession';
import { readPromotion, withPromotionRoot } from '../../../src/crdt/promotionRecord';
import { claimScope } from '../../../src/crdt/localGenesisRecord';
import { openCredential, openEnvelope, random } from '../../../src/crdt/custodyCrypto';
import { decodeNetworkEnvelope, sealNetworkEnvelope } from '../../../account-protocol/envelope';
import { decodeSubmission, signSubmission } from '../../../account-protocol/submission';

import { prepareAccountCustody } from '../../../src/crdt/custody';
import { heldCaptureRoute } from '../../../src/crdt/accountSuccessor';
import { heldInboundContext, inspectInbound } from '../../../src/crdt/inboundLedger';
import { encodeSpoolEntry, extendSpoolWitness } from '../../../src/crdt/spoolRecord';
import { encodeDeliveryEntry } from '../../../src/crdt/deliveryRecord';
import {
  makeSourceCapsule,
  decodeSourceCapsule,
  eraseCapsule,
} from '../../../src/crdt/sourceCapture';
import { hex } from '../../../src/crdt/custodyCrypto';
import type { Bytes } from '../../../src/crdt/custodyCrypto';

const retain = async (
  slot: string,
  code: string,
  fixture: { wires: number[][]; updates: number[][] },
  replies: number[][],
) => {
  if (
    location.hostname !== 'localhost' ||
    ![64, 4098].includes(fixture.wires.length) ||
    replies.length !== fixture.wires.length
  )
    throw Error('Disposable localhost fixture only');
  return withPromotionSlot(slot, code, async (task) => {
    const state = await readPromotion(task, slot, code);
    return withPromotionRoot(task, state.claim, state.record, code, async (root, subtle) => {
      const scope = claimScope(state.claim),
        route = await heldCaptureRoute(state.marker!);
      const key = await openEnvelope(scope, root, state.record.envelope!, subtle);
      const owner = prepareAccountCustody(
        { ...scope, resolvePrincipal: () => scope.principalId },
        code,
        undefined,
        true,
      );
      try {
        await owner.initialize(task);
        const base = await heldInboundContext(state.marker!, key, subtle, route);
        const existing = inspectInbound(await owner.carrier.load(task), route, base).delivery.spool;
        let attempt = existing.attempts;
        let witness = await owner.carrier.spoolWitness(task);
        const add = async (kind: 'outbound' | 'heads', bytes: Bytes) => {
          const after = await extendSpoolWitness(witness, bytes, subtle);
          await owner.carrier.appendSpool(task, { kind, bytes }, { before: witness, after });
          witness = after;
        };
        for (let i = 0; i < replies.length; i++) {
          const submission = new Uint8Array(fixture.wires[i]!),
            wire = decodeSubmission(submission).envelope;
          const { seq: position } = decodeNetworkEnvelope(wire),
            update = new Uint8Array(fixture.updates[i]!);
          if (position !== existing.positions.length + 1 + i)
            throw Error('Local spool and service fixture start differ');
          const capsule = makeSourceCapsule(route, [
            { actor: route.principal, kind: 'human', bytes: update },
          ]);
          const opened = decodeSourceCapsule(capsule, route);
          const source = {
            id: opened.id,
            index: 0,
            hash: hex(new Uint8Array(await subtle.digest('SHA-256', capsule))),
          };
          eraseCapsule(opened);
          await owner.carrier.append(task, [
            { kind: 'update', bytes: update },
            { kind: 'outbound', bytes: capsule },
          ]);
          await add('heads', encodeSpoolEntry({ type: 'position', position, source }, route));
          await add(
            'heads',
            encodeSpoolEntry({ type: 'attempt', position, attempt: ++attempt }, route),
          );
          await add(
            'outbound',
            encodeSpoolEntry({ type: 'envelope', position, attempt, wire }, route),
          );
          await add(
            'outbound',
            encodeDeliveryEntry(
              { type: 'submission', position, wire: submission },
              route,
              base.authority,
            ),
          );
          await add(
            'heads',
            encodeDeliveryEntry(
              { type: 'response', position, wire: new Uint8Array(replies[i]!) },
              route,
              base.authority,
            ),
          );
        }
      } finally {
        owner.dispose();
        key.fill(0);
      }
    });
  });
};
const provision = async (slot: string, code: string, sample: number[], count: number) => {
  if (location.hostname !== 'localhost' || ![64, 4098].includes(count))
    throw Error('Disposable localhost fixture only');
  return withPromotionSlot(slot, code, async (task) => {
    const state = await readPromotion(task, slot, code);
    return withPromotionRoot(task, state.claim, state.record, code, async (root, subtle) => {
      const scope = claimScope(state.claim),
        sampleRequest = decodeSubmission(new Uint8Array(sample));
      const header = decodeNetworkEnvelope(sampleRequest.envelope);
      if (header.workspace_id !== scope.workspaceId) throw Error('Wrong fixture workspace');
      const signer = await openCredential(scope, root, state.marker!.credentials![1], subtle);
      const key = await openEnvelope(scope, root, state.record.envelope!, subtle);
      const doc = new Y.Doc({ gc: false }),
        text = doc.getText('master');
      let update: Uint8Array<ArrayBuffer> | undefined;
      const wires: number[][] = [],
        updates: number[][] = [];
      doc.on('update', (u: Uint8Array) => {
        update = new Uint8Array(u);
      });
      try {
        for (let i = 1; i <= count; i++) {
          update = undefined;
          if (i === count) text.insert(text.length, 'End of directly provisioned joining history');
          else if (text.length) text.delete(0, 1);
          else text.insert(0, 'x');
          if (!update) throw Error('Missing fixture edit');
          updates.push(Array.from(update));
          const envelope = await sealNetworkEnvelope(
            { ...header, seq: header.seq + i },
            { actor_id: scope.principalId, actor_kind: 'human', updates: [update] },
            key,
            signer,
            random(12),
            subtle,
          );
          wires.push(
            Array.from(
              await signSubmission(
                { lineage: sampleRequest.lineage, envelope, parent: null },
                signer,
                subtle,
              ),
            ),
          );
        }
        return { wires, updates };
      } finally {
        key.fill(0);
        doc.destroy();
      }
    });
  });
};
Object.assign(globalThis, { __signJoinFixture: provision, __retainJoinFixture: retain });
