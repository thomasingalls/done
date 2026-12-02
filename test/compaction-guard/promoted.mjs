import test from 'node:test';
import assert from 'node:assert/strict';
import { writeFileSync } from 'node:fs';
import {
  native,
  seed,
  prepare,
  genesis,
  admit,
  handoff,
  args,
} from '../account-capture/fixtures.mjs';

// Only disposable fixture writing and opened frames leave this browser, never custody or credentials.
test('capture three post-promotion record windows in the same selected Local store', async (t) => {
  const f = await native(t);
  const item = await f.ready('mixed-guard');
  await seed(
    f.page,
    item,
    Array.from({ length: 16 }, (_, i) => ({
      at: i,
      remove: 0,
      insert: ' Local ' + i,
      disk: i % 3 !== 0,
    })),
  );
  await prepare(f.page, item);
  await genesis(f.page, item);
  await admit(f.page, item);
  await handoff(f.page, item);
  const sample = await f.page.evaluate(async (item) => {
    const opts = optionsFor(item);
    const { carrier, listCaptures } = await Harness.openAccountCaptureSession(
      opts,
      opts.identity.id,
    );
    const doc = new Harness.Y.Doc({ gc: false });
    try {
      const initial = await carrier.loadRecords();
      for (const r of initial) Harness.Y.applyUpdate(doc, r.bytes);
      const sizes = [initial.length];
      const master = doc.getText('master');
      let latest;
      doc.on('update', (u) => {
        latest = u;
      });
      for (let round = 0; round < 3; round++) {
        const batch = [];
        for (let i = 0; i < 128; i++) {
          master.insert(master.length, 'x');
          const source = { kind: 'human', actor: opts.identity.id, bytes: latest };
          const capsule = carrier.captureLocal(latest, [source]);
          batch.push({ kind: 'update', bytes: capsule });
        }
        // One fixture write per capsule preserves actual physical update/capsule pairs.
        for (const entry of batch) await carrier.appendBatch([entry]);
        sizes.push((await carrier.loadRecords()).length);
      }
      const records = await carrier.loadRecords(),
        caps = await carrier.loadRecovery();
      if (caps.journal.length) throw Error('expected empty journal');
      const [bound] = await listCaptures();
      const { workspace, credential, principal, epoch, generation } = bound;
      return {
        sizes,
        route: { workspace, credential, principal, epoch, generation },
        records: records.map((r) => ({ ...r, bytes: Array.from(r.bytes) })),
      };
    } finally {
      doc.destroy();
      await carrier.close();
    }
  }, args(item));
  assert.ok(sample.sizes[0] >= 17);
  assert.equal(sample.sizes[3] - sample.sizes[0], 768);
  writeFileSync('test-results/guard/promoted.json', JSON.stringify(sample));
});
