// Isolate each removal in one Vitest process. Only the experiment's reader
// is transformed, in memory. An absent/ambiguous anchor is a harness failure.
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vitest/config';

export const changes = {
  grant: ['grants.get(writer) !== event.publisher || ', '', 'receipt scope'],
  occupied: [' || index.has(slot)', '', 'phase 884 letters'],
  slotAlone: ['!same(target, ref.target)', 'false', 'same credential'],
  noOccurrence: [
    '!same(target, ref.target)',
    'target.offset !== ref.target.offset || !same({...target.source,occurrence:0}, {...ref.target.source,occurrence:0})',
    'same bytes retyped',
  ],
  immediateOnly: [
    '!same(target, ref.target)',
    'target.offset !== ref.target.offset || !same({...target.source,references:[]}, {...ref.target.source,references:[]})',
    'transitive target',
  ],
  noOffset: [
    '!same(target, ref.target)',
    '!same(target.source,ref.target.source)',
    'changed offset',
  ],
  noRole: [' || ref.role !== edge.role', '', 'changed role'],
  noWait: ['missing = true', "return 'disputed'", 'same credential'],
  skipBlocked: [
    "row.verdict === 'repeat'",
    "row.verdict === 'repeat' || row.verdict === 'disputed'",
    'valid out-of-order',
  ],
  privateByBytes: [
    'same(source, other)',
    'same(source.bytes, other.bytes)',
    'independent identical typing',
  ],
};

const root = fileURLToPath(new URL('.', import.meta.url));
export default defineConfig(({ mode }) => ({
  root,
  test: { environment: 'node', maxWorkers: 1, include: ['*.test.ts'] },
  plugins: [
    {
      name: 'remove-one-experimental-check',
      enforce: 'pre',
      load(id) {
        if (id !== root + 'replica.ts') return;
        const [from, to] = changes[mode];
        const input = readFileSync(id, 'utf8');
        if (input.split(from).length !== 2) throw Error('stale anchor ' + mode);
        return input.replace(from, to);
      },
    },
  ],
}));
