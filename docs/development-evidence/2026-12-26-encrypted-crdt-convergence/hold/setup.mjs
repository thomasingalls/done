import assert from 'node:assert/strict';
import { online } from '../continuity/cuts.mjs';
import { reader, position } from '../precommit/cases.mjs';

// Selected publisher and send-due order as in phase 870. The application
// signs its own reads. No injected response ever supplies a positive decision.
export async function setup(env, d) {
  const { page, actors } = env;
  const r = reader(env, d);
  await page.evaluate(() => {
    const old = window.fetch;
    window.fetch = async (input, init) => {
      const path = new URL(input).pathname;
      if (path === '/account/delivery/read-v2-batch') return new Response(null, { status: 404 });
      if (path === '/account/history/v1/checkpoint' && globalThis.trial) {
        const { action, payload } = JSON.parse(init.body);
        if (action === 'read' && ['catalog', 'latest'].includes(payload)) {
          trial.calls.push(payload);
          if (trial.fail === payload) {
            delete trial.fail;
            return new Response(null, { status: 503 });
          }
          if (trial.delay === payload) {
            delete trial.delay;
            await new Promise((resolve) => {
              trial.release = resolve;
            });
          }
        }
      }
      return old(input, init);
    };
  });
  const step = (publisher = actors.new) =>
    page.evaluate((id) => {
      globalThis.fixturePublisher = id;
      return trialSweep();
    }, publisher);
  const arm = async (opts = {}) => {
    await r.reset({ mode: 'fenced', stop: true, sweeps: 0, calls: [], ...opts });
    await online(page);
  };
  const stats = () =>
    page.evaluate(() => ({
      calls: trial.calls,
      sweeps: trial.sweeps,
      checks: trial.results.map((r) => r.pair),
    }));
  const save = async (name, reduced, writer = 73) => {
    await d.restore('empty', writer);
    await online(page, false);
    await d.edit('B!', 0);
    if (reduced) await d.reduce();
    await d.save(name);
  };
  const hold = async (text) => {
    const prior = await r.cut();
    position(prior, 0);
    await arm();
    assert.equal((await step()).kind, 'trial-hold');
    assert.deepEqual(await stats(), {
      calls: ['catalog', 'latest'],
      sweeps: 0,
      checks: ['coverage-identity-conflict'],
    });
    await r.check(text);
    assert.deepEqual(await r.cut(), prior);
    return prior;
  };
  return { ...r, arm, step, stats, save, hold };
}
export const kinds = ['ordinary', 'reduced'];
// Shared test signer. Verify a separate, incrementally constructed document
// before admission, then require the real service to answer both commands.
export async function publish(env, peer, previous) {
  const { source, c, f, actors, prv, authorityForHistory: auth, request, Y } = env;
  const inventory = await request('existing', 'read', 'latest');
  const cp = await c.createHistoryCheckpoint(
    source,
    new Uint8Array(f.kg),
    auth,
    actors.existing,
    inventory.heads,
    previous,
    prv('existing'),
    inventory.sources,
  );
  const admission = await c.admitHistoryCheckpoint(
    cp,
    new Uint8Array(f.kg),
    auth,
    actors.new,
    peer,
    prv('new'),
  );
  await request('existing', 'publish', cp);
  await request('new', 'admit', admission);
  const opened = await c.openHistoryCheckpoint(cp, new Uint8Array(f.kg), auth);
  try {
    assert.deepEqual(Y.encodeStateAsUpdate(opened), Y.encodeStateAsUpdate(peer));
  } finally {
    opened.destroy();
  }
  return cp;
}
