import { expect } from 'vitest';
import {
  createAdmissionOwner,
  CONTENT_MAINTENANCE_IDLE_MS,
  CONTENT_MAINTENANCE_RECORDS,
  type OwnedReceiveQueue,
  type AdmissionCarrier,
} from '../../src/crdt/admissionQueue';
import type { Bytes } from '../../src/crdt/custodyCrypto';
import { Y } from '../../src/crdt/yjs';

// The measured storage is independent of the editor. Feed the actual new content frames to its
// native admission accounting, with the existing document as a single opening frame. This avoids
// counting the starting backlog itself as 128 newly accepted edits.
export async function scheduler(seed: Bytes[], trim?: () => Promise<void>) {
  let request!: OwnedReceiveQueue;
  let fired = 0;
  const abort = new AbortController();
  const carrier = {
    state: 'active',
    signal: abort.signal,
    async loadRecovery() {
      return {
        records: seed.length
          ? [{ kind: 'state', seq: 1, gen: 1, bytes: Y.mergeUpdates(seed) }]
          : [],
        journal: [],
      };
    },
    async close() {
      abort.abort();
    },
    async compactContent() {
      if (trim) await trim();
      fired++;
      return {
        status: 'retained',
        stateSequence: null,
        removed: [],
        generation: 1,
        storeId: 'probe',
      };
    },
  } as unknown as AdmissionCarrier;
  const owner = await createAdmissionOwner(
    carrier,
    {
      validateReceive() {},
      prepare() {
        throw Error('unexpected local preparation');
      },
    },
    (enqueue) => {
      request = enqueue;
    },
  );
  const idle = () =>
    new Promise((resolve) => setTimeout(resolve, CONTENT_MAINTENANCE_IDLE_MS + 40));
  async function deliver(rows: Bytes[]) {
    await request(Uint8Array.of(1), async (_, promote) => promote(rows));
  }
  return {
    close: () => owner.close(),
    async window(frames: Bytes[]) {
      expect(frames.length).toBe(CONTENT_MAINTENANCE_RECORDS);
      const before = fired;
      await deliver(frames.slice(0, -1));
      await idle();
      expect(fired).toBe(before);
      await deliver(frames.slice(-1));
      await idle();
      expect(fired).toBe(before + 1);
    },
  };
}
