import { test, expect } from 'vitest';
import { letter, erase } from '../fixtures';
import { world } from '../multiplayer/exchange';
import { open, publish, project, orders, type Fact } from '../mailbox/facts';
import { basic } from './base';
import { rebuild } from './translate';

test('947 · encrypted restored creations and an offline peer delete can be reconstructed without author state', async () => {
  for (const multi of [false, true]) {
    const w = await world(multi);
    const { base, left, right, remove } = basic();
    const a = w.sender('A'),
      c = w.sender('C');
    const p = await publish(a, base),
      x = await publish(a, left, 2, p.id),
      y = await publish(a, right, 2, p.id),
      d = await publish(c, remove);
    const again = await publish(a, right, 2, p.id);
    expect(again.id).toBe(y.id);
    expect(again.wire).not.toEqual(y.wire);
    const wires = [p, x, y, d, again].map((m) => m.wire.slice());
    const corrupt = wires[3]!.slice();
    corrupt[corrupt.length - 1] = corrupt.at(-1)! ^ 1;
    await expect(open(corrupt, w.reader())).rejects.toThrow();
    // Only the generated authenticated inputs and public grants below.
    const keys = w.reader();
    const facts = await Promise.all(wires.map((b) => open(b, keys)));
    const baseline = project(keys.grant, facts);
    expect(baseline.forks.has('A')).toBe(true);
    expect(baseline.text).toBe('ac');
    const distinct = new Map(facts.map((f) => [f.id, f]));
    expect(distinct.size).toBe(4);
    let count = 0;
    const candidate = (set: Fact[]) =>
      rebuild(
        keys.grant,
        set.map((f) => f.op),
      );
    const target = candidate(facts);
    expect(target.text).toBe('aYc');
    for (const perm of orders([...distinct.values()])) {
      expect(candidate([...perm, facts[4]!]).state).toEqual(target.state);
      count++;
    }
    expect(count).toBe(24);
    // A native fork does not require the *transport* to fork. With the
    // same original re-enveloped in the next position the numeric conflict remains.
    const chained = await open((await publish(a, right, 3, x.id)).wire, keys);
    const rows = [facts[0]!, facts[1]!, chained, facts[3]!];
    expect(project(keys.grant, rows).forks.size).toBe(0);
    expect(candidate(rows).state).toEqual(target.state);
  }
});
test('947 · authenticated slot-by-slot matches alone can describe a deletion no original branch emitted', async () => {
  const w = await world(),
    a = w.sender('A'),
    c = w.sender('C'),
    keys = w.reader();
  const first = letter('xy'),
    second = letter('UV'),
    mixed = erase([first], 0, 2);
  // A credential can bind two individually valid slots to different
  // restored runs. Neither branch contains the resulting deletion targets.
  mixed.references[1]!.target = { source: second, offset: 1 };
  const inputs = [await publish(a, first), await publish(a, second), await publish(c, mixed)];
  const actual = await Promise.all(inputs.map((m) => open(m.wire, keys)));
  const p = actual.map((f) => f.op);
  const view = rebuild(keys.grant, p);
  expect(view.text.split('').sort().join('')).toBe('Uy');
  for (const one of [first, second]) {
    const real = await open((await publish(c, erase([one], 0, 2))).wire, keys);
    const text = rebuild(keys.grant, [p[0]!, p[1]!, real.op]).text;
    expect(text).toBe(one === first ? 'UV' : 'xy');
  }
});
