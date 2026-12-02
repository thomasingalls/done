// Generated, signed histories on a private fake IndexedDB factory. Bulk creation only
// substitutes for typing the fixture. The real owner authenticates the allocation and rows.
import { IDBFactory, IDBKeyRange } from 'fake-indexeddb';
import { vi } from 'vitest';
import { memberFixture } from '../local-baseline/fixtures.mjs';
import { cryptFor, keys } from '../local-baseline/anchor-fixture';
import { task } from '../local-baseline/preparation-owner-fixture';
import { appendGroup } from '../compaction-guard/group.mjs';
import { createContentOwner } from '../../src/crdt/contentStore';
import { openContentDb, contentTransaction } from '../../src/crdt/contentDatabase';
import { deriveStoreName } from '../../src/crdt/storeName';
import {
  CONTENT_STORES,
  counterPayload,
  emptySpoolWitness,
  recordStore,
} from '../../src/crdt/contentRecord';
import { extendSpoolWitness } from '../../src/crdt/spoolRecord';
import { Y } from '../../src/crdt/yjs';

export async function depthStore() {
  vi.stubGlobal('indexedDB', new IDBFactory());
  vi.stubGlobal('IDBKeyRange', IDBKeyRange);
  for (const option of ['BASELINE_READ', 'BASELINE_INSTALL', 'RETENTION', 'RETENTION_RESUME'])
    vi.stubEnv('VITE_ACCOUNT_' + option, '1');
  vi.stubEnv('VITE_ACCOUNT_HISTORY_AUTO', '0');
  vi.stubEnv('PROD', true);
  const member = await memberFixture();
  const scope = member.ctx.identity;
  const crypt = {
    ...cryptFor(scope, await keys()),
    reuseOpened: true,
    exactBaselineReuse: true,
    readBaseline: true,
    baseline: async () => member.ctx,
  };
  const makeOwner = () => createContentOwner(scope, 1, crypt, 'account');
  const owner = makeOwner();
  const intent = '04'.repeat(16);
  await owner.initialize(task, { intent, checkCreation() {} });
  await owner.enableSpool(task);
  const db = await openContentDb(
    task,
    await deriveStoreName(scope.principalId, scope.workspaceId),
    false,
  );
  let count = 0,
    witness = emptySpoolWitness();
  const doc = new Y.Doc({ gc: false });
  // One continuous producer with a different client id from the peer, including at depth.
  doc.clientID = member.rows.length + 23;
  async function own() {
    const sv = Y.encodeStateVector(doc);
    const text = doc.getText('own');
    text.insert(text.length, 'x');
    await member.appendOwn('accepted', Y.encodeStateAsUpdate(doc, sv));
  }
  async function grow(ownCount, peerCount, grouped = false) {
    for (let i = 0; i < ownCount; i++) await own();
    for (let i = 0; i < peerCount; i++) {
      if (grouped) await appendGroup(member);
      else await member.appendPeer();
    }
    const first = count;
    while (count < member.rows.length) {
      const batch = member.rows.slice(count, count + 256);
      const sealed = [];
      for (const r of batch) {
        if (
          r.kind === 'heads' ||
          (r.kind === 'outbound' &&
            !new TextDecoder()
              .decode(r.bytes.subarray(0, 30))
              .startsWith('["done/source-capture/v1"'))
        )
          witness = await extendSpoolWitness(witness, r.bytes, crypto.subtle);
        sealed.push(await crypt.seal(task, { v: 1, seq: r.seq, gen: 1, kind: r.kind }, r.bytes));
      }
      count += sealed.length;
      const counter = {
        v: 2,
        spool: witness,
        store_id: scope.storeId,
        intent,
        active_gen: 1,
        next_seq: count + 1,
        reserved: { 1: count },
        mac: new Uint8Array(32),
      };
      counter.mac = await crypt.sign(task, counterPayload(scope, counter));
      await contentTransaction(db, task, [...CONTENT_STORES], 'readwrite', (tx, result) => {
        for (const r of sealed) tx.objectStore(recordStore(r.kind)).add(r, r.seq);
        tx.objectStore('meta').put(counter, 'counter');
        result(undefined);
      });
    }
    return member.rows
      .slice(first)
      .filter((r) => r.kind === 'update')
      .map((r) => r.bytes);
  }
  return {
    owner,
    makeOwner,
    db,
    crypt,
    grow,
    count: () => count,
    close() {
      owner.dispose();
      db.close();
      member.clear();
      doc.destroy();
    },
  };
}
