import { test, expect, type Page } from '@playwright/test';
import { createServer, request } from 'node:http';
import { join } from 'node:path';
import { openMenuSection } from '../geometry/openApp';
import { pairedEditors, openSaved, add } from './devices';
import { startBackend, stopProcess, origin } from './server';
import { createRequire } from 'node:module';
const { packagedApplication } = createRequire(import.meta.url)(
  '../../scripts/lib/packaged-application.mjs',
) as { packagedApplication(path: string): import('node:http').RequestListener };

const old = process.env['HISTORY_OLD_DIST'],
  next = process.env['HISTORY_NEW_DIST'];
const panel = (p: Page) => p.getByRole('region', { name: 'History maintenance', exact: true });
async function check(p: Page) {
  if (!(await panel(p).isVisible())) {
    await openMenuSection(p, 'Data');
    await p.getByRole('button', { name: 'History maintenance', exact: true }).click();
  }
  await panel(p).getByRole('button', { name: 'Check history', exact: true }).click();
  await expect(panel(p).getByRole('button', { name: 'Check history', exact: true })).toBeEnabled({
    timeout: 30000,
  });
}
async function command(p: Page, name: string, text: RegExp) {
  await check(p);
  await panel(p).getByRole('button', { name, exact: true }).click();
  await expect(panel(p)).toContainText(text, { timeout: 35000 });
}
for (const mode of ['new-on-released', 'released-on-new', 'mixed']) {
  test('packaged history interoperability ' + mode, async ({ page, browser }, info) => {
    test.skip(!old || !next || !process.env['HISTORY_OLD_SERVICE']);
    test.setTimeout(300000);
    const backend = await startBackend(
      info.outputPath('service'),
      true,
      true,
      mode === 'new-on-released'
        ? join(process.env['HISTORY_OLD_SERVICE']!, 'scripts/serve-account-service.mjs')
        : undefined,
    );
    const release = packagedApplication(old!),
      candidate = packagedApplication(next!);
    const sockets = new Set<import('node:net').Socket>();
    const profiles = new Set<string>();
    const gateway = createServer((req, res) => {
      if (req.url?.startsWith('/account/') || req.url?.startsWith('/__account-setup/')) {
        const up = request(
          {
            hostname: '127.0.0.1',
            port: 53222,
            method: req.method,
            path: req.url,
            agent: false,
            headers: Object.fromEntries(
              Object.entries(req.headers).filter(([k]) =>
                [
                  'origin',
                  'host',
                  'authorization',
                  'content-type',
                  'content-length',
                  'x-done-notification-events',
                ].includes(k),
              ),
            ),
          },
          (r) => {
            res.writeHead(r.statusCode!, r.headers);
            r.pipe(res);
          },
        );
        up.on('error', () => res.destroy());
        res.on('close', () => up.destroy());
        req.pipe(up);
        return;
      }
      const version =
        mode === 'released-on-new' ||
        (mode === 'mixed' && !req.headers.cookie?.includes('fixtureClient=new'))
          ? 'released'
          : 'candidate';
      if (req.url === '/') profiles.add(version);
      (version === 'candidate' ? candidate : release)(req, res);
    });
    gateway.on('connection', (s) => {
      sockets.add(s);
      s.on('close', () => sockets.delete(s));
    });
    let pair: Awaited<ReturnType<typeof pairedEditors>> | undefined;
    try {
      await new Promise<void>((ok, bad) =>
        gateway.once('error', bad).listen(53221, '127.0.0.1', ok),
      );
      pair = await pairedEditors(page, browser, true, {
        beforeJoin: async (p) => {
          if (mode === 'mixed')
            await p.context().addCookies([{ name: 'fixtureClient', value: 'new', url: origin }]);
        },
        waitingForCode: async (second) => {
          await expect(async () => {
            for (const device of [page, second]) {
              const again = device.getByRole('button', { name: 'Check again', exact: true });
              if (await again.isVisible()) await again.click();
            }
            await expect(page.getByLabel('Code on the new device')).toBeVisible({ timeout: 1000 });
            await expect(second.getByLabel('Comparison code')).toBeVisible({ timeout: 1000 });
          }).toPass({ timeout: 35000, intervals: [1000, 2000] });
        },
      });
      const second = pair.second;
      await add(page, 'First device baseline text');
      await expect(second.locator('.shell')).toContainText('First device baseline text', {
        timeout: 40000,
      });
      await add(second, 'Second device baseline text');
      await expect(page.locator('.shell')).toContainText('Second device baseline text', {
        timeout: 40000,
      });
      if (mode === 'mixed') {
        await page.route('**/account/delivery/submit', (r) => r.abort());
        await add(page, 'Saved on old device but not sent');
        await command(page, 'Create history snapshot', /Snapshot saved/);
        await command(
          second,
          'Verify history snapshot',
          /did not accept|not accepted|unaccepted|not verify/i,
        );
        await expect(second.locator('.shell')).not.toContainText(
          'Saved on old device but not sent',
        );
        await command(
          page,
          'Discard unfinished snapshot',
          /No verified history snapshot yet|discarded/i,
        );
        await page.unroute('**/account/delivery/submit');
        await page.evaluate(() => dispatchEvent(new Event('online')));
        await expect(second.locator('.shell')).toContainText('Saved on old device but not sent', {
          timeout: 45000,
        });
      }
      for (const [producer, peer, n] of [
        [page, second, 1],
        [second, page, 2],
      ] as const) {
        await add(producer, 'Round ' + n + ' accepted');
        await expect(peer.locator('.shell')).toContainText('Round ' + n + ' accepted', {
          timeout: 35000,
        });
        await command(producer, 'Create history snapshot', /Snapshot saved/);
        await command(
          peer,
          'Verify history snapshot',
          new RegExp('Verified snapshot ' + n + ' is saved'),
        );
        await check(producer);
        if (
          await panel(producer).getByRole('button', { name: 'Resume history snapshot' }).isVisible()
        )
          await command(
            producer,
            'Resume history snapshot',
            new RegExp('Verified snapshot ' + n + ' is saved'),
          );
      }
      await command(second, 'Prune covered history', /Covered service history removed/);
      for (const [p, code, joined] of [
        [page, pair.first.code, false],
        [second, pair.next.code, true],
      ] as const) {
        await p.goto(origin);
        await openSaved(p, code, joined);
        for (const text of [
          'First device baseline text',
          'Second device baseline text',
          'Round 2 accepted',
        ])
          await expect(p.locator('.shell')).toContainText(text);
      }
      expect([...profiles].sort()).toEqual(
        mode === 'mixed'
          ? ['candidate', 'released']
          : [mode === 'new-on-released' ? 'candidate' : 'released'],
      );
    } finally {
      await pair?.other.close();
      gateway.close();
      for (const s of sockets) s.destroy();
      await stopProcess(backend);
    }
  });
}
