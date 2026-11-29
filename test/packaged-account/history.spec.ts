import { openMenuSection } from '../geometry/openApp';
import { test, expect, type Page } from '@playwright/test';
import { createdAccount } from '../device-enrollment/helpers';
import {
  pairedEditors,
  openSaved,
  add,
  watchStorage,
  watchSeals,
  acceptedText,
  underCut,
  unsentText,
} from './devices';
import { startService, stopService } from './server';

const panel = (p: Page) => p.getByRole('region', { name: 'History maintenance', exact: true });
async function inspect(p: Page) {
  await openMenuSection(p, 'Data');
  await p.getByRole('button', { name: 'History maintenance', exact: true }).click();
  await panel(p).getByRole('button', { name: 'Check history', exact: true }).click();
  await expect(panel(p).getByRole('button', { name: 'Check history', exact: true })).toBeEnabled();
}

test('sole device creates repeated native snapshots, retries lost publication and keeps editing', async ({
  page,
}, info) => {
  const service = await startService(info.outputPath('service'), undefined, true, true);
  try {
    const first = await createdAccount(page);
    await add(page, 'History single device writing');
    await inspect(page);
    await expect(panel(page)).toContainText('No verified history snapshot yet.');
    await panel(page).getByRole('button', { name: 'Create history snapshot' }).click();
    await expect(panel(page)).toContainText('Verified snapshot 1 is saved.');
    await add(page, 'Writing after first snapshot');
    let lost = false;
    await page.route('**/account/history/v1/checkpoint', async (route) => {
      if (!lost && route.request().postDataJSON().action === 'publish') {
        await route.fetch();
        lost = true;
        await route.abort();
      } else await route.continue();
    });
    await panel(page).getByRole('button', { name: 'Create history snapshot' }).click();
    await expect(panel(page).getByRole('alert')).toBeVisible();
    expect(lost).toBe(true);
    await openMenuSection(page, 'Account');
    await page.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    await page.goto('/');
    await openSaved(page, first.code);
    await inspect(page);
    await panel(page).getByRole('button', { name: 'Resume history snapshot' }).click();
    await expect(panel(page)).toContainText('Verified snapshot 2 is saved.', { timeout: 15000 });
    await add(page, 'Writing after interrupted history');
    await openMenuSection(page, 'Account');
    await page.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    await page.goto('/');
    await openSaved(page, first.code);
    await expect(page.locator('.shell')).toContainText('Writing after interrupted history');
  } finally {
    await stopService(service);
  }
});

test('two native device owners independently admit snapshots and keep two-way delivery', async ({
  page,
  browser,
}, info) => {
  const service = await startService(info.outputPath('service'), undefined, true, true);
  let pair: Awaited<ReturnType<typeof pairedEditors>> | undefined;
  try {
    pair = await pairedEditors(page, browser, true);
    const second = pair.second;
    const timings: { path: string; status: number; elapsed: number }[] = [];
    const started = Date.now();
    page.on('response', (response) => {
      const path = new URL(response.url()).pathname;
      if (path.startsWith('/account/'))
        timings.push({ path, status: response.status(), elapsed: Date.now() - started });
    });

    await add(second, 'Second device before snapshot');
    await expect(page.locator('.shell')).toContainText('Second device before snapshot', {
      timeout: 15000,
    });
    // Neither edit reaches delivery. Since phase 571 neither is in a snapshot either: each stays an
    // unsent original on its own device until its uploads go out. Before, the first was carried in
    // the admitted snapshot and this case asserted that it arrived through it.
    // Each edit's absence from the service is checked on its rows (phase 571, after 571j), not
    // taken from the route block alone.
    const dbPath = info.outputPath('service/account.sqlite');
    const sealsA = watchSeals(page, ['First device writing not yet sent']),
      sealsB = watchSeals(second, ['Second device retained offline original']);
    await page.route('**/account/delivery/submit', (route) => route.abort());
    await second.route('**/account/delivery/submit', (route) => route.abort());
    await add(page, 'First device writing not yet sent');
    await add(second, 'Second device retained offline original');
    await expect(second.locator('.shell')).not.toContainText('First device writing not yet sent');
    const producer = watchStorage(page);
    await inspect(page);
    await panel(page).getByRole('button', { name: 'Create history snapshot' }).click();
    await expect(panel(page)).toContainText(
      'Snapshot saved. Verify it from another approved device.',
      { timeout: 15000 },
    );
    // The producer reads nothing the ordinary way until its uploads resume, so a received-content
    // commit on it can only be its installation of the snapshot once admitted. Abort the exact
    // content+heads transaction of that installation after its content add. Counter reservations
    // may survive, but neither the content row nor the installation witness may partially commit.
    await page.route('**/account/delivery/read-v2*', (route) => route.abort());
    await producer.arm();
    await inspect(second);
    await panel(second).getByRole('button', { name: 'Verify history snapshot' }).click();
    await expect(panel(second)).toContainText('Verified snapshot 1 is saved.');
    await expect.poll(() => producer.seen.aborted, { timeout: 20000 }).toBe(1);
    expect(producer.seen.committed).toBe(0);
    // Neither edit has a decision row now that the snapshot is admitted.
    unsentText(dbPath, [sealsA], 'First device writing not yet sent');
    unsentText(dbPath, [sealsB], 'Second device retained offline original');
    // A new renderer has no test fault, and retries from the unchanged durable witness. The
    // producer's unsent writing survives the interrupted and the completed installation of its own
    // snapshot, and locking and reopening.
    await page.goto('/');
    await openSaved(page, pair.first.code);
    await expect.poll(() => producer.seen.committed, { timeout: 20000 }).toBeGreaterThan(0);
    producer.stop();
    expect(producer.seen.aborted).toBe(1);
    await expect(page.locator('.shell')).toContainText('First device writing not yet sent');
    await openMenuSection(page, 'Account');
    await page.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    await page.goto('/');
    await openSaved(page, pair.first.code);
    await expect(page.locator('.shell')).toContainText('First device writing not yet sent');
    // The producer's unsent writing is in neither the snapshot nor the device that checked it.
    await second.goto('/');
    await openSaved(second, pair.next.code, true);
    await expect(second.locator('.shell')).toContainText('Second device retained offline original');
    await expect(second.locator('.shell')).not.toContainText('First device writing not yet sent');
    await openMenuSection(second, 'Account');
    await second.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    await pair.other.setOffline(true);
    await second.goto('/');
    await openSaved(second, pair.next.code, true);
    await expect(second.locator('.shell')).toContainText('Second device retained offline original');
    await expect(second.locator('.shell')).not.toContainText('First device writing not yet sent');
    unsentText(dbPath, [sealsA], 'First device writing not yet sent');
    unsentText(dbPath, [sealsB], 'Second device retained offline original');
    await page.unroute('**/account/delivery/submit');
    await page.unroute('**/account/delivery/read-v2*');
    await second.unroute('**/account/delivery/submit');
    await pair.other.setOffline(false);
    // The first device stayed browser-online while its submit route was unavailable.
    // Removing that fault must announce recovery: local typing deliberately preserves
    // unknown-outcome backoff, which can exceed this journey's 15-second delivery check.
    await page.evaluate(() => dispatchEvent(new Event('online')));
    // Once uploads go out, each device's unsent writing reaches the other the ordinary way.
    await expect(second.locator('.shell')).toContainText('First device writing not yet sent', {
      timeout: 20000,
    });
    await expect(page.locator('.shell')).toContainText('Second device retained offline original', {
      timeout: 20000,
    });
    await inspect(second);
    await add(page, 'First device after maintenance');
    await expect(second.locator('.shell')).toContainText('First device after maintenance', {
      timeout: 15000,
    });
    await add(second, 'Second device after maintenance');
    await expect(page.locator('.shell')).toContainText('Second device after maintenance', {
      timeout: 15000,
    });
    // Reconcile the producer's retained exact proposal after the peer's successful admission.
    await inspect(page);
    await panel(page).getByRole('button', { name: 'Resume history snapshot' }).click();
    await expect(panel(page)).toContainText('Verified snapshot 1 is saved.');
    await panel(second).getByRole('button', { name: 'Create history snapshot' }).click();
    await expect(panel(second)).toContainText(
      'Snapshot saved. Verify it from another approved device.',
      { timeout: 15000 },
    );
    await panel(page).getByRole('button', { name: 'Check history', exact: true }).click();
    const verificationStarted = Date.now();
    await panel(page).getByRole('button', { name: 'Verify history snapshot' }).click();
    try {
      await expect(panel(page)).toContainText('Verified snapshot 2 is saved.', { timeout: 15000 });
    } catch (cause) {
      console.log('History request timings:', timings.slice(-25));
      throw cause;
    }
    await info.attach('history-verification-timing', {
      contentType: 'application/json',
      body: JSON.stringify({
        elapsedMs: Date.now() - verificationStarted,
        requests: timings.slice(-25),
      }),
    });
  } finally {
    await pair?.other.close();
    await stopService(service);
  }
});

test('a returning editor installs admitted cuts after service pruning and keeps its local writing', async ({
  page,
  browser,
}, info) => {
  const { DatabaseSync } = await import('node:sqlite');
  const service = await startService(info.outputPath('service'), undefined, true, true);
  let pair: Awaited<ReturnType<typeof pairedEditors>> | undefined;
  try {
    pair = await pairedEditors(page, browser, true);
    const second = pair.second;
    // Block the normal receive owner's catalog read. Explicit peer verification still independently
    // reads the latest baseline and accepted suffix, without installing either in the editor.
    await second.route('**/account/history/v1/checkpoint', (route) =>
      route.request().postDataJSON().payload === 'catalog' ? route.abort() : route.continue(),
    );
    const dbPath = info.outputPath('service/account.sqlite');
    const db = new DatabaseSync(dbPath, { readOnly: true });
    const covered = watchSeals(page, ['Covered remote writing 1', 'Covered remote writing 2']);
    try {
      for (let i = 1; i <= 2; i++) {
        await add(page, 'Covered remote writing ' + i);
        // Its own accepted decision (phase 571, after 571j). Before, this waited for the accepted
        // count to grow, which any automatic change also does.
        const accepted = await acceptedText(dbPath, [covered], 'Covered remote writing ' + i);
        if (i === 1) await inspect(page);
        await panel(page)
          .getByRole('button', { name: 'Create history snapshot', exact: true })
          .click();
        await expect(panel(page)).toContainText(
          'Snapshot saved. Verify it from another approved device.',
          { timeout: 15000 },
        );
        if (i === 1) await inspect(second);
        else {
          await panel(second).getByRole('button', { name: 'Check history', exact: true }).click();
          await expect(
            panel(second).getByRole('button', { name: 'Check history', exact: true }),
          ).toBeEnabled();
        }
        await panel(second)
          .getByRole('button', { name: 'Verify history snapshot', exact: true })
          .click();
        await expect(panel(second)).toContainText(`Verified snapshot ${i} is saved.`, {
          timeout: 15000,
        });
        underCut(dbPath, i, accepted, 'Covered remote writing ' + i);
        await panel(page).getByRole('button', { name: 'Check history', exact: true }).click();
        await expect(
          panel(page).getByRole('button', { name: 'Resume history snapshot', exact: true }),
        ).toBeVisible();
        await panel(page)
          .getByRole('button', { name: 'Resume history snapshot', exact: true })
          .click();
        await expect(panel(page)).toContainText(`Verified snapshot ${i} is saved.`, {
          timeout: 15000,
        });
      }
      await expect(second.locator('.shell')).not.toContainText('Covered remote writing 2');
      // The device locks at once, so this edit may never be sealed for sending; that it has no
      // decision is shown by the joined device's ledger not growing (phase 571).
      const joinedRows = () =>
        Number(db.prepare('SELECT count(*) AS n FROM publisher_decisions').get()!['n']);
      const rowsBefore = joinedRows();
      await second.route('**/account/delivery/submit', (route) => route.abort());
      await add(second, 'Unsent local writing survives server pruning');
      await openMenuSection(second, 'Account');
      await second.getByRole('button', { name: 'Lock workspace', exact: true }).click();
      expect(joinedRows()).toBe(rowsBefore);
      await panel(page).getByRole('button', { name: 'Prune covered history', exact: true }).click();
      await expect(panel(page)).toContainText('Covered service history removed.', {
        timeout: 15000,
      });
      expect(
        Number(
          db
            .prepare(
              "SELECT count(*) AS n FROM delivery_decisions WHERE substr(CAST(submission AS TEXT),1,1)='{' ",
            )
            .get()!['n'],
        ),
      ).toBeGreaterThan(0);
      await second.unroute('**/account/history/v1/checkpoint');
      await second.goto('/');
      await openSaved(second, pair.next.code, true);
      for (const text of [
        'Covered remote writing 1',
        'Covered remote writing 2',
        'Unsent local writing survives server pruning',
      ])
        await expect(second.locator('.shell')).toContainText(text, { timeout: 20000 });
      await second.unroute('**/account/delivery/submit');
      await add(page, 'New accepted suffix after pruning');
      await expect(second.locator('.shell')).toContainText('New accepted suffix after pruning', {
        timeout: 20000,
      });
      await openMenuSection(second, 'Account');
      await second.getByRole('button', { name: 'Lock workspace', exact: true }).click();
      await pair.other.setOffline(true);
      await second.goto('/');
      await openSaved(second, pair.next.code, true);
      await expect(second.locator('.shell')).toContainText('Covered remote writing 2');
      await expect(second.locator('.shell')).toContainText(
        'Unsent local writing survives server pruning',
      );
    } finally {
      db.close();
    }
  } finally {
    await pair?.other.close();
    await stopService(service);
  }
});

// Phase 579: while a command runs, the section says which step it is on and about how long is
// left; afterwards it shows the status exactly as before.
test('a sole device’s Create says which of its five steps it is on while it runs, then the status as before', async ({
  page,
}, info) => {
  const service = await startService(info.outputPath('service'), undefined, true, true);
  try {
    await createdAccount(page);
    await add(page, 'History progress writing');
    await inspect(page);
    await expect(panel(page)).toContainText('No verified history snapshot yet.');
    // Every text the status region and the line after it show, as they change.
    await panel(page).evaluate((section) => {
      const seen: string[] = [];
      (globalThis as unknown as { __historyProgress: string[] }).__historyProgress = seen;
      const record = () => {
        const status = section.querySelector('[role="status"]');
        const text = status
          ? `${status.textContent} | ${status.nextElementSibling?.tagName === 'P' ? status.nextElementSibling.textContent : ''}`
          : '';
        if (seen.at(-1) !== text) seen.push(text);
      };
      new MutationObserver(record).observe(section, {
        subtree: true,
        childList: true,
        characterData: true,
      });
    });
    await panel(page).getByRole('button', { name: 'Create history snapshot' }).click();
    await expect(panel(page).getByRole('status')).toHaveText('Verified snapshot 1 is saved.', {
      timeout: 30000,
    });
    const seen = await page.evaluate(
      () => (globalThis as unknown as { __historyProgress: string[] }).__historyProgress,
    );
    const names = [
      'checking history on the service',
      'reading uploads to make a snapshot',
      'saving and sending the snapshot',
      'reading uploads to verify the snapshot',
      'saving and sending the verification',
    ];
    const steps = seen.flatMap((text) => {
      const m = text.match(/^Step (\d) of 5: ([a-z ]+)\. \| (.*)$/);
      return m ? [{ step: Number(m[1]), name: m[2], detail: m[3]! }] : [];
    });
    expect(steps.length, seen.join('\n')).toBeGreaterThan(0);
    for (const s of steps) {
      expect(s.name).toBe(names[s.step - 1]);
      expect(s.detail).toMatch(
        /^([0-9,]+ of [0-9,]+ uploads checked\. )?(Estimating the time left…|At the current pace, (about \d+ (seconds?|minutes?)|more than an hour) left( in this step and (about \d+ (seconds?|minutes?)|more than an hour) in all|; estimating the rest…| in this step; estimating the rest…)?\.?)$/,
      );
    }
    for (let i = 1; i < steps.length; i++)
      expect(steps[i]!.step).toBeGreaterThanOrEqual(steps[i - 1]!.step);
    // Nothing else was shown while it ran but the earlier sentence before the first facts.
    for (const text of seen.slice(seen.findIndex((t) => t.startsWith('Checking and saving'))))
      expect(text).toMatch(
        /^(Checking and saving history… \| |Step \d of 5: |Verified snapshot 1 is saved\. \| )/,
      );
  } finally {
    await stopService(service);
  }
});
