import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { chromium, expect, test, type BrowserContext } from '@playwright/test';
import { startLabService } from './service.mjs';
import { startAccountGateway } from '../../scripts/lib/account-gateway.mjs';
import { restoreAuthenticator, type SavedCredential } from '../packaged-account/devices';
import { openMenuSection } from '../geometry/openApp';

test('admit the earlier snapshot independently on the two disposable devices', async () => {
  const root = process.env['LAB_PREFIX']!, origin = 'http://localhost:54611';
  const backend = await startLabService(join(root, 'service'), origin, 54624);
  const contexts: BrowserContext[] = [];
  let gateway;
  try {
    gateway = await startAccountGateway({ port: 54611, origin, servicePort: 54624, packaged: process.env['LAB_BUILD']! });
    const actors: { role: string; joined: boolean; credentials: SavedCredential[]; code: string }[] =
      JSON.parse(readFileSync(join(root, 'seed.json'), 'utf8')).actors;
    for (const actor of actors.slice().sort((a,b) => a.role.localeCompare(b.role))) {
      const ctx = await chromium.launchPersistentContext(join(root, actor.role), { baseURL: origin, headless: true });
      contexts.push(ctx);
      const page = ctx.pages()[0] ?? await ctx.newPage();
      await restoreAuthenticator(page, actor.credentials);
      await page.goto('/');
      await page.evaluate(() => navigator.serviceWorker.ready.then(() => undefined));
      await page.reload();
      const entry = page.getByLabel('Unlock code', { exact: true });
      const saved = page.getByRole('button', { name: /^Unlock Device owner|Resume device connection/ }).first();
      await expect.poll(async () => await entry.isVisible() || await saved.isVisible()).toBe(true);
      if (!await entry.isVisible()) await saved.click();
      await entry.fill(actor.code);
      await page.getByRole('button', { name: actor.joined ? 'Unlock enrollment' : 'Confirm code and unlock with passkey', exact: true }).click();
      await expect(page.locator('.shell')).toBeVisible();
      await openMenuSection(page, 'Data');
      await page.getByRole('button', { name: 'History maintenance', exact: true }).click();
      const history = page.getByRole('region', { name: 'History maintenance', exact: true });
      await history.getByRole('button', { name: 'Check history', exact: true }).click();
      await history.getByRole('button', { name: actor.joined ? 'Verify history snapshot' : 'Create history snapshot', exact: true }).click();
      await expect(history).toContainText(actor.joined ? 'Verified snapshot 1 is saved.' : 'Verify it from another approved device.');
    }
  } finally {
    for (const ctx of contexts) await ctx.close();
    await gateway?.close();
    await backend.close();
  }
});
