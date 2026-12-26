import assert from 'node:assert/strict';
import { online } from '../continuity/cuts.mjs';
import { kinds } from './setup.mjs';
import { both } from './command.mjs';

// The present application. The contradiction is read while the device is creating a snapshot.
export async function check(env) {
  const { page, actors, readPeer, request, d, r } = await both(env);
  for (const kind of kinds) {
    await d.restore(kind, 92);
    await r.arm({ delay: 'latest' });
    await page.evaluate(() => {
      trial.command = retiredDevice.devices.history('create').then(
        (v) => 'done, pending ' + v.pending,
        (e) => 'refused ' + e.message,
      );
    });
    await page.waitForFunction(() => !!trial.release);
    const read = await readPeer(actors.existing);
    const outcome = await page.evaluate(() => {
      trial.release();
      return trial.command;
    });
    const { checkpoint } = await request('new', 'read', 'pending');
    const refused = kind === 'ordinary';
    assert.equal(read.kind, refused ? 'publisher-stopped' : 'received');
    if (refused) assert.match(outcome, /^refused/);
    else assert.equal(outcome, 'done, pending waiting');
    assert.equal(!!checkpoint, !refused);
    console.log(
      kind,
      'read during create:',
      read.kind + '. Create',
      outcome + '. Proposal at the service',
      !!checkpoint,
    );
    await online(page, false);
    await d.close();
  }
}
