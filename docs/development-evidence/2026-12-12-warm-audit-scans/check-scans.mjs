import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { check } from './check-clock-repair.mjs';

const sum = (rs, key) => Math.round(rs.reduce((a, r) => a + (r[key] ?? 0), 0) * 100) / 100;
function describePasses(a) {
  const passes = a.passes.filter((p) => p.at < a.end && p.backgroundRows > 0);
  const attempts = a.reference.filter((r) => r.phase === 'writing');
  let common = 0;
  const extents = [];
  for (const [j, p] of passes.entries()) {
    if (j > 0 && passes[j - 1].view === p.view && p.view !== undefined) {
      const prior = passes[j - 1].targetAtStart;
      assert.ok(p.targetAtStart >= prior);
      common += prior;
      extents.push(p.targetAtStart - prior);
    }
    assert.equal(p.targetAtStart, p.rows);
    assert.ok(p.rows >= p.backgroundRows);
    if (p.background)
      assert.ok(attempts.some((r) => r.at <= p.at && p.at <= r.released && r.target === p.rows));
  }
  for (const r of attempts)
    assert.ok(
      passes.some((p) => p.background && r.at <= p.at && p.at <= r.released && r.target === p.rows),
    );
  const byEnd = {};
  for (const t of attempts) byEnd[t.last] = (byEnd[t.last] ?? 0) + 1;
  console.log('writing passes involving background slices', {
    passes: passes.length,
    byBackground: passes.filter((p) => p.background).length,
    byOther: passes.filter((p) => !p.background).length,
    targets: [passes[0]?.rows, passes.at(-1)?.rows],
    completeRows: sum(passes, 'rows'),
    backgroundRows: sum(passes, 'backgroundRows'),
    comparisons: extents.length,
    previouslyCovered: common,
    newRows: extents.reduce((a, b) => a + b, 0),
    interruptionStage: byEnd,
    fullRequestMs: sum(attempts, 'hold'),
    referenceReads: sum(attempts, 'readRows'),
  });
}
for (const name of ['aufix120', 'auscan120']) {
  const d = check(name, 120);
  for (const [i, a] of d.audits.entries()) {
    console.log(d.arrival[i].role);
    describePasses(a);
    const { envelope, submission } = d.arrival[i].preparation;
    assert.equal(envelope.n, submission.n);
    console.log(
      'completed preparation pairs, counts, mean shape time',
      envelope.n,
      envelope.counts.shape.mean,
      submission.counts.shape.mean,
      envelope.nested.shape.mean + submission.nested.shape.mean,
    );

    const s = a.slices.writing,
      scan = s.scan;
    if (name === 'aufix120') continue;
    assert.equal(scan.all.jobs, s.holds.n);
    assert.equal(scan.all.hold, s.holds.total);
    assert.equal(scan.noAdvance.jobs + scan.advanced.jobs, s.holds.n);
    assert.equal(scan.advanced.jobs, s.advanced.n);
    assert.equal(scan.alreadyPending.jobs, s.alreadyPending);
    assert.equal(scan.reduced, 0);
    assert.equal(scan.due.jobs, 0);
    assert.equal(scan.semanticOnly.jobs, s.holds.n);
    assert.equal(s.forced, s.holds.n);
    assert.equal(scan.noAdvance.jobs, s.outcomes.queue);
    assert.ok(scan.pressureMax[2] < 1024 && scan.appendedMax < 256);
    for (const t of a.reference.filter((t) => t.phase === 'writing')) {
      assert.equal(t.outcome, 'queue');
      assert.ok(t.pressure[1] >= 1024 && !t.scan.due);
    }

    assert.ok(Math.abs(sum(Object.values(scan.stages), 'total') - scan.all.shape) < 0.2);
    console.log(
      'physical',
      scan.all,
      'from',
      scan.first,
      'to',
      scan.last,
      'pressure',
      scan.pressureMax,
      'appended',
      scan.appendedMax,
    );
    console.log(
      'advanced',
      scan.advanced,
      'no advance',
      scan.noAdvance,
      'pending',
      scan.alreadyPending,
    );
    console.log('due', scan.due, 'semantic only', scan.semanticOnly, 'stops', scan.parts);
    console.log('timings by beginning of interval', scan.stages);
    console.log(
      'pressure on turns reaching reference',
      a.reference
        .filter((r) => r.phase === 'writing')
        .map((r) => [r.scan?.appended, r.pressure[1], r.pressure[2]]),
    );
  }
}

const { version, samples } = JSON.parse(
  readFileSync(new URL('./shape-calibration.json', import.meta.url)),
);
console.log('Chromium', version);
for (const n of [1024, 4096, 8192, 32768]) {
  for (const mode of ['all', 'bounds', 'counts']) {
    const t = samples
      .filter((r) => r[0] === n && r[1] === mode)
      .map((r) => r[2])
      .sort((a, b) => a - b);
    assert.equal(t.length, 60);
    assert.ok(t.every((v) => Number.isFinite(v) && v >= 0));
    console.log('rows, mode, median, p95', n, mode, t[29], t[56]);
  }
}
