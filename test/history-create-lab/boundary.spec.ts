import {
  readdirSync,
  existsSync,
  cpSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import { join, dirname } from 'node:path';
import { chromium, expect, test } from '@playwright/test';
import { startLabService } from '../automatic-history-lab/service.mjs';
import { startAccountGateway } from '../../scripts/lib/account-gateway.mjs';
import { openFixture } from './open';
import { openMenuSection } from '../geometry/openApp';
import type { trace } from './trace';

declare global {
  var __createLab: typeof trace;
}
const origin = 'http://localhost:54611';
const field = '.day-panel[data-active="true"] .collection[data-section="done"] .compose-field';
const delay = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));

function observe({ field, marker }: { field: string; marker: string }) {
  const box = document.querySelector<HTMLTextAreaElement>(field)!;
  const rows: unknown[][] = [];
  const now = () => performance.timeOrigin + performance.now();
  let before = '';
  function sample() {
    const warning =
      document.querySelector('aside.workspace-status')?.textContent?.includes('Input is waiting') ??
      false;
    const mode = [box.readOnly, box.value.length === 0, warning];
    if (JSON.stringify(mode) !== before) {
      rows.push([now(), 'compose', ...mode]);
      before = JSON.stringify(mode);
    }
  }
  const pending = new Map([
    [marker, 'card'],
    ['zsecondboundaryprobe', 'second-card'],
  ]);
  const observer = new MutationObserver((records) => {
    sample();
    if (!pending.size) return;
    for (const rec of records)
      for (const n of rec.type === 'characterData' ? [rec.target] : rec.addedNodes) {
        const el = n instanceof Element ? n : n.parentElement;
        if (!el) continue;
        const cards = el.closest('.card')
          ? [el.closest('.card')!]
          : Array.from(el.querySelectorAll('.card'));
        for (const [needle, name] of pending) {
          if (!cards.some((c) => c.textContent?.includes(needle))) continue;
          pending.delete(needle);
          rows.push([now(), name + '-dom']);
          requestAnimationFrame(() => rows.push([now(), name + '-frame']));
        }
      }
  });
  const key = (e: Event) => {
    if (e.target !== box) return;
    const k = e instanceof KeyboardEvent ? e.key : null;
    rows.push([now(), e.type, k, e.isTrusted, box.readOnly, box.value.length]);
    sample();
  };
  for (const name of ['keydown', 'beforeinput', 'input'])
    document.addEventListener(name, key, true);
  observer.observe(document.body, {
    subtree: true,
    childList: true,
    characterData: true,
    attributes: true,
    attributeFilter: ['readonly', 'aria-busy'],
  });
  const timer = setInterval(sample, 50);
  sample();
  Object.assign(globalThis, {
    __finishBoundary: () => {
      clearInterval(timer);
      observer.disconnect();
      for (const name of ['keydown', 'beforeinput', 'input'])
        document.removeEventListener(name, key, true);
      return rows;
    },
  });
}
for (const mode of ['idle', 'create'] as const)
  test(mode, async () => {
    const seed = process.env.LAB_SNAPSHOT!,
      output = process.env.LAB_RESULT_PREFIX!;
    const root = mkdtempSync(join(dirname(output), 'boundary-'));
    const marker = 'boundary691sent';
    const client: { name: string; time: number }[] = [];
    const mark = (name: string) => client.push({ name, time: Date.now() });
    try {
      for (const name of ['service', 'A', 'seed.json'])
        cpSync(join(seed, name), join(root, name), { recursive: true });
      const service = await startLabService(join(root, 'service'), origin, 54624);
      try {
        const gateway = await startAccountGateway({
          port: 54611,
          origin,
          servicePort: 54624,
          packaged: process.env.LAB_BUILD!,
        });
        try {
          const ctx = await chromium.launchPersistentContext(join(root, 'A'), {
            baseURL: origin,
            headless: true,
          });
          try {
            const page = await openFixture(ctx, root);
            await openMenuSection(page, 'Data');
            await page.getByRole('button', { name: 'History maintenance', exact: true }).click();
            const history = page.getByRole('region', { name: 'History maintenance', exact: true });
            await history.getByRole('button', { name: 'Check history', exact: true }).click();
            const create = history.getByRole('button', {
              name: 'Create history snapshot',
              exact: true,
            });
            await expect(create).toBeEnabled();
            const owner = page.workers().find((w) => w.url().includes('firstDeviceOwner.worker'))!;
            expect(owner).toBeDefined();
            const served = readdirSync(join(process.env.LAB_BUILD!, 'assets')).filter((n) =>
              /^firstDeviceOwner\.worker-[^/]+\.js$/.test(n),
            );
            const workerAsset = new URL(owner.url()).pathname.split('/').at(-1);
            expect(served).toEqual([workerAsset]);

            await owner.evaluate(() => globalThis.__createLab.start());
            await page.evaluate(() => globalThis.__createLab.start());
            await page.evaluate(observe, { field, marker });
            await page.locator(field).focus();
            await page.keyboard.type(marker);
            const replay =
              mode === 'create'
                ? owner.evaluate(() => globalThis.__createLab.wait('replay-start'))
                : null;
            if (mode === 'create') {
              await create.evaluate((button: HTMLButtonElement) => button.click());
              await replay;
            }
            // No editable, empty or saved precondition between the two dispatched inputs.
            const cdp = await ctx.newCDPSession(page);
            const start = Date.now();
            const at = (offset: number) => delay(Math.max(0, start + offset - Date.now()));
            const follow = async (letter: string, offset: number) => {
              client.push({ name: 'scheduled-' + letter, time: start + offset });
              await at(offset);
              mark('dispatch-' + letter);
              const code = 'Key' + letter.toUpperCase();
              const windowsVirtualKeyCode = letter.toUpperCase().charCodeAt(0);
              await cdp.send('Input.dispatchKeyEvent', {
                type: 'keyDown',
                key: letter,
                code,
                text: letter,
                windowsVirtualKeyCode,
              });
              await cdp.send('Input.dispatchKeyEvent', {
                type: 'keyUp',
                key: letter,
                code,
                windowsVirtualKeyCode,
              });
              mark(letter + '-return');
            };
            mark('dispatch-enter');
            const actions = [
              page.keyboard.press('Enter').then(() => mark('enter-return')),
              follow('z', 25),
            ];
            const second = Number(process.env.LAB_SECOND_MS || 0);
            if (second) {
              if (!Number.isSafeInteger(second) || second < 250)
                throw Error('Invalid second card time');
              actions.push(
                (async () => {
                  await at(125);
                  await page.keyboard.type('secondboundaryprobe');
                  await at(second);
                  mark('dispatch-second-enter');
                  await page.keyboard.press('Enter');
                  mark('second-enter-return');
                })(),
                follow('q', second + 25),
              );
            }
            await Promise.all(actions);
            await cdp.detach();
            await expect(page.locator('.card').filter({ hasText: marker }).first()).toBeAttached();
            if (mode === 'create')
              await expect
                .poll(
                  async () =>
                    await owner.evaluate(() =>
                      globalThis.__createLab
                        .dump()
                        .rows.some((r) => r[1] === 'size-verdict' && r[2] === 'new'),
                    ),
                  { timeout: 240000 },
                )
                .toBe(true);
            await delay(500);
            const data = {
              mode,
              workerAsset,
              client,
              owner: await owner.evaluate(() => globalThis.__createLab.dump()),
              page: await page.evaluate(() => globalThis.__createLab.dump()),
              input: await page.evaluate(() =>
                (globalThis as unknown as { __finishBoundary(): unknown }).__finishBoundary(),
              ),
              secondKeyValue: await page.locator(field).inputValue(),
            };
            if (mode === 'create' && existsSync(join(seed, 'seed-size.json'))) {
              const generated = JSON.parse(readFileSync(join(seed, 'seed-size.json'), 'utf8'));
              expect(data.owner.rows.find((r) => r[1] === 'generated-cards')?.slice(2)).toEqual([
                generated.count,
                generated.count * generated.size,
              ]);
            }
            writeFileSync(output + '-' + mode + '.json', JSON.stringify(data));
            expect(data.secondKeyValue).toBe(second ? 'q' : 'z');
            if (second)
              expect((data.input as unknown[][]).some((r) => r[1] === 'second-card-dom')).toBe(
                true,
              );
          } finally {
            await ctx.close();
          }
        } finally {
          await gateway.close();
        }
      } finally {
        await service.close();
      }
    } finally {
      rmSync(root, { recursive: true, force: true });
    }
  });
