/** Phase 591: installing an admitted history snapshot through the prepared handoff.
 *
 * Two paired devices on the real service, the real Account Worker, its real handoff queues and the
 * page's real input queue. Device A creates each snapshot and device B verifies it, which admits it;
 * both then install it. The bundle is built from the current source with test-only gates and seams
 * in A's install (`history-install-build.ts`): a gate holds the install at one point while the test
 * types, closes the page, or tries other work; a seam forces a branch at its real code point.
 * Product source has no hook: the transform exists only in this test's build. */
import { test, expect, type Page, type Worker } from '@playwright/test';
import { resolve } from 'node:path';
import { openMenuSection } from '../geometry/openApp';
import { pairedEditors, openSaved, watchSeals, decisionsCarrying, acceptedText } from './devices';
import { startService, stopService } from './server';
import { buildWithSeams } from './history-install-build';

const BUILD = resolve('test-results/packaged-account/history-install-build');
let seamsReport: { applied: string[]; missing: string[] } | undefined;
test.beforeAll(async () => {
  test.setTimeout(300000);
  seamsReport = await buildWithSeams(BUILD);
});

type Log = [number, string, ...unknown[]][];
const panel = (p: Page) => p.getByRole('region', { name: 'History maintenance', exact: true });
const checkButton = (p: Page) =>
  panel(p).getByRole('button', { name: 'Check history', exact: true });
async function inspect(p: Page) {
  await openMenuSection(p, 'Data');
  if (!(await panel(p).isVisible()))
    await p.getByRole('button', { name: 'History maintenance', exact: true }).click();
  await checkButton(p).click();
  await expect(checkButton(p)).toBeEnabled({ timeout: 60000 });
}
/** A reconciles its previous saved attempt first when it has one, then creates. */
async function create(p: Page) {
  await inspect(p);
  const resume = panel(p).getByRole('button', { name: 'Resume history snapshot', exact: true });
  if (await resume.isVisible()) {
    await resume.click();
    await expect(checkButton(p)).toBeEnabled({ timeout: 60000 });
    await inspect(p);
  }
  await panel(p).getByRole('button', { name: 'Create history snapshot', exact: true }).click();
  await expect(panel(p)).toContainText('Snapshot saved. Verify it from another approved device.', {
    timeout: 60000,
  });
}
async function verify(p: Page, n: number) {
  await inspect(p);
  await panel(p).getByRole('button', { name: 'Verify history snapshot', exact: true }).click();
  await expect(panel(p)).toContainText(`Verified snapshot ${n} is saved.`, { timeout: 60000 });
}
/** The Worker that hosts the Account owner (the only realm with the seams' accessors). */
async function owner(p: Page): Promise<Worker> {
  const deadline = Date.now() + 60000;
  while (Date.now() < deadline) {
    for (const w of p.workers()) {
      const found = await w
        .evaluate(() => typeof (globalThis as any).__t591?.pending === 'function')
        .catch(() => false);
      if (found) return w;
    }
    await p.waitForTimeout(200);
  }
  throw Error('No Account owner Worker carries the test seams');
}
const arm = (w: Worker, name: string) => w.evaluate((n) => (globalThis as any).__t591.arm(n), name);
const release = (w: Worker, name: string) =>
  w.evaluate((n) => (globalThis as any).__t591.release(n), name);
const flag = (w: Worker, name: string, value: unknown) =>
  w.evaluate(([n, v]) => ((globalThis as any).__t591.flags[n as string] = v), [
    name,
    value,
  ] as const);
/** Device A's marks from every Worker it has had, in order, taken from their console: a Worker
 * whose session closed (as a refusal makes it) answers no more, but what it recorded stays. */
const markLog: Log = [];
const lastLog = new Map<Worker, Log>();
const watchMarks = (p: Page) => {
  const attach = (w: Worker) =>
    w.on('console', (m) => {
      const text = m.text();
      if (text.startsWith('t591 ')) markLog.push(JSON.parse(text.slice(5)) as Log[number]);
    });
  p.workers().forEach(attach);
  p.on('worker', attach);
};
const log = async (_w?: Worker) => markLog.slice();
const slot = (w: Worker) =>
  w.evaluate(() => {
    const s = (globalThis as any).__t591;
    return { pending: s.pending() as number, flight: (s.flight?.() ?? null) as string | null };
  });
/** Nothing left busy: the handoff slot frees and no promotion stays pending (ordinary receipts
 * come and go meanwhile, so this is waited for, briefly). */
const idle = (w: Worker) =>
  expect
    .poll(() => slot(w), { timeout: 15000, message: 'the handoff slot stayed busy' })
    .toEqual({ pending: 0, flight: null });
const tryFenced = (w: Worker) =>
  w.evaluate(() => (globalThis as any).__t591.tryFenced() as Promise<string>);
async function reached(w: Worker, name: string) {
  await expect
    .poll(() => w.evaluate((n) => (globalThis as any).__t591.reached.includes(n), name), {
      timeout: 60000,
      message: `the install never reached ${name}`,
    })
    .toBe(true);
}
/** Marks of one kind recorded after `from` (an index into the log). */
const after = (entries: Log, from: number, kind: string) =>
  entries.slice(from).filter((e) => e[1] === kind);
async function waitResult(w: Worker, from: number, kind: string, timeout = 60000) {
  await expect
    .poll(async () => after(await log(w), from, 'result').map((e) => e[2]), {
      timeout,
      message: `no ${kind} result`,
    })
    .toContain(kind);
}
async function waitMark(w: Worker, from: number, kind: string, timeout = 60000) {
  await expect
    .poll(async () => after(await log(w), from, kind).length, { timeout, message: `no ${kind}` })
    .toBeGreaterThan(0);
}
/** Types a card; it must show as a card (not merely in the compose field, which keeps the text
 * while its save waits) within `within` ms, and the field must be empty again. Returns how long
 * it took. */
async function typeShows(p: Page, text: string, within = 2000) {
  const compose = p.locator(
    '.day-panel[data-active="true"] .collection[data-section="done"] .compose-field',
  );
  const t0 = Date.now();
  await compose.fill(text);
  await compose.press('Enter');
  await expect(p.locator('.day-panel[data-active="true"] .card', { hasText: text })).toHaveCount(
    1,
    {
      timeout: within,
    },
  );
  await expect(compose).toHaveValue('', { timeout: Math.max(0, within - (Date.now() - t0)) });
  return Date.now() - t0;
}
const cards = (p: Page, text: string) => p.locator('.card', { hasText: text }).count();
async function reopen(p: Page, code: string, lock = true) {
  if (lock) {
    await openMenuSection(p, 'Account');
    await p.getByRole('button', { name: 'Lock workspace', exact: true }).click();
  }
  await p.goto('/');
  try {
    await openSaved(p, code);
  } catch (cause) {
    // After the session closed itself, the first unlock can meet the closing owner's passkey
    // ceremony ("Try unlocking again"), which is what a person would do.
    consoleLines.push(`${Date.now()} reopen retried: ${String(cause).slice(0, 200)}`);
    await p.waitForTimeout(2000);
    await p.goto('/');
    await openSaved(p, code);
  }
}
const consoleLines: string[] = [];
/** Every Worker's marks and the page's visible errors, attached for diagnosis. */
async function dump(p: Page, name: string) {
  const logs = [];
  for (const w of p.workers())
    logs.push(
      await w.evaluate(() => (globalThis as any).__t591?.log ?? null).catch((e) => String(e)),
    );
  const pageFailures = await p
    .evaluate(() => (globalThis as any).__t591page ?? [])
    .catch((e) => String(e));
  const banner = await p
    .locator('aside.workspace-status')
    .allTextContents()
    .catch(() => []);
  const alerts = await p
    .locator('[role=alert], [role=status]')
    .allTextContents()
    .catch(() => []);
  await test.info().attach(name, {
    body: JSON.stringify(
      {
        logs,
        marksOfA: name === 'device-A' ? markLog.slice(-150) : undefined,
        pageFailures: Array.isArray(pageFailures)
          ? pageFailures.filter((f) => !String(f[1]).startsWith('page-'))
          : pageFailures,
        banner,
        alerts,
        console: consoleLines.slice(-80),
      },
      null,
      1,
    ),
    contentType: 'application/json',
  });
}
async function setup(page: Page, browser: import('@playwright/test').Browser, out: string) {
  // A seam whose anchor is gone (in a wrong variant) is skipped, not fatal: the test then fails on
  // what the install does. The report says which applied.
  await test.info().attach('seams', {
    body: JSON.stringify(seamsReport, null, 1),
    contentType: 'application/json',
  });
  consoleLines.length = 0;
  lastLog.clear();
  markLog.length = 0;
  watchMarks(page);
  const watch = (who: string, target: Page | Worker) =>
    target.on('console', (m) => {
      if (m.type() === 'error' || m.type() === 'warning')
        consoleLines.push(`${Date.now()} ${who} ${m.type()} ${m.text().slice(0, 300)}`);
    });
  watch('A', page);
  page.on('worker', (w) => watch('A-worker', w));
  page.on('pageerror', (e) => consoleLines.push(`${Date.now()} A pageerror ${e.message}`));
  const service = await startService(out + '/service', BUILD, true, true);
  const pair = await pairedEditors(page, browser, true);
  return { service, pair, db: out + '/service/account.sqlite' };
}

test('a write admitted at each point of a prepared install shows at once, is saved and sent once; history saves and fenced work wait; the next receive waits for the final apply', async ({
  page,
  browser,
}, info) => {
  test.setTimeout(600000);
  const { service, pair, db } = await setup(page, browser, info.outputPath());
  try {
    const B = pair.second;
    const texts = [
      'Typed at fetched',
      'Typed at verified',
      'Typed at committed',
      'Typed at staged',
      'Typed after install',
    ];
    const seals = watchSeals(page, texts);
    let w = await owner(page);
    const rounds: [string, string][] = [
      ['verified', texts[1]!],
      ['committed', texts[2]!],
      ['staged', texts[3]!],
      ['fetched', texts[0]!],
    ];
    const shown: Record<string, number> = {};
    for (const [i, [gate, text]] of rounds.entries()) {
      await create(page);
      const from = (await log(w)).length;
      await arm(w, gate);
      await verify(B, i + 1);
      await reached(w, gate);
      // The page takes the card while the install is held at this point.
      shown[gate] = await typeShows(page, text);
      expect(after(await log(w), from, 'released').map((e) => e[2])).not.toContain(gate);
      if (gate === 'staged') {
        // Committed and read back, waiting for the page's final apply: the receive lane waits for
        // it (the next receipt does not show), a history save waits for it, and a fenced flight
        // (as a reduction commit or a baseline change starts one) is refused by the one slot.
        expect(await slot(w)).toEqual({ pending: 1, flight: 'prepared:preparing' });
        await typeShows(B, 'Peer card while A is held');
        await openMenuSection(page, 'Data');
        await checkButton(page).click();
        await page.waitForTimeout(3000);
        await expect(page.locator('.shell')).not.toContainText('Peer card while A is held');
        await expect(checkButton(page)).toBeDisabled();
        expect(await tryFenced(w)).toBe('busy');
      }
      await release(w, gate);
      await waitResult(w, from, 'installed');
      expect(after(await log(w), from, 'attempt').map((e) => e[2])).toEqual(['prepared']);
      if (gate === 'staged') {
        await expect(page.locator('.shell')).toContainText('Peer card while A is held', {
          timeout: 20000,
        });
        await expect(checkButton(page)).toBeEnabled({ timeout: 60000 });
      }
      await idle(w);
    }
    await expect.poll(() => tryFenced(w), { timeout: 15000 }).toBe('ran');
    shown['after'] = await typeShows(page, texts[4]!);
    // Each card reaches the service exactly once.
    for (const text of texts) {
      await acceptedText(db, [seals], text);
      expect(decisionsCarrying(db, [seals], text), text).toHaveLength(1);
    }
    const beforeReopen = markLog.length;
    await reopen(page, pair.first.code);
    w = await owner(page);
    await waitMark(w, beforeReopen, 'latest-installed');
    for (const text of texts) expect(await cards(page, text), text).toBe(1);
    await info.attach('shown-ms', { body: JSON.stringify(shown), contentType: 'application/json' });
  } finally {
    await dump(page, 'device-A');
    await dump(pair.second, 'device-B');
    await pair.other.close();
    await stopService(service);
  }
});

test('the page or its Worker going away between the commit and the final apply leaves the snapshot installed and the typing there once', async ({
  page,
  browser,
}, info) => {
  test.setTimeout(600000);
  const { service, pair, db } = await setup(page, browser, info.outputPath());
  try {
    const B = pair.second;
    const texts = ['Typed before the page went away', 'Typed before the Worker went away'];
    const seals = watchSeals(page, texts);
    for (const [i, text] of texts.entries()) {
      const w = await owner(page);
      await create(page);
      await arm(w, 'staged');
      await verify(B, i + 1);
      await reached(w, 'staged');
      await typeShows(page, text);
      const beforeReopen = markLog.length;
      if (i === 0) await page.goto('/');
      else {
        await w.evaluate(() => (self as unknown as { close(): void }).close()).catch(() => {});
        await page.goto('/');
      }
      await openSaved(page, pair.first.code);
      const next = await owner(page);
      // Committed before the page went away: the reopened owner finds it installed.
      await waitMark(next, beforeReopen, 'latest-installed');
      expect(after(await log(next), beforeReopen, 'committed')).toHaveLength(0);
      expect(after(await log(next), beforeReopen, 'attempt')).toHaveLength(0);
      await expect(page.locator('.shell')).toContainText(text, { timeout: 15000 });
      expect(await cards(page, text)).toBe(1);
      await acceptedText(db, [seals], text);
      expect(decisionsCarrying(db, [seals], text)).toHaveLength(1);
    }
  } finally {
    await dump(page, 'device-A');
    await dump(pair.second, 'device-B');
    await pair.other.close();
    await stopService(service);
  }
});

test('an install that would make a reduction due never commits through the prepared handoff: it is redone fenced and held for unsent writing (phase 550), then installs', async ({
  page,
  browser,
}, info) => {
  test.setTimeout(600000);
  const { service, pair, db } = await setup(page, browser, info.outputPath());
  try {
    const B = pair.second;
    const text = 'Typed while the fold check is held';
    const seals = watchSeals(page, [text]);
    const w = await owner(page);
    await create(page);
    const from = (await log(w)).length;
    await flag(w, 'forceFold', true);
    await arm(w, 'fold-check');
    await verify(B, 1);
    await reached(w, 'fold-check');
    // Writing that exists only in the page's journal while the prepared attempt holds storage.
    await page.route('**/account/delivery/submit', (route) => route.abort());
    await typeShows(page, text);
    await release(w, 'fold-check');
    await waitResult(w, from, 'history-deferred');
    let entries = await log(w);
    expect(after(entries, from, 'attempt').map((e) => e[2])).toEqual(['prepared', 'fenced']);
    expect(after(entries, from, 'fence-required')).toHaveLength(1);
    expect(after(entries, from, 'committed')).toHaveLength(0);
    expect(after(entries, from, 'result').map((e) => [e[2], e[3]])).toEqual([
      ['history-deferred', 'unsent-writing'],
    ]);
    await idle(w);
    // Once the writing is accepted it is still held, now by A's own saved snapshot attempt (a
    // durable attempt postpones a reduction, phase 550's saved-step rule); reconciling that attempt
    // with Resume clears the last block, and the held snapshot is checked again and committed fenced.
    await page.unroute('**/account/delivery/submit');
    await page.evaluate(() => dispatchEvent(new Event('online')));
    await acceptedText(db, [seals], text);
    await waitMark(w, from, 'held-check', 30000);
    await expect
      .poll(async () => after(await log(w), from, 'held-check').at(-1)?.[2], { timeout: 30000 })
      .toBe('durable-attempt');
    expect(after(await log(w), from, 'committed')).toHaveLength(0);
    await inspect(page);
    await panel(page).getByRole('button', { name: 'Resume history snapshot', exact: true }).click();
    await expect(panel(page)).toContainText('Verified snapshot 1 is saved.', { timeout: 60000 });
    await waitResult(w, from, 'installed', 90000);
    entries = await log(w);
    expect(after(entries, from, 'committed').map((e) => e[2])).toEqual(['fenced']);
    await flag(w, 'forceFold', false);
    await idle(w);
    expect(decisionsCarrying(db, [seals], text)).toHaveLength(1);
  } finally {
    await dump(page, 'device-A');
    await dump(pair.second, 'device-B');
    await pair.other.close();
    await stopService(service);
  }
});

test('every early return and refusal of a prepared install leaves the slot free and no promotion pending; a changed context is never promoted; a failed retention check at each call closes as before and reopening installs', async ({
  page,
  browser,
}, info) => {
  test.setTimeout(900000);
  const { service, pair } = await setup(page, browser, info.outputPath());
  try {
    const B = pair.second;
    let n = 0;
    const round = async (w: Worker, set: [string, unknown][]) => {
      await create(page);
      const from = (await log(w)).length;
      for (const [k, v] of set) await flag(w, k, v);
      await verify(B, ++n);
      return from;
    };
    // Early returns that stage an empty handoff: the slot is free and nothing is pending after.
    let w = await owner(page);
    let from = await round(w, [['forceDuplicate', true]]);
    await waitResult(w, from, 'already-installed');
    await idle(w);
    await waitResult(w, from, 'installed', 90000);
    for (const set of [
      [['forceRequired', true]],
      [
        ['forceRequired', true],
        ['forceNeeded', true],
      ],
    ] as [string, unknown][][]) {
      from = await round(w, set);
      await waitResult(w, from, 'history-required');
      await flag(w, 'forceNeeded', false);
      await idle(w);
      await expect.poll(() => tryFenced(w), { timeout: 15000 }).toBe('ran');
    }
    // The next snapshot installs normally on the same session.
    from = await round(w, []);
    await waitResult(w, from, 'installed');
    // A failed check before the install's handoff: receive reports a race and tries again.
    from = await round(w, [['failCheckAt', 1]]);
    await waitMark(w, from, 'check-failed');
    await waitResult(w, from, 'installed', 90000);
    // Refusals inside the install close the session, on both handoffs alike (a durable suffix is
    // only ever resumed by cold replay). Reopening installs what was not committed and finds
    // installed what was.
    const closing: [
      string,
      [string, unknown][],
      string,
      number,
      'installed' | 'latest-installed',
    ][] = [
      ['refusal after verification', [['throwVerified', true]], 'verified', 0, 'installed'],
      ['check at the start', [['failCheckAt', 2]], 'check-failed', 0, 'installed'],
      ['check before the commit', [['failCheckAt', 3]], 'check-failed', 0, 'installed'],
      ['check after the commit', [['failCheckAt', 4]], 'check-failed', 1, 'latest-installed'],
      [
        'context changed before the final apply',
        [['swapBase', true]],
        'base-swapped',
        1,
        'latest-installed',
      ],
    ];
    const outcomes: Record<string, unknown> = {};
    for (const [name, set, watched, committed, expected] of closing) {
      from = await round(w, set);
      await waitMark(w, from, watched);
      // The session closes; nothing more is recorded for this install.
      await page.waitForTimeout(3000);
      const entries = await log(w);
      outcomes[name] = {
        marks: entries.slice(from).map((e) => e.slice(1).join(':')),
      };
      expect(after(entries, from, 'committed'), name).toHaveLength(committed);
      expect(after(entries, from, 'result'), name).toHaveLength(0);
      if (watched === 'base-swapped')
        // Refused by the final check before the page applies anything, as a receipt would be.
        expect(after(entries, from, 'finish-failed').map((e) => String(e[2]))).toEqual([
          'AdmissionError: Receive authority was superseded',
        ]);
      const beforeReopen = markLog.length;
      await reopen(page, pair.first.code, false);
      w = await owner(page);
      if (expected === 'installed') await waitResult(w, beforeReopen, 'installed');
      else {
        await waitMark(w, beforeReopen, 'latest-installed');
        expect(after(await log(w), beforeReopen, 'attempt'), name).toHaveLength(0);
      }
      await idle(w);
    }
    await info.attach('closing-outcomes', {
      body: JSON.stringify(outcomes, null, 1),
      contentType: 'application/json',
    });
  } finally {
    await dump(page, 'device-A');
    await dump(pair.second, 'device-B');
    await pair.other.close();
    await stopService(service);
  }
});
