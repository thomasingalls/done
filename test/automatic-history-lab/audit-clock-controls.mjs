// Run only with node. These isolated imports exercise the actual three timing wrappers
// with deterministic time. Neither the global clock nor global timers are replaced.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { registerHooks } from 'node:module';
import { instrumentAudit } from './audit-probe.mjs';

const observer = new URL('./audit-probe.mjs?control', import.meta.url);
const fixture = new Map();
for (const name of ['cpuBudget', 'contentMaintenance'])
  for (const share of [false, true]) {
    const url = new URL('../../src/crdt/' + name + '.ts?shared=' + share, import.meta.url);
    fixture.set(url.href, share);
  }
const hook = registerHooks({
  load(url, context, next) {
    if (!fixture.has(url) && url !== observer.href) return next(url, context);
    let source = readFileSync(new URL(url), 'utf8');
    const js = url === observer.href;
    if (js) source += '\nexport {observeAudit};';
    else
      instrumentAudit(
        new URL(url).pathname,
        (a, b) => {
          assert.equal(source.split(a).length, 2);
          source = source.replace(a, b);
        },
        fixture.get(url),
      );
    return {
      format: js ? 'module' : 'module-typescript',
      shortCircuit: true,
      source: 'const {performance,setTimeout}=globalThis.__auditClock;\n' + source,
    };
  },
});
let time = 0,
  timerCost = 0,
  timers = 0,
  afterYield;
globalThis.__auditClock = {
  performance: { now: () => time },
  setTimeout(resolve, delay) {
    assert.equal(delay, 0);
    timers++;
    time += timerCost;
    afterYield?.();
    queueMicrotask(resolve);
  },
};
try {
  const { observeAudit } = await import(observer.href);
  for (const shared of [false, true]) {
    const { budgetedTask } = await import('../../src/crdt/cpuBudget.ts?shared=' + shared);
    const { maintenanceTask, warmAuditInterruptible, MaintenanceInterrupted } = await import(
      '../../src/crdt/contentMaintenance.ts?shared=' + shared
    );
    function setup(cost) {
      timerCost = cost;
      time = timers = 0;
      afterYield = undefined;
      const signal = new AbortController();
      const flags = {};
      const events = [];
      const probe = (globalThis.__labAudit = observeAudit(
        (kind, data) => events.push([kind, structuredClone(data)]),
        () => time,
      ));
      const outer = budgetedTask({
        signal: signal.signal,
        step: (fn) => fn(),
        wait: async (fn) => fn(),
      });
      const guard = warmAuditInterruptible(
        outer,
        { recordingOracle: () => false },
        {
          suspended: () => flags.suspended,
          inputSince: () => flags.input,
          foregroundPending: () => flags.queue,
        },
      );
      const task = maintenanceTask(budgetedTask(guard), signal.signal);
      probe.start(1024, 0, false);
      probe.grant(false);
      probe.bind(task, 0, 1024, 0, outer);
      probe.inspecting(task);
      return {
        signal,
        flags,
        run(fn = () => Promise.resolve()) {
          probe.tick(task);
          return task.wait(fn);
        },
        finish() {
          probe.inspected(task);
          probe.release();
          probe.finish(true);
          return events.at(-1)[1].timers;
        },
      };
    }
    for (const delay of [3, 4, 5]) {
      const f = setup(delay);
      time = 8;
      for (let i = 0; i < 100; i++) await f.run();
      const sample = f.finish();
      assert.equal(sample.checkpoints, 100);
      assert.equal(sample.longest, shared ? 0 : delay < 4 ? 1 : 100);
      assert.equal(timers, shared ? 1 : delay < 4 ? 3 : 300);
      assert.equal(time, 8 + timers * delay);
    }
    // A real further eight milliseconds of work continues to yield.
    const active = setup(5);
    time = 8;
    await active.run();
    const before = timers;
    time += 8;
    await active.run();
    assert.ok(timers > before);
    for (const cause of ['queue', 'input', 'suspended', 'abort']) {
      const f = setup(5);
      let started = false;
      afterYield = () => {
        if (cause === 'abort') f.signal.abort();
        else f.flags[cause] = true;
      };
      time = 8;
      await assert.rejects(
        f.run(() => {
          started = true;
        }),
        MaintenanceInterrupted,
      );
      assert.equal(started, false);
    }
  }
  console.log(
    'Verified 3, 4 and 5 ms timers over 100 checkpoints, further work, priority, input, suspension and owner abort',
  );
} finally {
  hook.deregister();
  delete globalThis.__auditClock;
  delete globalThis.__labAudit;
}
