// Called after the atomic commit, before the candidate or ordinary durable readback.
export async function damageFold(kind) {
  const req = (r) =>
    new Promise((ok, no) => {
      r.onsuccess = () => ok(r.result);
      r.onerror = () => no(r.error);
    });
  const found = [];
  for (const { name } of await indexedDB.databases()) {
    const db = await req(indexedDB.open(name));
    if (db.objectStoreNames.contains('outbound')) found.push(db);
    else db.close();
  }
  if (found.length !== 1) throw Error('Expected one generated Account content store');
  const db = found[0];
  try {
    const name = ['counter', 'chunk'].includes(kind)
      ? 'meta'
      : kind === 'outbound'
        ? 'outbound'
        : kind === 'head'
          ? 'heads'
          : 'content';
    const tx = db.transaction(name, 'readwrite'),
      s = tx.objectStore(name),
      q = s.openCursor(null, kind === 'old' ? 'next' : 'prev');
    let changed = false;
    q.onsuccess = () => {
      const c = q.result;
      if (!c) return;
      if (name === 'meta' && (kind === 'counter') !== (c.key === 'counter')) {
        c.continue();
        return;
      }
      if (kind === 'state' && c.value.kind !== 'state') {
        c.continue();
        return;
      }
      if (kind === 'missing') c.delete();
      else {
        const v = c.value;
        const b = kind === 'counter' ? v.mac : v.ct;
        if (!b?.length) throw Error('No authenticated bytes available for control');
        b[b.length - 1] ^= 1;
        c.update(v);
      }
      changed = true;
    };
    await new Promise((ok, no) => {
      tx.oncomplete = ok;
      tx.onabort = () => no(tx.error);
    });
    if (!changed) throw Error('Fault missed its stored input');
  } finally {
    db.close();
  }
}
