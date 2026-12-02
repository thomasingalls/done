// One measurement per fresh process. Run each of "boundary", "long", "deleted", "writers".
import assert from 'node:assert/strict';
import { writeFileSync } from 'node:fs';
import { client as c } from '../account-history/client.mjs';
import { fixture, signed } from '../account-membership/fixtures.mjs';

const [shape, out] = process.argv.slice(2);
assert(['boundary', 'long', 'deleted', 'writers'].includes(shape) && out);
const f = fixture(),
  authority = await c.verifyMembershipAnchor(f.f.base, f.f.successor, f.certification, f.anchor);
const p = c.membershipState(authority),
  producer = f.context.existing.id,
  reader = f.context.candidate;
const generationKey = new Uint8Array(32).fill(47);
const signing = (key) => async (bytes) => signed(key, bytes);
const base = {
  baseline: { kind: 'promotion-genesis', id: 'ab'.repeat(32) },
  checkpointAnchor: authority,
  authority: { workspace: p.workspaceId, lineage: p.lineageId, tip: p.epoch },
  reader: { id: reader.id, publicKey: reader.sPub },
  generation: p.generation,
  generationKey,
};
function doc(id) {
  const d = new c.Y.Doc({ gc: false });
  d.clientID = id;
  return d;
}
function make(chars, id) {
  const d = doc(id),
    frames = [];
  d.getMap('meta').set('schemaVersion', 4);
  d.getMap('meta').set('actor:' + p.principalId, { kind: 'human', name: 'Writer', color: 'blue' });
  if (shape === 'long' || shape === 'boundary') d.getText('master').insert(0, 'g'.repeat(chars));
  else {
    const count = 1024,
      cards = d.getMap('cards');
    d.transact(() => {
      for (let i = 0; i < count; i++) {
        const card = new c.Y.Map();
        cards.set(String(i), card);
        card.set('author', p.principalId);
        const t = new c.Y.Text();
        card.set('text', t);
        const width = Math.floor(chars / count) + (i < chars % count ? 1 : 0);
        t.insert(0, 'x'.repeat(width + 8));
      }
    });
  }
  const initial = c.Y.encodeStateAsUpdate(d);
  frames.push(initial);
  if (shape === 'deleted' || shape === 'writers') {
    const writers = shape === 'writers' ? 8 : 1;
    for (let i = 0; i < writers; i++) {
      const w = doc(10000 + i);
      try {
        c.Y.applyUpdate(w, initial);
        const sv = c.Y.encodeStateVector(w);
        w.transact(() => {
          for (let j = i; j < 1024; j += writers) {
            const t = w.getMap('cards').get(String(j)).get('text');
            for (let k = 7; k >= 0; k--) t.delete(2 * k, 1);
            t.insert(0, 'y');
            t.delete(t.length - 1, 1);
          }
        });
        const change = c.Y.encodeStateAsUpdate(w, sv);
        c.Y.applyUpdate(d, change);
        frames.push(change);
      } finally {
        w.destroy();
      }
    }
  }
  return { d, frames };
}
async function size(chars, id, install) {
  const { d, frames } = make(chars, id),
    peer = doc(999999999);
  try {
    for (const frame of frames) c.Y.applyUpdate(peer, frame);
    assert(c.sameDocState(peer, d));
    assert(!c.hasPendingUpdates(peer));
    const cp = await c.createHistoryCheckpoint(
      d,
      generationKey,
      authority,
      producer,
      p.heads,
      null,
      signing(f.keys.existing),
    );
    const needed = c.historyInstallBytes(cp);
    if (!install) return needed;
    const admission = await c.admitHistoryCheckpoint(
      cp,
      generationKey,
      authority,
      reader.id,
      peer,
      signing(f.keys.new),
    );
    assert.equal(admission.selfAdmitted, 0);
    const event = {
      version: 2,
      baseline: base.baseline.id,
      workspace: p.workspaceId,
      lineage: p.lineageId,
      epoch: p.epoch,
      head: p.head,
      reader: reader.id,
      checkpoint: cp,
      admission,
    };
    const wire = c.encodeHistoryInstall(event),
      encoded = c.Y.encodeStateAsUpdate(d).length;
    const actual = wire.length + encoded;
    const row = {
      chars,
      encoded,
      ciphertext: cp.ct.length / 2,
      vectorBytes: cp.manifest.sv.length / 2,
      deleteSetBytes: cp.manifest.ds.length / 2,
      headBytes: Buffer.byteLength(JSON.stringify(cp.heads)),
      installRecord: wire.length,
      needed,
      actual,
      clientGuard: !!c.historySnapshotTooLarge('new', cp),
    };
    try {
      const got = await c.verifyHistoryInstall(base, wire, undefined, { assertCurrent() {} });
      const cold = doc(999999998);
      try {
        c.Y.applyUpdate(cold, got.update);
        assert(c.sameDocState(cold, peer));
      } finally {
        cold.destroy();
        got.update.fill(0);
      }
      row.installer = 'accepted';
    } catch (e) {
      if (!(e instanceof c.HistoryInstallSizeError)) throw e;
      row.installer = 'refused-size';
    }
    assert.equal(row.installer === 'accepted', actual <= c.HISTORY_INSTALL_LIMIT);
    assert.equal(row.clientGuard, needed > c.HISTORY_INSTALL_LIMIT);
    return row;
  } finally {
    peer.destroy();
    d.destroy();
  }
}
const before = process.resourceUsage().maxRSS,
  rows = [];
try {
  if (shape === 'boundary') {
    let found = false;
    for (const id of [3, 1000, 100000, 1000000000]) {
      const at = await size(1300000, id, false);
      const delta = c.HISTORY_INSTALL_LIMIT - at;
      if (delta % 3) continue;
      const exact = 1300000 + delta / 3;
      for (const n of [exact - 1, exact, exact + 1]) rows.push(await size(n, id, true));
      assert.deepEqual(
        rows.map((x) => x.needed),
        [c.HISTORY_INSTALL_LIMIT - 3, c.HISTORY_INSTALL_LIMIT, c.HISTORY_INSTALL_LIMIT + 3],
      );
      found = true;
      break;
    }
    assert(found, 'No exact equality under these framing widths');
  } else rows.push(await size(1320000, 1234, true));
  const d = doc(4);
  let partial, finished;
  try {
    const t = d.getText('master');
    t.insert(0, 'x'.repeat(4096));
    d.transact(() => {
      for (let i = 4094; i >= 0; i -= 2) t.delete(i, 1);
    });
    partial = c.Y.encodeStateAsUpdate(d).length;
    t.delete(0, t.length);
    finished = c.Y.encodeStateAsUpdate(d).length;
    assert(finished < partial);
  } finally {
    d.destroy();
  }
  writeFileSync(
    out,
    JSON.stringify(
      {
        shape,
        rows,
        partial,
        finished,
        beforeKiB: before,
        peakKiB: process.resourceUsage().maxRSS,
      },
      null,
      2,
    ) + '\n',
  );
} finally {
  generationKey.fill(0);
}
