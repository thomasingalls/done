import { afterAll, expect, vi } from 'vitest';
import { appendFileSync } from 'node:fs';
import { basename } from 'node:path';

const { counts, mismatches } = vi.hoisted(() => ({ counts: {}, mismatches: [] }));
vi.mock('./reference', async (importOriginal) => {
  const reference = await importOriginal();
  const { compareCoverageFast } = await import('./fast');
  return {
    ...reference,
    compareCoverage(saved, originals) {
      const wanted = reference.compareCoverage(saved, originals);
      let actual;
      try {
        actual = compareCoverageFast(saved, originals);
      } catch (error) {
        mismatches.push({ wanted, actual: 'threw' });
        throw error;
      }
      if (actual !== wanted) mismatches.push({ wanted, actual });
      expect(actual).toBe(wanted);
      counts[wanted] = (counts[wanted] ?? 0) + 1;
      return wanted;
    },
  };
});
afterAll(() => {
  // Some older fixtures intentionally catch refusals. A caught assertion must still fail the file.
  expect(mismatches).toEqual([]);
  if (Object.keys(counts).length) {
    const row = {
      suite: basename(expect.getState().testPath),
      cohort: process.env.COHORT ?? process.env.PROBE ?? 'focused',
      counts,
    };
    if (process.env.COMPARE_LOG)
      appendFileSync(process.env.COMPARE_LOG, JSON.stringify(row) + '\n');
    else console.log(JSON.stringify(row));
  }
});
