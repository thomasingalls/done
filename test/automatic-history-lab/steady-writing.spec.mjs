import assert from 'node:assert/strict';
import { cpSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';
import { chromium, test } from '@playwright/test';
import { startAccountGateway } from '../../scripts/lib/account-gateway.mjs';
import { openFixture } from '../history-create-lab/open';
import { startLabService } from './service.mjs';

const origin = 'http://localhost:54611';
const field =
  '.day-panel[data-active="true"] .collection[data-section="done"] textarea.compose-field';
const card = '.day-panel[data-active="true"] .card:not(.pending-card) .card-surface';
const seconds = Number(process.env.LAB_STEADY_SECONDS ?? 120);
assert.ok(Number.isInteger(seconds) && seconds >= 30 && seconds <= 600 && seconds % 30 === 0);

test('time both directions during sustained writing on disposable profiles', async () => {
  test.setTimeout((seconds + 120) * 1000);
  const seed = process.env.LAB_SNAPSHOT;
  const output = process.env.LAB_OUT;
  const packaged = process.env.LAB_BUILD;
  assert.ok(seed && output && packaged);
  const root = mkdtempSync(join(tmpdir(), 'done-steady-writing-'));
  const cleanup = [];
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
    const pages = [];
    for (const role of ['A', 'B']) {
      const ctx = await chromium.launchPersistentContext(join(root, role), {
        baseURL: origin,
        headless: true,
      });
      cleanup.push(() => ctx.close());
      const page = await openFixture(ctx, root, role);
      await page.evaluate(
        ({ card, field }) => {
          const entered = {},
            visible = {};
          const timestamp = () => performance.timeOrigin + performance.now();
          document.addEventListener(
            'keydown',
            (event) => {
              if (event.isTrusted && event.key === 'Enter' && event.target.matches?.(field)) {
                const id = event.target.value;
                if (/^Timing [AB] [0-9]+$/.test(id)) entered[id] = timestamp();
              }
            },
            true,
          );
          const scan = (el) => {
            const value = el.textContent.trim();
            if (/^Timing [AB] [0-9]+$/.test(value) && visible[value] === undefined)
              visible[value] = timestamp();
          };
          // Inspect only new or touched card surfaces, never scan the whole list for each key.
          const observer = new MutationObserver((records) => {
            for (const record of records) {
              const target =
                record.target.nodeType === 1 ? record.target : record.target.parentElement;
              const changedCard = target?.closest(card);
              if (changedCard) scan(changedCard);
              for (const node of record.addedNodes) {
                if (!(node instanceof Element)) continue;
                if (node.matches(card)) scan(node);
                node.querySelectorAll(card).forEach(scan);
              }
            }
          });
          observer.observe(document.querySelector('.shell'), {
            subtree: true,
            childList: true,
            characterData: true,
          });
          window.sampleWriting = () => ({ entered, visible });
        },
        { card, field },
      );
      pages.push(page);
    }
    const start = Date.now(),
      period = 400;
    const counts = await Promise.all(
      pages.map(async (page, device) => {
        const compose = page.locator(field);
        const role = device ? 'B' : 'A';
        let count = 0;
        while (Date.now() - start < seconds * 1000) {
          const before = Date.now();
          await compose.fill('Timing ' + role + ' ' + count);
          await compose.press('Enter');
          count++;
          await delay(Math.max(0, period - (Date.now() - before)));
        }
        return count;
      }),
    );
    const end = Date.now();
    const read = () =>
      Promise.all(pages.map((page) => page.evaluate(() => window.sampleWriting())));
    let views = await read();
    const missing = (views) =>
      views.map(
        (view, i) => Object.keys(view.entered).filter((id) => !(id in views[1 - i].visible)).length,
      );
    const atStop = missing(views);
    while (missing(views).some(Boolean) && Date.now() - end < 60_000) {
      await delay(500);
      views = await read();
    }
    const directions = views.map((view, device) => {
      const samples = Object.entries(view.entered);
      const windows = Array.from({ length: seconds / 30 }, (_, i) => i * 30).map((second) => {
        const group = samples.filter(
          ([, at]) => at - start >= second * 1000 && at - start < (second + 30) * 1000,
        );
        const percentile = (values, f) => {
          values.sort((a, b) => a - b);
          return values.length ? Math.round(values[Math.ceil(values.length * f) - 1]) : null;
        };
        const peer = views[1 - device].visible;
        const delivered = group.filter(([id]) => id in peer);
        const remoteMs = delivered.map(([id, at]) => peer[id] - at);
        const localMs = group
          .filter(([id]) => id in view.visible)
          .map(([id, at]) => view.visible[id] - at);
        return {
          second,
          submitted: group.length,
          observed: delivered.length,
          localObserved: localMs.length,
          localP95Ms: percentile(localMs, 0.95),
          p50Ms: percentile(remoteMs, 0.5),
          p95Ms: percentile(remoteMs, 0.95),
        };
      });
      return {
        inputs: counts[device],
        keydowns: samples.length,
        missingAtStop: atStop[device],
        missingAfterDrain: missing(views)[device],
        windows,
      };
    });
    writeFileSync(
      output,
      JSON.stringify(
        { durationSeconds: seconds, cadenceMs: period, drainMs: Date.now() - end, directions },
        null,
        2,
      ) + '\n',
    );
    for (const d of directions) {
      assert.equal(d.keydowns, d.inputs);
      assert.equal(d.missingAfterDrain, 0);
    }
  } finally {
    try {
      const failures = [];
      for (const close of cleanup.reverse()) {
        try {
          await close();
        } catch (error) {
          failures.push(error);
        }
      }
      if (failures.length) throw new AggregateError(failures, 'Disposable lab cleanup failed');
    } finally {
      rmSync(root, { recursive: true, force: true });
    }
  }
});
