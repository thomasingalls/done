import test from 'node:test';
import assert from 'node:assert/strict';
import { registerHooks } from 'node:module';
import { readFileSync, writeFileSync } from 'node:fs';
import { DatabaseSync } from 'node:sqlite';
import { join } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';

// Installed beside service-fixture.mjs in the disposable overlay. Time only the submitting
// owner's census. Each arm has one measured upload; timings include time yielded to other work.
const delivery = new URL('../../../account-service/delivery.ts', import.meta.url).href;
registerHooks({
  load(url, ctx, next) {
    if (url !== delivery) return next(url, ctx);
    const original = readFileSync(new URL(url), 'utf8');
    const start = original.indexOf('export async function decideSubmission(');
    const end = original.indexOf('\nexport ', start + 1);
    assert.ok(start >= 0 && end > start);
    let fn = original.slice(start, end);
    function replace(before, after) {
      assert.equal(fn.split(before).length, 2, before);
      fn = fn.replace(before, after);
    }
    replace(
      'ledger = await verifiedCensus(s, auth, reuse);',
      `
    const begin=performance.now();
    try {ledger=await verifiedCensus(s, auth, reuse);}
    finally {globalThis.__uploadProbe?.census.push({rows:s.rows.length,ms:Math.round(performance.now()-begin)});}
  `,
    );
    replace(
      'if (!unchanged(db, s, reuse)) {',
      'if (!unchanged(db, s, reuse)) { if(globalThis.__uploadProbe)globalThis.__uploadProbe.recapture++;',
    );
    if (process.env.PRUNE_LAB_HELD_SUBMIT === '1')
      replace(
        "hook('after-verify', 'decide-submission');",
        `
        hook('after-verify', 'decide-submission');
        const gate = globalThis.__holdUpload;
        if (gate) {
          delete globalThis.__holdUpload;
          gate.enter.resolve();
          await gate.release.promise;
        }
      `,
      );
    return {
      format: 'module-typescript',
      shortCircuit: true,
      source: original.slice(0, start) + fn + original.slice(end),
    };
  },
});
const { setup } = await import('../service-fixture.mjs');
const { AccountCore } = await import('../../../account-service/core.ts');
const { policy } = await import('../../account-core/fixtures.mjs');
const { historyCheckpointHash } = await import('../../../account-protocol/historyCheckpoint.ts');

test('upload verification between committed prune slices', async (t) => {
  const n = Number(process.env.PRUNE_LAB_ROWS || 149);
  let start;
  const now = () => 1000 + (start === undefined ? 0 : Math.round(performance.now() - start));
  const f = await setup(t, undefined, { now });
  let previous, tip;
  for (let i = 1; i <= n; i++) {
    tip = await f.upload(i, 'seed');
    if (i === n - 1) previous = tip;
  }
  const one = await f.create(null, [previous]),
    two = await f.create(one, [tip]);
  const target = {
    previous: await historyCheckpointHash(one),
    latest: await historyCheckpointHash(two),
  };
  await f.legacy(
    [
      { cp: one, admission: await f.admit(one), hash: target.previous, admitted: true },
      { cp: two, admission: await f.admit(two), hash: target.latest, admitted: true },
    ],
    { sequence: 2, ...target },
  );
  const seed = new DatabaseSync(f.f.path),
    results = [];
  t.after(() => seed.close());
  const arms = ['no-prune', 'one-slice', 'continuing-slices'];
  if (process.env.PRUNE_LAB_HELD_SUBMIT === '1') arms.push('capture-before-commit');
  for (const arm of arms) {
    const path = join(f.authority.dir, arm + '.sqlite');
    seed.prepare('VACUUM INTO ?').run(path);
    const core = new AccountCore(path, policy, f.options);
    let cursor = n;
    const upload = async () => {
      const record = f.make(++cursor, 'isolated-' + cursor);
      const counters = { census: [], recapture: 0 },
        at = performance.now();
      globalThis.__uploadProbe = counters;
      try {
        const answer = await f.authority.owner.decideSubmission(core, {
          workspaceId: f.workspace,
          bytes: record.bytes,
        });
        assert.equal(answer.kind, 'decision');
        assert.equal(JSON.parse(Buffer.from(answer.bytes).toString())[2], 'accepted');
        assert.ok(counters.census.length);
        return { ms: Math.round(performance.now() - at), ...counters };
      } finally {
        delete globalThis.__uploadProbe;
      }
    };
    const prune = async () => {
      const r = await f.makeRequest('prune-step', target, { expiresAt: now() + 30000 });
      const answer = await f.authority.owner.exchangeHistoryCheckpoint(core, r);
      return (await f.check(r, answer)).remaining;
    };
    try {
      start = performance.now();
      const cold = await upload(),
        warm = await upload();
      let turns = 0,
        remaining = n - 1,
        overlapped = 0;
      if (arm !== 'no-prune') {
        remaining = await prune();
        turns++;
        assert.ok(remaining > 0);
      }
      let accepted = false;
      const gate =
        arm === 'capture-before-commit'
          ? { enter: Promise.withResolvers(), release: Promise.withResolvers() }
          : null;
      if (gate) globalThis.__holdUpload = gate;
      const measured = upload().then((r) => {
        accepted = true;
        return r;
      });
      measured.catch(() => {});
      if (gate) {
        try {
          await Promise.race([
            gate.enter.promise,
            measured.then(() => assert.fail('upload missed barrier')),
          ]);
          const last = remaining;
          remaining = await prune();
          assert.ok(remaining < last);
          turns++;
          overlapped++;
        } finally {
          gate.release.resolve();
        }
      }
      if (arm === 'continuing-slices') {
        while (remaining > 0) {
          await delay(1000);
          if (!accepted) overlapped++;
          const last = remaining;
          remaining = await prune();
          assert.ok(remaining < last);
          turns++;
        }
      }
      const after = await measured;
      if (process.env.PRUNE_LAB_EXPECT_WARM === '1') {
        assert.ok(
          after.census.every((x) => x.rows <= 1),
          JSON.stringify(after),
        );
        if (gate) {
          assert.equal(after.recapture, 1);
          assert.equal(after.census.length, 2);
        }
      }
      results.push({ arm, positions: n, cold, warm, after, turns, overlapped });
      writeFileSync(process.env.PRUNE_LAB_OUTPUT, JSON.stringify(results, null, 2));
    } finally {
      core.close();
      start = undefined;
    }
  }
});
