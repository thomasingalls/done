// Cost experiment for the generated first-conversion fixture. No released reader imports this file.
import { contentTransaction, observeContentWrites } from '../../src/crdt/contentDatabase';
import { assertRetentionInventory } from '../../src/crdt/localRetentionPlan';
import { baselineChunkKey } from '../../src/crdt/localBaselineAnchor';
import { hex, concat } from '../../src/crdt/custodyCrypto';
import { sameBytes } from '../../src/crdt/verifiedRecords';

export const aux = 'measured-retirement';
export const chunkRange = () => IDBKeyRange.bound(['local-baseline', 0], ['local-baseline', []]);
const active = new Map();
const clock = () => performance.timeOrigin + performance.now();
const encode = (v) => new TextEncoder().encode(JSON.stringify(v));
const digest = async (v) => new Uint8Array(await crypto.subtle.digest('SHA-256', v));
const assert = (ok, message) => {
  if (!ok) throw Error('Disposable switch: ' + message);
};
const equal = (a, b) =>
  assertRetentionInventory(
    { rows: [], metadata: [{ key: 'checked', value: a }] },
    { rows: [], metadata: [{ key: 'checked', value: b }] },
  );

export const switched = (db) => active.has(db.name);
export const liveRange = (db, name) =>
  name !== 'meta' && active.has(db.name) ? IDBKeyRange.lowerBound(active.get(db.name)) : undefined;

export async function stageSwitch(task, owner, reserved, next, chunks, inventory) {
  assert(
    ['localhost', '127.0.0.1'].includes(location.hostname) &&
      owner.db.objectStoreNames.contains(aux),
    'disposable origin and layout required',
  );
  assert(!reserved.baseline && inventory.metadata.length === 1, 'first conversion required');
  const hashes = [];
  for (let i = 0; i < inventory.rows.length; i += 128) {
    const parts = [];
    for (const { store, key, value: r } of inventory.rows.slice(i, i + 128)) {
      parts.push(
        encode([store, key, r.v, r.gen, r.seq, r.kind, r.nonce.length, r.ct.length]),
        r.nonce,
        r.ct,
      );
    }
    hashes.push(hex(await digest(concat(...parts))));
  }
  const pointer = next.baseline;
  const body = encode([
    'generated-retirement/v1',
    owner.identity,
    pointer,
    hashes.length,
    hex(await digest(encode(hashes))),
    inventory.rows.length,
    0,
  ]);
  const head = { body, mac: await owner.crypt.sign(task, body) };
  await contentTransaction(
    owner.db,
    task,
    [aux, 'meta'],
    'readwrite',
    (tx, _value, guard) => {
      const meta = tx.objectStore('meta'),
        a = tx.objectStore(aux),
        request = meta.get('counter');
      request.onsuccess = () =>
        guard(() => {
          equal(request.result, reserved);
          owner.checkCommit();
          hashes.forEach((hash, i) => a.add(hash, ['block', i]));
          a.add(head, 'staged');
          chunks.forEach((chunk, i) => a.add(chunk, baselineChunkKey(i)));
        });
    },
    'strict',
  );
  const observer = observeContentWrites(owner.db.name);
  return {
    observer,
    version: observer.version(),
    reserved,
    next,
    head,
    rows: inventory.rows.length,
    expected: structuredClone({
      rows: [],
      metadata: [
        { key: 'counter', value: next },
        ...chunks.map((value, i) => ({ key: baselineChunkKey(i), value })),
      ],
    }),
  };
}

export async function selectSwitch(task, owner, staged, cut, beforeMutation) {
  const { reserved, next, head } = staged;
  await task.wait(owner.assertCurrent);
  owner.checkCommit();
  cut.check();
  const stats = (globalThis.smallSwitch = {
    rows: staged.rows,
    chunks: next.baseline.chunks,
    fullRetries: 0,
    fullReplays: 0,
    bytes: next.baseline.bytes,
  });
  assert(staged.observer.version() === staged.version, 'invalidated staged source');
  stats.begin = clock();
  await contentTransaction(
    owner.db,
    task,
    ['meta', 'content', 'outbound', 'heads', aux],
    'readwrite',
    (tx, _result, guard) => {
      const meta = tx.objectStore('meta'),
        a = tx.objectStore(aux);
      const prev = meta.get('counter'),
        prevHead = a.get('active'),
        saved = a.get('staged');
      const suffix = ['heads', 'content', 'outbound'].map((name) =>
        tx.objectStore(name).openKeyCursor(IDBKeyRange.lowerBound(next.baseline.firstSequence)),
      );
      suffix.at(-1).onsuccess = () =>
        guard(() => {
          assert(staged.observer.version() === staged.version + 1, 'intervening content writer');
          equal(prev.result, reserved);
          equal(saved.result, head);
          assert(
            prevHead.result === undefined && suffix.every((r) => !r.result),
            'active head or suffix changed',
          );
          owner.checkCommit();
          cut.last();
          beforeMutation();
          stats.write = clock();
          const p = meta.put(next, 'counter');
          const h = a.put(head, 'active');
          p.onsuccess = () => {
            stats.counterSuccess = clock();
          };
          h.onsuccess = () => {
            stats.headSuccess = clock();
          };
          const channel = new BroadcastChannel('generated-reduction-measure');
          channel.postMessage([globalThis.effectIds.at(-1)[0], 'exchange']);
          channel.close();
        });
    },
    'strict',
  );
  stats.complete = clock();
  staged.observer.dispose();
  const stored = await contentTransaction(
    owner.db,
    task,
    [aux, 'meta'],
    'readonly',
    (tx, set, guard) => {
      const c = tx.objectStore('meta').get('counter'),
        h = tx.objectStore(aux).get('active');
      h.onsuccess = () =>
        guard(() => {
          equal(c.result, next);
          set(h.result);
        });
    },
  );
  equal(stored, head);
  assert(await owner.crypt.verify(task, stored.body, stored.mac), 'committed head MAC');
  assert(sameBytes(stored.body, head.body), 'committed head identity');
  active.set(owner.db.name, next.baseline.firstSequence);
  stats.headChecked = clock();
  return staged.expected;
}

export function recordFoldDecision(eligible) {
  const stat = globalThis.smallSwitch;
  if (stat && !stat.reopened) stat.foldEligible = eligible;
  return eligible;
}

export function readStagedChunks(tx, inventory, guard) {
  const store = tx.objectStore(aux),
    range = chunkRange();
  const values = store.getAll(range),
    keys = store.getAllKeys(range);
  keys.onsuccess = () =>
    guard(() => {
      assert(keys.result.length === values.result.length, 'staged chunk inventory');
      keys.result.forEach((key, i) => inventory.metadata.push({ key, value: values.result[i] }));
    });
}
export async function timeReopenPart(name, fn) {
  const stat = globalThis.smallSwitch;
  if (!stat || stat.reopened) return fn();
  const start = clock();
  try {
    return await fn();
  } finally {
    (stat.parts ??= []).push([name, start, clock()]);
  }
}

export function markSwitchPart(name, fn) {
  const stat = globalThis.smallSwitch;
  if (!stat || stat.reopened) return fn();
  const start = clock();
  try {
    return fn();
  } finally {
    (stat.parts ??= []).push([name, start, clock()]);
  }
}
