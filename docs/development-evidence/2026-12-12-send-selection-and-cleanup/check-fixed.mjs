import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const rows = [];
for (const arm of ['open', 'walk', 'both']) {
  const samples = JSON.parse(readFileSync(new URL('matrix-' + arm + '.json', import.meta.url)));
  assert.equal(samples.map((x) => x.arm).join(''), 'abba');
  for (const sample of samples) {
    const t = sample.timings;
    const label = sample.arm === 'a' ? 'base' : arm;
    const opening = ['open', 'both'].includes(label);
    const n = opening ? 16 : 17;
    assert.equal(sample.position, 1003);
    for (const observed of [t.loads, t.warm, t.selected, sample.loads.length])
      assert.equal(observed, n);
    assert.equal(t.authorityChecks, 11);
    assert.equal(t.rowsAudited, n * 16);
    assert.equal(t.compares, n - 6);
    assert.equal(t.prefixes, 6);
    assert.equal(
      sample.loads.filter((x) => x.operation === 'opPrepareEnvelope').length,
      opening ? 6 : 7,
    );
    assert.equal(sample.loads.filter((x) => x.operation === 'opPrepareSubmission').length, 3);
    const r = (x) => +x.toFixed(1);
    rows.push({
      comparison: arm,
      label,
      loads: n,
      send: t.sendStep,
      network: t.sendNetwork,
      local: r(t.sendStep - t.sendNetwork),
      prepare: r(t.opPrepareEnvelope + t.opPrepareSubmission),
      adopt: t.installOwned,
      shape: t.warmShapeCheck,
    });
  }
}
console.table(rows);
for (let i = 0; i < rows.length; i += 4) {
  const [a, b, c, d] = rows.slice(i, i + 4);
  console.log(b.label, 'candidate minus baseline, ms');
  for (const key of ['local', 'prepare', 'adopt', 'shape'])
    console.log(key, (b[key] - a[key]).toFixed(1), (c[key] - d[key]).toFixed(1));
}
