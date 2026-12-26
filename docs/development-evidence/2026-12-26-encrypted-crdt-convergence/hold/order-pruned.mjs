import assert from 'node:assert/strict';
import { isPrunedDecision } from '../../../../account-service/prunedDecision.ts';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { setup } from './setup.mjs';
import { writer, drain } from './order-cases.mjs';
import { accepted } from './accepted.mjs';

// Two accepted uploads contradict each other and nobody notices before a snapshot covers both.
// The application's own producer and verifier each replay the accepted history independently.
export async function check(env) {
  const { page, x, actors, source, request, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  const write = writer(env);
  const upload = {
    existing: await write('existing', 1, 73, [], (m) => m.insert(0, 'A')),
    new: await write('new', 1, 73, [], (m) => m.insert(0, 'C')),
  };
  const seen = () => page.evaluate(() => trial.seen);
  await d.restore('empty', 92);
  const zero = await r.cut();
  await r.arm({ rule: 'whole' });
  assert.equal((await r.step()).kind, 'trial-hold');
  assert.deepEqual((await seen()).disputed, ['73:0']);
  assert.deepEqual(await r.cut(), zero);
  await d.close();
  console.log('before any snapshot: both originals readable, disputed, held');

  const peers = await accepted(env);
  const snapshot = async () => {
    const text = await peers.create('existing');
    assert.equal(await peers.admit('new'), text);
    return text;
  };
  const first = await snapshot();
  assert.equal(first.length, initial.length + 1);
  const kept = first[0];
  assert(['A', 'C'].includes(kept));
  const loser = kept === 'A' ? 'new' : 'existing';
  console.log(
    'snapshot 1: produced and admitted without a refusal, keeping one of the two letters',
  );
  await write('existing', 2, 75, [], (m) => m.insert(m.length, '.'));
  assert.equal(await snapshot(), kept + initial + '.');
  const { catalog } = await request('existing', 'read', 'latest');
  await request('existing', 'prune', { latest: catalog.latest, previous: catalog.previous });
  assert.equal(
    ['delivery_decisions', 'publisher_decisions']
      .flatMap((table) => x.f.rows(table))
      .filter((row) => row.position === 1 && row.kind === 'accepted')
      .every((row) => isPrunedDecision(row.submission)),
    true,
  );
  console.log('snapshot 2, then prune: neither original can be read any more');
  // The author of the letter that vanished deletes its own letter. An ordinary, honest edit.
  const n = loser === 'existing' ? 3 : 2;
  await write(loser, n, 90, [upload[loser]], (m) => m.delete(0, 1));
  await d.restore('empty', 92);
  await r.arm({ rule: 'whole', stop: false });
  assert.equal(await drain(r.step, actors[loser]), 'trial-current');
  const s = await seen();
  assert.deepEqual(s.disputed, []);
  await r.check(initial + '.');
  const end = await r.cut();
  assert.equal(end.installed.sequence, 2);
  assert.equal(end.prefixes[loser === 'existing' ? 0 : 1].position, n);
  await online(page, false);
  await r.cold(initial + '.', end);
  console.log('new reader, full rule: no dispute left to find, the surviving letter was deleted');
}
