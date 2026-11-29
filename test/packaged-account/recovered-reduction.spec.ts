import { expect, test, type Page } from '@playwright/test';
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
import { confirmBySelfRead, openSavedRecovery } from './recovered-receive';
import { startService, stopService } from './server';

// Phase 582. The device's own reducer runs on a freshly recovered device, with the completed
// recovery ceremony left in its slot. Supply this source built with the released flags and the
// send-cost driver, for example:
//   VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000 \
//   VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1 VITE_ACCOUNT_RANGE_RECEIVE=1 \
//   pnpm exec vite build --config scripts/performance/send-cost/vite.config.ts --outDir <abs path>
// then set RECOVERY_REDUCTION_BUILD to that path. `pnpm build` compiles no reducer.
const build = process.env['RECOVERY_REDUCTION_BUILD'];
/** Above the automatic policy's 1,024-record minimum, so reduction has real work to do. */
const EDITS = 1200;
/** The send-cost driver's page API (`scripts/performance/send-cost/driver.ts`). */
type Driver = {
  open(code: string, joined: boolean): Promise<unknown>;
  insert(text: string): number;
  durable(): Promise<void>;
  reduce(revision: number): Promise<{ kind: string; reason?: string; removed?: number }>;
  close(): Promise<void>;
};
type Driven = { sendCost?: Driver };
/** The one content store's authenticated counter and its physical row count. */
const store = (p: Page) =>
  p.evaluate(async () => {
    const found = (await indexedDB.databases()).filter((d) =>
      /^done\.[0-9a-f]{32}$/.test(d.name ?? ''),
    );
    if (found.length !== 1) throw Error('Expected one recovered content store');
    const db = await new Promise<IDBDatabase>((yes, no) => {
      const r = indexedDB.open(found[0]!.name!);
      r.onsuccess = () => yes(r.result);
      r.onerror = () => no(r.error);
    });
    try {
      const tx = db.transaction(['meta', 'content', 'heads', 'outbound']);
      const ask = <T>(r: IDBRequest<T>) =>
        new Promise<T>((yes, no) => {
          r.onsuccess = () => yes(r.result);
          r.onerror = () => no(r.error);
        });
      const counter = (await ask(tx.objectStore('meta').get('counter'))) as {
        v: number;
        baseline?: { commitment: string };
      };
      let rows = 0;
      for (const name of ['content', 'heads', 'outbound'])
        rows += await ask(tx.objectStore(name).count());
      return { v: counter.v, commitment: counter.baseline?.commitment, rows };
    } finally {
      db.close();
    }
  });

for (const paired of [false, true])
  test(`a device recovered from a ${paired ? 'paired' : 'never-paired'} account reduces its own history and reopens reduced`, async ({
    page,
    browser,
  }, info) => {
    test.skip(
      !build,
      'Requires RECOVERY_REDUCTION_BUILD (released flags and the send-cost driver)',
    );
    test.setTimeout(420000);
    const service = await startService(info.outputPath('service'), build, true, true);
    const dbPath = info.outputPath('service/account.sqlite');
    // The driver page must not be answered by the application's service worker.
    const device = await browser.newContext({ serviceWorkers: 'block' });
    const p = await device.newPage();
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
      const marker = 'Written after recovery, kept through reduction';
      const seals = watchSeals(p, [marker]);
      await add(p, marker);
      await acceptedText(dbPath, [seals], marker);
      seals.stop();
      await openMenuSection(p, 'Account');
      await p.getByRole('button', { name: 'Lock workspace', exact: true }).click();

      // The ordinary composed owner, sync on; nothing in the ceremony's slot is touched.
      await p.goto('/scripts/performance/send-cost/driver.html');
      await expect.poll(() => p.evaluate(() => !!(globalThis as Driven).sendCost)).toBe(true);
      await p.evaluate((c) => (globalThis as Driven).sendCost!.open(c, true), code);
      const reasons: string[] = [];
      try {
        // Fifty at a time, each batch saved before the next: pending input holds at most 256.
        for (let i = 0; i < EDITS; i += 50)
          await p.evaluate(
            async ([from, to]) => {
              for (let n = from; n < to; n++) (globalThis as Driven).sendCost!.insert(` r${n}`);
              await (globalThis as Driven).sendCost!.durable();
            },
            [i, Math.min(EDITS, i + 50)] as const,
          );
        const before = await store(p);
        let removed = 0;
        // Today this answers `durable-attempt` for as long as the device exists (phase 573).
        await expect
          .poll(
            async () => {
              const result = await p.evaluate(() => (globalThis as Driven).sendCost!.reduce(0));
              const reason = result.reason ?? result.kind;
              if (reasons.at(-1) !== reason) reasons.push(reason);
              removed = result.removed ?? 0;
              return reason;
            },
            { timeout: 240000, intervals: [1000] },
          )
          .toBe('removed');
        const after = await store(p);
        expect(after.v).toBe(5);
        expect(after.commitment).toMatch(/^[0-9a-f]{64}$/);
        expect(after.commitment).not.toBe(before.commitment);
        // The reducer's own count of covered rows it deleted.
        expect(removed).toBeGreaterThan(0);
        info.annotations.push({
          type: 'reduction',
          description: JSON.stringify({ paired, before, after, removed, reasons }),
        });
      } finally {
        await p.evaluate(() => (globalThis as Driven).sendCost!.close());
      }
      expect(reasons).not.toContain('durable-attempt');

      // The product reopens the reduced store through the saved recovery route, keeps the
      // writing, and still confirms its own sent edit by the recovery self-read.
      const reduced = await store(p);
      await openSavedRecovery(p, code);
      await expect(p.locator('.shell')).toContainText(marker);
      expect((await store(p)).commitment).toBe(reduced.commitment);
      await confirmBySelfRead(p, dbPath, paired ? 4 : 2, 'Confirmed by self-read after reduction');
      await openMenuSection(p, 'Sync');
      await expect(p.locator('.sync-details')).not.toContainText('receive:integrity');
    } finally {
      await device.close();
      await stopService(service);
    }
  });
