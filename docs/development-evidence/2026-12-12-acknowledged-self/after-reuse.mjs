// Generated profiles and the phase 794 diagnostic Worker only.
// Cross an actual upload-based skip immediately before losing a submit reply.
import { chromium, expect, test } from '@playwright/test';
import { cpSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';
import { startAccountGateway } from '../../../scripts/lib/account-gateway.mjs';
import { openFixture } from '../../../test/history-create-lab/open';
import { startLabService } from '../../../test/automatic-history-lab/service.mjs';

test('a later lost submit reply after real acknowledged reuse still gets a real self read', async () => {
  const seed = process.env.LAB_SNAPSHOT,
    packaged = process.env.LAB_BUILD;
  expect(seed && packaged).toBeTruthy();
  const root = mkdtempSync(join(tmpdir(), 'done-ack-reply-'));
  const origin = 'http://localhost:54611';
  const cleanup = [];
  const text = 'Timing B 923488';
  const visible = (page) =>
    page
      .locator('.day-panel[data-active="true"] .card:not(.pending-card) .card-surface')
      .filter({ hasText: text });
  const put = async (page, value) => {
    const field = page.locator(
      '.day-panel[data-active="true"] .collection[data-section="done"] textarea.compose-field',
    );
    await field.fill(value);
    await field.press('Enter');
  };
  let lose = false,
    coldSends = 0;
  const answers = [];
  const device = async (role, cold = false) => {
    const ctx = await chromium.launchPersistentContext(join(root, role), {
      baseURL: origin,
      headless: true,
    });
    cleanup.push(() => ctx.close());
    await ctx.addInitScript(() => {
      const channel = new BroadcastChannel('generated-steady-writing');
      window.observations = [];
      window.submits = [];
      window.idle = false;
      channel.onmessage = ({ data: [at, kind, r, status] }) => {
        if (kind === 'submit') window.submits.push({ at, position: r });
        if (kind === 'end' && r === 'send' && status === 'idle') window.idle = true;
        if (kind === 'receiveActivity' && (r.source === 'self' || r.source === 'reused')) {
          window.observations.push({
            at,
            start: r.start,
            span: r.extension,
            age: r.reuseAge,
            pending: r.pending,
            decisions: r.decisions,
            progress: r.results.some(([k]) => k === 'received'),
            empty: r.results.some(([k]) => k === 'empty'),
          });
        }
      };
      window.activity = channel;
    });
    if (role === 'B')
      await ctx.route('**/account/delivery/submit', async (route) => {
        if (cold) {
          coldSends++;
          return route.continue();
        }
        if (!lose) return route.continue();
        const answer = await route.fetch();
        answers.push(answer.status());
        await answer.dispose();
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
    const a = await device('A'),
      b = await device('B');
    await b.page.waitForFunction(() => window.observations.some((r) => r.empty && !r.pending));
    // Generate opportunities, never synthesize an acceptance or a scheduling signal.
    let skip;
    for (let i = 0; i < 60 && !skip; i++) {
      const start = Date.now();
      await Promise.all([put(a.page, 'Timing A ' + i), put(b.page, 'Timing B ' + i)]);
      await delay(Math.max(0, 400 - (Date.now() - start)));
      skip = await b.page.evaluate(() => {
        const last = window.observations.at(-1),
          now = performance.timeOrigin + performance.now();
        const original = window.observations.findLast((r) => r.empty && !r.pending);
        if (
          last?.span > 0 &&
          original &&
          now - original.start < 3000 &&
          window.submits.at(-1)?.at < last.start
        )
          return { ...last, anchorStart: original.start };
      });
    }
    expect(skip, 'No eligible opportunity in 24 s').toBeTruthy();
    lose = true;
    await put(b.page, text);
    await b.page.waitForFunction(
      (at) =>
        window.observations.some(
          (r) => r.start > at && r.pending && r.progress && r.decisions === 1,
        ),
      skip.at,
      { timeout: 15000 },
    );
    await expect(visible(a.page)).toHaveCount(1);
    await b.page.waitForFunction(
      (at) =>
        window.observations.filter(
          (r) => r.start > at && r.pending && r.progress && r.decisions === 1,
        ).length === window.submits.filter((s) => s.at > at).length,
      skip.at,
      { timeout: 15000 },
    );
    const { submits, observations } = await b.page.evaluate(
      (at) => ({
        submits: window.submits.filter((s) => s.at > at),
        observations: window.observations.filter((r) => r.at > at),
      }),
      skip.at,
    );
    const recovered = observations.find((r) => r.pending && r.progress && r.decisions === 1);
    expect(answers.length).toBeGreaterThan(0);
    expect(answers).toEqual(submits.map(() => 200));
    expect(new Set(submits.map((s) => s.position)).size).toBe(submits.length);
    expect(recovered.start).toBeGreaterThan(submits[0].at);
    expect(observations.some((r) => r.empty && r.at < recovered.at)).toBe(false);
    expect(recovered.at - skip.anchorStart).toBeLessThan(5000);
    await b.ctx.close();
    const reopened = await device('B', true);
    await expect(visible(reopened.page)).toHaveCount(1);
    await reopened.page.waitForFunction(
      () => window.idle && window.observations.some((r) => r.empty && !r.pending),
      undefined,
      { timeout: 20000 },
    );
    // A cold sender may have NEW work. Refuse any repeat of an already
    // reconciled position, and account for every cold upload attempt.
    const next = await reopened.page.evaluate(() => window.submits.map((s) => s.position));
    expect(next).toHaveLength(coldSends);
    expect(next.every((n) => n > Math.max(...submits.map((s) => s.position)))).toBe(true);
    expect(new Set(next).size).toBe(next.length);
    expect(answers.length).toBe(submits.length);
    await expect(visible(a.page)).toHaveCount(1);
    console.log({
      span: skip.span,
      ageAtReuse: skip.age,
      recoveredAfterReuseMs: Math.round(recovered.at - skip.at),
      fromOriginalStartMs: Math.round(recovered.at - skip.anchorStart),
      lost: answers.length,
      prior: submits.map((s) => s.position),
      next,
      coldSends,
    });
  } finally {
    for (const close of cleanup.reverse()) await close();
    rmSync(root, { recursive: true, force: true });
  }
});
