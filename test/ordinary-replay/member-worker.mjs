import assert from 'node:assert/strict';
import { writeFileSync } from 'node:fs';
import { workerBuild } from './worker-build.mjs';
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
export async function measurePeer({ page, pending, x, actors, size, sendPeer, startPosition }) {
  await page.evaluate(async () => {
    await MembershipActivation.closeEditor();
    globalThis.ordinaryImage = await MembershipActivation.ordinaryImage();
  });
  const mode = process.env.ORDINARY_WARM_CONTROL ? 'warm-control' : 'after';
  await page.evaluate((mode) => {
    globalThis.ordinaryMode = mode;
  }, mode);
  const bundle = await workerBuild();
  for (const [path, body] of bundle.assets) {
    const url = 'http://localhost:4999' + path;
    const serve = (r) => r.fulfill({ contentType: 'text/javascript', body });
    await page.route(url, serve);
    await page.context().route(url, serve);
  }
  await page.addScriptTag({ url: 'http://localhost:4999' + bundle.entry, type: 'module' });
  const target = page.waitForEvent('worker');
  await page.evaluate(
    async ({ slotId, code, pin, id }) => {
      const options = {
        slotId,
        code,
        pin,
        membershipContinuation: true,
        identity: {
          id,
          actor: { kind: 'human', name: 'Test writer', color: '#334455' },
          device: { id: 'native-membership-probe', name: 'Native probe' },
        },
        assertPasskey: async (r) => {
          const a = await fixturePasskey([...r.challenge]);
          return {
            credentialId: a.credentialId,
            authenticatorData: new Uint8Array(a.authenticatorData),
            clientDataJSON: new Uint8Array(a.clientDataJSON),
            signature: new Uint8Array(a.signature),
          };
        },
      };
      globalThis.session = await WorkerReceiveHarness.openAccountWorkerSession(options, true);
      globalThis.mirror = await WorkerReceiveHarness.createWindowAccountMirrorController(
        session.cohort,
        session.opening,
        session.worker,
        { identity: options.identity, deviceLabelId: session.deviceId },
      );
      await session.ready();
      globalThis.ordinaryImage = undefined;
    },
    { slotId: pending.slotId, code: pending.code, pin: x.authority.pin, id: x.context.principalId },
  );
  const worker = await target;
  const checks = await worker.evaluate(() => {
    globalThis.validationTimes = [];
    return measures.splice(0);
  });
  const n = Number(process.env.ORDINARY_KEYS ?? 600),
    peerCount = Math.max(1, Math.floor(n / 20));
  const start = performance.now(),
    elapsed = () => performance.now() - start;
  const typing = page.evaluate(async (n) => {
    const times = [],
      late = [],
      tickets = [],
      ws = mirror.workspace,
      t = performance.now();
    for (let i = 0; i < n; i++) {
      await new Promise((r) => setTimeout(r, Math.max(0, t + i * 100 - performance.now())));
      const at = performance.now(),
        off = ws.read().master.length;
      late.push(at - t - i * 100);
      tickets.push(
        ws
          .text({ kind: 'master' })
          .input({ name: 'insert', text: 'k' }, { ranges: [{ anchor: off, head: off }], main: 0 })
          .accepted.then(() => times.push(performance.now() - at)),
      );
    }
    await Promise.all(tickets);
    await ws.whenDurable();
    return { count: times.length, maxWait: Math.max(...times), maxLateness: Math.max(...late) };
  }, n);
  const sent = [],
    offered = [],
    received = [];
  const publish = (async () => {
    for (let i = 0; i < peerCount; i++) {
      await sleep(Math.max(0, 100 + i * 2000 - elapsed()));
      await sendPeer();
      offered.push(elapsed());
    }
  })();
  let typingDone = false;
  void typing.then(() => {
    typingDone = true;
  });
  let empty = 0;
  try {
    while (!typingDone || empty < 2 || received.length < peerCount) {
      assert.ok(elapsed() < 240000, 'Lanes failed to drain');
      const p = await worker.evaluate(async () => {
        const envelope = await outbound.prepareNextEnvelope();
        if (!envelope) return null;
        const result = await outbound.prepareSubmission(envelope.position);
        if (result.kind !== 'ready') throw Error(result.kind);
        return { position: envelope.position, bytes: [...result.bytes] };
      });
      if (p) {
        empty = 0;
        const decision = await x.authority.owner.decideSubmission(x.f.core, {
          workspaceId: x.workspace,
          bytes: new Uint8Array(p.bytes),
        });
        assert.equal(decision.kind, 'decision');
        const result = await worker.evaluate(
          async (p) => outbound.recordResponse(p.position, new Uint8Array(p.proof)),
          { position: p.position, proof: [...decision.bytes] },
        );
        assert.equal(result.kind, 'accepted');
        sent.push(elapsed());
      } else empty++;
      if (received.length < offered.length) {
        const r = await page.evaluate(async () => {
          const q = await session.prepareRead();
          const page = await fixtureRead([...q]);
          return {
            reply: await session.receivePage(mirror, new Uint8Array(page), q),
            publisher: JSON.parse(new TextDecoder().decode(q))[6],
          };
        });
        if (r.reply.kind === 'received' && r.publisher === actors.existing)
          received.push(elapsed());
      }
      if (!p) await sleep(25);
    }
    await publish;
    const keys = await typing;
    assert.equal(received.length, peerCount);
    assert.ok(sent.length);
    const metrics = await worker.evaluate(() => ({
      appends: measures,
      validation: validationTimes,
    }));
    writeFileSync(
      process.env.ORDINARY_RESULT,
      JSON.stringify({
        mode,
        size,
        checks,
        keys,
        offered,
        sent,
        received,
        startPosition,
        ...metrics,
      }),
    );
  } finally {
    await page.evaluate(() => session.close());
  }
}
