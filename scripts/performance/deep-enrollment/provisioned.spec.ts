import { expect, test, chromium } from '@playwright/test';
import { DatabaseSync } from 'node:sqlite';
import { mkdirSync, writeFileSync, unlinkSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { execFileSync } from 'node:child_process';
import { createdAccount, unlock, pending, compared } from '../../../test/device-enrollment/helpers';
import { openMenuSection } from '../../../test/geometry/openApp';
import { startService, stopService } from '../../../test/packaged-account/server';

test('provision signed entries directly and park a certified first join at the opening boundary', async () => {
  const count = process.env['LAB_JOIN_SHORT'] ? 64 : 4098;
  const root = process.env['LAB_OUT']!;
  mkdirSync(root, { mode: 0o700 });
  const dir = join(root, 'service'),
    origin = 'http://localhost:53221';
  const host = await startService(dir, process.env['LAB_BUILD'], true, true);
  try {
    const contexts = await Promise.all(
      ['A', 'B'].map((n) =>
        chromium.launchPersistentContext(join(root, n), { baseURL: origin, headless: true }),
      ),
    );
    try {
      const a = contexts[0]!.pages()[0]!;
      const b = contexts[1]!.pages()[0]!;
      const db = new DatabaseSync(join(dir, 'account.sqlite'), { readOnly: true });
      try {
        let slot = '',
          cut = 0;
        const first = await createdAccount(a);
        await a!
          .locator(
            '.day-panel[data-active="true"] .collection[data-section="done"] textarea.compose-field',
          )
          .fill('First device fixture writing');
        await a.keyboard.press('Enter');
        {
          slot = await a.evaluate(() => (globalThis as any).__fixtureSlotId);
          if (!slot) throw Error('Missing fixture slot');
          await openMenuSection(a, 'Data');
          await a.getByRole('button', { name: 'History maintenance', exact: true }).click();
          const panel = a.getByRole('region', { name: 'History maintenance', exact: true });
          await panel.getByRole('button', { name: 'Check history', exact: true }).click();
          await expect(
            panel.getByRole('button', { name: 'Check history', exact: true }),
          ).toBeEnabled();
          await panel.getByRole('button', { name: 'Create history snapshot', exact: true }).click();
          await expect(panel).toContainText('Verified snapshot 1 is saved.');
          cut = JSON.parse(
            String(
              db
                .prepare(
                  'SELECT checkpoint FROM history_checkpoint_records WHERE admission IS NOT NULL AND sequence=1',
                )
                .get()!.checkpoint,
            ),
          ).heads[0].position;
        }
        await openMenuSection(a, 'Account');
        await a.getByRole('button', { name: 'Use another account', exact: true }).click();
        await expect(a.getByRole('heading', { name: 'Choose an account' })).toBeVisible();
        const last = db
          .prepare(
            "SELECT position,submission FROM delivery_decisions WHERE kind='accepted' ORDER BY position DESC LIMIT 1",
          )
          .get()!;
        const fixturePage = await contexts[0]!.newPage();
        await fixturePage.goto('/scripts/performance/deep-enrollment/provision.html');
        const entry = readdirSync(join(process.env['LAB_BUILD']!, 'assets')).filter((n) =>
          /^provision-[\w-]+\.js$/.test(n),
        );
        expect(entry).toHaveLength(1);
        await fixturePage.evaluate(async (asset) => {
          await import('/assets/' + asset);
        }, entry[0]!);
        const began = Date.now();
        const fixture = await fixturePage.evaluate(
          async ({ slot, code, sample, count }) =>
            (globalThis as any).__signJoinFixture(slot, code, sample, count),
          { slot, code: first.code, count, sample: Array.from(last.submission as Uint8Array) },
        );
        const file = join(root, 'generated-submissions.json');
        writeFileSync(file, JSON.stringify(fixture.wires), { mode: 0o600 });
        try {
          execFileSync(
            process.execPath,
            [
              'scripts/performance/deep-enrollment/append-signed.mjs',
              dir,
              String(db.prepare('SELECT workspace_id FROM promotions').get()!.workspace_id),
              file,
            ],
            { timeout: 180000 },
          );
        } finally {
          unlinkSync(file);
        }
        const head = Number(
          db
            .prepare("SELECT max(position) AS n FROM delivery_decisions WHERE kind='accepted'")
            .get()!.n,
        );
        expect(head - cut).toBeGreaterThanOrEqual(count);
        const replies = db
          .prepare(
            "SELECT response FROM delivery_decisions WHERE position>? AND kind='accepted' ORDER BY position",
          )
          .all(Number(last.position))
          .map((r) => Array.from(r.response as Uint8Array));
        await fixturePage.evaluate(
          async ({ slot, code, fixture, replies }) =>
            (globalThis as any).__retainJoinFixture(slot, code, fixture, replies),
          { slot, code: first.code, fixture, replies },
        );
        await fixturePage.close();
        const provisionMs = Date.now() - began;
        await a.getByRole('button', { name: 'Use another account', exact: true }).click();
        await a!
          .getByRole('button', { name: 'Create invitation for Device owner', exact: true })
          .click();
        await unlock(a, first.code);
        const link = await a.getByLabel('Device invitation link').inputValue();
        const next = await pending(b, link, first.auth);
        const comparison = await compared(a, b);
        await a.getByLabel('Code on the new device').fill(comparison);
        await a.getByRole('button', { name: 'Compare and approve' }).click();
        for (const p of [a, b!])
          await expect(
            p.getByText('Content access is installed and certified.', { exact: false }),
          ).toBeVisible({ timeout: 120000 });
        await a.getByRole('button', { name: 'Make writing available', exact: true }).click();
        await expect
          .poll(
            async () =>
              (await a!
                .getByText('Your writing is available to the approved device.', { exact: false })
                .isVisible())
                ? 'published'
                : (await a.getByRole('alert').allTextContents()).join(' '),
            { timeout: 120000 },
          )
          .toBe('published');
        const actors = await Promise.all(
          [first, next].map(async (v, i) => ({
            role: i ? 'B' : 'A',
            code: v.code,
            joined: !!i,
            credentials: (
              await v.auth.cdp.send('WebAuthn.getCredentials', {
                authenticatorId: v.auth.authenticatorId,
              })
            ).credentials,
          })),
        );
        writeFileSync(join(root, 'seed.json'), JSON.stringify({ actors, invitation: link }), {
          mode: 0o600,
        });
        writeFileSync(
          join(root, 'result.json'),
          JSON.stringify({
            cut,
            head,
            gap: head - cut,
            provisionMs,
            certified: true,
            published: true,
          }),
        );
      } finally {
        db.close();
      }
    } finally {
      await Promise.all(contexts.map((c) => c.close()));
    }
  } finally {
    await stopService(host);
  }
});
