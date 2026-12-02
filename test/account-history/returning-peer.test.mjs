import test from 'node:test';
import assert from 'node:assert/strict';
import { devices } from './devices-fixture.mjs';

test('a returning verifier can admit the cut at 1024 after 4097 uploads', async (t) => {
  const f = await devices(t, 2);
  const [producer, peer] = f.devices;
  await f.upload(1024);
  assert.equal((await producer.run('create')).pending, 'waiting');
  await f.upload(3073);
  assert.equal((await peer.run('inspect')).positions.since, 4097);
  const result = await peer.run('verify');
  assert.equal(result.sequence, 1);
  assert.equal(result.replay, undefined);
  assert.equal((await peer.run('inspect')).positions.since, 3073);
});
