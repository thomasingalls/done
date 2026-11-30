import assert from 'node:assert/strict';
export async function measureOpens(page, opts) {
  // Repeat on the same sealed image. The untimed memory arm uses an attached Worker CDP
  // session and pauses at live boundaries so garbage collection cannot distort the timed arms.
  await page.evaluate(async () => {
    globalThis.ordinaryImage = await Harness.snapshot();
  });
  const arms = [];
  for (const mode of process.env.ORDINARY_MEMORY_ONLY ? ['heap'] : ['before', 'after', 'heap']) {
    await page.evaluate((mode) => {
      globalThis.ordinaryMode = mode;
    }, mode);
    const next = page.waitForEvent('worker');
    let done = false;
    const opening = page
      .evaluate(async (item) => {
        const opt = optionsFor(item);
        const session = await WorkerReceiveHarness.openAccountWorkerSession(opt);
        await session.ready();
        globalThis.session = session;
      }, opts)
      .finally(() => {
        done = true;
      });
    const worker = await next;
    const heap = {};
    if (mode === 'heap') {
      const client = await page.context().browser().newBrowserCDPSession();
      const { targetInfos } = await client.send('Target.getTargets');
      const target = targetInfos.find((t) => t.type === 'worker' && t.url === worker.url());
      assert.ok(target);
      const { sessionId } = await client.send('Target.attachToTarget', {
        targetId: target.targetId,
        flatten: false,
      });
      let id = 0;
      async function command(method) {
        const number = ++id;
        const reply = new Promise((ok, no) => {
          const listen = (e) => {
            if (e.sessionId !== sessionId) return;
            const m = JSON.parse(e.message);
            if (m.id !== number) return;
            client.off('Target.receivedMessageFromTarget', listen);
            if (m.error) no(Error(m.error.message));
            else ok(m.result);
          };
          client.on('Target.receivedMessageFromTarget', listen);
        });
        await client.send('Target.sendMessageToTarget', {
          sessionId,
          message: JSON.stringify({ id: number, method }),
        });
        return reply;
      }
      while (!done) {
        const tag = await worker.evaluate(() => globalThis.memoryBoundary?.name);
        if (tag) {
          await command('HeapProfiler.collectGarbage');
          const h = await command('Runtime.getHeapUsage');
          heap[tag] = h.usedSize + (h.backingStorageSize ?? 0);
          await worker.evaluate(() => {
            const gate = globalThis.memoryBoundary;
            globalThis.memoryBoundary = undefined;
            gate.resume();
          });
        } else await new Promise((r) => setTimeout(r, 30));
      }
      await client.detach();
    }
    await opening;
    const data = await worker.evaluate(() => ({
      open: globalThis.ownerOpenMs,
      checks: globalThis.measures,
    }));
    arms.push({ mode, ...data, heap });
    await page.evaluate(() => session.close());
  }
  return arms;
}
