import assert from 'node:assert/strict';
import { cuts } from './cuts.mjs';
export async function check(env) {
  const { f, actors } = env;
  const { d, expected, latest, install } = await cuts(env);
  await d.restore('empty', 91);
  const outcome = await install();
  assert.deepEqual(outcome, { installed: true, decisions: ['installed'] });
  await d.read(expected);
  await d.reopen();
  await d.read(expected);
  console.log(
    'Pruned position 1, retained position 2. Existing reader installed snapshot 2, cold text exact.',
  );
  const removed = await d.reduce();
  await d.reopen();
  const b = await d.base();
  await d.read(expected);
  assert.equal(b.history, true);
  const h = b.streams.find((s) => s.publisher === actors.existing);
  assert.equal(h.position, 2);
  assert.equal(h.startingPoint, 2);
  assert.equal(h.receipt, null);
  assert.equal(b.revision, 1);
  console.log(
    'After reduction: ' +
      removed.rows +
      ' rows retired, installation retained, peer cursor 2, checkpoint cut 2, no peer receipt.',
  );
  await d.close();
  for (let i = 0; i < 2; i++) {
    const view = await f.run();
    assert.equal(view.kind, 'reading');
    assert(JSON.stringify(view).includes(expected));
    assert.deepEqual(f.saved.reading.history.checkpoint, latest);
    assert.equal(f.saved.reading.streams.flatMap((s) => s.events).length, 0);
    f.restart();
  }
  console.log(
    'Joining reader and restart: same signed checkpoint, identical text, zero stream pages retained.',
  );
}
