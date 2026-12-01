import { cpSync, mkdtempSync, rmSync, mkdirSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { chromium, expect, test } from '@playwright/test';
// @ts-expect-error The native test service is a JavaScript fixture.
import { startLabService } from '../automatic-history-lab/service.mjs';
// @ts-expect-error The packaged gateway is a JavaScript fixture.
import { startAccountGateway } from '../../scripts/lib/account-gateway.mjs';
import { openFixture } from './open';

declare global {
  var __composeFault: string[];
  var __resumeCompose: () => void;
  var __composeOrder: () => { date: string; section: string; text: string }[];
}

test('remember each Enter through a slow save, a blocked middle card and offline restart', async () => {
  const seed = process.env['LAB_SNAPSHOT']!,
    images = process.env['LAB_COMPOSE']!;
  mkdirSync(images, { recursive: true });
  const root = mkdtempSync(join(dirname(images), 'compose-'));
  const origin = 'http://localhost:54611';
  try {
    for (const n of ['service', 'A', 'seed.json'])
      cpSync(join(seed, n), join(root, n), { recursive: true });
    const service = await startLabService(join(root, 'service'), origin, 54624);
    try {
      const gateway = await startAccountGateway({
        port: 54611,
        origin,
        servicePort: 54624,
        packaged: process.env['LAB_BUILD']!,
      });
      try {
        const profile = () =>
          chromium.launchPersistentContext(join(root, 'A'), { baseURL: origin, headless: true });
        const ctx = await profile();
        let wanted: ReturnType<typeof __composeOrder>;
        try {
          const page = await openFixture(ctx, root);
          const take = (name: string) => page.screenshot({ path: join(images, name + '.png') });
          const field = (section: string) =>
            page.locator(
              `.day-panel[data-active="true"] .collection[data-section="${section}"] textarea.compose-field`,
            );
          await page.setViewportSize({ width: 390, height: 844 });
          const panel = page.locator('.day-panel[data-active="true"]');
          const pending = panel.locator('.pending-card');
          const storage = page.locator('aside.workspace-status');

          const go = async (label: RegExp) => {
            await page
              .getByRole('button', { name: label })
              .evaluate((b: HTMLButtonElement) => b.click());
          };
          await field('done').focus();
          await take('editable');
          await page.evaluate(() => {
            globalThis.__composeFault = ['hold', 'refuse', 'refuse'];
          });
          await page.keyboard.type('FIFO first');
          await page.keyboard.press('Enter');
          await page.keyboard.type('FIFO second');
          await page.keyboard.press('Shift+Enter');
          await page.keyboard.type('line two');
          await page.keyboard.press('Enter');
          await page.keyboard.type('FIFO third');
          await page.keyboard.press('Enter');
          await expect(pending).toHaveCount(3);
          await expect(pending.locator('.pending-card-status')).toHaveText(
            Array(3).fill('Waiting to save'),
          );
          await take('pending');
          await go(/Go to Tomorrow/i);
          await expect(pending).toHaveCount(0);
          await field('scheduled').focus();
          await page.keyboard.type('FIFO other day');
          await page.keyboard.press('Enter');
          await expect(pending).toHaveCount(1);
          await go(/Go to Today/i);
          await expect(pending).toHaveCount(3);
          const list = panel.locator('.collection[data-section="done"] .card-list');
          const box = () =>
            list.evaluate((el) =>
              [...el.children]
                .filter((c) => c.textContent?.includes('FIFO'))
                .map((c) => ({
                  y: c.getBoundingClientRect().top - el.getBoundingClientRect().top,
                  height: c.getBoundingClientRect().height,
                })),
            );
          const before = await box();
          const describe = () =>
            list.evaluate((el) =>
              [...el.children]
                .filter((c) => c.textContent?.includes('FIFO'))
                .map((c) =>
                  Object.fromEntries(
                    [
                      c,
                      ...c.querySelectorAll(
                        '.card-surface,.card-actions,.card-reorder-slot,.card-action-buttons,.card-action',
                      ),
                    ].map((e) => [e.className, e.getBoundingClientRect().height]),
                  ),
                ),
            );
          const pendingGeometry = await describe();
          await page.evaluate(() => globalThis.__resumeCompose());
          await expect(
            storage.getByRole('button', { name: 'Retry storage', exact: true }),
          ).toBeVisible();
          await expect(pending).toHaveCount(2);
          expect(
            await box(),
            JSON.stringify({ pendingGeometry, current: await describe() }),
          ).toEqual(before);
          await pending.last().scrollIntoViewIfNeeded();
          await take('storage-blocked');
          await storage.getByRole('button', { name: 'Retry storage', exact: true }).click();
          await storage.getByRole('button', { name: 'Discard pending input', exact: true }).click();
          await expect(pending.getByText('Not saved', { exact: true })).toBeVisible();
          await expect(pending).toHaveCount(2);
          expect(await page.evaluate(() => __composeOrder().map((c) => c.text))).toEqual([
            'FIFO first',
          ]);
          await take('refused');
          await pending.getByRole('button', { name: 'Retry card' }).click();
          await expect(pending).toHaveCount(0);
          expect(
            await box(),
            JSON.stringify({ pendingGeometry, current: await describe() }),
          ).toEqual(before);
          wanted = await page.evaluate(() => __composeOrder());
          const date = wanted.find((c) => c.text === 'FIFO first')!.date;
          const otherDate = wanted.find((c) => c.text === 'FIFO other day')!.date;
          expect(date).not.toBe(otherDate);
          expect(wanted.filter((c) => c.date === date)).toEqual(
            ['FIFO third', 'FIFO second\nline two', 'FIFO first'].map((text) => ({
              date,
              section: 'done',
              text,
            })),
          );
          expect(wanted.filter((c) => c.date !== date)).toEqual([
            { date: otherDate, section: 'scheduled', text: 'FIFO other day' },
          ]);
          await take('saved');
        } finally {
          await ctx.close();
        }
        const cold = await profile();
        try {
          const restored = await openFixture(cold, root, 'A', true);
          expect(await restored.evaluate(() => __composeOrder())).toEqual(wanted);
        } finally {
          await cold.close();
        }
      } finally {
        await gateway.close();
      }
    } finally {
      await service.close();
    }
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});
