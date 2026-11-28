// Phase 571: a new history snapshot holds exactly the accepted writing a second device checks, and
// that device refuses one that holds more. Two certified devices of one account, each with its own
// credential and saved progress, run the real `runHistoryMaintenance` against the real in-process
// service (devices-fixture.mjs, whose shared document stands for every device's accepted replay).
// A device still on the release (dc6003f2d) is stood in for by that build's producer and verifier,
// frozen in test code (release-checkpoint.ts): its producer merges this device's own writing into
// the accepted replay, and its verifier checks only that nothing accepted is missing.
import test from 'node:test';
import assert from 'node:assert/strict';
import { devices } from './devices-fixture.mjs';
import { client as c } from './client.mjs';

const zero = '00'.repeat(32);
const SENTENCE =
  'This snapshot holds writing the account service never accepted, so this device did not verify it. Your writing and saved progress are kept. On the device that made the snapshot, discard it, then create it again once that device’s writing has been sent.';
/** This device's own document: the accepted writing plus an edit the service never accepted. */
function ownWriting(t, f, text) {
  const local = new c.Y.Doc({ gc: false });
  t.after(() => local.destroy());
  c.Y.applyUpdate(local, c.Y.encodeStateAsUpdate(f.doc));
  local.getText('master').insert(local.getText('master').length, text);
  return local;
}
/** The text of the snapshot the service holds as latest or pending. */
async function text(f, which) {
  const row = f.rows().find((r) => r.hash === f.catalog()[which]);
  assert(row, 'no ' + which + ' snapshot');
  const doc = await c.openHistoryCheckpoint(
    JSON.parse(row.checkpoint),
    f.generationKey,
    f.membership,
  );
  try {
    return doc.getText('master').toString();
  } finally {
    doc.destroy();
  }
}
const admitted = (f) => f.rows().filter((r) => r.admission !== null).length;

test('a producer still on the release that holds writing the service never accepted is refused by an updated verifier: nothing is admitted, the person is told what to do, and once that writing has been sent the same producer is admitted', async (t) => {
  const f = await devices(t, 2);
  await f.upload(2);
  const [A, B] = f.devices;
  const UNSENT = ' typed on A, not yet uploaded';
  const local = ownWriting(t, f, UNSENT);
  A.prepareAsReleased(local);
  assert.equal((await A.run('create')).pending, 'waiting');
  assert(f.catalog().pending !== zero);
  assert((await text(f, 'pending')).endsWith(UNSENT), 'the released producer merged it');

  const error = await B.run('verify').then(
    () => null,
    (e) => e,
  );
  assert(error instanceof c.HistoryRefusal, String(error));
  assert.equal(error.code, 'history-unaccepted-writing');
  assert.equal(error.message, 'History checkpoint holds writing that was not accepted');
  // As a page-requested command ends: its code chooses the sentence the History panel shows.
  const shown = c.historyCommandFailure(error);
  assert.equal(shown.code, 'history-unaccepted-writing');
  assert.equal(c.historyFailureMessage(shown), SENTENCE);
  assert.equal(c.HISTORY_FAILURE_MESSAGES['history-unaccepted-writing'], SENTENCE);
  // Nothing was admitted or saved for it, and only its producer can discard it.
  assert.equal(admitted(f), 0);
  assert.equal(f.catalog().sequence, 0);
  assert.equal(B.saved().attempt, null);
  assert.equal(B.stats().admits, 1);
  assert(!B.sent.includes('admit:'), 'no admission was sent');
  await assert.rejects(B.run('discard'), (e) => e?.code === 'history-not-producer');
  // Checking again refuses again; it does not become admissible.
  await assert.rejects(B.run('verify'), (e) => e?.code === 'history-unaccepted-writing');
  assert.equal(admitted(f), 0);

  // The producer discards it. Its writing then reaches the service, and it creates again, still as
  // the release does: with nothing unsent its snapshot is exactly the accepted writing.
  assert.equal((await A.run('discard')).pending, 'none');
  assert.equal(f.catalog().pending, zero);
  c.Y.applyUpdate(f.doc, c.Y.encodeStateAsUpdate(local));
  await f.upload(1);
  assert.equal((await A.run('create')).pending, 'waiting');
  assert.equal((await B.run('verify')).sequence, 1);
  assert.equal((await A.run('resume')).pending, 'none');
  assert.equal(admitted(f), 1);
  assert((await text(f, 'latest')).endsWith(UNSENT), 'accepted now, so in the snapshot');
});

test('an exact snapshot from an updated producer is admitted by a verifier still on the release; a producer on the release with nothing unsent is admitted by an updated verifier', async (t) => {
  {
    const f = await devices(t, 2);
    await f.upload(2);
    const [A, B] = f.devices;
    B.verifyAsReleased();
    assert.equal((await A.run('create')).pending, 'waiting');
    assert.equal((await B.run('verify')).sequence, 1);
    assert.equal((await A.run('resume')).pending, 'none');
    assert.equal(await text(f, 'latest'), 'accepted text');
  }
  {
    const f = await devices(t, 2);
    await f.upload(2);
    const [A, B] = f.devices;
    // Its own document holds nothing the service has not accepted.
    const local = new c.Y.Doc({ gc: false });
    t.after(() => local.destroy());
    c.Y.applyUpdate(local, c.Y.encodeStateAsUpdate(f.doc));
    A.prepareAsReleased(local);
    assert.equal((await A.run('create')).pending, 'waiting');
    assert.equal((await B.run('verify')).sequence, 1);
    assert.equal((await A.run('resume')).pending, 'none');
    assert.equal(await text(f, 'latest'), 'accepted text');
  }
});

test('a verifier still on the release admits a released producer’s snapshot that holds unsent writing, as before; an updated verifier refuses the same snapshot', async (t) => {
  // What finding 6 of investigation 571i calls a snapshot pending at the moment of update: whichever
  // build checks it decides. The released verifier admits it, and its writing is then inherited
  // (source.test.mjs shows a snapshot built on such a baseline is admitted and keeps it).
  for (const released of [true, false]) {
    const f = await devices(t, 2);
    await f.upload(2);
    const [A, B] = f.devices;
    A.prepareAsReleased(ownWriting(t, f, ' unsent on A'));
    B.verifyAsReleased(released);
    assert.equal((await A.run('create')).pending, 'waiting');
    if (released) assert.equal((await B.run('verify')).sequence, 1);
    else await assert.rejects(B.run('verify'), (e) => e?.code === 'history-unaccepted-writing');
    assert.equal(admitted(f), released ? 1 : 0);
  }
});
