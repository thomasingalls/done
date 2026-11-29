import { expect, type Page } from '@playwright/test';
import type { Plugin } from 'vite';
import { add } from '../packaged-account/devices';

/** Test-bundle pauses and an explicit negative control; no product hooks or authority substitution. */
export function historyHandoffProbe(): Plugin {
  const hits = new Set<string>();
  const insert = (code: string, at: string, extra: string) => {
    if (code.split(at).length !== 2) throw Error('History handoff control moved: ' + at);
    return code.replace(at, extra);
  };
  return {
    name: 'history-handoff-controls',
    enforce: 'pre',
    transform(code, id) {
      if (id.endsWith('/src/crdt/admissionQueue.ts')) {
        hits.add('promotion');
        const at =
          "        if (!updates || !finish) throw Error('Remote preparation omitted its durable handoff');";
        return insert(
          code,
          at,
          at +
            '\n        if (globalThis.__historyBeforeApply) await globalThis.__historyBeforeApply(updates.length);',
        );
      }
      // Phase 575: a history command starts once, after the durability barrier in `runHistory`;
      // each of its writes checks for a staged handoff inside its own storage task.
      if (id.endsWith('/src/crdt/accountReceive.ts')) {
        hits.add('drain');
        return insert(
          code,
          '        await workspace.whenDurable();\n        return await devices.history!(command);',
          `
          if (globalThis.__historyWaiting) globalThis.__historyWaiting();
          await workspace.whenDurable();
          if (globalThis.__historyAfterDrain) await globalThis.__historyAfterDrain();
          return await devices.history!(command);`,
        );
      }
      if (id.endsWith('/src/crdt/historyBesideSync.ts')) {
        hits.add('guard');
        const at = 'if (ports.pendingHandoffs()) return { again: true as const };';
        return insert(
          code,
          at,
          'globalThis.__historyPending?.push(ports.pendingHandoffs());\n' +
            (process.env['HISTORY_HANDOFF_CONTROL'] === 'omit-pending-check' ? '' : at),
        );
      }
      return undefined;
    },
    buildEnd(error) {
      if (!error && hits.size !== 3) throw Error('Missing history handoff control');
    },
  };
}
interface Hooks {
  __historyBeforeApply?: (count: number) => Promise<void> | void;
  __historyAfterDrain?: () => Promise<void>;
  __historyWaiting?: () => void;
  __historyReleaseApply?: () => void;
  __historyReleaseDrain?: () => void;
  __historyHit?: number;
  __historyDrainHit?: boolean;
  __historyWaits?: number;
  __historyPending?: number[];
  __retentionOwner: {
    workspace: {
      status: { state: string };
      command(c: { kind: 'undo' | 'redo' }): { accepted: Promise<unknown> };
    };
  };
}
export async function historyDuringReceive(first: Page, second: Page) {
  const panel = second.getByRole('region', { name: 'History maintenance', exact: true });
  const check = panel.getByRole('button', { name: 'Check history', exact: true });
  for (const mode of ['empty', 'content', 'late'] as const) {
    await second.evaluate((mode) => {
      const g = globalThis as unknown as Hooks;
      delete g.__historyHit;
      g.__historyDrainHit = false;
      g.__historyWaits = 0;
      g.__historyPending = [];
      g.__historyWaiting = () => {
        g.__historyWaits!++;
      };
      if (mode === 'late')
        g.__historyAfterDrain = () =>
          new Promise<void>((resolve) => {
            g.__historyDrainHit = true;
            g.__historyReleaseDrain = () => {
              delete g.__historyAfterDrain;
              resolve();
            };
          });
      g.__historyBeforeApply = (count) => {
        if ((mode === 'content') !== count > 0) return;
        return new Promise<void>((resolve) => {
          g.__historyHit = count;
          g.__historyReleaseApply = () => {
            delete g.__historyBeforeApply;
            resolve();
          };
        });
      };
    }, mode);
    if (mode === 'late') {
      await check.click();
      await second.waitForFunction(() => (globalThis as unknown as Hooks).__historyDrainHit);
    }
    if (mode === 'content') await add(first, 'Remote writing during history inspection');
    await second.evaluate(() => globalThis.dispatchEvent(new Event('online')));
    await second.waitForFunction(() => (globalThis as unknown as Hooks).__historyHit !== undefined);
    if (mode === 'content') {
      await expect(second.locator('.shell')).not.toContainText(
        'Remote writing during history inspection',
      );
      await add(second, 'Local writing while history waits');
    }
    // Phase 575: the command is never started again; a write meeting the staged handoff waits for
    // its turn before it queues, so no write's own check ever sees one pending.
    if (mode === 'late') {
      await second.evaluate(() => (globalThis as unknown as Hooks).__historyReleaseDrain!());
      await expect
        .poll(() => second.evaluate(() => (globalThis as unknown as Hooks).__historyWaits))
        .toBe(1);
    } else {
      await check.click();
      await second.waitForFunction(() => (globalThis as unknown as Hooks).__historyWaits! >= 1);
    }
    expect(
      (await second.evaluate(() => (globalThis as unknown as Hooks).__historyPending))!.every(
        (n) => n === 0,
      ),
    ).toBe(true);
    await expect(check).toBeDisabled();
    await second.evaluate(() => (globalThis as unknown as Hooks).__historyReleaseApply!());
    await expect(check).toBeEnabled();
    await expect(panel).toContainText('Verified snapshot 1 is saved.');
    expect(
      await second.evaluate(
        () => (globalThis as unknown as Hooks).__retentionOwner.workspace.status.state,
      ),
    ).toBe('active');
    expect(
      (await second.evaluate(() => (globalThis as unknown as Hooks).__historyPending))!.every(
        (n) => n === 0,
      ),
    ).toBe(true);
    if (mode === 'content') {
      await expect(second.locator('.shell')).toContainText(
        'Remote writing during history inspection',
      );
      await second.evaluate(
        () =>
          (globalThis as unknown as Hooks).__retentionOwner.workspace.command({ kind: 'undo' })
            .accepted,
      );
      await expect(second.locator('.shell')).not.toContainText('Local writing while history waits');
      await expect(second.locator('.shell')).toContainText(
        'Remote writing during history inspection',
      );
      await second.evaluate(
        () =>
          (globalThis as unknown as Hooks).__retentionOwner.workspace.command({ kind: 'redo' })
            .accepted,
      );
      await expect(first.locator('.shell')).toContainText('Local writing while history waits');
    }
    console.log('History receive ordering passed:', mode);
    await second.evaluate(() => {
      const g = globalThis as unknown as Hooks;
      delete g.__historyWaiting;
      delete g.__historyPending;
    });
  }
}
