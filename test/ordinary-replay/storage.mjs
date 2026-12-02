import { IDBFactory, IDBKeyRange } from 'fake-indexeddb';

function request(r) {
  return new Promise((resolve, reject) => {
    r.onsuccess = () => resolve(r.result);
    r.onerror = () => reject(r.error);
  });
}
// Only generated fixtures may cross the test Window–Worker boundary.
export async function snapshot() {
  if (!(indexedDB instanceof IDBFactory)) throw Error('Fake IndexedDB required');
  const out = [];
  for (const { name } of await indexedDB.databases()) {
    const db = await request(indexedDB.open(name));
    const stores = await Promise.all(
      [...db.objectStoreNames].map(async (name) => {
        const s = db.transaction(name).objectStore(name);
        const [keys, values] = await Promise.all([request(s.getAllKeys()), request(s.getAll())]);
        const indexes = [...s.indexNames].map((n) => {
          const i = s.index(n);
          return [n, i.keyPath, { unique: i.unique, multiEntry: i.multiEntry }];
        });
        return { name, keyPath: s.keyPath, autoIncrement: s.autoIncrement, indexes, keys, values };
      }),
    );
    out.push({ name, version: db.version, stores });
    db.close();
  }
  return out;
}
export async function restore(image) {
  const factory = new IDBFactory();
  Object.defineProperties(globalThis, {
    indexedDB: { configurable: true, value: factory },
    IDBKeyRange: { configurable: true, value: IDBKeyRange },
  });
  for (const { name, version, stores } of image) {
    const open = factory.open(name, version);
    open.onupgradeneeded = () => {
      for (const s of stores) {
        const store = open.result.createObjectStore(s.name, {
          keyPath: s.keyPath,
          autoIncrement: s.autoIncrement,
        });
        for (const args of s.indexes) store.createIndex(...args);
      }
    };
    const db = await request(open);
    const tx = db.transaction(
      stores.map((s) => s.name),
      'readwrite',
    );
    for (const s of stores) {
      const target = tx.objectStore(s.name);
      for (let i = 0; i < s.keys.length; i++)
        target.put(s.values[i], s.keyPath === null ? s.keys[i] : undefined);
    }
    await new Promise((yes, no) => {
      tx.oncomplete = yes;
      tx.onabort = () => no(tx.error);
    });
    db.close();
  }
}
