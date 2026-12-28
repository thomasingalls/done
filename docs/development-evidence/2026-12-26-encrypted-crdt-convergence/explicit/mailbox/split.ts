import { test, expect } from 'vitest';
import { letter, erase } from '../fixtures';
import { edit } from '../original';
import { world } from '../multiplayer/exchange';
import { open, publish, project, orders } from './facts';

test('1 · a blind mailbox, two restored senders and three ways to heal a split', async () => {
  const w = await world(),
    { lineage, book, grant, keys } = w.reader();
  const inbox = { lineage, book, grant, keys };
  const a = letter('a', 'first'),
    b = letter('b', 'restored');
  const hold = erase([a]),
    add = edit([b], 'B', 74, 'b-child', (d) => d.getText('body').insert(1, '!'));
  const separate = letter('z', 'other', 'D', 77);
  const signed = await Promise.all(
    [a, b, hold, add, separate].map((o) => publish(w.sender(o.publisher), o)),
  );
  const [l, r, c, d, e] = (await Promise.all(signed.map((s) => open(s.wire, inbox)))) as [
    F,
    F,
    F,
    F,
    F,
  ];
  type F = Awaited<ReturnType<typeof open>>;
  expect(project(grant, [l, c]).text).toBe('');
  expect(project(grant, [r, d]).text).toBe('b!');
  const again = await publish(w.sender('A'), a);
  expect(again.wire).not.toEqual(signed[0]!.wire);
  expect(await open(again.wire, inbox)).toEqual(l);
  const broken = signed[0]!.wire.slice();
  broken[broken.length - 1] = broken[broken.length - 1]! ^ 1;
  await expect(open(broken, inbox)).rejects.toThrow();
  const first = new Set<string>(),
    rank = new Set<string>();
  let count = 0;
  for (const permutation of orders([l, r, c, d, e])) {
    const all = [...permutation, c, e];
    first.add(project(grant, all, { rule: 'first' }).text);
    const elected = project(grant, all, { rule: 'rank' });
    rank.add(elected.text);
    const result = project(grant, all);
    expect(result.text).toBe('z');
    expect(result.admitted.map((f) => f.id)).toEqual([e.id]);
    expect(result.status.get(c.id)).toBe('waiting-evidence');
    expect(result.status.get(d.id)).toBe('waiting-evidence');
    expect(result.forks).toEqual(new Set(['A']));
    count++;
  }
  expect(count).toBe(120);
  expect(first.size).toBe(2);
  expect(rank.size).toBe(1);
});

test('1 · no ordering receipt for a normal chained offline stream', async () => {
  const w = await world(),
    reader = w.reader();
  const a = letter('a'),
    b = edit([a], 'A', 73, 'second', (d) => d.getText('body').insert(1, 'b'));
  const head = await publish(w.sender('A'), a);
  const tail = await publish(w.sender('A'), b, 2, head.id);
  const x = await open(head.wire, reader),
    y = await open(tail.wire, reader);
  expect(project(reader.grant, [y]).text).toBe('');
  expect(project(reader.grant, [y, x, y]).text).toBe('ab');
  expect(project(reader.grant, [x, { ...y, prior: 'ff'.repeat(32) }]).text).toBe('a');
});
