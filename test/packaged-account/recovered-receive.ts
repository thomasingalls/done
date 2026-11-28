import { expect, type Page } from '@playwright/test';
import { decodeInboundRequest, decodeInboundPage } from '../../account-protocol/inboundTransport';
import { openMenuSection } from '../geometry/openApp';
import { acceptedText, add, watchSeals } from './devices';

export async function openSavedRecovery(page: Page, code: string) {
  await page.goto('/accounts');
  await page.getByRole('button', { name: /^Open saved recovery, account/ }).click();
  await page.getByLabel('Unlock code', { exact: true }).fill(code);
  await page.getByRole('button', { name: 'Unlock saved recovery', exact: true }).click();
  await page.getByRole('button', { name: 'Open recovered writing', exact: true }).click();
  await expect(page.locator('.shell')).toBeVisible();
}

export async function confirmBySelfRead(page: Page, dbPath: string, epoch: number, text: string) {
  const seals = watchSeals(page, [text]);
  const positions = new Map<string, Set<number>>();
  const empty = new Map<string, number>();
  const submits = '**/account/delivery/submit';
  const reads = '**/account/delivery/read-v2';
  const status = page.locator('.sync-details');
  let lostReplies = 0;
  await page.route(reads, async (route) => {
    const response = await route.fetch();
    if (response.ok()) {
      const request = decodeInboundRequest(new Uint8Array(route.request().postDataBuffer()!));
      const reply = decodeInboundPage(new Uint8Array(await response.body()));
      if (request.epoch === epoch && request.publisher === request.reader) {
        if (reply.entries.length === 0) empty.set(request.publisher, request.after);
        else {
          const seen = positions.get(request.publisher) ?? new Set<number>();
          seen.add(request.after + 1);
          positions.set(request.publisher, seen);
        }
      }
    }
    await route.fulfill({ response });
  });
  // Lose every reply, including replies to retries, while allowing the service's commit.
  await page.route(submits, async (route) => {
    if ((await route.fetch()).ok()) lostReplies++;
    await route.abort('failed');
  });
  try {
    await add(page, text);
    const edit = await acceptedText(dbPath, [seals], text);
    await openMenuSection(page, 'Sync');
    await expect
      .poll(() => positions.get(edit.credential)?.has(edit.position), { timeout: 30000 })
      .toBe(true);
    expect(lostReplies).toBeGreaterThan(0);
    await expect
      .poll(
        async () => {
          const line = await status.getByText(/^Accepted position:/).textContent();
          return Number(line?.split(':')[1]);
        },
        { timeout: 30000 },
      )
      .toBeGreaterThanOrEqual(edit.position);
    await expect
      .poll(() => empty.get(edit.credential) ?? -1, { timeout: 30000 })
      .toBeGreaterThanOrEqual(edit.position);
    await expect(status).toContainText(/Last successful receive check: \d/);
    await expect(status).not.toContainText('receive:integrity');
  } finally {
    seals.stop();
    await page.unroute(reads);
    await page.unroute(submits);
  }
}
