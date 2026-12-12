// Run only with the generated saved fixture and the arrival/pickup/activity build.
import { chromium, expect, test } from '@playwright/test';
import { cpSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { startAccountGateway } from '../../../scripts/lib/account-gateway.mjs';
import { openFixture } from '../../../test/history-create-lab/open';
import { startLabService } from '../../../test/automatic-history-lab/service.mjs';

test('a fresh self check does not hide an accepted upload with a lost reply', async () => {
  const seed = process.env.LAB_SNAPSHOT,
    packaged = process.env.LAB_BUILD;
  expect(seed && packaged).toBeTruthy();
  const root = mkdtempSync(join(tmpdir(), 'done-idle-credit-'));
  const origin = 'http://localhost:54611';
  const cleanup = [];
  const text = 'Timing A 923487';
  const visible = (page) =>
    page
      .locator('.day-panel[data-active="true"] .card:not(.pending-card) .card-surface')
      .filter({ hasText: text });
  let answered = 0,
    sends = 0,
    coldSends = 0;
  const device = async (role, cold = false) => {
    const ctx = await chromium.launchPersistentContext(join(root, role), {
      baseURL: origin,
      headless: true,
    });
    cleanup.push(() => ctx.close());
    await ctx.addInitScript(() => {
      const channel = new BroadcastChannel('generated-steady-writing');
      window.outcomes = [];
      window.submits = [];
      window.seen = [];
      window.sentIdle = false;
      channel.onmessage = ({ data: [at, kind, r, status] }) => {
        if (kind === 'submit') window.submits.push(r);
        if (kind === 'durable' && status.includes('Timing A 923487')) window.seen.push(r);
        if (kind === 'end' && r === 'send' && status === 'idle') window.sentIdle = true;
        if (kind === 'receiveActivity' && r.source === 'self')
          window.outcomes.push({
            at,
            pending: r.pending,
            decisions: r.decisions,
            empty: r.results.some(([result]) => result === 'empty'),
            progress: r.results.some(([result]) => result === 'received'),
          });
      };
      window.activity = channel;
    });
    if (role === 'A')
      await ctx.route('**/account/delivery/submit', async (route) => {
        if (cold) {
          coldSends++;
          return route.abort();
        }
        sends++;
        const answer = await route.fetch();
        if (answer.status() === 200) answered++;
        await answer.dispose();
        // Losing every response excludes recovery from a subsequent submit.
        await route.abort();
      });
    return { ctx, page: await openFixture(ctx, root, role) };
  };
  try {
    cpSync(seed, root, { recursive: true });
    const service = await startLabService(join(root, 'service'), origin, 54624);
    cleanup.push(() => service.close());
    const gateway = await startAccountGateway({
      origin,
      port: 54611,
      servicePort: 54624,
      packaged,
    });
    cleanup.push(() => gateway.close());
    const b = await device('B'),
      a = await device('A');
    const empty = (page) =>
      page.waitForFunction(() => window.outcomes.some((r) => r.empty && !r.pending), undefined, {
        timeout: 25000,
      });
    await empty(a.page);
    expect(sends).toBe(0);
    const field = a.page.locator(
      '.day-panel[data-active="true"] .collection[data-section="done"] textarea.compose-field',
    );
    await field.fill(text);
    await field.press('Enter');
    await a.page.waitForFunction(
      () => window.outcomes.some((r) => r.pending && r.progress && r.decisions === 1),
      undefined,
      { timeout: 15000 },
    );
    const age = await a.page.evaluate(() => {
      const decision = window.outcomes.find((r) => r.pending && r.progress && r.decisions === 1);
      const prior = window.outcomes
        .filter((r) => r.empty && !r.pending && r.at < decision.at)
        .at(-1);
      return decision.at - prior.at;
    });
    expect(age).toBeLessThan(5000);
    expect(answered).toBeGreaterThan(0);
    await expect(visible(b.page)).toHaveCount(1);
    const [positions, shown] = await Promise.all([
      a.page.evaluate(() => window.submits),
      b.page.evaluate(() => window.seen),
    ]);
    console.log({ positions, shown, sends });
    expect(shown).toHaveLength(1);
    expect(positions).toContain(shown[0]);
    expect(new Set(positions).size).toBe(positions.length);
    await a.page.waitForFunction(
      (n) =>
        window.outcomes.filter((r) => r.pending && r.progress && r.decisions === 1).length === n,
      positions.length,
      { timeout: 15000 },
    );
    expect(sends).toBe(positions.length);
    expect(answered).toBe(sends);
    await a.ctx.close();
    const reopened = await device('A', true);
    await empty(reopened.page);
    await expect(visible(reopened.page)).toHaveCount(1);
    await reopened.page.waitForFunction(() => window.sentIdle, undefined, { timeout: 15000 });
    expect(coldSends).toBe(0);
    console.log({ age, sends, coldSends });
  } finally {
    for (const close of cleanup.reverse()) await close();
    rmSync(root, { recursive: true, force: true });
  }
});
