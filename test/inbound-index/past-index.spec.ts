/** Genuine accepted rows. The separately built receiver only reports, from its real Worker, each
 * complete ledger check and each continuation (phase 567: no history size gates the index). */
import { test, expect, type BrowserContext, type Page } from '@playwright/test';
import { join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import {
  readFileSync,
  writeFileSync,
  appendFileSync,
  existsSync,
  readdirSync,
  realpathSync,
  mkdtempSync,
  cpSync,
  rmSync,
} from 'node:fs';
import { createHash } from 'node:crypto';
import { tmpdir } from 'node:os';
import {
  cloneSeed,
  paths,
  launch,
  driver,
  closeDriver,
  initialMaster,
  origin,
  type Seed,
} from '../inbound-continuation/fixture';
import { service } from '../inbound-continuation/server.mjs';
import { acceptedRows, observer, slot, exportWriting, lock } from '../inbound-native/fixtures';
import { restoreAuthenticator, openSaved } from '../packaged-account/devices';
import { MAX_JOURNAL_UPDATE } from '../../src/crdt/custody';
import { MAX_PENDING_BYTES } from '../../src/crdt/admissionQueue';
import { decodeSubmission } from '../../account-protocol/submission';
import { decodeNetworkEnvelope } from '../../account-protocol/envelope';
const normalized = (entries: { path: string; content: string }[]) =>
  [...entries].sort((a, b) => a.path.localeCompare(b.path));
const PREPARE_WIRE_BYTES = 1024 * 1024;
function verifiedIndexBuild(build: string) {
  const identity = JSON.parse(readFileSync(join(build, 'index-ceiling-identity.json'), 'utf8'));
  if (
    identity.inverseByteExact !== true ||
    identity.observe !== true ||
    identity.ceiling !== 'none' ||
    ![null, 1024 * 1024].includes(identity.control)
  )
    throw Error('Expected the independently verified index fixture identity');
  if (identity.servedDirectory !== realpathSync(build))
    throw Error('Index build record belongs to another served directory');
  const files = (directory: string, prefix = ''): string[] =>
    readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
      const path = prefix + entry.name;
      if (entry.isSymbolicLink()) throw Error('Index fixture assets must not be symlinks');
      if (entry.isDirectory()) return files(join(directory, entry.name), path + '/');
      if (!entry.isFile()) throw Error('Expected a regular index fixture asset');
      return path === 'index-ceiling-identity.json' ? [] : [path];
    });
  const assets = files(build)
    .sort()
    .map((path) => {
      const bytes = readFileSync(join(build, path));
      return [path, createHash('sha256').update(bytes).digest('hex'), bytes.length];
    });
  const digest = createHash('sha256').update(JSON.stringify(assets)).digest('hex');
  if (identity.assetDigest !== digest || identity.assetCount !== assets.length)
    throw Error('Index build record does not match the served asset bytes');
  return identity.control as number | null;
}
const INDEX_CONTROL = verifiedIndexBuild(paths().build);
/** Where the phase 440 test-only Worker ceiling refused: past it, the receiver now stays indexed. */
const OLD_TEST_CEILING = 1024 * 1024;
test('index build record rejects a different directory and stale or extra assets', () => {
  const directory = mkdtempSync(join(tmpdir(), 'done-index-build-record-')),
    copy = join(directory, 'copy');
  try {
    cpSync(paths().build, copy, { recursive: true });
    expect(() => verifiedIndexBuild(copy)).toThrow('another served directory');
    const record = join(copy, 'index-ceiling-identity.json'),
      identity = JSON.parse(readFileSync(record, 'utf8'));
    identity.servedDirectory = realpathSync(copy);
    writeFileSync(record, JSON.stringify(identity));
    expect(verifiedIndexBuild(copy)).toBe(INDEX_CONTROL);
    const entry = join(copy, 'test/inbound-continuation/driver.html'),
      original = readFileSync(entry);
    writeFileSync(entry, 'stale build asset');
    expect(() => verifiedIndexBuild(copy)).toThrow('does not match the served asset bytes');
    writeFileSync(entry, original);
    expect(verifiedIndexBuild(copy)).toBe(INDEX_CONTROL);
    writeFileSync(join(copy, 'unexpected.js'), 'extra build asset');
    expect(() => verifiedIndexBuild(copy)).toThrow('does not match the served asset bytes');
  } finally {
    rmSync(directory, { recursive: true, force: true });
  }
});
function wires(directory: string, publisher: string) {
  const db = new DatabaseSync(join(directory, 'account.sqlite'), { readOnly: true });
  try {
    return db
      .prepare(
        "SELECT submission FROM delivery_decisions WHERE kind='accepted' UNION ALL SELECT submission FROM publisher_decisions WHERE kind='accepted'",
      )
      .all()
      .flatMap((row) => {
        const submission = decodeSubmission(new Uint8Array(row['submission'] as Uint8Array));
        try {
          const envelope = decodeNetworkEnvelope(submission.envelope);
          return envelope.credential_id === publisher
            ? [{ position: envelope.seq, wireBytes: submission.envelope.length }]
            : [];
        } finally {
          submission.envelope.fill(0);
          submission.signature.fill(0);
        }
      })
      .sort((a, b) => a.position - b.position);
  } finally {
    db.close();
  }
}
test('prepare independently accepted oversized backlog', async ({
  browserName: _browserName,
}, info) => {
  test.setTimeout(900000); // Existing bounded fixture-preparation recipe ceiling, not the native gate.
  const { root, build } = paths(),
    directory = join(root, 'grown'),
    { seed, baseline } = cloneSeed(directory);
  const backend = await service(join(directory, 'service'), build),
    contexts: BrowserContext[] = [],
    progress: unknown[] = [];
  try {
    const pages: Page[] = [];
    for (const actor of seed.actors) {
      const context = await launch(join(directory, actor.role));
      contexts.push(context);
      const page = context.pages()[0]!;
      pages.push(page);
      await driver(page, actor);
    }
    await pages[0]!.evaluate((text) => globalThis.nativeContinuation.replace(text), initialMaster);
    await pages[0]!.evaluate(() => globalThis.nativeContinuation.flushChecked());
    for (const page of pages)
      await expect
        .poll(() => page.evaluate(() => globalThis.nativeContinuation.read()), { timeout: 30000 })
        .toBe(initialMaster);
    await closeDriver(pages[0]!);
    await contexts[0]!.close();
    const prior = acceptedRows(join(directory, 'service'));
    let master = initialMaster,
      publisher = '',
      version = 0,
      bytes = 0;
    const burst = 64;
    // Valid multibyte text exercises the BYTE ceiling without activating forced paste
    // slicing. The existing planner, journal, pending and protocol limits remain unchanged.
    const filler = '界'.repeat(900);
    expect(filler.length + 64).toBeLessThanOrEqual(1000);
    expect(8 * MAX_JOURNAL_UPDATE).toBeLessThan(MAX_PENDING_BYTES);
    while (bytes <= PREPARE_WIRE_BYTES) {
      for (let n = 0; n < burst; n++) {
        master = `A:\nB:${++version}:${filler}\nC:\n`;
        expect(
          await pages[1]!.evaluate(
            (text) => globalThis.nativeContinuation.replaceSettled(text),
            master,
          ),
        ).toBe(master);
        if ((n + 1) % 8 === 0)
          await pages[1]!.evaluate(() => globalThis.nativeContinuation.flushChecked());
      }
      await pages[1]!.evaluate(() => globalThis.nativeContinuation.flushChecked());
      let witnessed: string;
      for (;;) {
        for (const page of pages.slice(1))
          await page.evaluate(() => globalThis.nativeContinuation.syncHealth());
        witnessed = await pages[2]!.evaluate(() => globalThis.nativeContinuation.read());
        if (witnessed === master) break;
        await new Promise((resolve) => setTimeout(resolve, 500));
      }
      expect(witnessed).toBe(master);
      const added = acceptedRows(join(directory, 'service')).filter(
        (row) => !prior.some((old) => old.key === row.key),
      );
      const publishers = [...new Set(added.map((row) => row.publisher))];
      expect(publishers).toHaveLength(1);
      publisher = publishers[0]!;
      const wire = wires(join(directory, 'service'), publisher);
      bytes = wire.reduce((sum, row) => sum + row.wireBytes, 0);
      const row = {
        version,
        acceptedPositions: wire.length,
        wireBytes: bytes,
        lastPosition: wire.at(-1)!.position,
      };
      progress.push(row);
      writeFileSync(join(directory, 'growth.json'), JSON.stringify(progress, null, 2) + '\n');
      if (version % 512 === 0 && bytes <= PREPARE_WIRE_BYTES) {
        // Observe cached session ports only: status polling must not enqueue a foreground
        // storage job and priority-interrupt the very preparation this pause is waiting for.
        const began = Date.now();
        for (;;) {
          await pages[1]!.evaluate(() => globalThis.nativeContinuation.syncHealth());
          const status = await pages[1]!.evaluate(() => globalThis.nativeContinuation.status());
          if (status.send.phase === 'idle') break;
          await new Promise((resolve) => setTimeout(resolve, 500));
        }
        await closeDriver(pages[1]!);
        await pages[1]!.evaluate(
          ({ code, joined }) => globalThis.nativeContinuation.open(code, joined),
          seed.actors[1]!,
        );
        // Ordinary offline state stops idle network work; no scheduler/maintenance guard
        // is changed. This is fictional fixture preparation, not a maintenance gate.
        await contexts[1]!.setOffline(true);
        const statuses: unknown[] = [];
        for (;;) {
          await pages[1]!.evaluate(() => globalThis.nativeContinuation.syncHealth());
          const status = await pages[1]!.evaluate(() =>
            globalThis.nativeContinuation.localHistory(),
          );
          if (!status) throw Error('Expected release-profile local maintenance');
          statuses.push(status);
          writeFileSync(
            join(directory, `maintenance-${version}.json`),
            JSON.stringify({ version, elapsedMs: Date.now() - began, statuses }, null, 2) + '\n',
          );
          if (status.phase === 'halted' || status.phase === 'closed')
            throw Error('Native local maintenance ' + status.phase + ':' + status.reason);
          // Capacity is an expected safe park, not a prerequisite for admitting more
          // writing. Preserve its status and require the same exact active workspace.
          if (status.reason === 'capacity') break;
          if (status.progress?.stage === 'complete' && status.phase !== 'running') break;
          await new Promise((resolve) => setTimeout(resolve, 500));
        }
        expect(await pages[1]!.evaluate(() => globalThis.nativeContinuation.read())).toBe(master);
        await contexts[1]!.setOffline(false);
      }
    }
    expect(wires(join(directory, 'service'), publisher).length).toBeGreaterThan(8);
    const expected = normalized(
      baseline.map((row) => (row.path === 'master.md' ? { ...row, content: master } : row)),
    );
    for (const page of pages.slice(1))
      expect(
        normalized(await page.evaluate(() => globalThis.nativeContinuation.entries())),
      ).toEqual(expected);
    for (const page of pages.slice(1)) await closeDriver(page);
    for (const context of contexts.slice(1)) await context.close();
    contexts.length = 0;
    writeFileSync(
      join(directory, 'prepared.json'),
      JSON.stringify(
        {
          seed,
          expected,
          master,
          publisher,
          wire: wires(join(directory, 'service'), publisher).filter(
            (row) =>
              row.position >
              Math.max(
                0,
                ...prior.filter((old) => old.publisher === publisher).map((old) => old.position),
              ),
          ),
          progress,
        },
        null,
        2,
      ) + '\n',
    );
    await info.attach('actual-accepted-growth', {
      body: JSON.stringify(progress),
      contentType: 'application/json',
    });
  } finally {
    for (const context of contexts) await context.close();
    await backend.close();
  }
});
test('past the old test ceiling the receiver stays on the incremental path and continues exact native writing and ordinary cold', async ({
  browserName: _browserName,
}, info) => {
  // Restates "actual byte-ceiling fallback continues exact native writing and ordinary cold"
  // (phases 440 and 441), which built the receiver with a 1 MiB test index ceiling and required
  // the index to drop. Since phase 567 nothing drops it for size: catching up the same backlog
  // past 1 MiB, every ledger change after the opening check must continue incrementally.
  const { root, build } = paths(),
    directory = join(root, 'grown'),
    prepared = JSON.parse(readFileSync(join(directory, 'prepared.json'), 'utf8')) as {
      seed: Seed;
      expected: { path: string; content: string }[];
      master: string;
      publisher: string;
      wire: { position: number; wireBytes: number }[];
    };
  const output = join(directory, 'index-events.jsonl');
  if (existsSync(output)) throw Error('Preserve the previous index attempt');
  const backend = await service(join(directory, 'service'), build),
    contexts: BrowserContext[] = [],
    events: Record<string, any>[] = [],
    evidence: Record<string, unknown> = { control: INDEX_CONTROL };
  let ordinal = 0n;
  try {
    const context = await launch(join(directory, 'A'));
    contexts.push(context);
    const page = context.pages()[0]!;
    page.on('console', (message) => {
      const text = message.text(),
        prefix = 'native-index-observation:';
      if (!text.startsWith(prefix)) return;
      const event = { ...JSON.parse(text.slice(prefix.length)), ordinal: String(++ordinal) };
      events.push(event);
      appendFileSync(output, JSON.stringify(event) + '\n');
    });
    await driver(page, prepared.seed.actors[0]!);
    await expect
      .poll(() => page.evaluate(() => globalThis.nativeContinuation.read()), { timeout: 120000 })
      .toBe(prepared.master);
    const caughtUp = events.slice();
    const opened = caughtUp.find((e) => e['site'] === 'full-verified' && e['audit'] === false);
    expect(opened, 'the opening complete check').toBeTruthy();
    expect(opened!['counterV']).toBe(2);
    expect(opened!['indexed']).toBe(true);
    const after = caughtUp.filter((e) => BigInt(e['ordinal']) > BigInt(opened!['ordinal']));
    const extended = after.filter((e) => e['site'] === 'extended');
    expect(extended.length, 'continuations while catching up').toBeGreaterThan(0);
    expect(extended.filter((e) => e['indexed'] !== true)).toEqual([]);
    const past = extended.find((e) => e['physicalBytes'] > OLD_TEST_CEILING);
    expect(past, 'a continuation past the old 1 MiB test ceiling').toBeTruthy();
    expect(
      after.filter((e) => e['site'] === 'full-verified' && e['audit'] === false),
      'complete checks while catching up after the opening one',
    ).toEqual([]);
    // A background audit is a complete check that never builds indexes; any other is indexed.
    expect(
      events.filter(
        (e) => e['site'] === 'full-verified' && e['audit'] === false && e['indexed'] !== true,
      ),
    ).toEqual([]);
    expect(normalized(await page.evaluate(() => globalThis.nativeContinuation.entries()))).toEqual(
      prepared.expected,
    );
    const before = prepared.master,
      local = before + 'LOCAL INDEX UNDO';
    await page.evaluate((text) => globalThis.nativeContinuation.replaceSettled(text), local);
    await page.evaluate(() => globalThis.nativeContinuation.undoSettled());
    await expect.poll(() => page.evaluate(() => globalThis.nativeContinuation.read())).toBe(before);
    const identity = await slot(page, false);
    await closeDriver(page);
    await page.evaluate(await observer());
    const native = await page.evaluate(
      ({ slotId, code }) =>
        Reflect.get(globalThis, 'nativeReceiptObserver').inspectNativeReceipts(slotId, code, false),
      { slotId: identity.slotId, code: prepared.seed.actors[0]!.code },
    );
    expect(native.readOnlyUnchanged).toBe(true);
    expect(native.floor).toBe(1);
    const positions = native.receipts
      .filter((r: { publisher: string }) => r.publisher === prepared.publisher)
      .flatMap((r: { position: number; count: number }) =>
        Array.from({ length: r.count }, (_, i) => r.position + i),
      );
    // Initial positions may be covered by the genuine seed's installed checkpoint. Every grown
    // position is still required and compared with independent accepted decisions.
    const first = prepared.wire[0]!.position;
    expect(positions.filter((p: number) => p >= first)).toEqual(
      prepared.wire.map((r) => r.position),
    );
    const crossing = [...native.receipts]
      .reverse()
      .find((r: { seq: number }) => r.seq <= past!['nativeSeq']);
    expect(crossing).toBeTruthy();
    evidence['firstContinuationPastOldTestCeiling'] = { continuation: past, receipt: crossing };
    evidence['opening'] = opened;
    evidence['continuations'] = extended.length;
    evidence['native'] = native;
    evidence['ordinaryUndoExact'] = true;
    await page.evaluate(async () => {
      await navigator.serviceWorker.register('/sw.js');
      await navigator.serviceWorker.ready;
    });
    await context.close();
    contexts.length = 0;
    const cold = await launch(join(directory, 'A'));
    contexts.push(cold);
    const reopen = cold.pages()[0]!;
    await restoreAuthenticator(reopen, prepared.seed.actors[0]!.credentials);
    await cold.setOffline(true);
    await reopen.goto(origin + '/');
    await openSaved(reopen, prepared.seed.actors[0]!.code, false);
    expect(normalized(await exportWriting(reopen, join(directory, 'cold.zip')))).toEqual(
      prepared.expected,
    );
    await lock(reopen);
    evidence['ordinaryOfflineProcessColdExact'] = true;
  } finally {
    writeFileSync(join(directory, 'index-evidence.json'), JSON.stringify(evidence, null, 2) + '\n');
    await info.attach('actual-index', {
      body: JSON.stringify(evidence),
      contentType: 'application/json',
    });
    for (const context of contexts) await context.close();
    await backend.close();
  }
});
