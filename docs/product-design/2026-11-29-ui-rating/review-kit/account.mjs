// Captures the account-related screens against the development account service.
// usage: node account.mjs <repoRoot> <outDir> <baseUrl> <profile>
import { createRequire } from 'node:module';
import { mkdirSync } from 'node:fs';
const [repo, outRoot, base, profile = 'wide-light'] = process.argv.slice(2);
const require = createRequire(repo + '/package.json');
const { chromium, devices } = require('@playwright/test');
const PROFILES = {
  'wide-light': { viewport: { width: 1440, height: 900 }, colorScheme: 'light' },
  'wide-dark': { viewport: { width: 1440, height: 900 }, colorScheme: 'dark' },
  'narrow-light': { ...devices['Pixel 7'], colorScheme: 'light' },
  'narrow-dark': { ...devices['Pixel 7'], colorScheme: 'dark' },
};
const out = `${outRoot}/account-${profile}`;
mkdirSync(out, { recursive: true });
const browser = await chromium.launch();
const ctx = await browser.newContext({ ...PROFILES[profile] });
const page = await ctx.newPage();
const cdp = await ctx.newCDPSession(page);
await cdp.send('WebAuthn.enable');
await cdp.send('WebAuthn.addVirtualAuthenticator', {
  options: {
    protocol: 'ctap2',
    transport: 'internal',
    hasResidentKey: true,
    hasUserVerification: true,
    isUserVerified: true,
    automaticPresenceSimulation: true,
  },
});
let n = 0;
const describe = async () =>
  page.evaluate(() => {
    const text = (sel) =>
      [...document.querySelectorAll(sel)]
        .filter((e) => e.offsetParent !== null)
        .map((e) => e.textContent.trim().slice(0, 60));
    return {
      path: location.pathname + location.search,
      h: text('h1,h2'),
      buttons: text('button').slice(0, 24),
      state:
        document.querySelector('[data-setup-state]')?.getAttribute('data-setup-state') ??
        document.querySelector('[data-state]')?.getAttribute('data-state'),
    };
  });
const shot = async (label, opts = {}) => {
  n += 1;
  await page.waitForTimeout(500);
  const file = `${out}/${String(n).padStart(2, '0')}-${label}.png`;
  await page.screenshot({ path: file, ...opts });
  console.log(file.split('/').pop(), JSON.stringify(await describe()));
};
const step = async (label, run) => {
  try {
    await run();
  } catch (error) {
    console.log(`STEP FAILED ${label}: ${String(error).split('\n')[0].slice(0, 300)}`);
    await shot(`FAILED-${label}`).catch(() => {});
  }
};
const click = (name, exact = true) => page.getByRole('button', { name, exact }).click();
const openMenu = async () => {
  const trigger = page.locator('.day-panel[data-active="true"] .menu-trigger');
  if (
    (await trigger.count()) &&
    (await page.locator('.shell').getAttribute('data-menu')) !== 'open'
  )
    await trigger.click();
  await page.waitForTimeout(350);
};
const section = async (title) => {
  await openMenu();
  const details = page.locator(`#menu details[data-menu-section="${title}"]`);
  if ((await details.getAttribute('open')) === null) await details.locator('summary').click();
  await page.waitForTimeout(300);
};
const collapse = async (title) => {
  const details = page.locator(`#menu details[data-menu-section="${title}"]`);
  if ((await details.count()) && (await details.getAttribute('open')) !== null)
    await details.locator('summary').click();
};

await step('welcome', async () => {
  await page.goto(base + '/');
  await page.waitForTimeout(2500);
  await shot('welcome');
});
await step('existing workspace chooser', async () => {
  const existing = page.getByRole('button', { name: 'I already have a workspace' });
  if (await existing.count()) {
    await existing.click();
    await page.waitForTimeout(1200);
    await shot('i-already-have-a-workspace');
    for (const name of [
      'Connect this device',
      'Recover',
      'Use a recovery code',
      'Recover your account',
      'I lost my devices',
    ]) {
      const b = page.getByRole('button', { name, exact: false });
      if (await b.count()) console.log('chooser has button:', name);
    }
  }
});
await step('connect choose', async () => {
  await page.goto(base + '/private/account-enrollment.html');
  await page.waitForTimeout(2000);
  await shot('connect-choose');
});
await step('create workspace', async () => {
  await page.goto(base + '/');
  await page.waitForTimeout(2000);
  const create = page.getByRole('button', { name: 'Create a workspace', exact: true });
  if (await create.count()) {
    await create.click();
    await page.waitForTimeout(2500);
    await shot('create-workspace-step-1');
  }
});

// The tested route: a local list first, then "Set up sync".
let code = '';
await step('local then protect', async () => {
  await page.goto(base + '/private/account-setup.html');
  await page.waitForSelector('.shell', { timeout: 30000 });
  const compose = page.locator(
    '.day-panel[data-active="true"] .collection[data-section="done"] .compose-field',
  );
  await compose.fill('Writing from before account setup');
  await compose.press('Enter');
  await section('Sync');
  await shot('local-menu-sync-before-setup');
  await click('Set up sync');
  await page.waitForTimeout(1500);
  await shot('setup-1-choice');
});
await step('setup walk', async () => {
  const sync = page.getByRole('button', { name: 'Sync this list', exact: true });
  if (await sync.count()) await sync.click();
  await page.waitForTimeout(1200);
  const seen = new Set();
  for (let i = 0; i < 14; i += 1) {
    const info = await describe();
    const key = info.path + '|' + (info.h[0] ?? '') + '|' + (info.state ?? '');
    if (!seen.has(key)) {
      seen.add(key);
      await shot(
        'setup-walk-' +
          (info.h[0] ?? 'screen')
            .toLowerCase()
            .replace(/[^a-z0-9]+/g, '-')
            .slice(0, 40),
      );
    }
    if (info.state === 'passkey') break;
    const generated = page.getByLabel('Generated unlock code');
    if (await generated.count()) {
      code = (await generated.textContent()) ?? '';
      await page.getByRole('button', { name: /I saved my (unlock )?code/ }).click();
      await page.waitForTimeout(900);
      continue;
    }
    const unlock = page.getByLabel('Unlock code', { exact: true });
    if ((await unlock.count()) && code) {
      await unlock.fill(code);
      await page
        .getByRole('button', { name: /^(Continue|Confirm and protect|Confirm code.*)$/ })
        .first()
        .click();
      await page.waitForTimeout(2500);
      continue;
    }
    const name = page.getByLabel('Your name', { exact: true });
    if (await name.count()) {
      await name.fill('Alex');
      await click('Continue to passkey setup');
      await page.waitForTimeout(2500);
      continue;
    }
    for (const label of [
      'Continue',
      'Continue to sync setup',
      'Set up sync',
      'Sync this list',
      'Back to sync setup',
    ]) {
      const b = page.getByRole('button', { name: label, exact: true });
      if (await b.count()) {
        await b.click();
        break;
      }
    }
    await page.waitForTimeout(1500);
  }
  await click('Create passkey');
  await page.waitForTimeout(2500);
  await shot('setup-5-confirm-passkey');
  await page.getByRole('button', { name: 'Use my passkey' }).click();
  await page.waitForTimeout(2500);
  await shot('setup-6-save-recovery');
  const recovery = (await page.getByLabel('Generated recovery code').textContent()) ?? '';
  await page.getByRole('button', { name: 'I saved my recovery code' }).click();
  await page.waitForTimeout(800);
  await shot('setup-7-confirm-recovery-empty');
  await page.getByLabel('Recovery code', { exact: true }).fill(recovery);
  await click('Confirm recovery and use passkey');
  for (let approvals = 0; approvals < 3; approvals += 1) {
    await page.waitForFunction(
      () =>
        document.querySelector('.shell') ||
        document.querySelector('[role="alert"]') ||
        document.querySelector('.account-setup')?.getAttribute('data-setup-state') ===
          'approve-passkey',
      undefined,
      { timeout: 60000 },
    );
    if (await page.locator('.shell').isVisible()) break;
    await shot(`setup-8-approval-${approvals + 1}`);
    if (await page.getByRole('alert').isVisible()) break;
    await click('Approve with passkey');
    await page.waitForTimeout(1500);
  }
  await page.waitForSelector('.shell', { timeout: 60000 });
  await page.waitForTimeout(1500);
  await shot('account-connected-today');
});
await step('connected menus', async () => {
  for (const title of ['Account', 'Sync', 'Data']) {
    await section(title);
    await shot(`account-menu-${title.toLowerCase()}`);
    await page.locator('#menu').evaluate((el) => el.scrollTo(0, el.scrollHeight));
    await shot(`account-menu-${title.toLowerCase()}-scrolled`);
    await page.locator('#menu').evaluate((el) => el.scrollTo(0, 0));
    await collapse(title);
  }
});
await step('devices', async () => {
  await section('Account');
  await page.locator('#menu').evaluate((el) => el.scrollTo(0, el.scrollHeight));
  await click('Devices');
  await page.waitForTimeout(2000);
  await shot('devices');
  const invite = page.getByRole('button', { name: /Connect|Invite|Add/ }).first();
  if (await invite.count()) {
    console.log('devices first matching button:', await invite.textContent());
    await invite.click();
    await page.waitForTimeout(2500);
    await shot('devices-connect-another');
    const make = page.getByRole('button', { name: /invitation|Invite/ }).first();
    if (await make.count()) {
      await make.click().catch(() => {});
      await page.waitForTimeout(2500);
      await shot('devices-invitation-created');
    }
  }
});
await step('recover', async () => {
  await page.goto(base + '/connect/choose');
  await page.waitForTimeout(1500);
  const rec = page.getByRole('button', { name: /recover/i }).first();
  if (await rec.count()) await rec.click();
  await page.waitForTimeout(2500);
  await shot('recover-start');
});
await step('accounts chooser with saved', async () => {
  await page.goto(base + '/accounts');
  await page.waitForTimeout(2500);
  await shot('accounts-saved-on-this-device');
});
await browser.close();
