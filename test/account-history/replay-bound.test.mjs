// Independent production owners cross the former position bound and still require peer admission.
import test from 'node:test';
import assert from 'node:assert/strict';
import { devices } from './devices-fixture.mjs';
import { client as c } from './client.mjs';

const ALLOWED = 4096;
const actions = (d, from) => d.sent.slice(from).filter((s) => !s.startsWith('read'));

async function madeAt(t, count) {
  const f = await devices(t, 2);
  const [A, B] = f.devices;
  await f.upload(count);
  for (const sequence of [1, 2]) {
    assert.deepEqual((await A.run('inspect')).positions, { since: count });
    const made = await A.run('create');
    assert.equal(made.pending, 'waiting', JSON.stringify(made));
    assert.equal(made.replay, undefined);
    const verified = await B.run('verify');
    assert.equal(verified.sequence, sequence, JSON.stringify(verified));
    assert.equal(verified.replay, undefined);
    assert.equal((await A.run('resume')).pending, 'none');
    assert.deepEqual((await B.run('inspect')).positions, { since: 0 });
    if (sequence === 1) await f.upload(count);
  }
}

for (const count of [4096, 4097])
  test(`${count} positions: a first snapshot and the next are made and verified`, async (t) => {
    await madeAt(t, count);
  });

test('a replay that meets the bound inside preparation or verification is a named outcome, not a failure', async (t) => {
  const f = await devices(t, 2);
  const [A, B] = f.devices;
  await f.upload(2);
  // The device's own replay may start elsewhere than the count before it predicts. Whatever the
  // replay meets, preparation and verification return the outcome with nothing saved or sent.
  const thrown = new c.HistoryReplayLimit(5000, ALLOWED);
  assert.equal(thrown.message, 'History replay exceeds its event bound');
  A.failPrepare(thrown);
  let n = A.sent.length;
  const made = await A.run('create');
  assert.deepEqual(made.replay, { snapshot: 'new', needed: 5000, allowed: ALLOWED });
  assert.deepEqual(actions(A, n), []);
  assert.equal(A.saved().attempt, null);
  A.failPrepare(null);
  assert.equal((await A.run('create')).pending, 'waiting');
  B.failAdmit(thrown);
  n = B.sent.length;
  const verified = await B.run('verify');
  assert.deepEqual(verified.replay, { snapshot: 'pending', needed: 5000, allowed: ALLOWED });
  assert.deepEqual(actions(B, n), []);
  assert.equal(B.saved()?.attempt ?? null, null);
  B.failAdmit(null);
  assert.equal((await B.run('verify')).sequence, 1);
});
