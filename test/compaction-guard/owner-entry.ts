// Disposable single-member Account. All client storage, including custody, lives in fake IndexedDB.
import 'fake-indexeddb/auto';
import { IDBFactory as FakeFactory } from 'fake-indexeddb';
export const usesFakeStorage = () => indexedDB instanceof FakeFactory;
export * from '../account-receive-editor/browser';
import { readPromotion, withPromotionRoot } from '../../src/crdt/promotionRecord';
import { withPromotionSlot } from '../../src/crdt/writeSession';
import { claimScope } from '../../src/crdt/localGenesisRecord';
import {
  fields,
  hex,
  hkdf,
  openCredential,
  openEnvelope,
  random,
} from '../../src/crdt/custodyCrypto';
import { heldInboundContext } from '../../src/crdt/inboundLedger';
import { captureRoute, makeSourceCapsule } from '../../src/crdt/sourceCapture';
import { extendSpoolWitness, encodeSpoolEntry, networkRoute } from '../../src/crdt/spoolRecord';
import { encodeDeliveryEntry } from '../../src/crdt/deliveryRecord';
import {
  counterPayload,
  recordAAD,
  recordStore,
  type RecordKind,
} from '../../src/crdt/contentRecord';
import { decodeNetworkEnvelope, sealNetworkEnvelope } from '../../account-protocol/envelope';
import { signSubmission } from '../../account-protocol/submission';
import { baselineCounterPayload } from '../../src/crdt/localBaselineAnchor';
import { deriveStoreName } from '../../src/crdt/storeName';
import { prepareAccountCustody } from '../../src/crdt/custody';
import { Y } from '../../src/crdt/yjs';
const encoder = new TextEncoder(),
  decoder = new TextDecoder();
const json = (value: unknown) => encoder.encode(JSON.stringify(value));
const req = <T>(r: IDBRequest<T>) =>
  new Promise<T>((yes, no) => {
    r.onsuccess = () => yes(r.result);
    r.onerror = () => no(r.error);
  });
const done = (t: IDBTransaction) =>
  new Promise<void>((yes, no) => {
    t.oncomplete = () => yes();
    t.onabort = () => no(t.error);
  });
export async function addPositions(
  slot: string,
  code: string,
  pairs: number,
  extra = 0,
  trimmedEmoji = false,
  predecessor?: { position: number; link: string },
) {
  if (!usesFakeStorage()) throw Error('Expected disposable database');
  return withPromotionSlot(slot, code, async (task) => {
    const v = await readPromotion(task, slot, code),
      scope = claimScope(v.claim);
    const marker = v.marker!;
    return withPromotionRoot(task, v.claim, v.record, code, async (root, subtle) => {
      const kg = await openEnvelope(scope, root, v.record.envelope!, subtle);
      const doc = new Y.Doc({ gc: false });
      const db = await req(
        indexedDB.open(await deriveStoreName(scope.principalId, scope.workspaceId)),
      );
      try {
        const route = captureRoute(marker),
          base = await heldInboundContext(marker, kg, subtle, route);
        const signer = await openCredential(scope, root, marker.credentials![1], subtle);
        const key = await hkdf(
          kg,
          new Uint8Array(),
          fields('done/store/v1', scope.workspaceId, v.record.store_id),
          { name: 'AES-GCM', length: 256 },
          ['encrypt'],
          subtle,
        );
        const metadata = await hkdf(
          kg,
          new Uint8Array(),
          fields(
            'done/content-metadata/v1',
            scope.slotId,
            scope.principalId,
            scope.workspaceId,
            v.record.store_id,
          ),
          { name: 'HMAC', hash: 'SHA-256', length: 256 },
          ['sign'],
          subtle,
        );
        const counter = await req(db.transaction('meta').objectStore('meta').get('counter'));
        const id = { ...scope, storeId: v.record.store_id, rootId: v.record.root_id };
        if (predecessor && (counter.v !== 5 || counter.baseline.revision !== 1))
          throw Error('Expected the committed first reduction before appending the suffix');
        let pending: {
          v: 1;
          gen: number;
          seq: number;
          kind: RecordKind;
          ct: Uint8Array<ArrayBuffer>;
          nonce: Uint8Array<ArrayBuffer>;
        }[] = [];
        async function put(kind: RecordKind, bytes: Uint8Array<ArrayBuffer>, event = false) {
          const h = { v: 1 as const, gen: 1, seq: counter.next_seq++, kind },
            nonce = random(12);
          const ct = new Uint8Array(
            await subtle.encrypt(
              { name: 'AES-GCM', iv: nonce, additionalData: recordAAD(id, h) },
              key,
              bytes,
            ),
          );
          pending.push({ ...h, nonce, ct });
          counter.reserved[1]++;
          if (event) counter.spool = await extendSpoolWitness(counter.spool, bytes, subtle);
        }
        async function flush() {
          counter.mac = new Uint8Array(
            await subtle.sign(
              'HMAC',
              metadata,
              predecessor ? baselineCounterPayload(id, counter) : counterPayload(id, counter),
            ),
          );
          const tx = db.transaction(['meta', 'content', 'outbound', 'heads'], 'readwrite');
          const completion = done(tx);
          for (const row of pending) tx.objectStore(recordStore(row.kind)).add(row, row.seq);
          tx.objectStore('meta').put(counter, 'counter');
          await completion;
          pending = [];
        }
        let update = new Uint8Array(),
          previous = predecessor?.link ?? '00'.repeat(32);
        doc.on('update', (u: Uint8Array) => {
          update = new Uint8Array(u);
        });
        const hash = async (b: Uint8Array<ArrayBuffer>) =>
          hex(new Uint8Array(await subtle.digest('SHA-256', b)));
        for (let i = 1; i <= pairs; i++) {
          const n = (predecessor?.position ?? 0) + i;
          doc.getText('master').insert(doc.getText('master').length, 'x');
          const capsule = makeSourceCapsule(route, [
            { actor: route.principal, kind: 'human', bytes: update },
          ]);
          await put('update', update);
          await put('outbound', capsule);
          await put(
            'heads',
            encodeSpoolEntry(
              {
                type: 'position',
                position: n,
                source: {
                  id: JSON.parse(decoder.decode(capsule))[2],
                  index: 0,
                  hash: await hash(capsule),
                },
              },
              route,
            ),
            true,
          );
          await put(
            'heads',
            encodeSpoolEntry({ type: 'attempt', position: n, attempt: n }, route),
            true,
          );
          const envelope = await sealNetworkEnvelope(
            { ...networkRoute(route), seq: n },
            { actor_id: route.principal, actor_kind: 'human', updates: [update] },
            kg,
            signer,
            random(12),
            subtle,
          );
          await put(
            'outbound',
            encodeSpoolEntry({ type: 'envelope', position: n, attempt: n, wire: envelope }, route),
            true,
          );
          const submission = await signSubmission(
            { envelope, parent: null, lineage: base.authority.lineage },
            signer,
          );
          await put(
            'outbound',
            encodeDeliveryEntry(
              { type: 'submission', position: n, wire: submission },
              route,
              base.authority,
            ),
            true,
          );
          const values = [
            'done/private-read/v2',
            2,
            base.service.id,
            base.service.origin,
            route.workspace,
            route.credential,
            route.credential,
            base.authority.lineage,
            base.authority.head,
            route.epoch,
            n - 1,
            1,
            '95'.repeat(32),
            30000,
          ];
          const request = json([
            ...values,
            hex(new Uint8Array(await subtle.sign('Ed25519', signer, json(values)))),
          ]);
          const subject = {
            workspace: route.workspace,
            credential: route.credential,
            position: n,
            epoch: route.epoch,
            digest: hex(decodeNetworkEnvelope(envelope).digest),
          };
          const result = await (
            window as unknown as {
              answerFixture(x: unknown): Promise<{ proof: number[]; page: number[]; link: string }>;
            }
          ).answerFixture({
            subject,
            previous,
            queryHash: await hash(request),
            wire: hex(envelope),
          });
          await put(
            'heads',
            encodeDeliveryEntry(
              { type: 'response', position: n, wire: new Uint8Array(result.proof) },
              route,
              base.authority,
            ),
            true,
          );
          await put('update', update);
          await put(
            'heads',
            json([
              'done/account-inbound/v1',
              1,
              base.baseline.id,
              base.authority.lineage,
              base.authority.head,
              route.credential,
              route.credential,
              'received',
              n,
              previous,
              result.link,
              hex(request),
              hex(new Uint8Array(result.page)),
            ]),
            true,
          );
          previous = result.link;
          if (i % 64 === 0 || i === pairs) await flush();
        }
        if (trimmedEmoji) {
          // Physical evidence retained by the historical merge: a state and an original
          // capsule, with neither independent half-deletion still present as a saved row.
          const text = doc.getText('master');
          text.insert(0, '📝');
          const original = update.slice();
          text.delete(0, 1);
          text.delete(0, 1);
          await put('state', new Uint8Array(Y.encodeStateAsUpdate(doc)));
          await put(
            'outbound',
            makeSourceCapsule(route, [{ actor: route.principal, kind: 'human', bytes: original }]),
          );
          await flush();
        }
        // Exact-depth fixture padding uses bare idempotent update rows from this same document.
        for (let i = 0; i < extra; i++) await put('update', update);
        if (extra) await flush();
        return { position: (predecessor?.position ?? 0) + pairs, link: previous };
      } finally {
        kg.fill(0);
        doc.destroy();
        db.close();
      }
    });
  });
}
export async function trim(slot: string, code: string) {
  return withPromotionSlot(slot, code, async (task) => {
    const v = await readPromotion(task, slot, code),
      scope = claimScope(v.claim);
    const owner = prepareAccountCustody(
      { ...scope, resolvePrincipal: () => scope.principalId },
      code,
      undefined,
      true,
    );
    try {
      await owner.initialize(task);
      return await owner.carrier.compact(task, () => {
        if (owner.journal.observedCharacters) throw Error('unexpected fixture journal');
      });
    } finally {
      owner.dispose();
    }
  });
}
export async function sizes(principal: string, workspace: string) {
  const db = await req(indexedDB.open(await deriveStoreName(principal, workspace)));
  try {
    return Object.fromEntries(
      await Promise.all(
        ['content', 'heads', 'outbound'].map(async (s) => [
          s,
          await req(db.transaction(s).objectStore(s).count()),
        ]),
      ),
    );
  } finally {
    db.close();
  }
}

// Probe only the live trim call. Fixture census, owner startup and journal flush are separate.
export async function measureRetained(
  trim: () => Promise<{ status: string; removed: readonly number[] }>,
) {
  const calls: string[] = [];
  const probe = await req(indexedDB.open('trim-observation'));
  const db = Object.getPrototypeOf(probe);
  probe.close();
  const transaction = db.transaction;
  db.transaction = function (...args: unknown[]) {
    calls.push('transaction');
    return transaction.apply(this, args);
  };
  try {
    const start = performance.now();
    const receipt = await trim();
    const elapsed = performance.now() - start;
    if (receipt.status !== 'retained' || receipt.removed.length || calls.length)
      throw Error('Ordinary Account trim reached storage or changed content');
    return elapsed;
  } finally {
    db.transaction = transaction;
  }
}

export { openOwnedSyncingAccountWorkspace } from '../../src/crdt/accountReceive';
