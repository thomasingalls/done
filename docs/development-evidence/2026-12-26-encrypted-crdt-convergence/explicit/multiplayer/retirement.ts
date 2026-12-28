import { test, expect } from 'vitest';
import { world } from './exchange';
import { Reader } from './stream';
import { replay, detach, hydrate, manifest, oldReceipt, type Ledger } from './checkpoint';
import { letter, erase, row } from '../fixtures';
import { cut, probe, packet } from '../retention';
import { Replica } from '../replica';
import { edit } from '../original';
import { Diary } from './diary';
import { publish } from './sealed';

test('F · unavailable publisher, returning retry and fresh delete need different evidence', async () => {
  const w = await world();
  const a = letter('abc', 'target');
  const first = erase([a]);
  const fresh = edit([a, first], 'C', 75, 'next', (d) => d.getText('body').delete(0, 1));
  const sibling = letter('abc', 'clone');
  const other = erase([sibling]);
  const later = letter('!', 'advance', 'A', 76);
  const log = new Diary();
  await log.append([a, first, fresh]);
  const head = await publish(w, a);
  const next = await publish(w, later, 2, head.link);
  const deletion = await publish(w, first);
  const clone = await publish(w, sibling);
  const prior = [head.message, next.message, deletion.message];
  const tips = new Map([
    ['A', next.link],
    ['C', deletion.link],
  ]);
  const keys = w.reader();
  const checked = await replay(keys, prior, tips);
  const rows = [row(a), row(later, 2), row(first)];
  expect(checked.state.checkpoint).toEqual(cut(keys.grant, rows, Infinity));
  const { retained, pages } = detach(keys, checked);
  // From here no A signing key, original archive or early local graph is
  // supplied to a reader. Restore each comparison independently.
  const unknown = hydrate(retained, new Map());
  const onlyTarget = hydrate(retained, new Map([['A', pages.get('A')!]]));
  const onlyDeletes = hydrate(retained, new Map([['C', pages.get('C')!]]));
  const both = hydrate(retained, pages);
  expect(manifest(keys, both)).toEqual(manifest(keys, checked));
  const check = (l: Ledger, o: typeof first) =>
    probe(keys.grant, l.state.checkpoint, 'C', 2, packet(o));
  const complete = new Replica(keys.grant);
  rows.forEach((e) => complete.deliver(e));
  complete.deliver(row(fresh, 2));
  const visible = complete.shared().bytes;
  expect(complete.status('C', 2)).toBe('admitted');
  for (const state of [checked, both]) {
    expect(check(state, first)).toBe('repeat');
    expect(check(state, fresh)).toEqual(visible);
    expect(check(state, other)).toBe('disputed');
  }
  expect(check(unknown, first)).toBe('unresolved');
  expect(check(unknown, fresh)).toBe('unresolved');
  expect(check(unknown, other)).toBe('unresolved');
  expect(check(onlyTarget, first)).toBe('unresolved');
  expect(check(onlyTarget, fresh)).toBe('unresolved');
  expect(check(onlyTarget, other)).toBe('disputed');
  expect(check(onlyDeletes, first)).toBe('repeat');
  expect(check(onlyDeletes, fresh)).toBe('unresolved');
  const retry = await publish(w, first, 2, deletion.link);
  const second = await publish(w, fresh, 3, retry.link);
  for (const l of [both, checked]) {
    const receiver = new Reader(keys, l.state);
    expect(await receiver.receive(second.message)).toBe('waiting-position');
    expect(await receiver.receive(retry.message)).toBe('settled');
    expect(receiver.state().checkpoint.bytes).toEqual(visible);
    expect(receiver.state().checkpoint.through.get('C')).toBe(3);
  }
  const alone = new Reader(keys, unknown.state);
  expect(await alone.receive(retry.message)).toBe('unresolved');
  expect(alone.state().checkpoint.through.get('C')).toBe(1);
  expect(await alone.receive((await publish(w, letter('more', 'free', 'D', 77))).message)).toBe(
    'settled',
  );
  expect((await log.read()).map(packet)).toEqual([a, first, fresh].map(packet));
  // Identity entries alone cannot recognize which exact acceptance was seen.
  expect(await oldReceipt(keys, unknown, head.message)).toBe('unknown');
  expect(await oldReceipt(keys, unknown, clone.message)).toBe('unknown');
  expect(await oldReceipt(keys, both, head.message)).toBe('duplicate');
  expect(await oldReceipt(keys, both, clone.message)).toBe('fork');
  expect(await new Reader(keys, checked.state).receive(clone.message)).toBe('retired-unknown');
});

test('F · partial, substituted and damaged pages cannot certify completeness', async () => {
  const w = await world(),
    keys = w.reader();
  const a = letter('xy', 'a');
  const first = await publish(w, a);
  const deletion = await publish(w, erase([a]));
  const checked = await replay(
    keys,
    [first.message, deletion.message],
    new Map([
      ['A', first.link],
      ['C', deletion.link],
    ]),
  );
  const { retained, pages } = detach(keys, checked);
  const before = structuredClone(retained);
  const left = pages.get('A')!,
    right = pages.get('C')!;
  for (const wrong of [left, right.slice(0, -1), new Uint8Array(right.length)]) {
    expect(() => hydrate(retained, new Map([['C', wrong]]))).toThrow('page mismatch');
  }
  const next = await publish(w, letter('z', 'other', 'A', 76), 2, first.link);
  const advanced = await replay(
    keys,
    [first.message, deletion.message, next.message],
    new Map([
      ['A', next.link],
      ['C', deletion.link],
    ]),
  );
  expect(() => hydrate(detach(keys, advanced).retained, pages)).toThrow('page mismatch');
  expect(retained).toEqual(before);
  expect(() => detach(keys, hydrate(retained, new Map()))).toThrow('already incomplete');
});
