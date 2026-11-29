// Captures the local app's main surfaces for a UI review.
// usage: node capture.mjs <repoRoot> <outDir> <baseUrl> [profile ...]
import { createRequire } from 'node:module';
import { mkdirSync, writeFileSync } from 'node:fs';
const [repo, outRoot, base, ...only] = process.argv.slice(2);
const require = createRequire(repo + '/package.json');
const { chromium, devices } = require('@playwright/test');

const GOALS = `# Work

## Release 0.2

- [ ] Write the release notes for the sync repair
- [ ] Re-run the **full suite** before merging
- [x] Confirm the rollback image boots
- Ask Priya about the \`history\` panel wording

## Reading

> The past is written, not read.

1. Local-first software, again
2. The [secsync](https://github.com/nikgraf/secsync) design notes

# Home

## This month

- [ ] Renew the car registration
- [ ] Fix the bathroom fan
- Book the dentist for both kids

## Someday

- Learn to sharpen kitchen knives properly
- A weekend with *no screens*

# Ideas

- A tiny tool that turns meeting notes into three next actions
- Write up the catch-up measurements as a blog post
`;

const PROFILES = {
  'wide-light': { viewport: { width: 1440, height: 900 }, colorScheme: 'light' },
  'wide-dark': { viewport: { width: 1440, height: 900 }, colorScheme: 'dark' },
  'medium-light': { viewport: { width: 1000, height: 800 }, colorScheme: 'light' },
  'narrow-light': { ...devices['Pixel 7'], colorScheme: 'light' },
  'narrow-dark': { ...devices['Pixel 7'], colorScheme: 'dark' },
  'small-light': {
    viewport: { width: 360, height: 640 },
    deviceScaleFactor: 2,
    hasTouch: true,
    isMobile: true,
    colorScheme: 'light',
  },
};

const log = [];
const browser = await chromium.launch();

for (const [name, options] of Object.entries(PROFILES)) {
  if (only.length && !only.includes(name)) continue;
  const out = `${outRoot}/${name}`;
  mkdirSync(out, { recursive: true });
  const ctx = await browser.newContext({
    ...options,
    permissions: ['clipboard-read', 'clipboard-write'],
  });
  const page = await ctx.newPage();
  const errors = [];
  page.on('console', (m) => m.type() === 'error' && errors.push(m.text().slice(0, 200)));
  page.on('pageerror', (e) => errors.push('pageerror: ' + String(e).slice(0, 200)));
  let n = 0;
  const shot = async (label, opts = {}) => {
    n += 1;
    const file = `${out}/${String(n).padStart(2, '0')}-${label}.png`;
    await page.waitForTimeout(350);
    await page.screenshot({ path: file, ...opts });
    log.push(`${name}: ${file.split('/').pop()}`);
  };
  const step = async (label, run) => {
    try {
      await run();
    } catch (error) {
      log.push(`${name}: STEP FAILED ${label}: ${String(error).split('\n')[0].slice(0, 240)}`);
    }
  };
  const narrow = name.startsWith('narrow') || name.startsWith('small');
  const medium = name.startsWith('medium');
  const day = () => page.locator('.day-panel[data-active="true"]');
  const shellAttr = (attr) => page.locator('.shell').getAttribute(attr);
  const openMenu = async () => {
    const trigger = page.locator('.day-panel[data-active="true"] .menu-trigger');
    if ((await trigger.count()) && (await shellAttr('data-menu')) !== 'open') await trigger.click();
    await page.waitForTimeout(350);
  };
  const closeOverlays = async () => {
    await page.keyboard.press('Escape');
    await page.waitForTimeout(200);
    const scrim = page.locator('.scrim');
    if ((await shellAttr('data-menu')) === 'open' || (await shellAttr('data-goals')) === 'open') {
      if (await scrim.count())
        await scrim
          .first()
          .click({ force: true, position: { x: 5, y: 5 } })
          .catch(() => {});
    }
    await page.waitForTimeout(350);
  };
  const openGoals = async () => {
    const trigger = day().locator('.goals-trigger');
    if (await trigger.count()) await trigger.click();
    await page.waitForTimeout(400);
  };
  const section = async (title) => {
    await openMenu();
    const details = page.locator(`#menu details[data-menu-section="${title}"]`);
    if ((await details.getAttribute('open')) === null) await details.locator('summary').click();
    await page.waitForTimeout(250);
  };
  const collapse = async (title) => {
    const details = page.locator(`#menu details[data-menu-section="${title}"]`);
    if ((await details.count()) && (await details.getAttribute('open')) !== null)
      await details.locator('summary').click();
  };
  const compose = async (placeholder, text) => {
    const field = day().getByRole('textbox', { name: placeholder });
    await field.click();
    await field.fill(text);
    await field.press('Enter');
    await page.waitForTimeout(250);
  };

  await page.goto(base + '/');
  await page.waitForSelector('.shell', { timeout: 20000 });
  await page.waitForTimeout(800);
  await shot('first-run-empty');

  await step('goals empty narrow', async () => {
    if (narrow) {
      await openGoals();
      await shot('first-run-goals-empty');
      await closeOverlays();
    }
  });

  // --- Goals content
  await step('fill goals', async () => {
    if (narrow) await openGoals();
    const editor = page.locator('.goals .cm-content');
    await editor.click();
    await page.evaluate((text) => navigator.clipboard.writeText(text), GOALS);
    await page.keyboard.press('ControlOrMeta+V');
    await page.waitForTimeout(700);
    await page.keyboard.press('ControlOrMeta+Home');
    await page.waitForTimeout(300);
    await shot('goals-filled-caret-top');
    // Caret inside a section: gentle context.
    await page.getByText('Renew the car registration').first().click();
    await page.waitForTimeout(400);
    await shot('goals-caret-in-section-gentle-context');
  });

  // --- Goals transfer: select lines and copy to Scheduled, then to Next.
  await step('goals transfer', async () => {
    const line = page.locator('.goals .cm-line', { hasText: 'Write the release notes' }).first();
    await line.click();
    await page.keyboard.press('Home');
    await page.keyboard.press('Shift+ArrowDown');
    await page.keyboard.press('Shift+ArrowDown');
    await page.waitForTimeout(300);
    await shot('goals-lines-selected-transfer-bar');
    const next = page.locator('.goals-destinations button', { hasText: 'Next' });
    if (await next.isEnabled()) await next.click();
    await page.waitForTimeout(500);
    await shot('goals-after-copy-to-next');
    const more = page.getByRole('button', { name: 'More Goals actions' });
    if (await more.count()) {
      await more.click();
      await page.waitForTimeout(300);
      await shot('goals-more-actions-menu');
      await page.keyboard.press('Escape');
    }
  });

  await step('goals outline', async () => {
    const root = page.locator('.goals-breadcrumb-root').first();
    await root.click();
    await page.waitForTimeout(350);
    await shot('goals-outline-open');
    await page.keyboard.press('Escape');
    await page.waitForTimeout(200);
    const crumb = page.locator('.goals-navigation .goals-crumb-menu').first();
    if (await crumb.count()) {
      await crumb.click().catch(() => {});
      await page.waitForTimeout(300);
      await shot('goals-crumb-menu-open');
      await page.keyboard.press('Escape');
    }
  });

  if (narrow) await step('close goals', closeOverlays);

  // --- Today content
  await step('compose done + scheduled', async () => {
    await compose('What got done?', 'Reviewed the three repair patches');
    await compose('What got done?', 'Sent the rollback handoff to the release channel');
    await compose('What got done?', 'Walked the dog before the rain');
    await compose('What’s scheduled?', 'Call the insurance company about the claim');
    await compose(
      'What’s scheduled?',
      'Draft the **Q1 plan** outline\n- goals\n- risks\n- `open questions`',
    );
    await compose(
      'What’s scheduled?',
      'Pick up the parcel from the depot before it closes at six, and bring the collection slip that came through the door on Thursday',
    );
    await page.waitForTimeout(300);
  });
  await step('fill next', async () => {
    for (let i = 0; i < 3; i += 1) {
      const count = await day().locator('.collection[data-section="next"] .card').count();
      if (count >= 3) break;
      const card = day().locator('.collection[data-section="scheduled"] .card').first();
      if (!(await card.count())) break;
      await card.hover().catch(() => {});
      await card.getByRole('button', { name: /^Move to Next/ }).click({ force: true });
      await page.waitForTimeout(300);
    }
    await compose('What’s scheduled?', 'Water the plants');
    await compose('What’s scheduled?', 'Reply to Sam about Saturday');
  });
  await page.mouse.move(2, 2);
  await page.evaluate(
    () => document.activeElement instanceof HTMLElement && document.activeElement.blur(),
  );
  await day()
    .locator('.day-body')
    .evaluate((el) => el.scrollTo(0, 0));
  await shot('today-populated');
  await step('today mid scroll', async () => {
    await day()
      .locator('.day-body')
      .evaluate((el) => el.scrollTo(0, el.scrollHeight / 2));
    await shot('today-populated-scrolled-middle');
  });
  await step('today scrolled', async () => {
    await day()
      .locator('.day-body')
      .evaluate((el) => el.scrollTo(0, el.scrollHeight));
    await shot('today-populated-scrolled-bottom');
    await day()
      .locator('.day-body')
      .evaluate((el) => el.scrollTo(0, 0));
  });

  // --- Card states
  await step('card hover', async () => {
    const card = day().locator('.collection[data-section="next"] .card').first();
    if (!narrow) {
      await card.hover();
      await shot('next-card-hover');
    }
    await card.locator('.card-surface').focus();
    await shot('next-card-keyboard-focus');
    await card.locator('.card-surface').click();
    await page.waitForTimeout(400);
    await shot('next-card-editing');
    await page.keyboard.press('Escape');
    await page.waitForTimeout(250);
  });
  await step('done card unlock', async () => {
    const card = day().locator('.collection[data-section="done"] .card').first();
    await card.scrollIntoViewIfNeeded();
    if (!narrow) await card.hover();
    await shot('done-card-guarded');
    await card.getByRole('button', { name: 'Unlock' }).click({ force: true });
    await page.waitForTimeout(400);
    await shot('done-card-unlocked-editing');
    await page.keyboard.press('Escape');
    await page.waitForTimeout(250);
  });
  await step('scheduled card with next full', async () => {
    const card = day().locator('.collection[data-section="scheduled"] .card').first();
    await card.scrollIntoViewIfNeeded();
    if (!narrow) await card.hover();
    else await card.locator('.card-surface').click();
    await shot('scheduled-card-actions-next-full');
    await page.keyboard.press('Escape');
  });
  await step('tab focus order', async () => {
    await page.evaluate(
      () => document.activeElement instanceof HTMLElement && document.activeElement.blur(),
    );
    for (let i = 0; i < 4; i += 1) await page.keyboard.press('Tab');
    await shot('keyboard-tab-focus-4');
    for (let i = 0; i < 6; i += 1) await page.keyboard.press('Tab');
    await shot('keyboard-tab-focus-10');
  });

  // --- Menu
  await step('menu', async () => {
    await openMenu();
    await shot('menu-collapsed');
    for (const title of ['Account', 'Sync', 'Data', 'Install']) {
      await section(title);
      await shot(`menu-${title.toLowerCase()}-open`);
      if (title === 'Account') {
        await page.locator('#menu').evaluate((el) => el.scrollTo(0, el.scrollHeight));
        await shot('menu-account-open-scrolled');
        await page.locator('#menu').evaluate((el) => el.scrollTo(0, 0));
      }
      await collapse(title);
    }
    if (narrow || medium) await closeOverlays();
  });

  // --- Day navigation
  await step('yesterday', async () => {
    await openMenu();
    await page
      .getByRole('navigation', { name: 'Day', exact: true })
      .getByRole('button', { name: 'Yesterday', exact: true })
      .click();
    await page.waitForTimeout(500);
    await compose('What’s scheduled?', 'Left over from yesterday');
    const card = day().locator('.collection[data-section="scheduled"] .card').first();
    await card.hover().catch(() => {});
    await card.getByRole('button', { name: /^Move to Next/ }).click({ force: true });
    await page.waitForTimeout(300);
    await page.mouse.move(2, 2);
    await shot('yesterday-with-next-item');
    await day().getByRole('button', { name: 'Today', exact: true }).click();
    await page.waitForTimeout(500);
    await shot('today-with-stale-banner');
  });
  await step('frozen day', async () => {
    await openMenu();
    await page.getByLabel('Go to date', { exact: true }).fill('2026-08-01');
    await page.waitForTimeout(600);
    await shot('frozen-day-empty');
    await day().getByRole('button', { name: 'Today', exact: true }).click();
    await page.waitForTimeout(400);
  });
  await step('tomorrow', async () => {
    await openMenu();
    await page
      .getByRole('navigation', { name: 'Day', exact: true })
      .getByRole('button', { name: 'Tomorrow', exact: true })
      .click();
    await page.waitForTimeout(500);
    await shot('tomorrow-empty');
    await day().getByRole('button', { name: 'Today', exact: true }).click();
    await page.waitForTimeout(400);
  });

  // --- Narrow overlays with content
  if (narrow || medium) {
    await step('overlay goals', async () => {
      await openGoals();
      await shot('goals-overlay-populated');
      await closeOverlays();
    });
  }

  // --- Sync entry (only where an account service is configured)
  await step('set up sync entry', async () => {
    await section('Sync');
    const button = page.getByRole('button', { name: 'Set up sync', exact: true });
    if (await button.count()) {
      await button.click();
      await page.waitForTimeout(1200);
      await shot('sync-across-devices-choice');
      await page.getByRole('button', { name: 'Back to Today', exact: true }).click();
      await page.waitForTimeout(600);
    }
  });

  // --- Protection flow
  await step('protection flow', async () => {
    await section('Account');
    await page.getByRole('button', { name: 'Add an unlock code', exact: true }).click();
    await page.waitForTimeout(500);
    await shot('protect-1-intro');
    await page.getByRole('button', { name: 'Continue', exact: true }).click();
    await page.waitForTimeout(500);
    await shot('protect-2-generated-code');
    const code = await page.getByLabel('Generated unlock code').textContent();
    await page.getByRole('button', { name: 'I saved my unlock code' }).click();
    await page.waitForTimeout(400);
    await shot('protect-3-confirm-empty');
    await page.getByLabel('Unlock code', { exact: true }).fill('wrong-code-0000');
    await page.getByRole('button', { name: 'Confirm and protect' }).click();
    await page.waitForTimeout(700);
    await shot('protect-3-confirm-wrong');
    await page.getByLabel('Unlock code', { exact: true }).fill(code);
    await page.getByRole('button', { name: 'Confirm and protect' }).click();
    await page.waitForTimeout(1200);
    await shot('protect-4-enabled');
    await page.getByRole('button', { name: 'Back to Today' }).click();
    await page.waitForTimeout(500);
    await section('Account');
    await page.locator('#menu').evaluate((el) => el.scrollTo(0, el.scrollHeight));
    await shot('menu-account-protected');
    await page.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    await page.waitForTimeout(800);
    await shot('locked-unlock-screen');
    await page.getByLabel('Unlock code', { exact: true }).fill('nope-nope-nope');
    await page.getByRole('button', { name: 'Unlock', exact: true }).click();
    await page.waitForTimeout(900);
    await shot('locked-wrong-code');
    await page.getByLabel('Unlock code', { exact: true }).fill(code);
    await page.getByRole('button', { name: 'Unlock', exact: true }).click();
    await page.waitForSelector('.shell', { timeout: 15000 });
    await page.waitForTimeout(600);
  });

  // --- Sync entry and removal confirmation
  await step('remove from device', async () => {
    await section('Account');
    await page.locator('#menu').evaluate((el) => el.scrollTo(0, el.scrollHeight));
    await page.getByRole('button', { name: 'Remove from this device', exact: true }).click();
    await page.waitForTimeout(700);
    await shot('remove-from-device-confirmation');
    await page.goBack().catch(() => {});
    await page.waitForTimeout(400);
    if (!(await page.locator('.shell').count())) await page.goto(base + '/');
    await page.waitForTimeout(800);
  });
  writeFileSync(`${out}/console-errors.txt`, errors.join('\n'));
  await ctx.close();
}
await browser.close();
console.log(log.join('\n'));
