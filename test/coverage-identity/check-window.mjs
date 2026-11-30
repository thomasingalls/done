// Compare one captured dry-run window, independently of the store or the guard.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { basename, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { deserialize } from 'node:v8';
const [directory, input] = process.argv.slice(2);
const load = (name) => import(pathToFileURL(resolve(directory, name + '.mjs')));
const { compareCoverage } = await load('reference'),
  { compareCoverageFast } = await load('fast');
const data = readFileSync(input),
  bags = deserialize(data);
assert.equal(bags.length, 1);
const [[saved, originals]] = bags;
const expected = compareCoverage(saved, originals);
const actual = compareCoverageFast(saved, originals);
console.log(
  JSON.stringify({
    input: basename(input),
    saved: saved.length,
    originals: originals.length,
    sha256: createHash('sha256').update(data).digest('hex'),
    reference: expected,
    fast: actual,
  }),
);
assert.equal(actual, expected);
