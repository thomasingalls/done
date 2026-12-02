import { test, expect, type Page } from '@playwright/test';
import { DatabaseSync } from 'node:sqlite';
import { appendFileSync, mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { account, compared, pending } from '../../../test/device-enrollment/helpers';
import { add, openSaved } from '../../../test/packaged-account/devices';
import { startService, stopService } from '../../../test/packaged-account/server';
import { openMenuSection } from '../../../test/geometry/openApp';

test('observe first enrollment more than 4096 accepted positions beyond the last admission', async ({ page, browser }) => {
  const root = process.env.LAB_OUT!;
  mkdirSync(root, { recursive: false });
  const result: Record<string, unknown> = {};
  const note = (event: string, value: unknown) => {
    result[event] = value;
    writeFileSync(join(root, 'result.json'), JSON.stringify(result, null, 2));
    appendFileSync(join(root, 'events.jsonl'), JSON.stringify({ at: Date.now(), event, value }) + '\n');
  };
  const host = await startService(join(root, 'service'), process.env.LAB_BUILD, true, true);
  let reader: DatabaseSync | undefined;
  const secondContext = await browser.newContext();
  const second = await secondContext.newPage();
  const state = async (p: Page) => ({
    editor: await p.locator('.shell').isVisible(),
    stage: await p.locator('[data-enrollment-state]').first().getAttribute('data-enrollment-state', { timeout: 400 }).catch(() => null),
    alerts: await p.getByRole('alert').allTextContents(),
    status: await p.locator('[data-enrollment-state] [role=status]').allTextContents(),
  });
  const sleep = (ms: number) => new Promise(resolve => setTimeout(resolve, ms));
  const writing = 'Evidence at the end of the deep enrollment history';
  let cut = 0;
  try {
    const first = await account(page, async () => {
      await openMenuSection(page, 'Data');
      await page.getByRole('button', { name: 'History maintenance', exact: true }).click();
      const panel = page.getByRole('region', { name: 'History maintenance', exact: true });
      await panel.getByRole('button', { name: 'Check history', exact: true }).click();
      await expect(panel.getByRole('button', { name: 'Check history', exact: true })).toBeEnabled();
      await panel.getByRole('button', { name: 'Create history snapshot', exact: true }).click();
      await expect(panel).toContainText('Verified snapshot 1 is saved.');
      reader = new DatabaseSync(join(root, 'service/account.sqlite'), { readOnly: true });
      const saved = reader.prepare('SELECT checkpoint FROM history_checkpoint_records WHERE admission IS NOT NULL AND sequence=1').get()!;
      cut = JSON.parse(String(saved.checkpoint)).heads[0].position;
      const headQuery = reader.prepare("SELECT max(position) AS n FROM delivery_decisions WHERE kind='accepted'");
      const head = () => Number(headQuery.get()!.n);
      note('snapshot', { sequence: 1, cut, accepted: head() });
      // One ordinary edit at a time; pace generation against actual service acceptances.
      // Alternating insert/delete keeps the synthetic text small. The retained signed history grows.
      await page.locator('.goals .cm-content').click();
      await page.keyboard.press('ControlOrMeta+End');
      let n = 0, lastMark = cut;
      while (head() - cut < 4097) {
        const before = head();
        if (n++ % 2 === 0) await page.keyboard.insertText('x');
        else await page.keyboard.press('Backspace');
        const began = Date.now();
        while (head() === before && Date.now() - began < 60000) await sleep(20);
        if (head() === before) throw Error('Fixture writer failed to advance for 60 seconds');
        if (n === 1 || head() - lastMark >= 128) {
          note('growth', { accepted: head(), distance: head() - cut, entered: n });
          lastMark = head();
        }
      }
      const before = head();
      await add(page, writing);
      await expect.poll(head, { timeout: 60000 }).toBeGreaterThan(before);
      const admitted = reader.prepare('SELECT count(*) AS n FROM history_checkpoint_records WHERE admission IS NOT NULL').get()!.n;
      expect(admitted).toBe(1);
      expect(head() - cut).toBeGreaterThan(4096);
      note('atInvitation', { cut, accepted: head(), distance: head() - cut, admitted });
    });
    await pending(second, first.link, first.auth);
    const code = await compared(page, second);
    await page.getByLabel('Code on the new device').fill(code);
    await page.getByRole('button', { name: 'Compare and approve' }).click();
    for (const p of [page, second]) await expect(p.getByText('Content access is installed and certified.', { exact: false })).toBeVisible({ timeout: 120000 });
    await page.getByRole('button', { name: 'Make writing available', exact: true }).click();
    await expect(page.getByText('Your writing is available to the approved device.', { exact: false })).toBeVisible({ timeout: 120000 });
    await page.getByRole('link', { name: 'Close and return to accounts' }).click();
    await openSaved(page, first.code);
    await expect(page.locator('.shell')).toContainText(writing);
    note('certifiedBeforeOpen', { first: await state(page), second: await state(second) });
    let click = 0, last = '';
    const button = second.getByRole('button', { name: 'Open your writing', exact: true });
    while (click++ < 260) {
      await button.click({ timeout: 60000 });
      // Availability after the synchronous click means the run() promise has settled.
      await expect.poll(async () => await second.locator('.shell').isVisible() || await button.isEnabled(), { timeout: 600000 }).toBe(true);
      if (await second.locator('.shell').isVisible()) {
        await expect(second.locator('.shell')).toContainText(writing);
        note('completed', { click, first: await state(page), second: await state(second) });
        break;
      }
      const messages = (await second.getByRole('alert').allTextContents()).join(' ');
      if (click === 1 || click % 8 === 0 || last !== messages) note('openWriting', { click, messages });
      if (/More writing remains|capacity|Checking for updates failed|updates failed|timed out/i.test(messages)) {
        last = messages; await sleep(/More writing remains/i.test(messages) ? 250 : 4000); continue;
      }
      if (!messages) { await sleep(250); continue; }
      note('refused', { click, messages, first: await state(page), second: await state(second) });
      break;
    }
    expect(result.completed || result.refused).toBeTruthy();
    if (result.refused) {
      await add(page, 'Original device still edits after the enrollment refusal');
      note('firstCanEdit', await page.locator('.shell').getByText('Original device still edits after the enrollment refusal', {exact:true}).first().isVisible());
    }
  } catch (e) {
    note('apparatusError', { message: String(e).split('\n')[0], first: await state(page), second: await state(second) });
    throw e;
  } finally {
    reader?.close();
    await secondContext.close();
    await stopService(host);
  }
});
