import test from 'node:test';
import assert from 'node:assert/strict';
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { build } from 'vite';
import { measureOpens } from './open-profile.mjs';
import { workerBuild } from './worker-build.mjs';
import { native } from '../account-editing/fixtures.mjs';
import { selected, args, answer } from '../account-receive/fixtures.mjs';
import { fixtureAcceptance, head, response, signBytes } from '../account-decisions/oracle.mjs';
const size = Number(process.env.ORDINARY_ROWS);
test(
  'generated ordinary Account in the dedicated Worker',
  { skip: !size, timeout: 900000 },
  async (t) => {
    const built = await build({
      configFile: false,
      logLevel: 'error',
      build: {
        write: false,
        minify: false,
        lib: {
          entry: resolve('test/ordinary-replay/bench-entry.mjs'),
          formats: ['iife'],
          name: 'Harness',
        },
      },
    });
    const f = await native(
      t,
      (Array.isArray(built) ? built[0] : built).output.find((f) => f.type === 'chunk').code,
    );
    await f.context.unroute(f.server.origin + '/');
    await f.context.route(f.server.origin + '/', (r) =>
      r.fulfill({
        contentType: 'text/html',
        headers: {
          'Content-Security-Policy':
            "default-src 'none'; script-src 'self' 'wasm-unsafe-eval'; worker-src 'self'; connect-src 'self'",
        },
        body: '<!doctype html><title>Generated ordinary worker measurement</title>',
      }),
    );
    const page = (f.page = f.context.pages()[0]);
    await f.setup(page);
    const item = await selected(f, 'worker-depth');
    await page.evaluate(async (item) => {
      const o = await Harness.openOwnedReceivingAccountWorkspace(optionsFor(item));
      await o.workspace.whenDurable();
      await o.workspace.close();
    }, args(item));
    let lastLink;
    const key = fixtureAcceptance(f, item.scope.workspaceId);
    await page.exposeFunction('answerFixture', ({ subject, previous, queryHash, wire }) => {
      const accepted = head(subject, previous, subject.epoch, key),
        proof = response({ kind: 'accepted', head: accepted, leaf: subject });
      const body = [
        'done/private-read-page/v2',
        2,
        queryHash,
        subject.position,
        subject.position,
        [[wire, Buffer.from(proof).toString('hex')]],
      ];
      lastLink = accepted.link;
      return {
        proof: [...proof],
        page: [
          ...Buffer.from(
            JSON.stringify([...body, signBytes(Buffer.from(JSON.stringify(body)), key)]),
          ),
        ],
        link: accepted.link,
      };
    });
    await page.evaluate(
      async ({ item, pairs, target }) => {
        const counts = await Harness.sizes(item.scope.principalId, item.scope.workspaceId);
        const n = Object.values(counts).reduce((s, n) => s + n, 0);
        if (target)
          return Harness.addPositions(
            item.slotId,
            item.code,
            Math.floor((target - n) / 9),
            (target - n) % 9,
          );
        return Harness.addPositions(item.slotId, item.code, pairs);
      },
      { item: args(item), pairs: 0, target: size },
    );

    const counts = await page.evaluate(
      (item) => Harness.sizes(item.scope.principalId, item.scope.workspaceId),
      args(item),
    );
    assert.equal(
      Object.values(counts).reduce((a, b) => a + b, 0),
      size,
    );
    const bundle = await workerBuild();
    for (const [path, body] of bundle.assets)
      await f.context.route(f.server.origin + path, (r) =>
        r.fulfill({ contentType: 'text/javascript', body }),
      );
    await page.addScriptTag({ url: f.server.origin + bundle.entry, type: 'module' });
    if (process.env.ORDINARY_OPENS) {
      writeFileSync(
        process.env.ORDINARY_RESULT,
        JSON.stringify({ size, arms: await measureOpens(page, args(item)) }),
      );
      return;
    }
    const warmControl = process.env.ORDINARY_WARM_CONTROL === '1';
    await page.evaluate((enabled) => {
      globalThis.ordinaryMode = enabled ? 'warm-control' : 'after';
    }, warmControl);
    const spawned = page.waitForEvent('worker');
    await page.evaluate(async (item) => {
      globalThis.ordinaryImage = await Harness.snapshot();
      const o = optionsFor(item);
      globalThis.session = await WorkerReceiveHarness.openAccountWorkerSession(o);
      globalThis.mirror = await WorkerReceiveHarness.createWindowAccountMirrorController(
        session.cohort,
        session.opening,
        session.worker,
        { identity: o.identity, deviceLabelId: session.deviceId, today: o.today },
      );
      await session.ready();
      globalThis.ordinaryImage = undefined;
    }, args(item));
    const worker = await spawned;
    const initial = await worker.evaluate(() => outbound.deliveryStatus());
    const checks = await worker.evaluate(() => measures.splice(0));
    const n = Number(process.env.ORDINARY_KEYS ?? 600);
    const timeline = [];
    const typing = page.evaluate(async (n) => {
      const delays = [],
        lateness = [],
        tickets = [],
        w = mirror.workspace,
        t = performance.now();
      for (let i = 0; i < n; i++) {
        await new Promise((r) => setTimeout(r, Math.max(0, t + i * 100 - performance.now())));
        const off = w.read().master.length,
          at = performance.now();
        lateness.push(at - t - i * 100);
        const ticket = w
          .text({ kind: 'master' })
          .input({ name: 'insert', text: 'k' }, { ranges: [{ anchor: off, head: off }], main: 0 });
        tickets.push(ticket.accepted.then(() => delays.push(performance.now() - at)));
      }
      await Promise.all(tickets);
      await w.whenDurable();
      return {
        keys: delays.length,
        maxWait: Math.max(...delays),
        maxLateness: Math.max(...lateness),
      };
    }, n);
    let typed = false;
    void typing.then(() => {
      typed = true;
    });
    const began = performance.now();
    let empty = 0;
    while (!typed || empty < 2) {
      const prepared = await worker.evaluate(async () => {
        const p = await outbound.prepareNextEnvelope();
        if (!p) return null;
        const s = await outbound.prepareSubmission(p.position);
        if (s.kind !== 'ready') throw Error('Submission ' + s.kind);
        return { n: p.position, wire: [...p.bytes] };
      });
      if (!prepared) {
        empty++;
        await new Promise((r) => setTimeout(r, 100));
        continue;
      }
      empty = 0;
      const query = await page.evaluate(async () => [...(await session.prepareRead())]);
      if (JSON.parse(Buffer.from(query).toString())[10] + 1 !== prepared.n)
        throw Error('Receive/frontier mismatch');
      const reply = answer(f, item, Buffer.from(query), prepared.wire, lastLink);
      const proof = JSON.parse(reply.bytes.toString())[5][0][1];
      const received = await page.evaluate(
        async ({ page, query }) =>
          session.receivePage(mirror, new Uint8Array(page), new Uint8Array(query)),
        { page: [...reply.bytes], query },
      );
      assert.equal(received.recorded, true);
      const decision = await worker.evaluate(
        async ({ n, proof }) => outbound.recordResponse(n, new Uint8Array(proof)),
        { n: prepared.n, proof: [...Buffer.from(proof, 'hex')] },
      );
      assert.equal(decision.kind, 'accepted');
      lastLink = reply.link;
      timeline.push({ ms: performance.now() - began, position: prepared.n });
      if (performance.now() - began > 240000) throw Error('Did not drain');
    }
    const keys = await typing;
    const final = await worker.evaluate(() => outbound.deliveryStatus());
    const appends = await worker.evaluate(() => measures);
    assert.ok(timeline.length);
    assert.equal(keys.keys, n);
    assert.ok(appends.length && appends.every((a) => Boolean(a.disabled) === warmControl));
    assert.equal(final.receivedThrough, final.acceptedThrough);
    writeFileSync(
      process.env.ORDINARY_RESULT,
      JSON.stringify({
        size,
        warmControl,
        counts,
        initial,
        checks,
        keys,
        appends,
        timeline,
        final,
      }),
    );
    await page.evaluate(() => session.close());
  },
);
