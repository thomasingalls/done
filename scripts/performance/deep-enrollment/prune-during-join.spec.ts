import { test, expect, chromium, type Page } from '@playwright/test';
import { cpSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { add, openSaved, restoreAuthenticator } from '../../../test/packaged-account/devices';
import { unlock } from '../../../test/device-enrollment/helpers';
import { openMenuSection } from '../../../test/geometry/openApp';
import { origin, startService, stopService } from '../../../test/packaged-account/server';

test('a returning partly installed device encounters a newly pruned prefix', async () => {
  const root = process.env['LAB_OUT']!,
    seed = process.env['LAB_JOIN_FLOOR']!;
  mkdirSync(root, { mode: 0o700 });
  const actorsFile = readFileSync(join(seed, 'seed.json'));
  for (const name of ['service', 'A'])
    cpSync(join(seed, name), join(root, name), { recursive: true });
  cpSync(join(seed, 'B'), join(root, 'returning'), { recursive: true });
  const actors = JSON.parse(actorsFile.toString('utf8')).actors;
  const launch = (slot: string) =>
    chromium.launchPersistentContext(join(root, slot), { baseURL: origin, headless: true });
  const restore = async (page: Page, role: string) => {
    const actor = actors.find((a: { role: string }) => a.role === role);
    const cdp = await page.context().newCDPSession(page);
    await cdp.send('Storage.clearDataForOrigin', {
      origin,
      storageTypes: 'service_workers,cache_storage',
    });
    await cdp.detach();
    await restoreAuthenticator(page, actor.credentials);
    await page.goto('/');
    await page.evaluate(() => navigator.serviceWorker.ready.then(() => undefined));
    await page.reload();
    return actor.code as string;
  };
  const returning = async (page: Page) => {
    const code = await restore(page, 'B');
    const saved = page.getByRole('button', { name: /Resume device connection/ }),
      field = page.getByLabel('Unlock code', { exact: true });
    await expect
      .poll(async () => (await field.isVisible()) || (await saved.isVisible()))
      .toBe(true);
    if (!(await field.isVisible())) await saved.click();
    await unlock(page, code);
  };
  const panel = (page: Page) =>
    page.getByRole('region', { name: 'History maintenance', exact: true });
  const check = async (page: Page) => {
    await openMenuSection(page, 'Data');
    if (!(await panel(page).isVisible()))
      await page.getByRole('button', { name: 'History maintenance', exact: true }).click();
    const button = panel(page).getByRole('button', { name: 'Check history', exact: true });
    await button.click();
    await expect(button).toBeEnabled({ timeout: 60000 });
  };
  const reconcile = async (page: Page) => {
    await check(page);
    const resume = panel(page).getByRole('button', {
      name: 'Resume history snapshot',
      exact: true,
    });
    if (await resume.isVisible()) {
      await resume.click();
      await expect(
        panel(page).getByRole('button', { name: 'Check history', exact: true }),
      ).toBeEnabled({ timeout: 60000 });
      await check(page);
    }
  };
  const events: object[] = [];
  const log = (row: object) => {
    events.push(row);
    writeFileSync(join(root, 'progress.json'), JSON.stringify(events, null, 2));
  };
  let host = await startService(join(root, 'service'), process.env['LAB_OLDER_BUILD']!, true, true);
  try {
    const partial = await launch('returning');
    try {
      const p = partial.pages()[0]!;
      await returning(p);
      await p.getByRole('button', { name: 'Open your writing', exact: true }).click();
      await expect(
        p.getByText('Fixture cut after durable joined install', { exact: false }),
      ).toBeVisible({ timeout: 90000 });
      log({ durableCut: true });
    } finally {
      await partial.close();
    }
    // Clone only after the durable handoff and a clean close. The verification copy
    // must publish no writing of its own: a restored writer behind its own accepted
    // stream correctly stops before issuing a peer read.
    cpSync(join(root, 'returning'), join(root, 'B'), { recursive: true });
    await stopService(host);
    host = await startService(join(root, 'service'), process.env['LAB_BUILD']!, true, true);
    const a = await launch('A'),
      b = await launch('B');
    const db = new DatabaseSync(join(root, 'service', 'account.sqlite'), { readOnly: true });
    try {
      const first = a.pages()[0]!,
        second = b.pages()[0]!;
      const withhold = (w: import('@playwright/test').Worker) =>
        w
          .evaluate(() => {
            (self as unknown as { __joinBlockSubmit: boolean }).__joinBlockSubmit = true;
          })
          .catch(() => {});
      second.on('worker', (w) => void withhold(w));
      await openSaved(first, await restore(first, 'A'));
      await openSaved(second, await restore(second, 'B'), true);
      const seq = () =>
        Number(
          db
            .prepare(
              'SELECT max(sequence) n FROM history_checkpoint_records WHERE admission IS NOT NULL',
            )
            .get()!.n,
        );
      const ownRows = () =>
        Number(
          db.prepare("SELECT count(*) n FROM publisher_decisions WHERE kind='accepted'").get()!.n,
        );
      const initialOwn = 0;
      expect(ownRows()).toBe(initialOwn);
      const initial = seq();
      const lastCard = 'Card at the later retained snapshot';
      for (let i = 1; i <= 2; i++) {
        const text = i === 2 ? lastCard : 'Writing beyond the unfinished join';
        await add(first, text);
        await expect(second.locator('.card').filter({ hasText: text })).toBeVisible({
          timeout: 60000,
        });
        await reconcile(first);
        await panel(first)
          .getByRole('button', { name: 'Create history snapshot', exact: true })
          .click();
        await expect(panel(first)).toContainText(
          'Snapshot saved. Verify it from another approved device.',
          { timeout: 60000 },
        );
        await reconcile(second);
        await panel(second)
          .getByRole('button', { name: 'Verify history snapshot', exact: true })
          .click();
        await expect.poll(seq, { timeout: 60000 }).toBe(initial + i);
        log({ admitted: seq() });
        await reconcile(first);
      }
      expect(ownRows()).toBe(initialOwn);
      await b.close(); // two copies of B never run concurrently.

      const saved = await launch('returning');
      try {
        const p = saved.pages()[0]!;
        await restore(p, 'B');
        const arm = async (w: import('@playwright/test').Worker) =>
          w
            .evaluate(() => {
              const x = self as unknown as {
                __joinGate?: () => Promise<void>;
                __held?: number;
                __release?: () => void;
              };
              let wake!: () => void;
              const gate = new Promise<void>((r) => {
                wake = r;
              });
              x.__held = 0;
              x.__joinGate = () => {
                x.__held!++;
                return gate;
              };
              x.__release = () => {
                delete x.__joinGate;
                wake();
              };
            })
            .catch(() => {});
        p.on('worker', (w) => void arm(w));
        await Promise.all(p.workers().map(arm));
        const code = p.getByLabel('Unlock code', { exact: true }),
          resume = p.getByRole('button', { name: /Resume device connection/ });
        await expect
          .poll(async () => (await code.isVisible()) || (await resume.isVisible()))
          .toBe(true);
        if (!(await code.isVisible())) await resume.click();
        await unlock(p, actors.find((a: { role: string }) => a.role === 'B').code);
        const status = p.getByRole('status').filter({ hasText: 'changes checked' });
        const reconnect = p.getByRole('button', { name: 'Reconnect sync', exact: true });
        let before = '',
          held = 0;
        await expect
          .poll(
            async () => {
              before = (await status.allTextContents()).join(' ');
              const totals = await Promise.all(
                p
                  .workers()
                  .map((w) =>
                    w
                      .evaluate(() => (self as unknown as { __held?: number }).__held ?? 0)
                      .catch(() => 0),
                  ),
              );
              held = totals.reduce((a, b) => a + b, 0);
              writeFileSync(
                join(root, 'waiting.json'),
                JSON.stringify({
                  before,
                  held,
                  status: await p.getByRole('status').allTextContents(),
                  alert: await p.getByRole('alert').allTextContents(),
                  editor: await p.locator('.shell').isVisible(),
                  workers: totals.length,
                }),
              );
              if (!held && (await reconnect.isVisible()) && (await reconnect.isEnabled()))
                await reconnect.click();
              return held > 0;
            },
            { timeout: 45000 },
          )
          .toBe(true);
        log({ before, held });
        await reconcile(first);
        await panel(first)
          .getByRole('button', { name: 'Prune covered history', exact: true })
          .click();
        await expect(panel(first)).toContainText('Covered service history removed.', {
          timeout: 60000,
        });
        const retired = Number(
          db
            .prepare("SELECT count(*) n FROM delivery_decisions WHERE substr(submission,1,1)=X'7B'")
            .get()!.n,
        );
        expect(retired).toBeGreaterThan(36);
        log({ before, held, retired });
        await Promise.all(
          p
            .workers()
            .map((w) =>
              w
                .evaluate(() => (self as unknown as { __release?: () => void }).__release?.())
                .catch(() => {}),
            ),
        );
        await expect
          .poll(
            async () => {
              if (await p.locator('.card').filter({ hasText: lastCard }).isVisible())
                return 'opened';
              const message = (await status.allTextContents()).join(' ');
              return /history-unverified|cannot catch up/i.test(message)
                ? 'cannot-catch-up'
                : 'waiting';
            },
            { timeout: 120000 },
          )
          .not.toBe('waiting');
        const opened = await p.locator('.shell').isVisible();
        const message = (await status.allTextContents()).join(' ');
        if (!opened)
          await expect(
            p.getByRole('link', { name: 'Close and return to accounts', exact: true }),
          ).toBeVisible();
        writeFileSync(
          join(root, 'result.json'),
          JSON.stringify({ before, held, retired, opened, message }, null, 2),
        );
      } finally {
        await saved.close();
      }
    } finally {
      db.close();
      await b.close();
      await a.close();
    }
  } finally {
    await stopService(host);
  }
});
