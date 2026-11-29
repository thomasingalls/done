import { test, expect, type Page } from '@playwright/test';
import { build, type Plugin } from 'vite';
import { resolve } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { createdAccount } from '../device-enrollment/helpers';
import { openMenuSection } from '../geometry/openApp';
import { add, openSaved, pairedEditors } from './devices';
import { startService, stopService } from './server';

let app: string;
/** Phase 584: a Create the scheduler decided on waits up to 30 s (SERVICE_HISTORY_CREATE_DELAY_MS)
 * and looks again first, so a wait that includes one is that much longer. */
const CREATE_DELAY = 30000;
/** Test-only changes to the scheduler: one upload since the latest verified snapshot is enough
 * (phase 584; before, one local record), and probes on its global. Each anchor must occur exactly
 * once, so a moved anchor fails the build instead of a silent no-op. */
const PROBES: [string, string][] = [
  ['SERVICE_HISTORY_MIN_UPLOADS = 1024;', 'SERVICE_HISTORY_MIN_UPLOADS = 1;'],
  [
    'const value = options.observe();',
    'const value = (globalThis as any).__historyObservation = options.observe();',
  ],
  [
    'const { answer, own, since, unsendable, basis } = capture(await options.run(command));',
    '((globalThis as any).__historyCommands ??= []).push(command); const { answer, own, since, unsendable, basis } = capture(await options.run(command));',
  ],
  [
    'note(command, answer, own, unsendable);',
    'note(command, answer, own, unsendable); (globalThis as any).__historyAnswer = answer;',
  ],
  [
    '} catch (cause) {',
    '} catch (cause) { (globalThis as any).__historyFailure = [String(cause), (cause as any)?.code];',
  ],
  [
    'status = Object.freeze({ phase, reason, ...(history ? { history } : {}) });',
    'status = Object.freeze({ phase, reason, ...(history ? { history } : {}) }); (globalThis as any).__historyStatus = phase + ":" + reason;',
  ],
];
test.beforeAll(async ({ browserName }, info) => {
  expect(browserName).toBe('chromium');
  app = info.outputPath('automatic-history-app');
  const hits = { page: 0, worker: 0 };
  // Since the owner moved into the Account Worker, the scheduler runs in the Worker bundle. A
  // Vite build applies top-level `plugins` to the page only; workers take `worker.plugins`. The
  // page's copy has already been through the React compiler's Babel pass, which re-prints it, so
  // only the growth constant is changed there.
  const growthOnly = (bundle: keyof typeof hits): Plugin => ({
    name: 'automatic-history-growth-only',
    enforce: 'pre',
    transform(code, id) {
      if (!id.endsWith('/src/account/automaticHistoryMaintenance.ts')) return;
      hits[bundle]++;
      for (const [needle, replacement] of bundle === 'worker' ? PROBES : PROBES.slice(0, 1)) {
        expect(code.split(needle), needle).toHaveLength(2);
        code = code.replace(needle, replacement);
      }
      return code;
    },
  });
  await build({
    configFile: resolve('vite.config.ts'),
    mode: 'test',
    logLevel: 'error',
    define: { 'import.meta.env.VITE_ACCOUNT_HISTORY_AUTO': JSON.stringify('1') },
    plugins: [growthOnly('page')],
    worker: { plugins: () => [growthOnly('worker')] },
    build: { outDir: app, emptyOutDir: true },
  });
  expect(hits.worker).toBeGreaterThan(0);
});
const panel = (page: Page) =>
  page.getByRole('region', { name: 'History maintenance', exact: true });
async function inspect(page: Page) {
  await openMenuSection(page, 'Data');
  await page.getByRole('button', { name: 'History maintenance', exact: true }).click();
  await panel(page).getByRole('button', { name: 'Check history', exact: true }).click();
  await expect(
    panel(page).getByRole('button', { name: 'Check history', exact: true }),
  ).toBeEnabled();
}
/** The scheduler runs in the Account Worker, so its probes are read there, not from the page. */
async function diagnostic(page: Page) {
  const read = () => {
    const x = globalThis as unknown as Record<string, unknown>;
    return {
      observation: x['__historyObservation'],
      answer: x['__historyAnswer'],
      failure: x['__historyFailure'],
      commands: x['__historyCommands'],
      status: x['__historyStatus'],
    };
  };
  return Promise.all(page.workers().map((w) => w.evaluate(read).catch(() => null)));
}
/** The commands the scheduler ran after its latest Create, once no turn is running. */
async function afterCreate(page: Page) {
  const probe = (await diagnostic(page)).find((d) => Array.isArray(d?.commands));
  const commands = (probe?.commands ?? []) as string[];
  if (String(probe?.status).startsWith('running') || !commands.includes('create')) return null;
  return commands.slice(commands.lastIndexOf('create') + 1);
}
/** History route actions a page (and its Worker) sent. */
function historyActions(page: Page) {
  const actions: string[] = [];
  page.on('request', (r) => {
    if (r.url().endsWith('/account/history/v1/checkpoint'))
      actions.push(r.postDataJSON().action as string);
  });
  return actions;
}
const count = (db: DatabaseSync, admitted: boolean) =>
  Number(
    db
      .prepare(
        `SELECT count(*) AS n FROM history_checkpoint_records WHERE admission IS ${admitted ? 'NOT ' : ''}NULL`,
      )
      .get()!['n'],
  );

test('experimental scoped owner creates once, coordinates manual work, prunes two snapshots and reopens offline', async ({
  page,
}, info) => {
  const state = info.outputPath('service'),
    service = await startService(state, app, true, true);
  const actions = historyActions(page);
  const db = new DatabaseSync(resolve(state, 'account.sqlite'), { readOnly: true });
  try {
    const first = await createdAccount(page);
    await add(page, 'Automatic service snapshot writing');
    try {
      await expect.poll(() => count(db, true), { timeout: 45000 + CREATE_DELAY }).toBe(1);
    } catch (cause) {
      console.log('Automatic diagnostic', JSON.stringify(await diagnostic(page)), actions);
      throw cause;
    }
    expect(actions).toContain('publish');
    expect(actions).toContain('admit');
    expect(actions).not.toContain('prune');
    await add(page, 'Manual second snapshot writing');
    await inspect(page);
    await expect(panel(page)).toContainText('Verified snapshot 1 is saved.');
    await panel(page).getByRole('button', { name: 'Create history snapshot', exact: true }).click();
    await expect(panel(page)).toContainText('Verified snapshot 2 is saved.', { timeout: 15000 });
    await expect.poll(() => actions.includes('prune'), { timeout: 45000 }).toBe(true);
    expect(count(db, true)).toBe(2);
    expect(actions).not.toContain('discard');
    await openMenuSection(page, 'Account');
    await page.getByRole('button', { name: 'Lock workspace', exact: true }).click();
    await page.context().setOffline(true);
    await page.goto('/');
    await openSaved(page, first.code);
    await expect(page.locator('.shell')).toContainText('Automatic service snapshot writing');
    await expect(page.locator('.shell')).toContainText('Manual second snapshot writing');
    expect(actions.filter((v) => v === 'publish')).toHaveLength(2);
  } finally {
    db.close();
    await page.context().setOffline(false);
    await stopService(service);
  }
});

test('a multi-device proposal waits, then the independent native peer admits it automatically', async ({
  page,
  browser,
}, info) => {
  const state = info.outputPath('service'),
    service = await startService(state, app, true, true);
  const db = new DatabaseSync(resolve(state, 'account.sqlite'), { readOnly: true });
  const sent = historyActions(page);
  const publishes = () => sent.filter((a) => a === 'publish').length;
  let pair: Awaited<ReturnType<typeof pairedEditors>> | undefined;
  try {
    pair = await pairedEditors(page, browser, true, {
      beforeCompare: async (second) => {
        const hidden = () => {
          const state = { hidden: true };
          Object.defineProperty(window, '__historyVisibility', { value: state });
          Object.defineProperty(document, 'visibilityState', {
            configurable: true,
            get: () => (state.hidden ? 'hidden' : 'visible'),
          });
        };
        await second.addInitScript(hidden);
        await second.evaluate(hidden);
      },
    });
    await expect.poll(() => count(db, false), { timeout: 45000 + CREATE_DELAY }).toBe(1);
    // A producer cannot admit while the independent peer is hidden.
    expect(count(db, true)).toBe(0);
    // The producer's own publish notifies it too. Its next check reads its proposal as waiting
    // and sends nothing again (phase 568); at e74b9ce2f it resumed and sent the whole snapshot.
    await expect
      .poll(async () => (await afterCreate(page))?.includes('inspect') ?? false, { timeout: 30000 })
      .toBe(true);
    expect(await afterCreate(page)).not.toContain('resume');
    expect(publishes()).toBe(1);
    await pair.second.evaluate(() => {
      (
        window as unknown as { __historyVisibility: { hidden: boolean } }
      ).__historyVisibility.hidden = false;
      document.dispatchEvent(new Event('visibilitychange'));
    });
    await expect.poll(() => count(db, true), { timeout: 45000 }).toBeGreaterThanOrEqual(1);
    const row = db
      .prepare(
        'SELECT checkpoint,admission FROM history_checkpoint_records WHERE admission IS NOT NULL ORDER BY sequence LIMIT 1',
      )
      .get()!;
    const producer = JSON.parse(row['checkpoint'] as string).manifest.producer;
    const admitting = JSON.parse(row['admission'] as string).admittingCredential;
    expect(admitting).not.toBe(producer);
    await add(page, 'Two-way writing after automatic admission');
    await expect(pair.second.locator('.shell')).toContainText(
      'Two-way writing after automatic admission',
      { timeout: 15000 },
    );
    await add(pair.second, 'Peer writing after automatic admission');
    await expect(page.locator('.shell')).toContainText('Peer writing after automatic admission', {
      timeout: 15000,
    });
    // Its proposal, and at most the resend that finishes it after the peer's verification.
    expect(publishes()).toBeLessThanOrEqual(2);
  } finally {
    db.close();
    await pair?.other.close();
    await stopService(service);
  }
});
