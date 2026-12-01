import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { expect, type BrowserContext } from '@playwright/test';
import { restoreAuthenticator } from '../packaged-account/devices';
export async function openFixture(ctx: BrowserContext, root: string) {
  const actor = JSON.parse(readFileSync(join(root, 'seed.json'), 'utf8')).actors.find(
    (a: { role: string }) => a.role === 'A',
  );
  const page = ctx.pages()[0] ?? (await ctx.newPage());
  await restoreAuthenticator(page, actor.credentials);
  await page.goto('/');
  await page.evaluate(() => navigator.serviceWorker.ready.then(() => undefined));
  await page.reload();
  const code = page.getByLabel('Unlock code', { exact: true });
  const saved = page.getByRole('button', { name: /^Unlock Device owner/ }).first();
  await expect.poll(async () => (await code.isVisible()) || (await saved.isVisible())).toBe(true);
  if (!(await code.isVisible())) await saved.click();
  await code.fill(actor.code);
  await page
    .getByRole('button', { name: 'Confirm code and unlock with passkey', exact: true })
    .click();
  await expect(page.locator('.shell')).toBeVisible();
  return page;
}
