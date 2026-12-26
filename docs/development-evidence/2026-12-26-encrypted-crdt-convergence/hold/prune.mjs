import assert from 'node:assert/strict';
import { online } from '../continuity/cuts.mjs';
import { both } from './command.mjs';
import { accepted } from './accepted.mjs';

// The third case of upgrade.mjs, with the comparison before a prune (phase 887). An older build
// made and verified a snapshot over both originals. Then every device is updated.
export async function check(env) {
  const { page, d, peers, write, command, text, originals } = await both(env);
  const updated = await accepted(env, true);
  await d.restore('ordinary', 92);
  await online(page);
  const update = async () => {
    await d.reopen(92);
    await online(page);
  };
  await peers.create('existing');
  await page.evaluate(() => {
    globalThis.olderBuild = true;
  });
  assert.equal(await command('verify'), 'done, sequence 1, pending none');
  await page.evaluate(() => {
    globalThis.olderBuild = false;
  });
  await update();
  await write('existing', 2, 75, [], (m) => m.insert(m.length, '.'));
  await updated.create('existing');
  const verified = await command('verify');
  assert.equal(verified, 'done, sequence 2, pending none');
  const all = originals();
  const refusal = 'refused coverage-identity-conflict';
  for (let i = 0; i < 2; i++) {
    assert.equal(await command('prune'), refusal);
    assert.equal(originals(), all);
    await update();
  }
  console.log('updated create and verify:', verified);
  console.log(
    'prune:',
    refusal + ', and again after reopening. Originals',
    all,
    'then',
    originals(),
  );
  assert.equal(await text(), 'B!_');
  await d.close();
}
