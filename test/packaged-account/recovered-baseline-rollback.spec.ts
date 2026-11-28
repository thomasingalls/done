import { expect, test, type Page } from '@playwright/test';
import { confirmBySelfRead, openSavedRecovery } from './recovered-receive';
import { resolve } from 'node:path';
import { createdAccount } from '../device-enrollment/helpers';
import { openMenuSection } from '../geometry/openApp';
import {
  acceptedText,
  add,
  credentials,
  pairedEditors,
  restoreAuthenticator,
  watchSeals,
} from './devices';
import { startApplication, startService, stopProcess, stopService } from './server';

// Supply the unmodified preceding package with retention enabled. Both packages use the same
// origin and backend. Blocking the service worker on this test device makes the reader swap
// deterministic; its IndexedDB, localStorage and passkey survive every cold open.
const previous = process.env['RECOVERY_PREVIOUS_BUILD'];
declare global {
  interface Window {
    sendCost: {
      open(code: string, joined: boolean): Promise<unknown>;
      reduce(revision: number): Promise<{ kind: string; reason?: string }>;
      close(): Promise<void>;
    };
    recoveryReduction: { setAside(code: string): Promise<void>; restore(): Promise<void> };
  }
}
const counter = (p: Page) =>
  p.evaluate(async () => {
    const stores = (await indexedDB.databases()).filter((d) =>
      /^done\.[0-9a-f]{32}$/.test(d.name ?? ''),
    );
    if (stores.length !== 1) throw Error('Expected one recovered content store');
    const db = await new Promise<IDBDatabase>((yes, no) => {
      const r = indexedDB.open(stores[0]!.name!);
      r.onsuccess = () => yes(r.result);
      r.onerror = () => no(r.error);
    });
    try {
      return await new Promise<{
        v: number;
        baseline?: { history: string; revision: number; commitment: string };
      }>((yes, no) => {
        const r = db.transaction('meta').objectStore('meta').get('counter');
        r.onsuccess = () => yes(r.result);
        r.onerror = () => no(r.error);
      });
    } finally {
      db.close();
    }
  });
for (const paired of [false, true]) {
  test(`a reduced recovery from a ${paired ? 'paired' : 'never-paired'} account cold-opens across upgrade and rollback`, async ({
    page,
    browser,
  }, info) => {
    test.skip(!previous, 'Requires the packaged preceding reader in RECOVERY_PREVIOUS_BUILD');
    const seed = process.env['RECOVERY_SEED_BUILD'];
    if (!seed)
      throw Error(
        'RECOVERY_SEED_BUILD must point to the preceding source with the send-cost driver',
      );
    test.setTimeout(150000);
    const service = await startService(info.outputPath('service'), seed, true, true);
    const device = await browser.newContext({ serviceWorkers: 'block' });
    let p = await device.newPage();
    try {
      const pair = paired ? await pairedEditors(page, browser, true) : undefined;
      const first = pair?.first ?? (await createdAccount(page));
      const keys = await credentials(first.auth);
      await pair?.other.close();
      await page.close();
      await p.goto('/accounts');
      await restoreAuthenticator(p, keys);
      await openMenuSection(p, 'Account');
      await p.getByRole('button', { name: 'Use another account', exact: true }).click();
      await p
        .getByRole('button', { name: 'Recover with a saved recovery code', exact: true })
        .click();
      await p.getByRole('button', { name: 'Use account passkey', exact: true }).click();
      await p.getByLabel('Recovery code', { exact: true }).fill(first.recovery);
      await p.getByRole('button', { name: 'Continue with recovery code', exact: true }).click();
      const code = (await p.getByLabel('Generated unlock code').textContent())!;
      await p.getByRole('button', { name: 'I saved my unlock code' }).click();
      await p.getByLabel('Unlock code', { exact: true }).fill(code);
      await p.getByRole('button', { name: 'Confirm unlock code', exact: true }).click();
      await p
        .getByRole('button', {
          name: 'Recover on this device and disconnect the previous devices',
          exact: true,
        })
        .click();
      await expect(p.locator('.shell')).toBeVisible({ timeout: 30000 });
      const asset = () => p.locator('script[type="module"][src]').first().getAttribute('src');
      const marker = 'Retained from the previous reader';
      const seals = watchSeals(p, [marker]);
      await add(p, marker);
      const accepted = await acceptedText(
        info.outputPath('service/account.sqlite'),
        [seals],
        marker,
      );
      seals.stop();
      await openMenuSection(p, 'Sync');
      await expect
        .poll(
          async () =>
            Number(
              (
                await p
                  .locator('.sync-details')
                  .getByText(/^Accepted position:/)
                  .textContent()
              )?.split(':')[1],
            ),
          { timeout: 30000 },
        )
        .toBeGreaterThanOrEqual(accepted.position);
      await openMenuSection(p, 'Account');
      await p.getByRole('button', { name: 'Lock workspace', exact: true }).click();
      await p.goto('/scripts/performance/send-cost/driver.html');
      await p.evaluate((code) => window.recoveryReduction.setAside(code), code);
      try {
        await p.evaluate((code) => window.sendCost.open(code, true), code);
        try {
          await expect
            .poll(
              async () => {
                const result = await p.evaluate(() => window.sendCost.reduce(0));
                return result.reason ?? result.kind;
              },
              { timeout: 30000 },
            )
            .toBe('removed');
        } finally {
          await p.evaluate(() => window.sendCost.close());
        }
      } finally {
        await p.evaluate(() => window.recoveryReduction.restore());
      }
      const reduced = await counter(p);
      expect(reduced.v).toBe(5);
      const anchor = reduced.baseline;
      expect(anchor?.commitment).toMatch(/^[0-9a-f]{64}$/);
      async function changeReader(build: string) {
        if (await p.locator('.shell').count()) {
          await openMenuSection(p, 'Account');
          await p.getByRole('button', { name: 'Lock workspace', exact: true }).click();
        }
        await p.close();
        await stopProcess(service.app);
        service.app = await startApplication(build);
        p = await device.newPage();
        await restoreAuthenticator(p, keys);
        await openSavedRecovery(p, code);
        await expect(p.locator('.shell')).toContainText('Retained from the previous reader');
        expect((await counter(p)).baseline).toEqual(anchor);
      }
      await changeReader(previous!);
      const oldAsset = await asset();
      expect(oldAsset).toBeTruthy();
      async function checkPreviousReceiver() {
        await openMenuSection(p, 'Sync');
        await expect(p.locator('.sync-details')).toContainText(
          paired ? /Last successful receive check: \d/ : 'receive:integrity',
          { timeout: 30000 },
        );
      }
      await checkPreviousReceiver();
      await changeReader(resolve('dist'));
      expect(await asset()).not.toBe(oldAsset);
      await openMenuSection(p, 'Sync');
      await expect(p.locator('.sync-details')).toContainText(/Last successful receive check: \d/, {
        timeout: 30000,
      });
      await confirmBySelfRead(
        p,
        info.outputPath('service/account.sqlite'),
        paired ? 4 : 2,
        'Saved on the repaired reader',
      );
      await changeReader(previous!);
      expect(await asset()).toBe(oldAsset);
      await expect(p.locator('.shell')).toContainText('Saved on the repaired reader');
      await checkPreviousReceiver();
    } finally {
      await device.close();
      await stopService(service);
    }
  });
}
