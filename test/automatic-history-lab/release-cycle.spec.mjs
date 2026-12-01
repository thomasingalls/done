import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { cpSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';
import { chromium, expect, test } from '@playwright/test';
import { openFixture } from '../history-create-lab/open';

const origin = 'http://localhost:54611';
const docker = (...args) => execFileSync('docker', args, { encoding: 'utf8' }).trim();
// The subprocess returns counts only. No account data or service logging leaves the container.
function ledger(id) {
  const script = `
    import { DatabaseSync } from 'node:sqlite';
    const db = new DatabaseSync('/tmp/rc-account/account.sqlite', { readOnly: true });
    const cuts = [['delivery_decisions',80],['publisher_decisions',9]];
    const counts = cuts.map(([table,cut]) => db.prepare(
      "SELECT count(*) AS accepted, count(*) FILTER(WHERE substr(submission,1,1)=X'7B' AND position<=?) AS retiredInside," +
      " count(*) FILTER(WHERE substr(submission,1,1)=X'7B' AND position>?) AS retiredOutside FROM "+table+" WHERE kind='accepted'"
    ).get(cut,cut));
    const original = JSON.parse(Buffer.from(db.prepare('SELECT response FROM delivery_decisions WHERE position=1').get().response).toString())[4];
    const joined = db.prepare('SELECT DISTINCT credential_id FROM publisher_decisions').all();
    if (joined.length !== 1 || joined[0].credential_id === original) throw Error('Expected two distinct fixture publishers');
    const role = id => id === original ? 'A' : id === joined[0].credential_id ? 'B' : null;
    const snapshots = db.prepare('SELECT sequence,checkpoint,admission FROM history_checkpoint_records ORDER BY sequence').all()
      .map(row => ({
        sequence:row.sequence,
        producer:role(JSON.parse(row.checkpoint).manifest.producer),
        verifier:row.admission ? role(JSON.parse(row.admission).admittingCredential) : null,
      }));
    console.log(JSON.stringify({counts,snapshots}));db.close();
  `;
  return JSON.parse(
    docker('exec', id, 'node', '--no-warnings', '--input-type=module', '-e', script),
  );
}

test('the packaged automatic owner creates, independently verifies and prunes from the near-due fixture', async () => {
  const image = process.env.RC_IMAGE;
  assert.match(image ?? '', /^sha256:[0-9a-f]{64}$/);
  const seed = resolve(process.env.LAB_SNAPSHOT);
  const result = resolve(process.env.LAB_OUT);
  const root = mkdtempSync(join(tmpdir(), 'done-auto-release-'));
  const contexts = [],
    editors = [],
    actions = [];
  const missed = { request: 0, reply: {} };
  const started = Date.now();
  const elapsed = () => Math.round((Date.now() - started) / 1000);
  let container;
  try {
    container = docker(
      'run',
      '--rm',
      '--detach',
      '--user',
      process.getuid() + ':' + process.getgid(),
      '--publish',
      '127.0.0.1:54611:54611',
      '--mount',
      'type=bind,src=' + join(seed, 'service') + ',dst=/seed,readonly',
      '--mount',
      'type=bind,src=' +
        resolve('test/automatic-history-lab/release-service.mjs') +
        ',dst=/probe.mjs,readonly',
      '--entrypoint',
      'node',
      image,
      '/probe.mjs',
    );
    await expect
      .poll(async () => {
        try {
          return (await fetch(origin + '/readyz')).status;
        } catch {
          return 0;
        }
      })
      .toBe(200);
    const before = ledger(container);
    assert.equal(before.snapshots.length, 1);
    const first = before.snapshots[0];
    assert.equal(first.sequence, 1);
    assert.deepEqual([first.producer, first.verifier].sort(), ['A', 'B']);
    assert.deepEqual(
      before.counts.map((r) => [r.accepted, r.retiredInside, r.retiredOutside]),
      [
        [1000, 0, 0],
        [101, 0, 0],
      ],
    );
    for (const role of ['A', 'B']) {
      const profile = join(root, role);
      cpSync(join(seed, role), profile, { recursive: true });
      const ctx = await chromium.launchPersistentContext(profile, {
        baseURL: origin,
        headless: true,
      });
      contexts.push(ctx);
      ctx.on('response', async (response) => {
        if (new URL(response.url()).pathname !== '/account/history/v1/checkpoint') return;
        let action;
        try {
          action = response.request().postDataJSON()?.action;
        } catch {
          // A protocol observer may not have a usable request body. Retain the count only.
        }
        if (!action) {
          missed.request++;
          return;
        }
        if (!['publish', 'admit', 'prune-step', 'prune'].includes(action)) return;
        const record = { role, action, status: response.status(), elapsedSeconds: elapsed() };
        actions.push(record);
        try {
          const { page } = await response.json();
          record.sequence = page?.catalog.sequence;
          if (action === 'prune-step') record.remaining = page?.remaining;
        } catch {
          // Publication and admission also have independent durable witnesses. Confirmation
          // always requires an observed zero in a complete response for the matching sequence.
          missed.reply[action] = (missed.reply[action] ?? 0) + 1;
        }
        console.log('History', record);
      });
      const page = await openFixture(ctx, seed, role);
      const entry = await page.locator('script[type="module"][src]').first().getAttribute('src');
      assert.match(entry, /\/assets\/.+\.js$/);
      assert.equal((await ctx.request.get(new URL(entry, origin).href)).status(), 200);
      editors.push(page);
    }
    const field = (page) =>
      page.locator(
        '.day-panel[data-active="true"] .collection[data-section="done"] textarea.compose-field',
      );
    const card = async (page, text) => {
      const compose = field(page);
      await compose.fill(text);
      await compose.press('Enter');
    };
    const marker = 'Synthetic release cycle proof';
    await card(editors[0], marker);
    await expect(editors[1].locator('.day-panel[data-active="true"] .card-list')).toContainText(
      [marker],
      { timeout: 120000 },
    );
    let cards = 1;
    const confirmed = () =>
      actions.some(
        (a) =>
          a.action === 'prune-step' && a.status === 200 && a.remaining === 0 && a.sequence === 2,
      );
    // Continue ordinary editing. These inputs also supply the normal sync wakes between both peers.
    while (!confirmed() && elapsed() < 630) {
      await card(editors[cards % 2], 'Release card ' + cards);
      cards++;
      if (cards % 20 === 0) console.log('Elapsed seconds and entered cards', elapsed(), cards);
      await delay(cards <= 45 ? 1250 : 5000);
    }
    const after = ledger(container);
    writeFileSync(
      result,
      JSON.stringify({ image, cards, elapsedSeconds: elapsed(), before, after, actions, missed }, null, 2) +
        '\n',
    );
    expect(confirmed()).toBe(true);
    const publish = actions.find((a) => a.action === 'publish' && a.status === 200);
    const admit = actions.find((a) => a.action === 'admit' && a.status === 200);
    expect(publish).toBeDefined();
    expect(admit).toBeDefined();
    expect(publish.role).not.toBe(admit.role);
    expect(actions.some((a) => a.action === 'prune')).toBe(false);
    expect(after.snapshots).toEqual([
      first,
      { sequence: 2, producer: publish.role, verifier: admit.role },
    ]);
    expect(after.counts.map((r) => [r.retiredInside, r.retiredOutside])).toEqual([
      [80, 0],
      [9, 0],
    ]);
  } finally {
    try {
      await Promise.all(contexts.map((ctx) => ctx.close()));
    } finally {
      try {
        if (container) docker('stop', '-t', '5', container);
      } finally {
        rmSync(root, { recursive: true, force: true });
      }
    }
  }
});
