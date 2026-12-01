import { expect, test } from '@playwright/test';
import { writeFileSync } from 'node:fs';
test('one isolated trusted Enter on 12,000 directly generated cards', async ({ page }) => {
  page.on('pageerror', (e) => console.error(e.message));
  await page.goto(process.env['LAB_DENSE_URL']!);
  const field = page.locator(
    '.day-panel[data-active="true"] .collection[data-section="done"] textarea.compose-field',
  );
  await expect(field).toBeVisible({ timeout: 20000 });
  const fixture = await page.evaluate(async () => {
    const f = (globalThis as any).__denseFixture;
    await f.settle();
    return {
      provisionMs: f.provisionMs,
      bytes: f.bytes,
      count: f.count,
      fullCardPath: f.fullCardPath,
    };
  });
  expect(fixture.count).toBe(12000);
  await field.fill('boundary691sent');
  await page.evaluate(() => {
    globalThis.__createLab.start();
    document.addEventListener(
      'keydown',
      (e) => {
        if (e.isTrusted && e.key === 'Enter') globalThis.__createLab.mark('trusted-enter');
      },
      { once: true, capture: true },
    );
    const o = new MutationObserver(() => {
      if (
        ![...document.querySelectorAll('.card .card-surface')].some((c) =>
          c.textContent?.includes('boundary691sent'),
        )
      )
        return;
      o.disconnect();
      globalThis.__createLab.mark('card-dom');
      requestAnimationFrame(() => globalThis.__createLab.mark('card-frame'));
    });
    o.observe(document.body, { subtree: true, characterData: true, childList: true });
  });
  await page.keyboard.press('Enter');
  await expect
    .poll(() =>
      page.evaluate(() => globalThis.__createLab.dump().rows.some((r) => r[1] === 'card-frame')),
    )
    .toBe(true);
  const trace = await page.evaluate(() => globalThis.__createLab.dump());
  expect(trace.rows.filter((r) => r[1] === 'entry').map((r) => r[3])).toEqual(['local']);
  expect(trace.rows.filter((r) => r[1] === 'journalled')).toHaveLength(1);
  if (process.env['LAB_DENSE_DETAIL']) {
    for (const stage of [
      'intent-draft-fork',
      'command-fork',
      'source-proof-fork',
      'source-proof-compare',
    ]) {
      expect(trace.rows.filter((row) => row[1] === stage + '-start')).toHaveLength(
        fixture.fullCardPath ? 1 : 0,
      );
      expect(trace.rows.filter((row) => row[1] === stage + '-end')).toHaveLength(
        fixture.fullCardPath ? 1 : 0,
      );
    }
  }
  writeFileSync(process.env['LAB_DENSE_RESULT']!, JSON.stringify({ fixture, trace }, null, 2));
});
