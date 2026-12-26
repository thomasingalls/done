import assert from 'node:assert/strict';
import { isPrunedDecision } from '../../../../account-service/prunedDecision.ts';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { setup } from './setup.mjs';
import { writer } from './order-cases.mjs';
import { accepted } from './accepted.mjs';

// The present application, no experimental rule. A device meets another device's contradictory
// upload, then runs its own History command and its own local reduction.
export async function both(env) {
  const { page, x, source, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  const peers = await accepted(env);
  const write = writer(env);
  await write('existing', 1, 73, [], (m) => m.insert(0, 'A'));
  // The reader's own B! is uploaded too, so the service holds both claims throughout.
  await d.restore('empty', 73);
  await online(page, false);
  await d.edit('B!', 0);
  await online(page);
  await page.evaluate(async () => {
    for (let i = 0; i < 12; i++) if ((await drainOne()).kind === 'idle') return;
    throw Error('Generated writing did not settle');
  });
  await d.save('ordinary');
  await d.restore('ordinary', 92);
  await online(page, false);
  await d.reduce();
  await d.save('reduced');
  const command = (name) =>
    page.evaluate(async (name) => {
      try {
        const v = await retiredDevice.devices.history(name);
        return 'done, sequence ' + v.sequence + ', pending ' + v.pending;
      } catch (e) {
        return 'refused ' + e.message;
      }
    }, name);
  // Ask again while the reducer only says that it is busy or has saved part of its work.
  const reduction = (revision) =>
    page.evaluate(async (revision) => {
      for (let i = 0; i < 16; i++) {
        try {
          const v = await retiredDevice.removeLocalHistory(revision);
          const again =
            ['activity-or-journal', 'already-preparing'].includes(v.reason) ||
            ['checkpoint-saved', 'preparation-saved'].includes(v.kind);
          if (!again) return v.kind + (v.reason ? ' ' + v.reason : '');
        } catch (e) {
          return 'refused ' + e.message;
        }
        await new Promise((resolve) => setTimeout(resolve, 150));
      }
      return 'did not settle';
    }, revision);
  const text = async () => (await d.view()).text.replace(initial, '_');
  const originals = () =>
    ['delivery_decisions', 'publisher_decisions']
      .flatMap((table) => x.f.rows(table))
      .filter((row) => row.kind === 'accepted' && !isPrunedDecision(row.submission)).length;
  return { ...env, d, r, peers, write, command, reduction, text, originals, initial };
}
export async function check(env) {
  const { page, actors, readPeer, d, r, peers, write, command, reduction, text, originals } =
    await both(env);
  const conflict = 'refused coverage-identity-conflict';
  const met = async (kind) => {
    await d.restore(kind, 92);
    await online(page);
    return (await readPeer(actors.existing)).kind;
  };
  assert.equal(await met('ordinary'), 'publisher-stopped');
  assert.equal(await command('create'), conflict);
  assert.equal(await reduction(0), conflict);
  console.log('unreduced, contradiction just met: create refused, reduction refused');
  await d.reopen(92);
  await online(page);
  const reopened = await command('create');
  assert.equal(reopened, 'done, sequence 0, pending waiting');
  console.log('same device reopened, before its next read: create', reopened);
  await command('discard');
  await d.close();

  assert.equal(await met('reduced'), 'received');
  assert.equal(await reduction(1), conflict);
  const made = await command('create');
  assert.equal(made, 'done, sequence 0, pending waiting');
  console.log('reduced, contradiction accepted: reduction refused, then create', made);
  const kept = await peers.admit('new');
  assert(['A!', 'B!'].includes(kept.slice(0, 2)));
  assert.equal(await command('resume'), 'done, sequence 1, pending none');
  await write('existing', 2, 75, [], (m) => m.insert(m.length, '.'));
  assert.equal((await readPeer(actors.existing)).kind, 'received');
  assert.equal(await peers.create('existing'), kept + '.');
  const verified = await command('verify');
  assert.equal(verified, 'done, sequence 2, pending none');
  const before = originals();
  const pruned = await command('prune');
  assert.match(pruned, /^done/);
  assert(originals() < before);
  console.log('reduced: verify', verified + '.', 'prune', pruned);
  assert.equal(await text(), 'B!_.');
  assert.equal(await reduction(1), conflict);
  const status = await page.evaluate(() => !!retiredDevice.sync.status.identityConflict);
  assert.equal(status, false);
  console.log(
    'reduced: text B!_., conflict shown in sync status',
    status,
    'reduction still refused',
  );
  await r.cold('B!' + (await d.view()).text.slice(2), await r.cut());
  await d.close();
}
