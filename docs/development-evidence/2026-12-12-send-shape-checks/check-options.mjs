import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const { version, controls, cells } = JSON.parse(
  readFileSync(new URL('./shape-options.json', import.meta.url)),
);
const modes = ['count', 'advance', 'keys', 'bounds'];
const same = new Set(['empty', 'one', 'two', 'swapInside']);
const interior = new Set(['missingInterior', 'extraInterior']);
assert.equal(controls.length, 42);
assert.equal(new Set(controls.map((c) => c.name + '/' + c.label)).size, 42);
for (const c of controls) {
  assert.equal(c.count, same.has(c.label));
  assert.equal(c.advance, c.count);
  assert.equal(c.keys, c.count);
  assert.equal(c.bounds, c.count || interior.has(c.label));
}
console.log(
  version,
  'controls',
  controls.length,
  'counts needed',
  controls.filter((c) => c.count !== c.bounds).length,
);
assert.equal(cells.length, 4);
for (const { counts, samples } of cells) {
  console.log(
    counts.reduce((x, y) => x + y),
    counts,
  );
  for (const mode of modes) {
    const ts = samples
      .filter(([k]) => k === mode)
      .map(([, v]) => v)
      .sort((a, b) => a - b);
    assert.equal(ts.length, 60);
    assert.ok(ts.every((t) => Number.isFinite(t) && t >= 0));
    console.log(mode, ts[29].toFixed(1), ts[56].toFixed(1));
  }
}
