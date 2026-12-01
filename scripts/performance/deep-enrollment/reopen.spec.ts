import { test, expect, chromium, type BrowserContext } from '@playwright/test';
import { cpSync, readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { add, openSaved, restoreAuthenticator } from '../../../test/packaged-account/devices';
import { unlock } from '../../../test/device-enrollment/helpers';
import { startService, stopService } from '../../../test/packaged-account/server';

test('observe an initial Open from an exact certified fixture and a cold reader after a durable partial install', async () => {
  const seed = process.env['LAB_JOIN_SEED']!,
    root = process.env['LAB_OUT']!,
    mode = process.env['LAB_JOIN_CHECK']!,
    origin = 'http://localhost:53221';
  if (mode !== 'released' && mode !== 'cut' && mode !== 'gate')
    throw Error('Expected released or cut');
  mkdirSync(root, { mode: 0o700 });
  for (const name of mode === 'released'
    ? ['service', 'B', 'seed.json']
    : ['service', 'A', 'B', 'seed.json'])
    cpSync(join(seed, name), join(root, name), { recursive: true });
  const actor = JSON.parse(readFileSync(join(root, 'seed.json'), 'utf8')).actors.find(
    (a: { role: string }) => a.role === 'B',
  );
  const profile = () =>
    chromium.launchPersistentContext(join(root, 'B'), { baseURL: origin, headless: true });
  async function enter(ctx: BrowserContext, offline = false) {
    const p = ctx.pages()[0] ?? (await ctx.newPage());
    if (!offline) {
      const cdp = await ctx.newCDPSession(p);
      await cdp.send('Storage.clearDataForOrigin', {
        origin,
        storageTypes: 'service_workers,cache_storage',
      });
      await cdp.detach();
    } else await ctx.setOffline(true);
    await p.goto('/');
    if (!offline) {
      await p.evaluate(() => navigator.serviceWorker.ready.then(() => undefined));
      await p.reload();
    }
    await restoreAuthenticator(p, actor.credentials);
    const code = p.getByLabel('Unlock code', { exact: true }),
      resume = p.getByRole('button', { name: /Resume device connection/ });
    await expect
      .poll(async () => (await code.isVisible()) || (await resume.isVisible()))
      .toBe(true);
    if (!(await code.isVisible())) await resume.click();
    await unlock(p, actor.code);
    return p;
  }
  let host = await startService(join(root, 'service'), process.env['LAB_BUILD'], true, true);
  try {
    const postCheckpointCard = 'New card after the joining snapshot';
    let acceptedAfterCheckpoint = 0;
    if (mode !== 'released') {
      const sender = JSON.parse(readFileSync(join(root, 'seed.json'), 'utf8')).actors.find(
        (a: { role: string }) => a.role === 'A',
      );
      const writer = await chromium.launchPersistentContext(join(root, 'A'), {
        baseURL: origin,
        headless: true,
      });
      const db = new DatabaseSync(join(root, 'service', 'account.sqlite'), { readOnly: true });
      try {
        const head = () =>
          Number(
            db
              .prepare("SELECT max(position) as n FROM delivery_decisions WHERE kind='accepted'")
              .get()!.n,
          );
        const initial = head();
        const page = writer.pages()[0]!;
        await restoreAuthenticator(page, sender.credentials);
        await page.goto('/');
        await openSaved(page, sender.code);
        await add(page, postCheckpointCard);
        await expect(page.locator('.card').filter({ hasText: postCheckpointCard })).toBeVisible();
        await expect.poll(head, { timeout: 60000 }).toBeGreaterThan(initial);
        acceptedAfterCheckpoint = head();
      } finally {
        db.close();
        await writer.close();
      }
    }
    let ctx = await profile();
    try {
      const p = await enter(ctx);
      const button = p.getByRole('button', { name: 'Open your writing', exact: true });
      await button.click();
      const reason =
        mode === 'released'
          ? 'More writing remains to load. Check again to continue.'
          : 'Fixture cut after durable joined install';
      await expect(p.getByText(reason, { exact: false })).toBeVisible({ timeout: 120000 });
      expect(await p.locator('.shell').isVisible()).toBe(false);
      writeFileSync(join(root, 'result.json'), JSON.stringify({ mode, reason }));
    } finally {
      await ctx.close();
    }
    if (mode === 'released') return;
    await stopService(host);
    host = await startService(join(root, 'service'), process.env['LAB_OLDER_BUILD']!, true, true);
    // Install the older app shell without opening the workspace. Its offline unlock then
    // exercises the old reader with network delivery physically unavailable.
    ctx = await profile();
    try {
      const p = ctx.pages()[0]!;
      const cdp = await ctx.newCDPSession(p);
      await cdp.send('Storage.clearDataForOrigin', {
        origin,
        storageTypes: 'service_workers,cache_storage',
      });
      await cdp.detach();
      await p.goto('/');
      await p.evaluate(() => navigator.serviceWorker.ready.then(() => undefined));
      await p.reload();
    } finally {
      await ctx.close();
    }
    ctx = await profile();
    try {
      const p = await enter(ctx, true);
      if (mode === 'gate') {
        await expect(p.getByRole('heading', { name: 'Loading your writing' })).toBeVisible();
        await expect(p.getByRole('status').filter({ hasText: 'changes checked' })).toContainText(
          'of ' + acceptedAfterCheckpoint,
        );
        await expect(p.locator('.shell')).toHaveCount(0);
        const offline = await p
          .getByRole('status')
          .filter({ hasText: 'changes checked' })
          .innerText();
        writeFileSync(
          join(root, 'result.json'),
          JSON.stringify({ mode, acceptedAfterCheckpoint, offline }),
        );
        if (process.env['LAB_JOIN_OFFLINE_ONLY']) return;
        await ctx.setOffline(false);
        await expect(p.locator('.card').filter({ hasText: postCheckpointCard })).toBeVisible({
          timeout: 150000,
        });
        await ctx.close();
        ctx = await profile();
        const reopened = await enter(ctx, true);
        await expect(
          reopened.locator('.card').filter({ hasText: postCheckpointCard }),
        ).toBeVisible();
        await add(reopened, 'Completed join opens offline');
        await expect(
          reopened.locator('.card').filter({ hasText: 'Completed join opens offline' }),
        ).toBeVisible();
        writeFileSync(
          join(root, 'result.json'),
          JSON.stringify({
            mode,
            acceptedAfterCheckpoint,
            offline,
            received: true,
            offlineEditor: true,
          }),
        );
        return;
      }
      await expect(p.locator('.shell')).toBeVisible({ timeout: 45000 });
      const missing =
        (await p.locator('.card').filter({ hasText: postCheckpointCard }).count()) === 0;
      expect(missing).toBe(true);
      const field = p.locator(
        '.day-panel[data-active="true"] .collection[data-section="done"] .compose-field',
      );
      await field.fill('Offline before the initial target');
      await field.press('Enter');
      await expect(
        p.locator('.card').filter({ hasText: 'Offline before the initial target' }),
      ).toBeVisible();
      writeFileSync(
        join(root, 'result.json'),
        JSON.stringify({
          mode,
          olderReaderOpenedOffline: true,
          acceptedAfterCheckpoint,
          postCheckpointCardAbsent: missing,
          edited: true,
        }),
      );
    } finally {
      await ctx.close();
    }
  } finally {
    await stopService(host);
  }
});
