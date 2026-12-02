import { expect, test } from '@playwright/test';
import { writeFileSync } from 'node:fs';

for (const count of [110, 2048, 12000]) {
  test('trusted Enter and refusal at ' + count + ' cards', async ({ page }) => {
    await page.goto(process.env['LAB_DENSE_URL'] + '?cards=' + count);
    const field = page.locator(
      '.day-panel[data-active="true"] .collection[data-section="done"] textarea.compose-field',
    );
    await expect(field).toBeVisible({ timeout: 30000 });
    const fixture = await page.evaluate(async () => {
      const f = (globalThis as any).__denseFixture;
      await f.settle();
      return { cards: f.count, bytes: f.bytes, openMs: f.openMs, fullCardPath: f.fullCardPath };
    });
    expect(fixture.cards).toBe(count);
    const samples = [];
    for (let i = 0; i < 6; i++) {
      const value = 'measured card ' + i;
      await field.fill(value);
      await page.evaluate((text) => {
        const trace = globalThis.__createLab;
        trace.start();
        document.addEventListener(
          'keydown',
          (e) => {
            if (e.isTrusted && e.key === 'Enter') trace.mark('trusted-enter');
          },
          { once: true, capture: true },
        );
        const observer = new MutationObserver(() => {
          if (
            ![...document.querySelectorAll('.card .card-surface')].some(
              (card) => card.textContent?.trim() === text,
            )
          )
            return;
          observer.disconnect();
          trace.mark('saved-card');
          requestAnimationFrame(() => trace.mark('frame'));
        });
        observer.observe(document.body, { subtree: true, characterData: true, childList: true });
      }, value);
      await page.keyboard.press('Enter');
      await page.waitForFunction(() =>
        globalThis.__createLab.dump().rows.some((row) => row[1] === 'frame'),
      );
      const sample = await page.evaluate(async () => {
        const trace = globalThis.__createLab;
        const { rows } = trace.dump();
        const t = (name: string) => rows.find((row) => row[1] === name)![0] as number;
        const start = t('trusted-enter');
        const result = {
          domMs: t('saved-card') - start,
          frameMs: t('frame') - start,
          commandForks: rows.filter((r) => r[1] === 'command-fork-start').length,
          fullComparisons: rows.filter((r) => r[1] === 'compare-documents-start').length,
          journals: rows.filter((r) => r[1] === 'journalled').length,
        };
        const f = (globalThis as any).__denseFixture;
        await f.settle();
        trace.start();
        const frozenMs = await f.refuse();
        const refusedWrites = trace.dump().rows.filter((r) => r[1] === 'journalled').length;
        await f.settle();
        return { ...result, frozenMs, refusedWrites };
      });
      expect(sample.journals).toBe(1);
      expect(sample.commandForks).toBe(fixture.fullCardPath ? 1 : 0);
      if (process.env['LAB_DENSE_DETAIL'])
        expect(sample.fullComparisons).toBe(fixture.fullCardPath ? 2 : 0);
      expect(sample.refusedWrites).toBe(0);
      samples.push(sample);
    }
    const storageMs = await page.evaluate(async () =>
      (globalThis as any).__denseFixture.storageRefusal(),
    );
    writeFileSync(
      process.env['LAB_DENSE_RESULT'] + '-' + count + '.json',
      JSON.stringify({ fixture, samples, storageMs }, null, 2) + '\n',
    );
  });
}
