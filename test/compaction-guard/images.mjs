import { IDBFactory } from 'fake-indexeddb';
import { expect } from 'vitest';
import {
  CONTENT_STORES,
  counterPayload,
  recordStore,
  parseCounter,
  parseStoredRecord,
} from '../../src/crdt/contentRecord';
import { compactContent } from '../../src/crdt/contentCompaction';
import { task } from '../local-baseline/preparation-owner-fixture';
import { diskImage } from '../coverage-identity/planner-dry-run';

// Fresh fake-IDB database per detached cold image. Materialization and signing happen outside the clock.
export async function image(rows, counter, scope, crypt) {
  const factory = new IDBFactory();
  const db = await new Promise((yes, no) => {
    const req = factory.open('cut', 1);
    req.onupgradeneeded = () => {
      for (const n of CONTENT_STORES) req.result.createObjectStore(n);
    };
    req.onsuccess = () => yes(req.result);
    req.onerror = () => no(req.error);
  });
  await new Promise((yes, no) => {
    const tx = db.transaction([...CONTENT_STORES], 'readwrite');
    for (const r of rows) tx.objectStore(recordStore(r.kind)).add(r, r.seq);
    tx.objectStore('meta').add(counter, 'counter');
    tx.oncomplete = () => yes();
    tx.onabort = () => no(tx.error);
  });
  async function read() {
    const inventory = await diskImage(db);
    const [keys, values] = inventory.meta;
    expect(keys).toEqual(['counter']);
    return {
      counter: parseCounter(values[0], scope, counter.intent),
      rows: CONTENT_STORES.filter((n) => n !== 'meta').flatMap((store) => {
        const [keys, values] = inventory[store];
        return keys.map((key, i) => ({ key, store, value: values[i] }));
      }),
    };
  }
  async function authenticate(s) {
    if (!(await crypt.verify(task, counterPayload(scope, s.counter), s.counter.mac)))
      throw Error('counter MAC');
    const seen = new Set(),
      out = [];
    for (const disk of s.rows) {
      const r = parseStoredRecord(disk.value);
      if (
        disk.key !== r.seq ||
        recordStore(r.kind) !== disk.store ||
        seen.has(r.seq) ||
        r.gen !== 1 ||
        r.seq >= s.counter.next_seq
      )
        throw Error('physical placement');
      seen.add(r.seq);
      out.push({ seq: r.seq, gen: r.gen, kind: r.kind, bytes: await crypt.open(task, r) });
    }
    return out.sort((a, b) => a.seq - b.seq);
  }
  async function proposal() {
    let candidate;
    const stop = Error('pre-reservation probe');
    try {
      await compactContent(task, {
        scope,
        generation: 1,
        intent: counter.intent,
        db,
        read,
        authenticate,
        checkJournal() {},
        async publish(bytes) {
          candidate = bytes.slice();
          throw stop;
        },
      });
    } catch (e) {
      if (e !== stop) throw e;
    }
    return candidate;
  }
  return { db, read, authenticate, proposal };
}
