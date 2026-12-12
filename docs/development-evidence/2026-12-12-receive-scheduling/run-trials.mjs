import os from 'node:os';
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import { resolve } from 'node:path';
const totals = () =>
  os
    .cpus()
    .reduce(
      ({ all, idle }, { times: t }) => ({
        all: all + Object.values(t).reduce((s, n) => s + n, 0),
        idle: idle + t.idle,
      }),
      { all: 0, idle: 0 },
    );
for (const key of process.argv.slice(2)) {
  const [name, dir, sec = '120', mode = ''] = key.split('/');
  const base = resolve('..', name);
  const env = {
    ...process.env,
    LAB_ARRIVAL: '1',
    LAB_STEADY_SECONDS: sec,
    LAB_BUILD: resolve('..', dir),
    LAB_OUT: base + '.json',
  };
  if (mode === 'pickup') env.LAB_PICKUP = '1';
  if (fs.existsSync(env.LAB_OUT)) throw Error('Result exists');
  console.log('Start', name);
  const t = Date.now(),
    a = totals(),
    before = os.loadavg()[0];
  const r = spawnSync(
    './node_modules/.bin/playwright',
    ['test', '--config', 'test/automatic-history-lab/steady.config.mjs'],
    { env, stdio: 'inherit', timeout: 330000 },
  );
  if (r.status !== 0) process.exit(1);
  const b = totals(),
    host = {
      cores: os.cpus().length,
      elapsedMs: Date.now() - t,
      busyPct: +(100 * (1 - (b.idle - a.idle) / (b.all - a.all))).toFixed(2),
      load1: [before, os.loadavg()[0]].map((n) => +n.toFixed(2)),
    };
  fs.writeFileSync(base + '-host.json', JSON.stringify(host) + '\n');
  console.log(
    'Done',
    name,
    host,
    JSON.parse(fs.readFileSync(env.LAB_OUT)).arrival.map(({ all: a }) => [
      a.count,
      a.p50.total,
      a.p95.total,
    ]),
  );
}
