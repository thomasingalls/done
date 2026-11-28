import { openMenuSection } from '../geometry/openApp';
import { test, expect } from '@playwright/test';
import {
  credentials,
  restoreAuthenticator,
  add,
  pairedEditors,
  openSaved,
  watchSeals,
  acceptedText,
  decisionsCarrying,
  underCut,
  unsentText,
} from './devices';
import { startService, stopService } from './server';
import { pending, compared, unlock, createdAccount } from '../device-enrollment/helpers';
import { DatabaseSync } from 'node:sqlite';
import { confirmBySelfRead, openSavedRecovery } from './recovered-receive';

test('packaged recovery resumes, detaches old devices and supports enrollment, rotation and recovery again', async ({
  page,
  browser,
}, info) => {
  test.setTimeout(180000);
  page.setDefaultTimeout(15000);
  const service = await startService(info.outputPath('service'), undefined, true, true);
  const replacement = await browser.newContext();
  const subsequent = await browser.newContext();
  const third = await subsequent.newPage();
  const next = await replacement.newPage();
  next.setDefaultTimeout(15000);
  let prior: Awaited<ReturnType<typeof pairedEditors>> | undefined;
  try {
    // Phase 571, after 571j: each text called accepted waits for its own accepted decision on the
    // service, not for a submit reply, which after opening is usually an automatic change.
    const dbPath = info.outputPath('service/account.sqlite');
    let invited: Awaited<ReturnType<typeof acceptedText>> | undefined;
    const pair = await pairedEditors(page, browser, true, {
      beforeInvite: async () => {
        const seals = watchSeals(page, ['Uploaded before the first invitation']);
        await add(page, 'Uploaded before the first invitation');
        invited = await acceptedText(dbPath, [seals], 'Uploaded before the first invitation');
        seals.stop();
      },
    });
    prior = pair;
    const database = new DatabaseSync(info.outputPath('service/account.sqlite'), {
      readOnly: true,
    });
    try {
      const row = database.prepare('SELECT checkpoint FROM content_checkpoints').get() as {
        checkpoint: string;
      };
      // The invitation's content checkpoint covers that upload.
      expect(
        JSON.parse(row.checkpoint).heads.some(
          (h: { credentialId: string; position: number }) =>
            h.credentialId === invited!.credential && h.position >= invited!.position,
        ),
      ).toBe(true);
    } finally {
      database.close();
    }
    await expect(pair.second.locator('.shell')).toContainText(
      'Uploaded before the first invitation',
    );
    const recovery = pair.first.recovery;
    const passkeys = await credentials(pair.first.auth);
    await openMenuSection(page, 'Account');
    await page.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    await openMenuSection(pair.second, 'Account');
    await pair.second.getByRole('button', { name: 'Lock workspace', exact: true }).click();

    const nextSeals = watchSeals(next, [
      'Writing from the recovered device',
      'Accepted writing covered by the second snapshot',
      'Writing after recovery and rotation',
    ]);
    await next.goto('/');
    const nextAuth = await restoreAuthenticator(next, passkeys);
    let assertionCount = 0;
    nextAuth.cdp.on('WebAuthn.credentialAsserted', () => assertionCount++);
    await expect(next.locator('.shell')).toBeVisible();
    await openMenuSection(next, 'Account');
    await next.getByRole('button', { name: 'Use another account', exact: true }).click();
    await expect(next.getByRole('heading', { name: 'Choose an account' })).toBeVisible();
    await openMenuSection(next, 'Account');
    await next.getByRole('button', { name: 'Use another account', exact: true }).click();
    await next
      .getByRole('button', { name: 'Recover with a saved recovery code', exact: true })
      .click();
    await next.getByRole('button', { name: 'Use account passkey', exact: true }).click();
    await next.getByLabel('Recovery code', { exact: true }).fill(recovery);
    await next.evaluate(() => document.dispatchEvent(new Event('visibilitychange')));
    await expect(next.getByLabel('Recovery code', { exact: true })).toHaveValue(recovery);
    await next.getByRole('button', { name: 'Continue with recovery code', exact: true }).click();
    const code = (await next.getByLabel('Generated unlock code').textContent())!;
    await next.getByRole('button', { name: 'I saved my unlock code' }).click();
    await next.goBack();
    await expect(next.getByLabel('Generated unlock code')).toHaveText(code);
    await next.getByRole('button', { name: 'I saved my unlock code' }).click();
    await next.getByLabel('Unlock code', { exact: true }).fill(code);
    await next.getByRole('button', { name: 'Confirm unlock code', exact: true }).click();
    await expect(
      next.getByRole('heading', {
        name: 'Recover on this device and disconnect the previous devices',
      }),
    ).toBeVisible();
    expect(assertionCount).toBe(1);

    // A reload follows the slot URL into authenticated resume, never replays a URL transition.
    await next.reload();
    await next.getByLabel('Unlock code', { exact: true }).fill(code);
    await next.getByRole('button', { name: 'Unlock saved recovery', exact: true }).click();
    await next
      .getByRole('button', {
        name: 'Recover on this device and disconnect the previous devices',
        exact: true,
      })
      .click();
    await expect(next.locator('.shell')).toContainText('Keep the first device writing', {
      timeout: 30000,
    });
    expect(assertionCount).toBe(2); // Real restart discarded the one-use opening.
    await add(next, 'Writing from the recovered device');
    await acceptedText(dbPath, [nextSeals], 'Writing from the recovered device');
    await openMenuSection(next, 'Account');
    await next.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    await next.getByRole('button', { name: /^Open saved recovery, account/ }).click();
    await next.getByLabel('Unlock code', { exact: true }).fill(code);
    await next.getByRole('button', { name: 'Unlock saved recovery', exact: true }).click();
    await next.getByRole('button', { name: 'Open recovered writing', exact: true }).click();
    await expect(next.locator('.shell')).toContainText('Writing from the recovered device');
    await openMenuSection(next, 'Account');
    await next.getByRole('button', { name: 'Devices', exact: true }).click();
    await expect(
      next.getByRole('button', { name: 'Connect another device', exact: true }),
    ).toBeEnabled();
    await next.getByRole('button', { name: 'Back to writing', exact: true }).click();
    await openMenuSection(next, 'Account');
    await next.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    await next.screenshot({ path: info.outputPath('recovery-chooser.png') });
    for (const [old, oldCode, joined] of [
      [page, pair.first.code, false],
      [pair.second, pair.next.code, true],
    ] as const) {
      await old.goto('/');
      await openSaved(old, oldCode, joined, 'removed');
      await expect(old.locator('.shell')).toHaveCount(0, { timeout: 25000 });
      await expect(
        old.getByText('This device was removed from the account.', { exact: false }),
      ).toBeVisible();
      await old.goto('/');
      await openSaved(old, oldCode, joined);
      await openMenuSection(old, 'Sync');
      await expect(old.getByText('Removed from account.', { exact: false })).toBeVisible();
      await expect(old.locator('.shell')).toContainText('Keep the first device writing');
      await expect(old.locator('.shell')).not.toContainText('Writing from the recovered device');
      const requests: string[] = [];
      old.on('request', (r) => {
        if (/\/account\/(delivery|notifications)\//.test(r.url())) requests.push(r.url());
      });
      await add(old, 'Writing in this detached copy');
      await openMenuSection(old, 'Account');
      await old.getByRole('button', { name: 'Lock workspace', exact: true }).click();
      await old.goto('/');
      await openSaved(old, oldCode, joined);
      await expect(old.locator('.shell')).toContainText('Writing in this detached copy');
      expect(requests).toEqual([]);
      await openMenuSection(old, 'Account');
      await old.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    }
    const openRecovered = () => openSavedRecovery(next, code);
    await openRecovered();
    await openMenuSection(next, 'Account');
    await next.getByRole('button', { name: 'Devices', exact: true }).click();
    await next.getByRole('button', { name: 'Connect another device', exact: true }).click();
    await unlock(next, code);
    await pending(third, await next.getByLabel('Device invitation link').inputValue(), nextAuth);
    const comparison = await compared(next, third);
    await next.getByLabel('Code on the new device').fill(comparison);
    await next.getByRole('button', { name: 'Compare and approve', exact: true }).click();
    await third
      .getByRole('button', { name: 'Open your writing', exact: true })
      .click({ timeout: 30000 });
    await expect(third.locator('.shell')).toContainText('Writing from the recovered device');
    await expect(next.getByText('The device is connected.', { exact: false })).toBeVisible({
      timeout: 30000,
    });
    await next.getByRole('link', { name: 'Close and return to accounts' }).click();
    await openRecovered();
    const thirdSeals = watchSeals(third, [
      'Writing from a device enrolled after recovery',
      'Kept only on the third device, never uploaded',
    ]);
    await add(third, 'Writing from a device enrolled after recovery');
    await expect(next.locator('.shell')).toContainText(
      'Writing from a device enrolled after recovery',
      { timeout: 15000 },
    );
    // The replacement holds only generation two and starts before any history checkpoint. One edit
    // of the third device stays out of the delivery ledger. Since phase 571 no snapshot carries it:
    // before, this case asserted that the snapshot the third device made recovered it.
    let attempted = false;
    await third.route('**/account/delivery/submit', async (route) => {
      attempted = true;
      await route.abort();
    });
    await add(third, 'Kept only on the third device, never uploaded');
    await expect.poll(() => attempted).toBe(true);
    await openMenuSection(third, 'Data');
    await third.getByRole('button', { name: 'History maintenance', exact: true }).click();
    const proposal = third.getByRole('region', { name: 'History maintenance', exact: true });
    await proposal.getByRole('button', { name: 'Check history', exact: true }).click();
    await proposal.getByRole('button', { name: 'Create history snapshot', exact: true }).click();
    await expect(proposal).toContainText(
      'Snapshot saved. Verify it from another approved device.',
      { timeout: 15000 },
    );
    await openMenuSection(next, 'Data');
    await next.getByRole('button', { name: 'History maintenance', exact: true }).click();
    const verification = next.getByRole('region', { name: 'History maintenance', exact: true });
    await verification.getByRole('button', { name: 'Check history', exact: true }).click();
    await verification
      .getByRole('button', { name: 'Verify history snapshot', exact: true })
      .click();
    await expect(verification).toContainText('Verified snapshot 1 is saved.', { timeout: 15000 });
    await expect(next.locator('.shell')).not.toContainText(
      'Kept only on the third device, never uploaded',
    );
    // From the service's rows and the stored snapshot: the enrolled device's writing was accepted
    // under the first snapshot's cut, and the kept edit has no decision row.
    const enrolled = await acceptedText(
      dbPath,
      [thirdSeals],
      'Writing from a device enrolled after recovery',
    );
    underCut(dbPath, 1, enrolled, 'Writing from a device enrolled after recovery');
    unsentText(dbPath, [thirdSeals], 'Kept only on the third device, never uploaded');
    // A second snapshot, made by the replacement after more accepted writing and verified by the
    // third device, then covered history pruned: from here, accepted writing up to the first
    // snapshot's cut reaches a recovering device only through a snapshot.
    await add(next, 'Accepted writing covered by the second snapshot');
    const covered = await acceptedText(
      dbPath,
      [nextSeals],
      'Accepted writing covered by the second snapshot',
    );
    await verification.getByRole('button', { name: 'Check history', exact: true }).click();
    await verification
      .getByRole('button', { name: 'Create history snapshot', exact: true })
      .click();
    await expect(verification).toContainText(
      'Snapshot saved. Verify it from another approved device.',
      { timeout: 15000 },
    );
    await proposal.getByRole('button', { name: 'Check history', exact: true }).click();
    await proposal.getByRole('button', { name: 'Resume history snapshot', exact: true }).click();
    await expect(proposal).toContainText('Verified snapshot 1 is saved.', { timeout: 15000 });
    await proposal.getByRole('button', { name: 'Check history', exact: true }).click();
    await proposal.getByRole('button', { name: 'Verify history snapshot', exact: true }).click();
    await expect(proposal).toContainText('Verified snapshot 2 is saved.', { timeout: 15000 });
    await verification.getByRole('button', { name: 'Check history', exact: true }).click();
    await verification
      .getByRole('button', { name: 'Resume history snapshot', exact: true })
      .click();
    await expect(verification).toContainText('Verified snapshot 2 is saved.', { timeout: 15000 });
    underCut(dbPath, 2, covered, 'Accepted writing covered by the second snapshot');
    unsentText(dbPath, [thirdSeals], 'Kept only on the third device, never uploaded');
    await verification.getByRole('button', { name: 'Prune covered history', exact: true }).click();
    await expect(verification).toContainText('Covered service history removed.', {
      timeout: 15000,
    });
    const pruned = new DatabaseSync(info.outputPath('service/account.sqlite'), { readOnly: true });
    try {
      expect(
        Number(
          pruned
            .prepare(
              "SELECT count(*) AS n FROM delivery_decisions WHERE substr(CAST(submission AS TEXT),1,1)='{'",
            )
            .get()!['n'],
        ),
      ).toBeGreaterThan(0);
    } finally {
      pruned.close();
    }
    // A subsequent key rotation must keep the existing saved recovery code useful.
    await openMenuSection(next, 'Account');
    await next.getByRole('button', { name: 'Devices', exact: true }).click();
    await next.getByRole('button', { name: 'Remove device', exact: true }).click();
    await next.getByRole('button', { name: 'Confirm removal', exact: true }).click();
    await expect(next.getByText('The device was removed.', { exact: false })).toBeVisible({
      timeout: 20000,
    });
    await openRecovered();
    await add(next, 'Writing after recovery and rotation');
    await acceptedText(dbPath, [nextSeals], 'Writing after recovery and rotation');
    unsentText(dbPath, [thirdSeals], 'Kept only on the third device, never uploaded');
    await openMenuSection(next, 'Account');
    await next.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    await expect(third.locator('.shell')).toHaveCount(0, { timeout: 25000 });
    // Use the original browser, which still holds its separate detached local slot.
    await page.goto('/accounts');
    await openMenuSection(page, 'Account');
    await page.getByRole('button', { name: 'Use another account', exact: true }).click();
    await page
      .getByRole('button', { name: 'Recover with a saved recovery code', exact: true })
      .click();
    await page.getByRole('button', { name: 'Use account passkey', exact: true }).click();
    await page.getByLabel('Recovery code', { exact: true }).fill(recovery);
    await page.getByRole('button', { name: 'Continue with recovery code', exact: true }).click();
    const secondCode = (await page.getByLabel('Generated unlock code').textContent())!;
    await page.getByRole('button', { name: 'I saved my unlock code' }).click();
    await page.getByLabel('Unlock code', { exact: true }).fill(secondCode);
    await page.getByRole('button', { name: 'Confirm unlock code', exact: true }).click();
    await page
      .getByRole('button', {
        name: 'Recover on this device and disconnect the previous devices',
        exact: true,
      })
      .click();
    await expect(page.locator('.shell')).toContainText('Writing after recovery and rotation', {
      timeout: 30000,
    });
    // Accepted before the first snapshot and pruned since: it came through a snapshot.
    await expect(page.locator('.shell')).toContainText(
      'Writing from a device enrolled after recovery',
    );
    await expect(page.locator('.shell')).toContainText(
      'Accepted writing covered by the second snapshot',
    );
    // The third device was removed before that edit uploaded, so no device or snapshot holds it.
    await expect(page.locator('.shell')).not.toContainText(
      'Kept only on the third device, never uploaded',
    );
    await expect(page.locator('.shell')).not.toContainText('Writing in this detached copy');
    await openMenuSection(page, 'Account');
    await page.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    await expect(page.getByRole('button', { name: /^Unlock Device owner/ })).toHaveCount(1);
    await expect(page.getByRole('button', { name: /^Open saved recovery, account/ })).toHaveCount(
      1,
    );
  } finally {
    await subsequent.close();
    await prior?.other.close();
    await replacement.close();
    await stopService(service);
  }
});

test('a never-paired account recovers and admits its next device without an original handoff checkpoint', async ({
  page,
  browser,
}, info) => {
  test.setTimeout(120000);
  const service = await startService(info.outputPath('service'), undefined, true, true);
  const replacement = await browser.newContext();
  const later = await browser.newContext();
  const next = await replacement.newPage();
  const joining = await later.newPage();
  try {
    const first = await createdAccount(page);
    await page.evaluate(() => navigator.serviceWorker.ready.then(() => true));
    // Phase 571, after investigation 571j: the case waits for each of its texts' own accepted
    // decision on the service, not for a submit reply. A reply after opening is usually one of
    // the app's automatic changes (the device's name, the owner's actor record, today's day
    // structure); before, each wait here caught one of those, and both texts were still queued
    // when the block below stopped all sending, so neither was ever accepted.
    const dbPath = info.outputPath('service/account.sqlite');
    const ACCEPTED = ['Uploaded without pairing', 'Offline writing before pairing'] as const,
      UNSENT = 'Unsent writing on the first device';
    const before = watchSeals(page, [...ACCEPTED, UNSENT]);
    await add(page, ACCEPTED[0]);
    const uploaded = await acceptedText(dbPath, [before], ACCEPTED[0]);
    await page.context().setOffline(true);
    await add(page, ACCEPTED[1]);
    const saved = await credentials(first.auth);
    const firstContext = page.context();
    await openMenuSection(page, 'Account');
    await page.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    await page.close();
    const reopened = await firstContext.newPage();
    const after = watchSeals(reopened, [...ACCEPTED, UNSENT]),
      watches = [before, after];
    await restoreAuthenticator(reopened, saved);
    await reopened.goto('/');
    await openSaved(reopened, first.code);
    await expect(reopened.locator('.shell')).toContainText(ACCEPTED[1]);
    await firstContext.setOffline(false);
    const resumed = await acceptedText(dbPath, watches, ACCEPTED[1]);
    // This edit never reaches the service. Since phase 571 it is not in the snapshots either, so
    // the recovery below, which disconnects this device, does not have it. Before, this case
    // asserted that the snapshot carried it. The pruning below shows that the recovered device
    // takes the two accepted edits from the snapshots.
    const db = new DatabaseSync(dbPath, { readOnly: true });
    const count = () =>
      Number(db.prepare('SELECT count(*) AS n FROM delivery_decisions').get()!['n']);
    const acceptedBefore = count();
    let blocked = 0;
    await reopened.route('**/account/delivery/submit', async (route) => {
      blocked++;
      await route.abort();
    });
    try {
      await add(reopened, UNSENT);
      await expect.poll(() => blocked).toBeGreaterThan(0);
      await expect.poll(() => after.seals(UNSENT).length).toBeGreaterThan(0);
      await openMenuSection(reopened, 'Data');
      await reopened.getByRole('button', { name: 'History maintenance', exact: true }).click();
      const history = reopened.getByRole('region', { name: 'History maintenance', exact: true });
      await history.getByRole('button', { name: 'Check history', exact: true }).click();
      await history.getByRole('button', { name: 'Create history snapshot', exact: true }).click();
      await expect(history).toContainText('Verified snapshot 1 is saved.', { timeout: 15000 });
      await history.getByRole('button', { name: 'Create history snapshot', exact: true }).click();
      await expect(history).toContainText('Verified snapshot 2 is saved.', { timeout: 15000 });
      // From the service's rows and the stored snapshots: both texts were accepted at or below
      // each snapshot's signed cut, and the third has no decision row at all.
      for (const sequence of [1, 2]) {
        underCut(dbPath, sequence, uploaded, ACCEPTED[0]);
        underCut(dbPath, sequence, resumed, ACCEPTED[1]);
      }
      unsentText(dbPath, watches, UNSENT);
      await history.getByRole('button', { name: 'Prune covered history', exact: true }).click();
      await expect(history).toContainText('Covered service history removed.', { timeout: 15000 });
      expect(
        Number(
          db
            .prepare(
              "SELECT count(*) AS n FROM delivery_decisions WHERE substr(CAST(submission AS TEXT),1,1)='{'",
            )
            .get()!['n'],
        ),
      ).toBeGreaterThan(0);
      // Both accepted edits were at or below the first snapshot's cut, so pruning removed them.
      expect(decisionsCarrying(dbPath, watches, ACCEPTED[0])).toEqual([]);
      expect(decisionsCarrying(dbPath, watches, ACCEPTED[1])).toEqual([]);
      expect(count()).toBe(acceptedBefore);
    } finally {
      db.close();
    }
    await openMenuSection(reopened, 'Account');
    await reopened.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    const recovered = watchSeals(next, ['Writing after first-device-only recovery']);
    await next.goto('/accounts');
    const auth = await restoreAuthenticator(next, saved);
    await openMenuSection(next, 'Account');
    await next.getByRole('button', { name: 'Use another account', exact: true }).click();
    await next
      .getByRole('button', { name: 'Recover with a saved recovery code', exact: true })
      .click();
    await next.getByRole('button', { name: 'Use account passkey', exact: true }).click();
    await next.getByLabel('Recovery code', { exact: true }).fill(first.recovery);
    await next.getByRole('button', { name: 'Continue with recovery code', exact: true }).click();
    const code = (await next.getByLabel('Generated unlock code').textContent())!;
    await next.getByRole('button', { name: 'I saved my unlock code' }).click();
    await next.getByLabel('Unlock code', { exact: true }).fill(code);
    await next.getByRole('button', { name: 'Confirm unlock code', exact: true }).click();
    await next
      .getByRole('button', {
        name: 'Recover on this device and disconnect the previous devices',
        exact: true,
      })
      .click();
    await expect(next.locator('.shell')).toBeVisible({ timeout: 30000 });
    // Pruned from the service, so these came through the snapshots.
    await expect(next.locator('.shell')).toContainText(ACCEPTED[0]);
    await expect(next.locator('.shell')).toContainText(ACCEPTED[1]);
    await expect(next.locator('.shell')).not.toContainText(UNSENT);
    await add(next, 'Writing after first-device-only recovery');
    // Its own accepted decision, not the first reply (which was the device's name in one run).
    const recoveredEdit = await acceptedText(
      dbPath,
      [recovered],
      'Writing after first-device-only recovery',
    );
    await confirmBySelfRead(next, dbPath, 2, 'Confirmed by a recovery self-read');
    // This owner holds only generation two. Its recovery intent must establish the older
    // snapshot and handoff coverage before it can produce a new current-key snapshot.
    await openMenuSection(next, 'Data');
    await next.getByRole('button', { name: 'History maintenance', exact: true }).click();
    const history = next.getByRole('region', { name: 'History maintenance', exact: true });
    await history.getByRole('button', { name: 'Check history', exact: true }).click();
    await history.getByRole('button', { name: 'Create history snapshot', exact: true }).click();
    await expect(history).toContainText('Verified snapshot 3 is saved.', { timeout: 15000 });
    underCut(dbPath, 3, recoveredEdit, 'Writing after first-device-only recovery');
    await openMenuSection(next, 'Account');
    await next.getByRole('button', { name: 'Devices', exact: true }).click();
    await next.getByRole('button', { name: 'Connect another device', exact: true }).click();
    await unlock(next, code);
    await pending(joining, await next.getByLabel('Device invitation link').inputValue(), auth);
    const comparison = await compared(next, joining);
    await next.getByLabel('Code on the new device').fill(comparison);
    await next.getByRole('button', { name: 'Compare and approve', exact: true }).click();
    await joining
      .getByRole('button', { name: 'Open your writing', exact: true })
      .click({ timeout: 20000 });
    await expect(joining.locator('.shell')).toContainText(
      'Writing after first-device-only recovery',
    );
    await expect(joining.locator('.shell')).toContainText(ACCEPTED[1]);
    await expect(joining.locator('.shell')).not.toContainText(UNSENT);
    // Reopen the original recovery installation after its authority advanced through enrollment.
    await openSavedRecovery(next, code);
    await expect(next.locator('.shell')).toContainText('Confirmed by a recovery self-read');
    await openMenuSection(next, 'Sync');
    await expect(next.locator('.sync-details')).toContainText(/Last successful receive check: \d/, {
      timeout: 30000,
    });
  } finally {
    try {
      await Promise.allSettled([later.close(), replacement.close()]);
    } finally {
      await stopService(service);
    }
  }
});
