import { expect, type Browser, type Page, type Worker } from '@playwright/test';
import { DatabaseSync } from 'node:sqlite';
import { account, pending, compared, authenticator, unlock } from '../device-enrollment/helpers';
import { decodeNetworkEnvelope } from '../../account-protocol/envelope';
import { decodeSubmission } from '../../account-protocol/submission';
export async function pairedEditors(
  page: Page,
  browser: Browser,
  sessions = false,
  hooks: {
    beforeJoin?: (second: Page) => Promise<void>;
    waitingForCode?: (second: Page) => Promise<void>;
    beforeCompare?: (second: Page) => Promise<void>;
    beforeInvite?: () => Promise<'invite' | void>;
  } = {},
) {
  const first = await account(page, hooks.beforeInvite);
  const other = await browser.newContext();
  const second = await other.newPage();
  try {
    await hooks.beforeJoin?.(second);
    const next = await pending(second, first.link, first.auth);
    if (sessions) {
      await expect(second.locator('[data-enrollment-state]')).toHaveAttribute(
        'data-enrollment-state',
        /^(waiting|display)$/,
        { timeout: 15000 },
      );
      // A fresh first-device opening now establishes its remembered login. The
      // enrollment ceremony resumes it without another passkey prompt.
    }
    await hooks.waitingForCode?.(second);
    const comparison = await compared(page, second);
    await hooks.beforeCompare?.(second);
    await page.getByLabel('Code on the new device').fill(comparison);
    await page.getByRole('button', { name: 'Compare and approve' }).click();
    for (const p of [page, second])
      await expect(
        p.getByText('Content access is installed and certified.', { exact: false }),
      ).toBeVisible({ timeout: 30000 });
    await page.getByRole('button', { name: 'Make writing available', exact: true }).click();
    await expect(
      page.getByText('Your writing is available to the approved device.', { exact: false }),
    ).toBeVisible();
    await page.getByRole('link', { name: 'Close and return to accounts' }).click();
    await page.getByRole('button', { name: /^Unlock Device owner/ }).click();
    await page.getByLabel('Unlock code', { exact: true }).fill(first.code);
    await page.getByRole('button', { name: 'Confirm code and unlock with passkey' }).click();
    await expect(page.locator('.shell')).toBeVisible();
    await second.getByRole('button', { name: 'Open your writing', exact: true }).click();
    await expect(second.locator('.shell')).toContainText('Keep the first device writing', {
      timeout: 15000,
    });
    for (const p of [page, second])
      await expect
        .poll(
          () =>
            p.evaluate(async () =>
              (await navigator.serviceWorker.getRegistrations()).map(
                (r) => r.active?.state ?? r.installing?.state ?? r.waiting?.state ?? 'empty',
              ),
            ),
          {
            timeout: 15000,
            message: 'Packaged service worker must activate before offline checks',
          },
        )
        .toContain('activated');
    return { first, next, second, other };
  } catch (cause) {
    console.log(
      'Joining state:',
      await second
        .locator('[data-enrollment-state]')
        .getAttribute('data-enrollment-state')
        .catch(() => 'closed'),
    );
    console.log(
      'Joining messages:',
      await second
        .locator('[role=alert], [role=status]')
        .allTextContents()
        .catch(() => []),
    );
    await other.close().catch(() => {});
    throw cause;
  }
}
export type SavedCredential = {
  credentialId: string;
  isResidentCredential: boolean;
  rpId?: string;
  privateKey: string;
  userHandle?: string;
  signCount: number;
};
export async function credentials(
  auth: Awaited<ReturnType<typeof authenticator>>,
): Promise<SavedCredential[]> {
  return (await auth.cdp.send('WebAuthn.getCredentials', { authenticatorId: auth.authenticatorId }))
    .credentials;
}
export async function restoreAuthenticator(
  page: Page,
  saved: Awaited<ReturnType<typeof credentials>>,
) {
  const auth = await authenticator(page);
  for (const credential of saved)
    await auth.cdp.send('WebAuthn.addCredential', {
      authenticatorId: auth.authenticatorId,
      credential,
    });
  return auth;
}
export async function openSaved(
  page: Page,
  code: string,
  joining = false,
  expected: 'editing' | 'removed' = 'editing',
) {
  const codeEntry = page.getByLabel('Unlock code', { exact: true });
  const saved = page.getByRole('button', {
    name: joining ? /Resume device connection/ : /^Unlock Device owner/,
  });
  // Root now resumes one protected account directly; pending/multiple accounts use the chooser.
  await expect
    .poll(async () => (await codeEntry.isVisible()) || (await saved.isVisible()))
    .toBe(true);
  if (!(await codeEntry.isVisible())) await saved.click();
  await expect(codeEntry).toBeVisible();
  if (joining) await unlock(page, code);
  else {
    await page.getByLabel('Unlock code', { exact: true }).fill(code);
    await page.getByRole('button', { name: 'Confirm code and unlock with passkey' }).click();
  }
  // Native withdrawal can finish before the first Window editor is published. An expected
  // removal must wait for that refusal, rather than requiring a transient active editor.
  if (expected === 'removed')
    await expect(
      page.getByText('This device was removed from the account.', { exact: false }),
    ).toBeVisible({ timeout: 15000 });
  else await expect(page.locator('.shell')).toBeVisible({ timeout: 15000 });
}
export async function add(page: Page, text: string) {
  const compose = page.locator(
    '.day-panel[data-active="true"] .collection[data-section="done"] .compose-field',
  );
  await compose.fill(text);
  await compose.press('Enter');
  await expect(page.locator('.shell')).toContainText(text);
}
/** Phase 571: the fault and the observer run in the page's Workers, where the native owner and its
 * storage run. Before, the fault patched the page, which the installation does not run in, so it
 * never fired (TEST-HISTORY-SPEC-FAULT). With `armed`, the next transaction that adds an update to
 * `content` and then a `heads` record aborts. That is an installation's own transaction, or an
 * ordinary receipt's, which each use rules out by blocking that device's ordinary reads or by
 * leaving nothing new on the service for it to receive. Such
 * transactions that commit are reported too, through the Worker's console, so that what the test
 * learns survives the Worker closing. */
function storageProbe(armed: boolean) {
  const state = { armed, aborted: false };
  (self as unknown as { historyProbe: typeof state }).historyProbe = state;
  const seen = new WeakMap<IDBTransaction, { content: boolean; heads: boolean }>();
  const add = IDBObjectStore.prototype.add;
  IDBObjectStore.prototype.add = function (value, key) {
    const tx = this.transaction;
    if (tx.mode === 'readwrite') {
      let s = seen.get(tx);
      if (!s) {
        const own = { content: false, heads: false };
        s = own;
        seen.set(tx, own);
        tx.addEventListener('complete', () => {
          if (own.content && own.heads) console.log('history-probe:committed');
        });
      }
      if (this.name === 'content' && (value as { kind?: unknown })?.kind === 'update')
        s.content = true;
      if (this.name === 'heads' && s.content && state.armed && !state.aborted) {
        state.aborted = true;
        console.log('history-probe:aborted');
        tx.abort();
        throw new DOMException('Interrupted history installation', 'AbortError');
      }
      if (this.name === 'heads') s.heads = true;
    }
    return add.call(this, value, key);
  };
}
/** Every Worker the page has now or starts later carries the probe. Once `arm` is called, the
 * probes abort as above until one has; Workers started after that only observe. */
export function watchStorage(p: Page) {
  const seen = { armed: false, aborted: 0, committed: 0 };
  const attach = (w: import('@playwright/test').Worker) => {
    w.on('console', (m) => {
      if (m.text() === 'history-probe:aborted') seen.aborted++;
      if (m.text() === 'history-probe:committed') seen.committed++;
    });
    void w.evaluate(storageProbe, seen.armed && !seen.aborted).catch(() => {});
  };
  p.workers().forEach(attach);
  p.on('worker', attach);
  return {
    seen,
    arm: async () => {
      seen.armed = true;
      await Promise.all(
        p.workers().map((w) =>
          w
            .evaluate(() => {
              (self as unknown as { historyProbe: { armed: boolean } }).historyProbe.armed = true;
            })
            .catch(() => {}),
        ),
      );
    },
    stop: () => p.off('worker', attach),
  };
}

/** Phase 571, after investigation 571j: a submit reply that came back says only that some upload
 * was accepted. After an account opens, the app first sends small automatic changes (the device's
 * name, the owner's actor record, today's day structure), so the first such reply is usually one
 * of those, and writing typed meanwhile can still be queued behind it. To know where a text went,
 * this probe sees each plaintext a page Worker encrypts and, when it holds one of `texts`, reports
 * the first 32 bytes of that ciphertext through the Worker's console. A decision row on the service
 * whose stored envelope contains those bytes is that text's upload. Test code only. */
function sealProbe(texts: readonly string[]) {
  const targets = texts.map((t) => new TextEncoder().encode(t));
  const contains = (hay: Uint8Array, needle: Uint8Array) => {
    outer: for (let i = 0; i + needle.length <= hay.length; i++) {
      for (let j = 0; j < needle.length; j++) if (hay[i + j] !== needle[j]) continue outer;
      return true;
    }
    return false;
  };
  const encrypt = SubtleCrypto.prototype.encrypt;
  SubtleCrypto.prototype.encrypt = async function (
    this: SubtleCrypto,
    algorithm: Parameters<SubtleCrypto['encrypt']>[0],
    key: CryptoKey,
    data: BufferSource,
  ) {
    const bytes =
      data instanceof ArrayBuffer
        ? new Uint8Array(data)
        : new Uint8Array(data.buffer, data.byteOffset, data.byteLength);
    const hits = targets.flatMap((t, i) => (contains(bytes, t) ? [i] : []));
    const out = await encrypt.call(this, algorithm, key, data);
    if (hits.length) {
      const head = Array.from(new Uint8Array(out).slice(0, 32), (b) =>
        b.toString(16).padStart(2, '0'),
      ).join('');
      for (const i of hits) console.log('seal-probe:' + i + ':' + head);
    }
    return out;
  } as SubtleCrypto['encrypt'];
}
/** Every Worker the page has now or starts later carries the seal probe for `texts`. */
export function watchSeals(p: Page, texts: readonly string[]) {
  const seen = new Map<string, Set<string>>(texts.map((t) => [t, new Set()]));
  const attach = (w: Worker) => {
    w.on('console', (m) => {
      const [tag, index, head] = m.text().split(':');
      if (tag === 'seal-probe' && texts[Number(index)] !== undefined)
        seen.get(texts[Number(index)]!)!.add(head!);
    });
    void w.evaluate(sealProbe, texts).catch(() => {});
  };
  p.workers().forEach(attach);
  p.on('worker', attach);
  return {
    /** Ciphertext heads seen for `text`: its uploads, and any local encryption of the same bytes. */
    seals: (text: string) => [...(seen.get(text) ?? [])],
    stop: () => p.off('worker', attach),
  };
}
type Seals = { seals(text: string): string[] };
/** The service's decision rows (both ledgers) whose stored envelope carries one of `text`'s seals.
 * A pruned row no longer holds its envelope, so ask before pruning. */
export function decisionsCarrying(dbPath: string, watches: readonly Seals[], text: string) {
  const heads = watches.flatMap((w) => w.seals(text)).map((h) => Buffer.from(h, 'hex'));
  const db = new DatabaseSync(dbPath, { readOnly: true });
  try {
    const rows = [
      ...db.prepare('SELECT position, kind, submission FROM delivery_decisions').all(),
      ...db.prepare('SELECT position, kind, submission FROM publisher_decisions').all(),
    ] as { position: number; kind: string; submission: Uint8Array }[];
    return rows.flatMap((r) => {
      const bytes = Buffer.from(r.submission);
      if (!heads.some((h) => bytes.includes(h))) return [];
      const e = decodeNetworkEnvelope(decodeSubmission(new Uint8Array(bytes)).envelope);
      return [{ credential: e.credential_id, position: r.position, kind: r.kind }];
    });
  } finally {
    db.close();
  }
}
/** Waits, at most 20 s, until the service holds an accepted decision carrying `text`, and returns
 * its stream and position. A reply alone is not evidence of which upload it answered. */
export async function acceptedText(dbPath: string, watches: readonly Seals[], text: string) {
  let found: ReturnType<typeof decisionsCarrying> = [];
  await expect
    .poll(
      () => {
        found = decisionsCarrying(dbPath, watches, text).filter((d) => d.kind === 'accepted');
        return found.length;
      },
      { timeout: 20000, message: `no accepted decision carries "${text}"` },
    )
    .toBeGreaterThan(0);
  return found[0]!;
}
/** The stored history snapshots' signed cuts, by sequence. */
export function snapshotCuts(dbPath: string) {
  const db = new DatabaseSync(dbPath, { readOnly: true });
  try {
    return (
      db
        .prepare('SELECT sequence, checkpoint FROM history_checkpoint_records ORDER BY sequence')
        .all() as { sequence: number; checkpoint: string }[]
    ).map((r) => ({
      sequence: r.sequence,
      heads: JSON.parse(r.checkpoint).heads as { credentialId: string; position: number }[],
    }));
  } finally {
    db.close();
  }
}
/** Asserts the accepted upload `at` lies at or below snapshot `sequence`'s signed cut. */
export function underCut(
  dbPath: string,
  sequence: number,
  at: { credential: string; position: number },
  what: string,
) {
  const cut = snapshotCuts(dbPath).find((c) => c.sequence === sequence);
  expect(cut, `snapshot ${sequence} is stored`).toBeTruthy();
  const head = cut!.heads.find((h) => h.credentialId === at.credential);
  expect(
    head?.position ?? 0,
    `"${what}" (position ${at.position}) under snapshot ${sequence}'s cut`,
  ).toBeGreaterThanOrEqual(at.position);
}
/** Asserts no decision row carries `text`, and that the device did encrypt it, so the check is not
 * passing only because the probe missed it. */
export function unsentText(dbPath: string, watches: readonly Seals[], text: string) {
  expect(
    watches.flatMap((w) => w.seals(text)).length,
    `"${text}" was encrypted on its device`,
  ).toBeGreaterThan(0);
  expect(decisionsCarrying(dbPath, watches, text), `no decision row carries "${text}"`).toEqual([]);
}
