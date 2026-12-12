import { test, expect, chromium, type BrowserContext } from '@playwright/test';
import { cpSync, readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { add, openSaved, restoreAuthenticator } from '../../../test/packaged-account/devices';
import { unlock } from '../../../test/device-enrollment/helpers';
import { startService, stopService } from '../../../test/packaged-account/server';

test('observe an initial Open from an exact certified fixture and a cold reader after a durable partial install', async () => {
  const seed = process.env['LAB_JOIN_SEED']!,
    root = process.env['LAB_OUT']!,
    mode = process.env['LAB_JOIN_CHECK']!,
    origin = 'http://localhost:53221';
  if (
    mode !== 'released' &&
    mode !== 'cut' &&
    mode !== 'gate' &&
    mode !== 'live' &&
    mode !== 'rollback' &&
    mode !== 'late-read' &&
    mode !== 'park' &&
    mode !== 'resume-park'
  )
    throw Error('Unknown joining fixture mode');
  mkdirSync(root, { mode: 0o700 });
  for (const name of mode === 'released'
    ? ['service', 'B', 'seed.json']
    : ['service', 'A', 'B', 'seed.json'])
    cpSync(join(seed, name), join(root, name), { recursive: true });
  const actor = JSON.parse(readFileSync(join(root, 'seed.json'), 'utf8')).actors.find(
    (a: { role: string }) => a.role === 'B',
  );
  const profile = () =>
    chromium.launchPersistentContext(join(root, 'B'), { baseURL: origin, headless: true });
  async function enter(ctx: BrowserContext, offline = false) {
    const p = ctx.pages()[0] ?? (await ctx.newPage());
    if (!offline) {
      const cdp = await ctx.newCDPSession(p);
      await cdp.send('Storage.clearDataForOrigin', {
        origin,
        storageTypes: 'service_workers,cache_storage',
      });
      await cdp.detach();
    } else await ctx.setOffline(true);
    await p.goto('/');
    if (!offline) {
      await p.evaluate(() => navigator.serviceWorker.ready.then(() => undefined));
      await p.reload();
    }
    await restoreAuthenticator(p, actor.credentials);
    const code = p.getByLabel('Unlock code', { exact: true }),
      resume = p.getByRole('button', { name: /Resume device connection/ });
    await expect
      .poll(async () => (await code.isVisible()) || (await resume.isVisible()))
      .toBe(true);
    if (!(await code.isVisible())) await resume.click();
    await unlock(p, actor.code);
    return p;
  }
  let host = await startService(join(root, 'service'), process.env['LAB_BUILD'], true, true);
  try {
    const postCheckpointCard = 'New card after the joining snapshot';
    let acceptedAfterCheckpoint = 0;
    if (mode === 'rollback') {
      // The final seeded position contains the known master-text update (provision.ts).
      // A new local card and an unrelated accepted upload can otherwise race.
      const seeded = JSON.parse(readFileSync(join(seed, 'result.json'), 'utf8'));
      expect(seeded.certified && seeded.published).toBe(true);
      expect(seeded.gap).toBe(4098);
      acceptedAfterCheckpoint = seeded.head;
      const db = new DatabaseSync(join(root, 'service', 'account.sqlite'), { readOnly: true });
      try {
        expect(
          db
            .prepare("SELECT max(position) AS n FROM delivery_decisions WHERE kind='accepted'")
            .get()!.n,
        ).toBe(seeded.head);
      } finally {
        db.close();
      }
    } else if (mode !== 'released' && mode !== 'resume-park') {
      const sender = JSON.parse(readFileSync(join(root, 'seed.json'), 'utf8')).actors.find(
        (a: { role: string }) => a.role === 'A',
      );
      const writer = await chromium.launchPersistentContext(join(root, 'A'), {
        baseURL: origin,
        headless: true,
      });
      const db = new DatabaseSync(join(root, 'service', 'account.sqlite'), { readOnly: true });
      try {
        const head = () =>
          Number(
            db
              .prepare("SELECT max(position) as n FROM delivery_decisions WHERE kind='accepted'")
              .get()!.n,
          );
        const initial = head();
        const page = writer.pages()[0]!;
        await restoreAuthenticator(page, sender.credentials);
        await page.goto('/');
        await openSaved(page, sender.code);
        await add(page, postCheckpointCard);
        await expect(page.locator('.card').filter({ hasText: postCheckpointCard })).toBeVisible();
        await expect.poll(head, { timeout: 60000 }).toBeGreaterThan(initial);
        acceptedAfterCheckpoint = head();
      } finally {
        db.close();
        await writer.close();
      }
    }
    let committedPrefix: number | undefined;
    let ctx = await profile();
    try {
      let parkedReads = 0;
      if (mode === 'resume-park') {
        const started = Date.now();
        const p = await enter(ctx);
        const open = p.getByRole('button', { name: 'Open your writing', exact: true });
        const card = p.locator('.card').filter({ hasText: postCheckpointCard });
        let pressed = false;
        await expect
          .poll(
            async () => {
              if (!pressed && (await open.isVisible()) && (await open.isEnabled())) {
                pressed = true;
                await open.click();
              }
              if (await card.isVisible()) return true;
              const status = await p.getByRole('status').allTextContents();
              const alert = await p.getByRole('alert').allTextContents();
              writeFileSync(
                join(root, 'waiting.json'),
                JSON.stringify({ elapsedMs: Date.now() - started, status, alert, pressed }),
              );
              return false;
            },
            { timeout: 360000, intervals: [1000, 2000] },
          )
          .toBe(true);
        const installedMs = Date.now() - started;
        await ctx.close();
        ctx = await profile();
        const offline = await enter(ctx, true);
        await expect(offline.locator('.card').filter({ hasText: postCheckpointCard })).toBeVisible({
          timeout: 180000,
        });
        writeFileSync(
          join(root, 'result.json'),
          JSON.stringify({ mode, installedMs, pressed, offlineEditor: true }),
        );
        return;
      }

      if (mode === 'park') {
        // Fixture generation goes directly to the real bounded, signature-checking SQLite
        // read owner. No relaxed reader, signatures, or fabricated head enter the saved slot.
        const { AccountCore } = await import('../../../account-service/core.ts');
        const { PrivateAuthority } = await import('../../../account-service/authority.ts');
        const dir = join(root, 'service'),
          pin = JSON.parse(readFileSync(join(dir, 'pin.json'), 'utf8'));
        const key = readFileSync(join(dir, 'operator.key'));
        const signer = PrivateAuthority.open(join(dir, 'authority.sqlite'), pin, key);
        const core = new AccountCore(
          join(dir, 'account.sqlite'),
          { origin, rpId: 'localhost' },
          { sessions: { pin, operatorKey: key }, membershipContinuation: true },
        );
        ctx.once('close', () => {
          core.close();
          signer.close();
          key.fill(0);
        });
        await ctx.route(origin + '/__join_fixture_signed_page', async (route) => {
          const wire = route.request().postDataBuffer();
          if (!wire) throw Error('Missing fixture request');
          const answer = await signer.readInbound(core, new Uint8Array(wire));
          if (answer.kind !== 'decision') throw Error('Fixture page refused');
          parkedReads++;
          if (parkedReads % 256 === 0)
            writeFileSync(join(root, 'park.json'), JSON.stringify({ parkedReads }));
          await route.fulfill({
            status: 200,
            body: Buffer.from(answer.bytes),
            contentType: 'application/octet-stream',
          });
        });
      }
      const p = await enter(ctx);
      let laterReadFailed = false;
      if (mode === 'late-read') {
        p.on('console', (msg) => {
          if (msg.text() === 'Fixture later receive failed before publication')
            laterReadFailed = true;
        });
      }
      const button = p.getByRole('button', { name: 'Open your writing', exact: true });
      await button.click();
      if (mode === 'late-read') {
        await expect(p.getByText('Loading your writing', { exact: true })).toBeVisible();
        const retry = p.getByRole('button', { name: 'Check again', exact: true });
        await expect(retry).toBeVisible({ timeout: 90000 });
        await expect(p.locator('.shell')).toHaveCount(0);
        await retry.click();
        await expect.poll(() => laterReadFailed, { timeout: 10000 }).toBe(true);
        await expect(p.locator('.card').filter({ hasText: postCheckpointCard })).toBeVisible({
          timeout: 10000,
        });
        return;
      }
      if (mode === 'rollback') {
        // Close like a person at an observed partial position. The candidate runs without a fault hook.
        const progress = p.getByRole('status').filter({ hasText: 'changes checked' });
        await expect(progress).toBeVisible({ timeout: 120000 });
        const text = await progress.innerText();
        const match = /(\d+) of (\d+) changes checked/.exec(text);
        if (!match) throw Error('Expected authenticated initial join progress');
        committedPrefix = Number(match[1]);
        expect(Number(match[2])).toBe(acceptedAfterCheckpoint);
        expect(committedPrefix).toBeGreaterThan(0);
        expect(committedPrefix).toBeLessThan(acceptedAfterCheckpoint);
      }
      if (mode === 'live') {
        const started = Date.now();
        const status = (page: typeof p) =>
          page.getByRole('status').filter({ hasText: 'changes checked' });
        const position = async (page: typeof p) => {
          const value = (await status(page).allTextContents()).join(' ');
          return Number(/(\d+) of \d+ changes checked/.exec(value)?.[1] ?? 0);
        };
        await expect(status(p)).toBeVisible({ timeout: 120000 });
        const installed = await position(p);
        expect(installed).toBeLessThan(acceptedAfterCheckpoint);
        await expect.poll(() => position(p), { timeout: 120000 }).toBeGreaterThan(installed);
        const beforeClose = await position(p);
        await ctx.close();
        ctx = await profile();
        const resumed = await enter(ctx);
        await expect(status(resumed)).toBeVisible({ timeout: 120000 });
        const afterOpen = await position(resumed);
        expect(afterOpen).toBeGreaterThanOrEqual(beforeClose);
        const card = resumed.locator('.card').filter({ hasText: postCheckpointCard });
        const observations: { ms: number; position: number }[] = [];
        try {
          await expect
            .poll(
              async () => {
                const n = await position(resumed);
                if (n && n !== observations.at(-1)?.position) {
                  observations.push({ ms: Date.now() - started, position: n });
                  writeFileSync(join(root, 'progress.json'), JSON.stringify(observations));
                }
                return card.isVisible();
              },
              {
                timeout: Number(process.env['LAB_JOIN_WAIT_MS'] ?? 1500000),
                intervals: [1000, 2000],
              },
            )
            .toBe(true);
        } catch (e) {
          console.info(
            'Joining status at deadline:',
            (await status(resumed).allTextContents()).join(' '),
          );
          throw e;
        }
        const finishedMs = Date.now() - started;
        await ctx.close();
        ctx = await profile();
        const offline = await enter(ctx, true);
        await expect(
          offline.locator('.card').filter({ hasText: postCheckpointCard }),
        ).toBeVisible();
        await add(offline, 'Completed join opens offline');
        await expect(
          offline.locator('.card').filter({ hasText: 'Completed join opens offline' }),
        ).toBeVisible();
        writeFileSync(
          join(root, 'result.json'),
          JSON.stringify({
            mode,
            acceptedAfterCheckpoint,
            installed,
            beforeClose,
            afterOpen,
            finishedMs,
            offlineEditor: true,
          }),
        );
        return;
      }
      if (mode === 'park') {
        await expect(
          p.getByText('Fixture saved 4096 verified receipts', { exact: false }),
        ).toBeVisible({ timeout: 900000 });
        expect(parkedReads).toBe(4096);
        await ctx.close();
        await stopService(host);
        host = await startService(
          join(root, 'service'),
          process.env['LAB_OLDER_BUILD']!,
          true,
          true,
        );
        ctx = await profile();
        const restored = await enter(ctx);
        await restored.getByRole('button', { name: 'Open your writing', exact: true }).click();
        const started = Date.now();
        await expect(restored.locator('.card').filter({ hasText: postCheckpointCard })).toBeVisible(
          { timeout: 850000 },
        );
        const installedMs = Date.now() - started;
        await ctx.close();
        ctx = await profile();
        const offline = await enter(ctx, true);
        await expect(offline.locator('.card').filter({ hasText: postCheckpointCard })).toBeVisible({
          timeout: 180000,
        });
        writeFileSync(
          join(root, 'result.json'),
          JSON.stringify({
            mode,
            parkedReads,
            acceptedAfterCheckpoint,
            installedMs,
            offlineEditor: true,
          }),
        );
        return;
      }
      if (mode !== 'rollback') {
        const reason =
          mode === 'released'
            ? 'More writing remains to load. Check again to continue.'
            : 'Fixture cut after durable joined install';
        await expect(p.getByText(reason, { exact: false })).toBeVisible({ timeout: 120000 });
        expect(await p.locator('.shell').isVisible()).toBe(false);
        writeFileSync(join(root, 'result.json'), JSON.stringify({ mode, reason }));
      }
    } finally {
      await ctx.close();
    }
    if (mode === 'released') return;
    await stopService(host);
    host = await startService(join(root, 'service'), process.env['LAB_OLDER_BUILD']!, true, true);
    // Install the older app shell without opening the workspace. Its offline unlock then
    // exercises the old reader with network delivery physically unavailable.
    ctx = await profile();
    try {
      const p = ctx.pages()[0]!;
      const cdp = await ctx.newCDPSession(p);
      await cdp.send('Storage.clearDataForOrigin', {
        origin,
        storageTypes: 'service_workers,cache_storage',
      });
      await cdp.detach();
      await p.goto('/');
      await p.evaluate(() => navigator.serviceWorker.ready.then(() => undefined));
      await p.reload();
    } finally {
      await ctx.close();
    }
    ctx = await profile();
    try {
      const p = await enter(ctx, true);
      if (mode === 'gate' || mode === 'rollback') {
        await expect(p.getByRole('heading', { name: 'Loading your writing' })).toBeVisible();
        await expect(p.getByRole('status').filter({ hasText: 'changes checked' })).toContainText(
          'of ' + acceptedAfterCheckpoint,
        );
        await expect(p.locator('.shell')).toHaveCount(0);
        const offline = await p
          .getByRole('status')
          .filter({ hasText: 'changes checked' })
          .innerText();
        writeFileSync(
          join(root, 'result.json'),
          JSON.stringify({ mode, acceptedAfterCheckpoint, offline }),
        );
        if (mode === 'rollback') {
          const recovered = Number(/(\d+) of/.exec(offline)?.[1]);
          expect(recovered).toBeGreaterThanOrEqual(committedPrefix!);
          expect(recovered).toBeLessThan(acceptedAfterCheckpoint);
        }
        if (process.env['LAB_JOIN_OFFLINE_ONLY'] && mode !== 'rollback') return;
        const checkEnd = async (page: typeof p) => {
          if (mode === 'rollback') {
            await expect(page.locator('.goals .cm-content')).toContainText(
              'End of directly provisioned joining history',
              { timeout: 150000 },
            );
          } else {
            await expect(page.locator('.card').filter({ hasText: postCheckpointCard })).toBeVisible(
              { timeout: 150000 },
            );
          }
        };
        await ctx.setOffline(false);
        await checkEnd(p);
        await ctx.close();
        ctx = await profile();
        const reopened = await enter(ctx, true);
        await checkEnd(reopened);
        await add(reopened, 'Completed join opens offline');
        await expect(
          reopened.locator('.card').filter({ hasText: 'Completed join opens offline' }),
        ).toBeVisible();
        if (mode === 'rollback') {
          await ctx.close();
          ctx = await profile();
          const saved = await enter(ctx, true);
          await expect(
            saved.locator('.card').filter({ hasText: 'Completed join opens offline' }),
          ).toHaveCount(1);
          await checkEnd(saved);
        }
        writeFileSync(
          join(root, 'result.json'),
          JSON.stringify({
            mode,
            acceptedAfterCheckpoint,
            offline,
            received: true,
            offlineEditor: true,
            committedPrefix,
          }),
        );
        return;
      }
      await expect(p.locator('.shell')).toBeVisible({ timeout: 45000 });
      const missing =
        (await p.locator('.card').filter({ hasText: postCheckpointCard }).count()) === 0;
      expect(missing).toBe(true);
      const field = p.locator(
        '.day-panel[data-active="true"] .collection[data-section="done"] .compose-field',
      );
      await field.fill('Offline before the initial target');
      await field.press('Enter');
      await expect(
        p.locator('.card').filter({ hasText: 'Offline before the initial target' }),
      ).toBeVisible();
      writeFileSync(
        join(root, 'result.json'),
        JSON.stringify({
          mode,
          olderReaderOpenedOffline: true,
          acceptedAfterCheckpoint,
          postCheckpointCardAbsent: missing,
          edited: true,
        }),
      );
    } finally {
      await ctx.close();
    }
  } finally {
    await stopService(host);
  }
});
