// @vitest-environment node
import { expect, it } from 'vitest';
import { verifyInboundPage } from '../src/crdt/accountInbound';
import { replayHandoffStream } from '../src/crdt/handoffHistory';
import { hasPendingUpdates, sameDocState, Y } from '../src/crdt/yjs';
import { A, entry, packet } from './account-inbound/fixtures';
import { context, eventWire, hex, live } from './account-inbound-codecs/oracle';

it('reopens the exact saved prefix and continues below the advertised service head', async () => {
  const end = process.env['HANDOFF_DEEP_HISTORY'] === '1' ? 4098 : 34;
  const handoff = 32;
  const writer = new Y.Doc({ gc: false });
  const reader = new Y.Doc({ gc: false });
  try {
    writer.clientID = 411;
    const source = writer.getText('master');
    const base = context();
    let receiving = base;
    let previous = base.prefix.link;
    const saved: string[] = [];
    for (let position = 1; position <= end; position++) {
      const before = Y.encodeStateVector(writer);
      source.insert(source.length, position === end ? ' END' : 'x');
      const nonce = Buffer.alloc(12);
      nonce.writeUInt32BE(position, 8);
      const e = entry(
        { publisher: A, updates: [Uint8Array.from(Y.encodeStateAsUpdate(writer, before))] },
        position,
        previous,
        { nonce },
      );
      const wire = packet(e, end, position);
      previous = e.link;
      if (position <= handoff) {
        saved.push(hex(eventWire(e, base, wire)));
        if (position === handoff) {
          const reopened = await replayHandoffStream(reader, base, saved, undefined, live);
          receiving = reopened.context;
          expect(receiving.prefix).toEqual({
            position: handoff,
            link: e.link,
            observedThrough: end,
          });
          expect(hasPendingUpdates(reader)).toBe(false);
          expect(reader.getText('master').toString()).toBe('x'.repeat(handoff));
          for (const record of reopened.records) {
            record.record.fill(0);
            for (const update of record.updates) update.fill(0);
          }
        }
        continue;
      }
      if (position === handoff + 1) {
        const wrongLink = { ...receiving, prefix: { ...receiving.prefix, link: 'ff'.repeat(32) } };
        await expect(verifyInboundPage(wrongLink, wire.request, wire.page, live)).rejects.toThrow();
      }
      const accepted = await verifyInboundPage(receiving, wire.request, wire.page, live);
      if (accepted.kind !== 'received')
        throw Error('Expected the next contiguous received position');
      for (const update of accepted.updates) {
        Y.applyUpdate(reader, update);
        update.fill(0);
      }
      accepted.record.fill(0);
      receiving.prefix = {
        position: accepted.position,
        link: accepted.link,
        observedThrough: accepted.through,
      };
    }
    expect(receiving.prefix).toEqual({ position: end, link: previous, observedThrough: end });
    expect(hasPendingUpdates(reader)).toBe(false);
    expect(sameDocState(reader, writer)).toBe(true);
    expect(reader.getText('master').toString().endsWith(' END')).toBe(true);
  } finally {
    writer.destroy();
    reader.destroy();
  }
}, 120000);
