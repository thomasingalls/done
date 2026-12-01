import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { expect, type BrowserContext } from '@playwright/test';
import { restoreAuthenticator } from '../packaged-account/devices';
export async function openFixture(
  ctx: BrowserContext,
  root: string,
  role: 'A' | 'B' = 'A',
  offline = false,
) {
  const actor = JSON.parse(readFileSync(join(root, 'seed.json'), 'utf8')).actors.find(
    (a: { role: string }) => a.role === role,
  );
  const page = ctx.pages()[0] ?? (await ctx.newPage());
  // Only for the disposable clone. Keep the durable workspace, login and local journal.
  if (!offline) {
    const cdp = await ctx.newCDPSession(page);
    try {
      await cdp.send('Storage.clearDataForOrigin', {
        origin: 'http://localhost:54611',
        storageTypes: 'service_workers,cache_storage',
      });
    } finally {
      await cdp.detach();
    }
  } else await ctx.setOffline(true);
  await page.goto('/');
  await page.evaluate(() => navigator.serviceWorker.ready.then(() => undefined));
  await page.reload();
  await restoreAuthenticator(page, actor.credentials);
  const code = page.getByLabel('Unlock code', { exact: true });
  const saved = page
    .getByRole('button', { name: /^Unlock Device owner|Resume device connection/ })
    .first();
  await expect.poll(async () => (await code.isVisible()) || (await saved.isVisible())).toBe(true);
  if (!(await code.isVisible())) await saved.click();
  await code.fill(actor.code);
  await page
    .getByRole('button', {
      name: actor.joined ? 'Unlock enrollment' : 'Confirm code and unlock with passkey',
      exact: true,
    })
    .click();
  await expect(page.locator('.shell')).toBeVisible();
  return page;
}
