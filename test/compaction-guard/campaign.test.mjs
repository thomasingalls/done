// @vitest-environment node
import { serialize } from 'node:v8';
import { join } from 'node:path';
import { expect, it } from 'vitest';
import { readFileSync, writeFileSync } from 'node:fs';
import { memberFixture } from '../local-baseline/fixtures.mjs';
import { cryptFor, identity, keys } from '../local-baseline/anchor-fixture';
import { task } from '../local-baseline/preparation-owner-fixture';
import { replayFullLocalHistory } from '../../src/crdt/localBaselineReplay';
import { captureCatalog, decodeSourceCapsule, eraseCapsule } from '../../src/crdt/sourceCapture';
import { emptySpoolWitness, counterPayload } from '../../src/crdt/contentRecord';
import { extendSpoolWitness } from '../../src/crdt/spoolRecord';
import { Y } from '../../src/crdt/yjs';
import { observe } from '../coverage-identity/planner-dry-run';
import { assess, isContent, sealedBytes } from './guard';
import { image } from './images.mjs';
import { scheduler } from './trigger';

const type = process.env.GUARD_SIZE;
const out = process.env.GUARD_DIR ?? 'test-results/guard';
if (type && !['small', 'deep', 'mixed'].includes(type)) throw Error('Unknown guard fixture');
const isEvent = (r) =>
  r.kind === 'heads' ||
  (r.kind === 'outbound' &&
    !new TextDecoder().decode(r.bytes.subarray(0, 30)).startsWith('["done/source-capture/v1"'));
function stats(rows) {
  return { rows: rows.length, bytes: rows.reduce((n, r) => n + r.nonce.length + r.ct.length, 0) };
}
const taskScope = '04'.repeat(16);
it.runIf(!!type)(
  'three product maintenance windows',
  async () => {
    const mixed = type === 'mixed',
      deep = type === 'deep';
    const promoted = mixed ? JSON.parse(readFileSync(join(out, 'promoted.json'), 'utf8')) : null;
    const member = mixed ? null : await memberFixture();
    const scope = member?.ctx.identity ?? identity('promoted-fixture');
    const crypt = cryptFor(scope, await keys());
    const storeRows = mixed
      ? promoted.records.map((r) => ({ ...r, bytes: Uint8Array.from(r.bytes) }))
      : member.rows;
    const windows = [];
    let seedSize = mixed ? promoted.sizes[0] : 0;
    try {
      if (!mixed) {
        if (deep)
          for (let pair = 0; pair < 4032; pair++) {
            await member.appendOwn();
            await member.appendPeer();
          }
        seedSize = storeRows.length;
        for (let i = 0; i < 3; i++) {
          const start = storeRows.length;
          for (let pair = 0; pair < 64; pair++) {
            await member.appendOwn();
            await member.appendPeer();
          }
          windows.push(storeRows.slice(start));
        }
      } else
        for (let i = 0; i < 3; i++)
          windows.push(storeRows.slice(promoted.sizes[i], promoted.sizes[i + 1]));
      let witness = emptySpoolWitness();
      async function extend(rows) {
        if (!mixed)
          for (const r of rows)
            if (isEvent(r)) witness = await extendSpoolWitness(witness, r.bytes, crypto.subtle);
      }
      const arms = ['guard', 'today', 'none'];
      const seeds = storeRows.slice(0, seedSize);
      async function seal(r, seq) {
        return crypt.seal(task, { v: 1, kind: r.kind, gen: 1, seq }, r.bytes);
      }
      const start = [];
      for (const r of seeds) start.push(await seal(r, r.seq));
      await extend(seeds);
      const lanes = Object.fromEntries(
        arms.map((a) => [
          a,
          { rows: start.slice(), next: (start.at(-1)?.seq ?? 0) + 1, states: new Set() },
        ]),
      );
      const clock = await scheduler(seeds.filter(isContent).map((r) => r.bytes));
      const result = [];
      try {
        for (const [i, delta] of windows.entries()) {
          const content = delta.filter(isContent);
          expect(content.length).toBe(128);
          await clock.window(content.map((r) => r.bytes));
          await extend(delta);
          const report = { round: i + 1 };
          for (const a of arms) {
            const arm = lanes[a];
            for (const r of delta) arm.rows.push(await seal(r, arm.next++));
            const before = stats(arm.rows);
            async function counter(next) {
              const c = {
                v: mixed ? 1 : 2,
                store_id: scope.storeId,
                intent: taskScope,
                active_gen: 1,
                next_seq: next,
                reserved: { 1: next - 1 },
                ...(!mixed ? { spool: { ...witness } } : {}),
                mac: new Uint8Array(32),
              };
              c.mac = await crypt.sign(task, counterPayload(scope, c));
              return c;
            }
            async function replay(rows, c, collect) {
              if (mixed) {
                const catalog = captureCatalog(rows, promoted.route);
                const originals = [];
                for (const value of catalog.values()) {
                  const cp = decodeSourceCapsule(value, promoted.route);
                  if (collect) originals.push(...cp.sources.map((s) => s.bytes.slice()));
                  eraseCapsule(cp);
                }
                const doc = new Y.Doc({ gc: false });
                try {
                  for (const r of rows.filter(isContent)) Y.applyUpdate(doc, r.bytes);
                  return { complete: true, originals, snapshot: Y.encodeStateAsUpdate(doc) };
                } finally {
                  doc.destroy();
                }
              }
              const run = () => replayFullLocalHistory({ records: rows, counter: c }, member.ctx);
              if (collect)
                return observe(
                  run,
                  rows.filter(isContent).map((r) => r.bytes),
                );
              return run();
            }
            let rule4 = null,
              protectedStates = null,
              details = null;
            if (a !== 'none') {
              const c = await counter(arm.next),
                old = await image(arm.rows, c, scope, crypt);
              try {
                const merged = await old.proposal();
                expect(merged).toBeInstanceOf(Uint8Array);
                const opened = await old.authenticate(await old.read()),
                  saved = opened.filter(isContent);
                const next = { kind: 'state', seq: arm.next, gen: 1, bytes: merged };
                let kept = [],
                  use = true;
                if (a === 'guard') {
                  const current = await replay(opened, c, true);
                  const projectedCounter = await counter(arm.next + 1);
                  const rest = opened.filter((r) => !isContent(r));
                  const plan = await assess(
                    saved,
                    next,
                    current,
                    (frames) =>
                      replay(
                        [...rest, ...frames].sort((x, y) => x.seq - y.seq),
                        projectedCounter,
                        true,
                      ),
                    deep,
                    process.env.GUARD_CAPTURES
                      ? (stage, frames, originals) => {
                          const name = join(
                            process.env.GUARD_CAPTURES,
                            'window-' + (i + 1) + '-' + stage + '.bin',
                          );
                          writeFileSync(name, serialize([[frames, originals]]), { flag: 'wx' });
                        }
                      : undefined,
                  );
                  kept = plan.kept;
                  use = plan.use;
                  rule4 = plan.rule4;
                  expect(plan.equal).toBe(true);
                  if (!deep)
                    expect(new Set(Object.values(plan.verdicts))).toEqual(new Set(['covered']));
                  const prior = kept.filter((r) => arm.states.has(r.seq));
                  protectedStates = {
                    rows: prior.length,
                    bytes: prior.reduce((n, r) => n + sealedBytes(r), 0),
                  };
                  details = { protectedRows: kept.length, verdicts: plan.verdicts };
                }
                if (use) {
                  const ids = new Set(kept.map((r) => r.seq));
                  arm.rows = arm.rows.filter((r) => !isContent(r) || ids.has(r.seq));
                  arm.states.add(arm.next);
                  arm.rows.push(await seal(next, arm.next++));
                }
              } finally {
                old.db.close();
              }
            }
            const post = await image(arm.rows, await counter(arm.next), scope, crypt);
            try {
              const at = performance.now(),
                disk = await post.read(),
                rows = await post.authenticate(disk);
              const got = await replay(rows, disk.counter, false);
              const coldMs = performance.now() - at;
              const snapshot = Buffer.from(got.snapshot).toString('base64');
              if (a === 'guard') report.snapshot = snapshot;
              else expect(snapshot).toBe(report.snapshot);
              report[a] = {
                before,
                after: stats(arm.rows),
                coldMs,
                rule4,
                protectedStates,
                details,
              };
            } finally {
              post.db.close();
            }
          }
          delete report.snapshot;
          result.push(report);
          writeFileSync(join(out, type + '.json'), JSON.stringify(result, null, 2) + '\n');
          console.log(type, 'finished window', i + 1);
        }
      } finally {
        await clock.close();
      }
    } finally {
      member?.clear();
    }
  },
  3600000,
);
