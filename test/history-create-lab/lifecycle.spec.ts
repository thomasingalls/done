import { cpSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { chromium, expect, test, type BrowserContext, type Page } from '@playwright/test';
import { startAccountGateway } from '../../scripts/lib/account-gateway.mjs';
import { startLabService } from '../automatic-history-lab/service.mjs';
import { openMenuSection } from '../geometry/openApp';
import { openFixture } from './open';
import type { trace } from './trace';
declare global {
  var __createLab: typeof trace;
}
const origin = 'http://localhost:54611';
const census = (page: Page) =>
  page.evaluate(() =>
    (
      globalThis as unknown as { __generatedCensus(): { count: number; total: number } }
    ).__generatedCensus(),
  );
const inspect = async (page: Page) => {
  await openMenuSection(page, 'Data');
  const panel = page.getByRole('region', { name: 'History maintenance', exact: true });
  if (!(await panel.isVisible()))
    await page.getByRole('button', { name: 'History maintenance', exact: true }).click();
  const check = panel.getByRole('button', { name: 'Check history', exact: true });
  await check.click();
  await expect(check).toBeEnabled();
  return panel;
};
test('publish, independently admit, observe durable install and cold-open the accepted boundary fixture', async () => {
  const seed = process.env['LAB_SNAPSHOT']!,
    build = process.env['LAB_BUILD']!,
    output = process.env['LAB_LIFECYCLE']!;
  const root = mkdtempSync(join(dirname(output), 'boundary-lifecycle-'));
  const started = Date.now();
  const events: { atMs: number; stage: string; data: unknown }[] = [];
  const observed = (stage: string, data: unknown = null) => {
    events.push({ atMs: Date.now() - started, stage, data });
    writeFileSync(output, JSON.stringify(events, null, 2));
  };
  const contexts = new Set<BrowserContext>();
  try {
    for (const name of ['A', 'B', 'service', 'seed.json'])
      cpSync(join(seed, name), join(root, name), { recursive: true });
    const { size, count } = JSON.parse(readFileSync(join(seed, 'seed-size.json'), 'utf8'));
    const expected = { count, total: count * size };
    const service = await startLabService(join(root, 'service'), origin, 54624);
    try {
      const gateway = await startAccountGateway({
        origin,
        port: 54611,
        servicePort: 54624,
        packaged: build,
      });
      try {
        const open = async (role: 'A' | 'B', offline = false) => {
          const ctx = await chromium.launchPersistentContext(join(root, role), {
            baseURL: origin,
            headless: true,
          });
          contexts.add(ctx);
          const page = await openFixture(ctx, root, role, offline);
          const worker = page.workers().find((w) => /Owner\.worker-/.test(w.url()));
          expect(worker).toBeDefined();
          const asset = new URL(worker!.url()).pathname.split('/').at(-1)!;
          expect(readdirSync(join(build, 'assets'))).toContain(asset);
          observed(role + (offline ? '-cold-offline' : '-online'), { asset });
          await worker!.evaluate(() => globalThis.__createLab.start());
          return { page, ctx, worker: worker! };
        };
        const a = await open('A');
        expect(await census(a.page)).toEqual(expected);
        const pa = await inspect(a.page);
        observed('create');
        await pa.getByRole('button', { name: 'Create history snapshot', exact: true }).click();
        await expect(pa).toContainText('Snapshot saved. Verify it from another approved device.', {
          timeout: 90000,
        });
        observed('published');
        const b = await open('B'),
          pb = await inspect(b.page);
        observed('verify');
        await pb.getByRole('button', { name: 'Verify history snapshot', exact: true }).click();
        await expect(pb).toContainText('Verified snapshot 2 is saved.', { timeout: 90000 });
        const db = new DatabaseSync(join(root, 'service/account.sqlite'), { readOnly: true });
        try {
          const row = db
            .prepare('SELECT checkpoint,admission FROM history_checkpoint_records WHERE sequence=2')
            .get()!;
          const cp = JSON.parse(String(row['checkpoint'])),
            admission = JSON.parse(String(row['admission']));
          expect(admission.admittingCredential).not.toEqual(cp.manifest.producer);
          observed('independently-admitted', { ciphertextBytes: cp.ct.length / 2 });
        } finally {
          db.close();
        }
        for (const [role, d] of [
          ['A', a],
          ['B', b],
        ] as const) {
          const install = () =>
            d.worker.evaluate(() =>
              globalThis.__createLab
                .dump()
                .rows.find((r) => r[1] === 'installed-after-readback' && r[2] === 2)
                ?.slice(2),
            );
          await expect.poll(install, { timeout: 90000 }).toBeTruthy();
          observed(role + '-installed', await install());
          expect(await census(d.page)).toEqual(expected);
        }
        for (const d of [a, b]) {
          await d.ctx.close();
          contexts.delete(d.ctx);
        }
        for (const role of ['A', 'B'] as const) {
          const d = await open(role, true);
          expect(await census(d.page)).toEqual(expected);
          observed(role + '-offline-census', expected);
        }
      } finally {
        for (const c of contexts) await c.close();
        await gateway.close();
      }
    } finally {
      await service.close();
    }
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});
