import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (name) => JSON.parse(readFileSync(new URL(name + '.json', import.meta.url)));
const pairs = new Map();
let count = 0;
for (const name of ['repa1', 'repb1', 'repb2', 'repa2', 'repb3', 'repa3', 'repa4', 'repb4']) {
  const run = read(name);
  const host = read(name + '-host');
  assert.ok(host.busyPct > 0 && host.busyPct <= 100 && host.cores > 0);
  assert.equal(run.arrival.length, 2);
  for (const [i, row] of run.arrival.entries()) {
    const d = run.directions[i],
      a = row.all,
      v = a.productiveTurns.send.mean;
    assert.equal(row.role, i === 0 ? 'A' : 'B');
    assert.equal(d.inputs, d.keydowns);
    assert.equal(d.keydowns, a.count);
    assert.equal(d.missingAfterDrain, 0);
    for (const k of ['observed', 'localObserved'])
      assert.equal(
        d.windows.reduce((n, w) => n + w[k], 0),
        a.count,
      );
    assert.ok(a.count > 0 && a.uploads > 0);
    count += a.count;
    const values = [
      v.opPrepareEnvelope,
      v.sendStep - v.sendNetwork,
      a.p50.total,
      a.p95.total,
      a.p95.commitToPage,
    ];
    assert.ok(values.every(Number.isFinite));
    pairs.set(name + row.role, values);
    console.log(name, host.busyPct, row.role, a.count, a.uploads, ...values);
  }
}
console.log('arrivals', count);
for (const role of ['A', 'B']) {
  const differences = [1, 2, 3, 4].map((n) => {
    const base = pairs.get('repa' + n + role);
    return pairs.get('repb' + n + role).map((v, i) => v - base[i]);
  });
  console.log(
    role,
    'candidate minus control in ms (envelope, local, median, p95, pickup p95)',
    differences,
  );
  console.log(
    'mean run difference',
    differences[0].map(
      (_, i) => differences.reduce((sum, d) => sum + d[i], 0) / differences.length,
    ),
  );
}
