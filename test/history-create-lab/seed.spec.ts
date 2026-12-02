import { cpSync, mkdtempSync, renameSync, writeFileSync, rmSync, existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { chromium, expect, test } from '@playwright/test';
import { startLabService } from '../automatic-history-lab/service.mjs';
import { startAccountGateway } from '../../scripts/lib/account-gateway.mjs';
import { openFixture } from './open';

test('seed generated off-day cards via native admission and real delivery', async () => {
  const count = Number(process.env['LAB_SEED_COUNT']),
    size = Number(process.env['LAB_SEED_SIZE']),
    group = Number(process.env['LAB_SEED_GROUP'] || 1);
  if (
    !Number.isSafeInteger(count) ||
    count <= 0 ||
    count > 12000 ||
    !Number.isSafeInteger(group) ||
    group < 1 ||
    group > 32 ||
    group * size > 12288 ||
    !Number.isSafeInteger(size) ||
    size < 32 ||
    size > 12288
  )
    throw Error('Invalid size');
  const output = process.env['LAB_SEED_OUTPUT']!,
    parent = process.env['LAB_SNAPSHOT']!;
  if (existsSync(output)) throw Error('Output already exists');
  const root = mkdtempSync(join(dirname(output), 'provision-'));
  const origin = 'http://localhost:54611';
  try {
    for (const n of ['service', 'A', 'B', 'seed.json'])
      cpSync(join(parent, n), join(root, n), { recursive: true });
    const service = await startLabService(join(root, 'service'), origin, 54624);
    try {
      const gateway = await startAccountGateway({
        port: 54611,
        origin,
        servicePort: 54624,
        packaged: process.env['LAB_BUILD']!,
      });
      try {
        const ctx = await chromium.launchPersistentContext(join(root, 'A'), {
          baseURL: origin,
          headless: true,
        });
        try {
          const page = await openFixture(ctx, root);
          const db = new DatabaseSync(join(root, 'service/account.sqlite'), { readOnly: true });
          try {
            const statement = db.prepare(
              "SELECT coalesce(sum(length(submission)),0) AS bytes, count(*) AS positions FROM delivery_decisions WHERE kind='accepted'",
            );
            const first = statement.get()!;
            for (let i = 0; i < count; i += group) {
              const length = Math.min(group, count - i);
              const result = await page.evaluate(
                async ({ i, size, length }) => {
                  const seed = (
                    globalThis as unknown as {
                      __seedHistoryCards: (
                        i: number,
                        size: number,
                        count: number,
                      ) => Promise<number>;
                    }
                  ).__seedHistoryCards;
                  return seed(i, size, length);
                },
                { i, size, length },
              );
              expect(result).toBe(length);
            }
            await expect
              .poll(() => Number(statement.get()!['bytes']) - Number(first['bytes']), { timeout: 100000 })
              .toBeGreaterThanOrEqual(count * size);
            let last = 0,
              changed = Date.now();
            await expect
              .poll(
                () => {
                  const rows = Number(statement.get()!['positions']);
                  if (last !== rows) {
                    last = rows;
                    changed = Date.now();
                  }
                  return Date.now() - changed;
                },
                { timeout: 90000 },
              )
              .toBeGreaterThan(5000);
            writeFileSync(
              join(root, 'seed-size.json'),
              JSON.stringify({ count, size, group, first, last: statement.get() }) + '\n',
            );
          } finally {
            db.close();
          }
        } finally {
          await ctx.close();
        }
      } finally {
        await gateway.close();
      }
    } finally {
      await service.close();
    }
    renameSync(root, output);
  } finally {
    if (existsSync(root)) rmSync(root, { recursive: true, force: true });
  }
});
