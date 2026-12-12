// Opt-in phase 764. Disposable phase 686 fixture only. Never print identities or signing material.
import assert from 'node:assert/strict';
import { summarizeShapes } from './send-shape-summary.mjs';
import { cpSync, mkdirSync, mkdtempSync, rmSync, writeFileSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { chromium, expect } from '@playwright/test';
import { startAccountGateway } from '../../scripts/lib/account-gateway.mjs';
import { idle, lock } from '../inbound-native/fixtures';
import { startLabService } from './service.mjs';

const summarize = (events, accepted) => {
  const target = events.findIndex((e) => e[1] === 'batch' && e[4].length);
  assert.ok(target >= 0);
  const finish = events.findIndex(
    (e, i) => i > target && e[1] === 'end' && e[2] === 'send' && e[3] === 'progress',
  );
  const start = events.findLastIndex((e, i) => i < finish && e[1] === 'start' && e[2] === 'send');
  assert.ok(start >= 0);
  const turn = events.slice(start, finish + 1);
  const batches = turn.filter((e) => e[1] === 'batch');
  const submits = turn.filter((e) => e[1] === 'submit');
  assert.equal(batches.length, 1);
  assert.equal(submits.length, 1);
  const [, , position, batch] = batches[0];
  assert.equal(position, submits[0][2]);
  assert.equal(batch.length, 4, 'The four saved cards must form one upload');
  assert.deepEqual(
    accepted.map((e) => e.slice(0, 2)),
    [['A', position]],
  );
  assert.deepEqual(
    batches[0][4],
    [0, 1, 2, 3].map((i) => 'Timing A ' + i),
  );
  const before = turn[0][3],
    after = turn.at(-1)[4];
  assert.ok(before && after, 'Enable the ledger profile');
  const timings = Object.fromEntries(
    Object.keys(after).map((k) => [k, Math.round((after[k] - (before[k] ?? 0)) * 10) / 10]),
  );
  let operation;
  const loads = [];
  for (const [, kind, detail, duration] of turn) {
    if (kind === 'operation') operation = detail;
    if (kind === 'load')
      loads.push({ operation, selection: detail, ms: Math.round(duration * 10) / 10 });
  }
  assert.equal(loads.length, timings.loads);
  const shapes = process.env.LAB_SEND_SHAPES === '1' ? summarizeShapes(turn) : undefined;
  return { batch, position, timings, loads, shapes };
};

export async function runFixed({ origin, field, card, openFixture }) {
  const {
    LAB_FIXED_ROOT: seed,
    LAB_FIXED_ORDER: order,
    LAB_BUILD: build,
    LAB_OUT: output,
  } = process.env;
  assert.ok(seed && order && build && output);
  const setup = order === 'seed';
  assert.ok(setup || /^[ab]{1,12}$/.test(order));
  const run = async (root, packaged) => {
    const accepted = [];
    const service = await startLabService(join(root, 'service'), origin, 54624, (e) =>
      accepted.push(e),
    );
    let gateway, ctx;
    try {
      gateway = await startAccountGateway({ origin, port: 54611, servicePort: 54624, packaged });
      ctx = await chromium.launchPersistentContext(join(root, 'A'), {
        baseURL: origin,
        headless: true,
      });
      await ctx.addInitScript(() => {
        const channel = new BroadcastChannel('generated-steady-writing');
        window.fixedEvents = [];
        channel.onmessage = ({ data }) => window.fixedEvents.push(data);
      });
      const page = await openFixture(ctx, root, 'A');
      if (setup) {
        await page.locator(field).fill('Warm up');
        await page.locator(field).press('Enter');
        await expect.poll(() => accepted.length, { timeout: 30000 }).toBe(2);
        await idle(page);
        await page.keyboard.press('Escape');
        await ctx.setOffline(true);
        const n = accepted.length;
        for (let i = 0; i < 4; i++) {
          const id = 'Timing A ' + i;
          await page.locator(field).fill(id);
          await page.locator(field).press('Enter');
          await expect(page.locator(card).filter({ hasText: id })).toHaveCount(1);
        }
        await lock(page);
        assert.equal(accepted.length, n, 'Offline writes must stay local');
        return;
      }
      if (process.env.LAB_SEND_SHAPE_GAP === '1') {
        await page.waitForFunction(
          () => window.fixedEvents.some((e) => e[1] === 'shapeGap'),
          null,
          { timeout: 15000 },
        );
        await page.locator(field).fill('Intervening storage turn');
        await page.locator(field).press('Enter');
      }
      await page.waitForFunction(
        () => {
          const target = window.fixedEvents.findIndex((e) => e[1] === 'batch' && e[4].length);
          return (
            target >= 0 &&
            window.fixedEvents
              .slice(target)
              .some((e) => e[1] === 'end' && e[2] === 'send' && e[3] === 'progress')
          );
        },
        null,
        { timeout: 30000 },
      );
      const sample = summarize(await page.evaluate(() => window.fixedEvents), accepted);
      if (process.env.LAB_SEND_SHAPE_GAP === '1') {
        assert.equal(sample.shapes.changesWithIntervening.newView, 1);
        assert.equal(sample.shapes.sites.signing.rowDelta['0,0,0'], undefined);
      }
      return sample;
    } finally {
      try {
        await ctx?.close();
      } finally {
        try {
          await gateway?.close();
        } finally {
          await service.close();
        }
      }
    }
  };
  if (setup) {
    mkdirSync(seed);
    cpSync(process.env.LAB_SNAPSHOT, seed, { recursive: true });
    await run(seed, build);
    return;
  }
  const list = [];
  // Generated markers only. Keep the identity comparison local to this disposable clone.
  const batchFile = join(seed, 'lab-source-order.json');
  let expected;
  for (const arm of order) {
    const root = mkdtempSync(join(tmpdir(), 'done-fixed-send-'));
    try {
      cpSync(seed, root, { recursive: true });
      const { batch, position, ...record } = await run(
        root,
        arm === 'a' ? build : process.env.LAB_ALTERNATE,
      );
      const identity = JSON.stringify({ batch, position });
      if (!expected) {
        try {
          expected = readFileSync(batchFile, 'utf8');
        } catch (err) {
          if (err.code !== 'ENOENT') throw err;
          writeFileSync(batchFile, identity, { flag: 'wx', mode: 0o600 });
          expected = identity;
        }
      }
      assert.ok(identity === expected, 'Generated source batch or publisher position changed');
      list.push({ arm, position, ...record });
      console.log(arm, position, record.timings.sendStep, record.timings.loads);
    } finally {
      rmSync(root, { recursive: true, force: true });
    }
  }
  writeFileSync(output, JSON.stringify(list, null, 2) + '\n');
}
