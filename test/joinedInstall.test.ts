import { expect, it } from 'vitest';
import { installJoinedEvents } from '../src/crdt/joinedInstall';
import { emptySpoolWitness, MAX_BATCH_BYTES, type ContentInput } from '../src/crdt/contentRecord';
import { extendSpoolWitness } from '../src/crdt/spoolRecord';

const b = (n: number) => Uint8Array.of(n);
const fixture = () =>
  Array.from({ length: 300 }, (_, i) => ({ record: b(i), updates: [b(i + 1)] }));
const initial = { kind: 'update' as const, bytes: b(19) };
it('resumes at old single-event boundaries and preserves exact bytes and every witness step across a failed group', async () => {
  const events = fixture(),
    rows: ContentInput[] = [
      initial,
      { kind: 'update', bytes: events[0]!.updates[0]! },
      { kind: 'heads', bytes: events[0]!.record },
    ];
  let witness = await extendSpoolWitness(emptySpoolWitness(), events[0]!.record, crypto.subtle);
  for (const fault of [true, false]) {
    let commits = 0;
    const attempt = installJoinedEvents(
      rows,
      initial.bytes,
      events,
      async (group, before, after) => {
        expect(before).toEqual(witness);
        if (fault && commits++ === 1) throw Error('abort');
        for (const row of group)
          if (row.kind === 'heads')
            witness = await extendSpoolWitness(witness, row.bytes, crypto.subtle);
        expect(after).toEqual(witness);
        expect(group.length).toBeLessThanOrEqual(256);
        rows.push(...group);
      },
    );
    if (fault) await expect(attempt).rejects.toThrow('abort');
    else await attempt;
  }
  expect(witness.events).toBe(300);
  expect(rows).toEqual([
    initial,
    ...events.flatMap((e) => [
      { kind: 'update', bytes: e.updates[0] },
      { kind: 'heads', bytes: e.record },
    ]),
  ]);
});
it('refuses incomplete, extra and changed retained rows before appending', async () => {
  const e = fixture()[0]!,
    u = { kind: 'update', bytes: e.updates[0]! },
    h = { kind: 'heads', bytes: e.record };
  for (const rows of [
    [initial, u],
    [initial, u, { ...h, bytes: b(89) }],
    [initial, u, h, h],
  ]) {
    let called = false;
    await expect(
      installJoinedEvents(rows, initial.bytes, [e], async () => {
        called = true;
      }),
    ).rejects.toThrow();
    expect(called).toBe(false);
  }
});
it('splits on the byte bound without separating an update from its receipt', async () => {
  const events = [
      { updates: [new Uint8Array(MAX_BATCH_BYTES - 1)], record: b(1) },
      { updates: [], record: b(2) },
    ],
    sizes: number[] = [];
  await installJoinedEvents([initial], initial.bytes, events, async (g) => {
    sizes.push(g.reduce((n, r) => n + r.bytes.length, 0));
    expect(g.at(-1)?.kind).toBe('heads');
  });
  expect(sizes).toEqual([MAX_BATCH_BYTES, 1]);
});
